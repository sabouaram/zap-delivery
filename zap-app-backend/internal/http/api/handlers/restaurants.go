//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"encoding/json"
	"io"
	"math"
	"mime/multipart"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (h *Handler) listAllRestaurants(w http.ResponseWriter, r *http.Request) {
	var (
		restaurants []*resources.Restaurant
		err         error
	)

	h.Logger.Info("handling list all restaurants request")

	if restaurants, err = h.Storage.GetAllRestaurants(); err != nil {
		h.Logger.Error("failed to fetch restaurants from storage", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not retrieve restaurants"})
		return
	}

	h.Logger.Info("restaurants fetched successfully", zap.Int("count", len(restaurants)))

	writeJSON(w, http.StatusOK, restaurants)
}

func (h *Handler) getRestaurantsByOwnerID(w http.ResponseWriter, r *http.Request) {
	var (
		ownerID     int
		err         error
		restaurants []*resources.Restaurant
		claims      *resources.Claims
		acc         *resources.Account
	)

	h.Logger.Info("handling get restaurant by owner id request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if ownerID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id "})
		return
	}

	if acc, err = h.Storage.GetAccountByID(ownerID); err != nil {
		h.Logger.Error("failed to fetch restaurant by owner id", zap.Int("user_id", ownerID), zap.Error(err))
	}

	if claims.RegisteredClaims.Subject != acc.Type || acc.Type != "restaurant" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if restaurants, err = h.Storage.GetRestaurantsByOwnerID(ownerID); err != nil {
		h.Logger.Error("failed to fetch restaurants by owner id from storage", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not retrieve restaurants"})
		return
	}

	h.Logger.Info("restaurants fetched successfully", zap.Any("count", len(restaurants)))

	writeJSON(w, http.StatusOK, restaurants)
}

