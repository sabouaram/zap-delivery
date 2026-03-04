//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"encoding/json"
	"fmt"
	"io"
	"math"
	"mime/multipart"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"go.uber.org/zap"

	"github.com/sabouaram/zap-app/resources"
)

func (h *Handler) adminOwnerID() int {
	return h.Config.GetInt("admin.owner-bucket-id")
}

func (h *Handler) adminUploadFile(r *http.Request) (string, error) {
	var (
		file    multipart.File
		header  *multipart.FileHeader
		content []byte
		url     string
		err     error
	)

	if file, header, err = r.FormFile("file"); err != nil {
		return "", nil
	}

	defer file.Close()

	if content, err = io.ReadAll(file); err != nil {
		return "", fmt.Errorf("failed to read file: %w", err)
	}

	ownerID := h.adminOwnerID()

	if _, err = h.S3.CheckBucket(ownerID, r.Context()); err != nil {
		if err = h.S3.CreateBucket(ownerID, r.Context()); err != nil {
			return "", fmt.Errorf("failed to create s3 bucket: %w", err)
		}
	}

	if url, err = h.S3.Update(ownerID, header.Filename, content, r.Context()); err != nil {
		return "", fmt.Errorf("s3 upload failed: %w", err)
	}

	return url, nil
}

func (h *Handler) AdminListRestaurants(w http.ResponseWriter, r *http.Request) {
	var (
		restaurants []*resources.Restaurant
		err         error
	)

	if restaurants, err = h.Storage.GetAllRestaurantswithMenus(); err != nil {
		h.Logger.Error("admin: failed to list restaurants", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	if restaurants == nil {
		restaurants = []*resources.Restaurant{}
	}

	writeJSON(w, http.StatusOK, restaurants)
}

func (h *Handler) AdminGetRestaurantMenu(w http.ResponseWriter, r *http.Request) {
	var (
		id   int
		rest *resources.Restaurant
		err  error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if rest, err = h.Storage.GetRestaurantByIDWithMenus(id); err != nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "Restaurant not found"})
		return
	}

	writeJSON(w, http.StatusOK, rest)
}

func (h *Handler) AdminCreateRestaurant(w http.ResponseWriter, r *http.Request) {
	var (
		name        string
		address     string
		shopType    string
		phoneNumber string
		isOpen      bool
		latitude    float64
		longitude   float64
		ownerID     int
		imageURL    string
		id          int
		err         error
	)

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)

	if err = r.ParseMultipartForm(5 << 20); err != nil {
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

	phoneNumber = r.FormValue("phone_number")
	isOpen, _ = strconv.ParseBool(r.FormValue("is_open"))
	latitude, _ = strconv.ParseFloat(r.FormValue("latitude"), 64)
	longitude, _ = strconv.ParseFloat(r.FormValue("longitude"), 64)

	if ownerID, _ = strconv.Atoi(r.FormValue("owner_id")); ownerID == 0 {
		ownerID = h.adminOwnerID()
	}

	h.Logger.Debug("owner id", zap.Any("", h.adminOwnerID()))

	if imageURL, err = h.adminUploadFile(r); err != nil {
		h.Logger.Error("admin: s3 upload error", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	rest := &resources.Restaurant{
		OwnerID:     ownerID,
		Name:        name,
		Address:     address,
		Latitude:    latitude,
		Longitude:   longitude,
		PhoneNumber: phoneNumber,
		Type:        shopType,
		IsOpen:      isOpen,
		LogoURL:     imageURL,
	}

	if id, err = h.Storage.CreateRestaurant(rest); err != nil {
		h.Logger.Error("admin: failed to create restaurant", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	rest.ID = id
	writeJSON(w, http.StatusCreated, rest)
}

func (h *Handler) AdminUpdateRestaurant(w http.ResponseWriter, r *http.Request) {
	var (
		id       int
		existing *resources.Restaurant
		imageURL string
		err      error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if existing, err = h.Storage.GetRestaurantByID(id); err != nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "Restaurant not found"})
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)

	if err = r.ParseMultipartForm(5 << 20); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid multipart form"})
		return
	}

	if v := r.FormValue("name"); v != "" {
		existing.Name = v
	}

	if v := r.FormValue("address"); v != "" {
		existing.Address = v
	}

	if v := r.FormValue("phone_number"); v != "" {
		existing.PhoneNumber = v
	}

	if v := r.FormValue("type"); v != "" {
		existing.Type = v
	}

	if v, e := strconv.ParseFloat(r.FormValue("latitude"), 64); e == nil && v != 0 {
		existing.Latitude = v
	}

	if v, e := strconv.ParseFloat(r.FormValue("longitude"), 64); e == nil && v != 0 {
		existing.Longitude = v
	}

	if v, e := strconv.ParseBool(r.FormValue("is_open")); e == nil {
		existing.IsOpen = v
	}

	if imageURL, err = h.adminUploadFile(r); err != nil {
		h.Logger.Error("admin: s3 upload error", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	} else if imageURL != "" {
		existing.LogoURL = imageURL
	}

	if err = h.Storage.UpdateRestaurant(existing); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	writeJSON(w, http.StatusOK, existing)
}

func (h *Handler) AdminDeleteRestaurant(w http.ResponseWriter, r *http.Request) {
	var (
		id  int
		err error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if err = h.Storage.DeleteRestaurant(id); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"message": "deleted"})
}

func (h *Handler) AdminCreateCategory(w http.ResponseWriter, r *http.Request) {
	var (
		restID int
		cat    resources.MenuCategory
		id     int
		err    error
	)

	if restID, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid restaurant ID"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&cat); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid JSON"})
		return
	}

	cat.RestaurantID = restID

	if id, err = h.Storage.CreateMenuCategory(&cat); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	cat.ID = id
	writeJSON(w, http.StatusCreated, cat)
}

