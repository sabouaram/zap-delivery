//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"database/sql"
	"encoding/json"
	"net/http"
	"strconv"

	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (h *Handler) handleSetLocation(w http.ResponseWriter, r *http.Request) {
	var (
		claims *resources.Claims
		userId int
		err    error
		acc    *resources.Account
		req    resources.LocationRequest
	)

	h.Logger.Info("handle set location request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"bad request": "Invalid token"})
	}

	if userId, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"bad request": "Invalid user ID"})
		return
	}

	if acc, err = h.Storage.GetAccountByID(userId); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"server error": "Failed to retrieve account"})
		return
	}

	if claims.RegisteredClaims.Subject != acc.Type || acc.Type != "customer" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"bad request": "Invalid request payload"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		h.Logger.Info("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request data"})
		return
	}

	if req.Latitude != 0 {
		acc.Latitude = req.Latitude

	}

	if req.Longitude != 0 {
		acc.Longitude = req.Longitude

	}

	if err = h.Storage.UpdateAccount(acc); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"server error": "Failed to update location"})
		return
	}

	h.Logger.Info("handle set location request success")

	writeJSON(w, http.StatusOK, "Location updated successfully")
}

func (h *Handler) handleListNearbyRestaurants(w http.ResponseWriter, r *http.Request) {
	var (
		claims      *resources.Claims
		userId      int
		err         error
		acc         *resources.Account
		restaurants []*resources.Restaurant
		radius      = h.Config.GetFloat64("restaurants-radius")
	)

	h.Logger.Info("api handle list nearby restaurants request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"bad request": "Invalid token"})
	}

	if userId, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"bad request": "Invalid user ID"})
		return
	}
	if acc, err = h.Storage.GetAccountByID(userId); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to retrieve account"})
		return
	}

	if radius == 0 {
		radius = 28
	}

	if claims.RegisteredClaims.Subject != acc.Type || acc.Type != "customer" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Unauthorized"})
		return
	}

	if restaurants, err = h.Storage.GetNearbyRestaurantsWithMenus(acc.Latitude, acc.Longitude, radius); err != nil {

		if err == sql.ErrNoRows {
			writeJSON(w, http.StatusOK, []*resources.Restaurant{})
			return
		}

		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Unable to retrieve restaurants"})
		return
	}

	if len(restaurants) == 0 {
		writeJSON(w, http.StatusOK, []*resources.Restaurant{})
		return
	}

	h.Logger.Info("api handle list nearby restaurants request success")

	writeJSON(w, http.StatusOK, restaurants)
}