func (h *Handler) createRestaurant(w http.ResponseWriter, r *http.Request) {

	var (
		claims                                         *resources.Claims
		userId                                         int
		err                                            error
		name, address, phoneNumber, imageURL, shopType string
		isOpen                                         bool
		longitude, latitude                            float64
		file                                           multipart.File
		header                                         *multipart.FileHeader
		content                                        []byte
		acc                                            *resources.Account
	)

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if userId, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid user id "})
	}

	if acc, err = h.Storage.GetAccountByID(userId); err != nil {
		h.Logger.Error("failed to fetch restaurant by owner id", zap.Int("user_id", userId), zap.Error(err))
	}

	if claims.RegisteredClaims.Subject != acc.Type || acc.Type != "restaurant" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)

	if err = r.ParseMultipartForm(5 << 20); err != nil {
		h.Logger.Warn("failed to parse multipart form", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid multipart form"})
		return
	}

	if name = r.FormValue("name"); name == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "name is required"})
		return
	}

	if address = r.FormValue("address"); address == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "address is required"})
		return
	}

	if shopType = r.FormValue("type"); shopType == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "type is required"})
		return
	}

	if phoneNumber = r.FormValue("phone_number"); phoneNumber == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "phone_number is required"})
		return
	}

	if isOpen, err = strconv.ParseBool(r.FormValue("is_open")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "undefined boolean is_open"})
		return
	}

	if latitude, err = strconv.ParseFloat(r.FormValue("latitude"), 64); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "undefined latitude"})
		return
	}

	if longitude, err = strconv.ParseFloat(r.FormValue("longitude"), 64); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "undefined longitude"})
		return
	}

	if file, header, err = r.FormFile("file"); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "file is required"})
		return
	}

	defer file.Close()

	if content, err = io.ReadAll(file); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to read file"})
		return
	}

	if _, err = h.S3.CheckBucket(userId, r.Context()); err != nil {
		if err = h.S3.CreateBucket(userId, r.Context()); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to create s3 bucket"})
			return

		}
	}

	if imageURL, err = h.S3.Update(userId, header.Filename, content, r.Context()); err != nil {
		h.Logger.Error("failed to upload image", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Image upload failed"})
		return
	}

	if _, err = h.Storage.CreateRestaurant(&resources.Restaurant{
		Name:        name,
		Address:     address,
		Latitude:    latitude,
		Longitude:   longitude,
		PhoneNumber: phoneNumber,
		OwnerID:     userId,
		IsOpen:      isOpen,
		Type:        shopType,
		LogoURL:     imageURL,
	}); err != nil {
		h.Logger.Error("failed to create restaurant in storage", zap.Int("user_id", userId), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not create menu item"})
		return
	}

	h.Logger.Info("restaurant created successfully", zap.Int("user_id", userId), zap.String("name", name))

	writeJSON(w, http.StatusCreated, map[string]string{"message": "Restaurant successfully created"})

}

func (h *Handler) updateRestaurant(w http.ResponseWriter, r *http.Request) {
	var (
		claims                                         *resources.Claims
		userId, restaurantID                           int
		err                                            error
		name, address, phoneNumber, imageURL, shopType string
		isOpen                                         bool
		longitude, latitude                            float64
		file                                           multipart.File
		header                                         *multipart.FileHeader
		content                                        []byte
		restaurant                                     *resources.Restaurant
	)

	h.Logger.Info("handling update restaurant request")

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("id", chi.URLParam(r, "restaurantID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if userId, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if restaurant, err = h.Storage.GetRestaurantByID(restaurantID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant id"})
		return
	}

	if userId != restaurant.OwnerID || claims.RegisteredClaims.Subject != "restaurant" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("id", strconv.Itoa(restaurantID)), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}
	h.Logger.Debug("here 4")

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)

	if err = r.ParseMultipartForm(5 << 20); err != nil {
		h.Logger.Warn("failed to parse multipart form", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid multipart form"})
		return
	}

	if name = r.FormValue("name"); name != "" {
		restaurant.Name = name
	}

	if address = r.FormValue("address"); address != "" {
		restaurant.Address = address
	}

	if shopType = r.FormValue("type"); shopType != "" {
		restaurant.Type = shopType
	}

	if phoneNumber = r.FormValue("phone_number"); phoneNumber != "" {
		restaurant.PhoneNumber = phoneNumber
	}

	if isOpen, err = strconv.ParseBool(r.FormValue("is_open")); err == nil {
		restaurant.IsOpen = isOpen
	}

	if latitude, err = strconv.ParseFloat(r.FormValue("latitude"), 64); err == nil && latitude != 0 {
		restaurant.Latitude = latitude
	}

	if longitude, err = strconv.ParseFloat(r.FormValue("longitude"), 64); err == nil && longitude != 0 {
		restaurant.Longitude = longitude
	}

	if file, header, err = r.FormFile("file"); err == nil {
		if content, err = io.ReadAll(file); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to read file"})
			return
		}

		if _, err = h.S3.CheckBucket(userId, r.Context()); err != nil {
			if err = h.S3.CreateBucket(userId, r.Context()); err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to create s3 bucket"})
				return

			}
		}

		if imageURL, err = h.S3.Update(userId, header.Filename, content, r.Context()); err != nil {
			h.Logger.Error("failed to upload image", zap.Error(err))
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Image upload failed"})
			return
		}

		restaurant.LogoURL = imageURL
		defer file.Close()

	}

	if err = h.Storage.UpdateRestaurant(restaurant); err != nil {
		h.Logger.Error("failed to update restaurant in storage", zap.Int("user_id", userId), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not update restaurant"})
		return
	}

	h.Logger.Info("restaurant updated successfully", zap.Int("user_id", userId), zap.String("name", name))

	writeJSON(w, http.StatusCreated, map[string]string{"message": "Restaurant updated created"})
}