func (h *Handler) AdminDeleteCategory(w http.ResponseWriter, r *http.Request) {
	var (
		id  int
		err error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if err = h.Storage.DeleteMenuCategory(id); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"message": "deleted"})
}

func (h *Handler) AdminCreateItem(w http.ResponseWriter, r *http.Request) {
	var (
		catID       int
		name        string
		description string
		price       float64
		isAvailable bool
		imageURL    string
		id          int
		err         error
	)

	if catID, err = strconv.Atoi(chi.URLParam(r, "catID")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid category ID"})
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)

	if err = r.ParseMultipartForm(5 << 20); err != nil {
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

	if imageURL, err = h.adminUploadFile(r); err != nil {
		h.Logger.Error("admin: s3 upload error", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	item := &resources.MenuItem{
		CategoryID:  catID,
		Name:        name,
		Description: description,
		Price:       price,
		IsAvailable: isAvailable,
		ImageUrl:    imageURL,
	}

	if id, err = h.Storage.CreateMenuItem(item); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	item.ID = id
	writeJSON(w, http.StatusCreated, item)
}

func (h *Handler) AdminUpdateItem(w http.ResponseWriter, r *http.Request) {
	var (
		id       int
		existing *resources.MenuItem
		imageURL string
		err      error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if existing, err = h.Storage.GetMenuItemByID(id); err != nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "Item not found"})
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 5<<20)
	_ = r.ParseMultipartForm(5 << 20)

	if v := r.FormValue("name"); v != "" {
		existing.Name = v
	}

	if v := r.FormValue("description"); v != "" {
		existing.Description = v
	}

	if v, e := strconv.ParseFloat(r.FormValue("price"), 64); e == nil && v != 0 {
		existing.Price = math.Trunc(v*100) / 100
	}

	if v, e := strconv.ParseBool(r.FormValue("available")); e == nil {
		existing.IsAvailable = v
	}

	if imageURL, err = h.adminUploadFile(r); err != nil {
		h.Logger.Error("admin: s3 upload error", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	} else if imageURL != "" {
		existing.ImageUrl = imageURL
	}

	if err = h.Storage.UpdateMenuItem(existing); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	writeJSON(w, http.StatusOK, existing)
}

func (h *Handler) AdminDeleteItem(w http.ResponseWriter, r *http.Request) {
	var (
		id  int
		err error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if err = h.Storage.DeleteMenuItem(id); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"message": "deleted"})
}

func (h *Handler) AdminListOrders(w http.ResponseWriter, r *http.Request) {
	var (
		restaurants []*resources.Restaurant
		allOrders   []*resources.Order
		seen        = map[int]bool{}
		err         error
	)

	allStatuses := []string{"pending", "confirmed", "preparing", "ready for pickup", "in delivery", "delivered", "cancelled"}

	if restaurants, err = h.Storage.GetAllRestaurants(); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	for _, rest := range restaurants {
		orders, oErr := h.Storage.GetOrdersByRestaurantID(rest.ID, allStatuses)
		if oErr != nil {
			continue
		}
		for _, o := range orders {
			if !seen[o.ID] {
				seen[o.ID] = true
				if items, iErr := h.Storage.GetOrderItems(o.ID); iErr == nil {
					o.Items = items
				}
				o.Restaurant = rest
				allOrders = append(allOrders, o)
			}
		}
	}

	if allOrders == nil {
		allOrders = []*resources.Order{}
	}

	writeJSON(w, http.StatusOK, allOrders)
}

func (h *Handler) AdminGetOrder(w http.ResponseWriter, r *http.Request) {
	var (
		id    int
		order *resources.Order
		err   error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if order, err = h.Storage.GetOrderByID(id); err != nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "Order not found"})
		return
	}

	if items, iErr := h.Storage.GetOrderItems(order.ID); iErr == nil {
		order.Items = items
	}
	if rest, rErr := h.Storage.GetRestaurantByID(order.RestaurantID); rErr == nil {
		order.Restaurant = rest
	}

	writeJSON(w, http.StatusOK, order)
}

func (h *Handler) AdminUpdateOrderStatus(w http.ResponseWriter, r *http.Request) {
	var (
		id     int
		req    map[string]string
		status string
		ok     bool
		order  *resources.Order
		err    error
	)

	if id, err = strconv.Atoi(chi.URLParam(r, "id")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid ID"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid JSON"})
		return
	}

	if status, ok = req["status"]; !ok || status == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "status required"})
		return
	}

	if order, err = h.Storage.GetOrderByID(id); err != nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "Order not found"})
		return
	}

	order.Status = status

	if err = h.Storage.UpdateOrder(order); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"status": status})
}

func (h *Handler) AdminStats(w http.ResponseWriter, r *http.Request) {
	var (
		restaurants   []*resources.Restaurant
		totalOrders   int
		totalAmount   float64
		totalDelivery float64
		totalPayout   float64
		statusCounts  = map[string]int{}
		seen          = map[int]bool{}
		err           error
	)

	allStatuses := []string{"pending", "confirmed", "preparing", "ready for pickup", "in delivery", "delivered", "cancelled"}

	if restaurants, err = h.Storage.GetAllRestaurants(); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
		return
	}

	for _, rest := range restaurants {
		orders, oErr := h.Storage.GetOrdersByRestaurantID(rest.ID, allStatuses)
		if oErr != nil {
			continue
		}
		for _, o := range orders {
			if !seen[o.ID] {
				seen[o.ID] = true
				totalOrders++
				totalAmount += o.TotalAmount
				totalDelivery += o.DeliveryFee
				totalPayout += o.RestaurantPayout
				statusCounts[o.Status]++
			}
		}
	}

	writeJSON(w, http.StatusOK, map[string]interface{}{
		"total_orders":            totalOrders,
		"total_amount":            fmt.Sprintf("%.2f", totalAmount),
		"total_delivery_fee":      fmt.Sprintf("%.2f", totalDelivery),
		"total_restaurant_payout": fmt.Sprintf("%.2f", totalPayout),
		"platform_gain_10pct":     fmt.Sprintf("%.2f", totalPayout*0.10),
		"total_restaurants":       len(restaurants),
		"status_counts":           statusCounts,
	})
}