func (h *Handler) getRestaurantMenu(w http.ResponseWriter, r *http.Request) {
	var (
		restaurantID int
		err          error
		restaurant   *resources.Restaurant
	)

	h.Logger.Info("handling get restaurant menu request")

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("id", strconv.Itoa(restaurantID)), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if restaurant, err = h.Storage.GetRestaurantByIDWithMenus(restaurantID); err != nil {
		h.Logger.Error("failed to fetch restaurant with menus", zap.Int("restaurant_id", restaurantID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not retrieve restaurant menu"})
		return
	}

	h.Logger.Info("restaurant menu fetched successfully", zap.Int("restaurant_id", restaurantID))

	writeJSON(w, http.StatusOK, restaurant.Categories)
}

func (h *Handler) isRestaurantClosed(w http.ResponseWriter, r *http.Request) {
	var (
		restaurantID int
		err          error
		restaurant   *resources.Restaurant
	)

	h.Logger.Info("handling isRestaurantClosed request")

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("id", chi.URLParam(r, "restaurantID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if restaurant, err = h.Storage.GetRestaurantByID(restaurantID); err != nil {
		h.Logger.Error("failed to fetch restaurant by id", zap.Int("restaurant_id", restaurantID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not retrieve restaurant"})
		return
	}

	closed := !restaurant.IsOpen

	writeJSON(w, http.StatusOK, map[string]bool{"closed": closed})
}

func (h *Handler) deleteRestaurantMenu(w http.ResponseWriter, r *http.Request) {
	var (
		restaurantID int
		err          error
		claims       *resources.Claims
		res          *resources.Restaurant
	)

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("id", strconv.Itoa(restaurantID)), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if res, err = h.Storage.GetRestaurantByID(restaurantID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if strconv.Itoa(res.OwnerID) != claims.UserID || claims.RegisteredClaims.Subject != "restaurant" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	h.Logger.Info("handling delete restaurant menu request")

	if err = h.Storage.DeleteMenuByRestaurant(restaurantID); err != nil {
		h.Logger.Error("failed to delete menu by restaurant", zap.Int("restaurant_id", restaurantID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not delete restaurant menu"})
		return
	}

	h.Logger.Info("restaurant menu deleted successfully", zap.Int("restaurant_id", restaurantID))

	writeJSON(w, http.StatusOK, map[string]string{"message": "Restaurant menu deleted successfully"})
}

func (h *Handler) createCategory(w http.ResponseWriter, r *http.Request) {

	h.Logger.Info("handling create category request")

	type request struct {
		Name string `json:"name" validate:"required"`
	}

	var (
		req          request
		err          error
		restaurantID int
		claims       *resources.Claims
		res          *resources.Restaurant
	)

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("id", strconv.Itoa(restaurantID)), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if res, err = h.Storage.GetRestaurantByID(restaurantID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if strconv.Itoa(res.OwnerID) != claims.UserID || claims.RegisteredClaims.Subject != "restaurant" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Warn("failed to decode request body for create category", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request body"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		h.Logger.Warn("validation failed for create category request", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid category data"})
		return
	}

	if _, err = h.Storage.CreateMenuCategory(&resources.MenuCategory{
		RestaurantID: restaurantID,
		Name:         req.Name,
	}); err != nil {
		h.Logger.Error("failed to create category in storage", zap.Int("restaurant_id", restaurantID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not create category"})
		return
	}

	h.Logger.Info("category created successfully", zap.Int("restaurant_id", restaurantID), zap.String("name", req.Name))

	writeJSON(w, http.StatusCreated, map[string]string{"message": "Category successfully created"})
}

func (h *Handler) deleteCategory(w http.ResponseWriter, r *http.Request) {

	var (
		categoryID int
		err        error
		claims     *resources.Claims
	)

	h.Logger.Info("handling delete category request")

	if categoryID, err = strconv.Atoi(chi.URLParam(r, "categoryID")); err != nil {
		h.Logger.Warn("invalid category id parameter", zap.String("id", strconv.Itoa(categoryID)), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid category ID"})
		return
	}

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if claims.RegisteredClaims.Subject != "restaurant" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if err = h.Storage.DeleteMenuCategory(categoryID); err != nil {
		h.Logger.Error("failed to delete category from storage", zap.Int("category_id", categoryID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not delete category"})
		return
	}

	h.Logger.Info("category deleted successfully", zap.Int("category_id", categoryID))

	writeJSON(w, http.StatusOK, map[string]string{"message": "Category successfully deleted"})
}

func (h *Handler) getCategoriesByRestaurant(w http.ResponseWriter, r *http.Request) {
	var (
		restaurantID int
		err          error
		categories   []*resources.MenuCategory
	)

	h.Logger.Info("handling get categories by restaurant request")

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("restaurantID", chi.URLParam(r, "restaurantID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if categories, err = h.Storage.GetMenuCategoriesByRestaurant(restaurantID); err != nil {
		h.Logger.Error("failed to get categories from storage", zap.Int("restaurant_id", restaurantID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not retrieve categories"})
		return
	}

	h.Logger.Info("categories fetched successfully", zap.Int("restaurant_id", restaurantID), zap.Int("count", len(categories)))

	writeJSON(w, http.StatusOK, categories)
}

func (h *Handler) getItemsByCategory(w http.ResponseWriter, r *http.Request) {

	var (
		categoryID int
		err        error
		items      []*resources.MenuItem
	)

	h.Logger.Info("handling get items by category request")

	if categoryID, err = strconv.Atoi(chi.URLParam(r, "categoryID")); err != nil {
		h.Logger.Warn("invalid category id parameter", zap.String("categoryID", chi.URLParam(r, "categoryID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid category ID"})
		return
	}

	if items, err = h.Storage.GetMenuItemsByCategory(categoryID); err != nil {
		h.Logger.Error("failed to get items from storage", zap.Int("category_id", categoryID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not retrieve items"})
		return
	}

	h.Logger.Info("items fetched successfully", zap.Int("category_id", categoryID), zap.Int("count", len(items)))

	writeJSON(w, http.StatusOK, items)
}

func (h *Handler) createMenuItem(w http.ResponseWriter, r *http.Request) {

	var (
		err                         error
		categoryID                  int
		res                         *resources.Restaurant
		claims                      *resources.Claims
		restaurantID, userId        int
		name, description, imageURL string
		price                       float64
		isAvailable                 bool
		file                        multipart.File
		header                      *multipart.FileHeader
		content                     []byte
	)

	h.Logger.Info("handling create menu item request")

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("restaurantID", chi.URLParam(r, "restaurantID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if categoryID, err = strconv.Atoi(chi.URLParam(r, "categoryID")); err != nil {
		h.Logger.Warn("invalid category id parameter", zap.String("categoryID", chi.URLParam(r, "categoryID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid category ID"})
		return
	}

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if userId, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if res, err = h.Storage.GetRestaurantByID(restaurantID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant id"})
		return
	}

	if claims.RegisteredClaims.Subject != "restaurant" || userId != res.OwnerID {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)

	if err = r.ParseMultipartForm(5 << 20); err != nil {
		h.Logger.Warn("failed to parse multipart form", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid multipart form"})
		return
	}

	if name = r.FormValue("name"); name == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "name is required"})
		return
	}

	if description = r.FormValue("description"); description == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "description is required"})
		return
	}

	if price, _ = strconv.ParseFloat(r.FormValue("price"), 64); price == 0 {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "price is required"})
		return
	}

	price = math.Trunc(price*100) / 100

	isAvailable, _ = strconv.ParseBool(r.FormValue("available"))

	if file, header, err = r.FormFile("file"); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "file is required"})
		return
	}

	defer file.Close()

	if content, err = io.ReadAll(file); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to read file"})
		return
	}

	if _, err = h.S3.CheckBucket(userId, r.Context()); err != nil {
		if err = h.S3.CreateBucket(userId, r.Context()); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to create s3 bucket"})
			return

		}
	}

	if imageURL, err = h.S3.Update(userId, header.Filename, content, r.Context()); err != nil {
		h.Logger.Error("failed to upload image", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Image upload failed"})
		return
	}

	if _, err = h.Storage.CreateMenuItem(&resources.MenuItem{
		CategoryID:  categoryID,
		Name:        name,
		Description: description,
		Price:       price,
		IsAvailable: isAvailable,
		ImageUrl:    imageURL,
	}); err != nil {
		h.Logger.Error("failed to create menu item in storage", zap.Int("category_id", categoryID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not create menu item"})
		return
	}

	h.Logger.Info("menu item created successfully", zap.Int("category_id", categoryID), zap.String("name", name))

	writeJSON(w, http.StatusCreated, map[string]string{"message": "Menu item successfully created"})
}

func (h *Handler) updateMenuItem(w http.ResponseWriter, r *http.Request) {

	var (
		err                         error
		itemID                      int
		res                         *resources.Restaurant
		claims                      *resources.Claims
		restaurantID, userId        int
		name, description, imageURL string
		price                       float64
		isAvailable                 bool
		file                        multipart.File
		header                      *multipart.FileHeader
		content                     []byte
		item                        *resources.MenuItem
	)

	h.Logger.Info("handling update menu item request")

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("restaurantID", chi.URLParam(r, "restaurantID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if itemID, err = strconv.Atoi(chi.URLParam(r, "itemID")); err != nil {
		h.Logger.Warn("invalid item id parameter", zap.String("itemID", chi.URLParam(r, "itemID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid item ID"})
		return
	}

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if userId, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if res, err = h.Storage.GetRestaurantByID(restaurantID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant id"})
		return
	}

	if claims.RegisteredClaims.Subject != "restaurant" || userId != res.OwnerID {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if item, err = h.Storage.GetMenuItemByID(itemID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid item id"})
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)

	if name = r.FormValue("name"); name != "" {
		item.Name = name
	}

	if description = r.FormValue("description"); description != "" {
		item.Description = description
	}

	if price, _ = strconv.ParseFloat(r.FormValue("price"), 64); price != 0 {
		item.Price = math.Trunc(price*100) / 100
	}

	if isAvailable, err = strconv.ParseBool(r.FormValue("available")); err == nil {
		item.IsAvailable = isAvailable
	}

	if file, header, err = r.FormFile("file"); err == nil {

		if content, err = io.ReadAll(file); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to read file"})
			return
		}

		if _, err = h.S3.CheckBucket(userId, r.Context()); err != nil {
			if err = h.S3.CreateBucket(userId, r.Context()); err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to create s3 bucket"})
				return

			}
		}

		if imageURL, err = h.S3.Update(userId, header.Filename, content, r.Context()); err != nil {
			h.Logger.Error("failed to upload image", zap.Error(err))
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Image upload failed"})
			return
		}

		item.ImageUrl = imageURL

		defer file.Close()
	}

	if err = h.Storage.UpdateMenuItem(item); err != nil {
		h.Logger.Error("failed to update menu item in storage", zap.Int("item_id", itemID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not update menu item"})
		return
	}

	h.Logger.Info("menu item updated successfully", zap.Int("item_id", itemID))

	writeJSON(w, http.StatusOK, map[string]string{"message": "Menu item successfully updated"})
}

func (h *Handler) deleteMenuItem(w http.ResponseWriter, r *http.Request) {

	var (
		res                  *resources.Restaurant
		claims               *resources.Claims
		restaurantID, itemID int
		err                  error
	)

	h.Logger.Info("handling delete menu item request")

	if restaurantID, err = strconv.Atoi(chi.URLParam(r, "restaurantID")); err != nil {
		h.Logger.Warn("invalid restaurant id parameter", zap.String("restaurantID", chi.URLParam(r, "restaurantID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if itemID, err = strconv.Atoi(chi.URLParam(r, "itemID")); err != nil {
		h.Logger.Warn("invalid item id parameter", zap.String("itemID", chi.URLParam(r, "itemID")), zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid item ID"})
		return
	}

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if res, err = h.Storage.GetRestaurantByID(restaurantID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant id"})
		return
	}

	if claims.RegisteredClaims.Subject != "restaurant" || strconv.Itoa(res.OwnerID) != claims.UserID {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if err = h.Storage.DeleteMenuItem(itemID); err != nil {
		h.Logger.Error("failed to delete menu item from storage", zap.Int("item_id", itemID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not delete menu item"})
		return
	}

	h.Logger.Info("menu item deleted successfully", zap.Int("item_id", itemID))

	writeJSON(w, http.StatusOK, map[string]string{"message": "Menu item successfully deleted"})
}
