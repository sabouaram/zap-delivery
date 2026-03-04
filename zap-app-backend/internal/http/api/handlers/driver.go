//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"encoding/json"
	"math"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (h *Handler) handleDriverUpdateLocation(w http.ResponseWriter, r *http.Request) {
	var (
		req      resources.UpdateDriverLocationRequest
		claims   *resources.Claims
		existing *resources.DriverLocation
		err      error
		id       int
	)

	h.Logger.Info("api handle driver update location")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if id, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Validation failed"})
		return
	}

	dl := &resources.DriverLocation{
		DriverID:  id,
		Latitude:  req.Latitude,
		Longitude: req.Longitude,
		IsActive:  true,
	}

	if existing, err = h.Storage.GetDriverLocation(id); err == nil {
		dl.IsActive = existing.IsActive
	}

	if err = h.Storage.UpsertDriverLocation(dl); err != nil {
		h.Logger.Error("failed to update driver location", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to update location"})
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"message": "Location updated"})
}

func (h *Handler) handleDriverSetActive(w http.ResponseWriter, r *http.Request) {
	var (
		req    resources.SetDriverActiveRequest
		claims *resources.Claims
		err    error
		id     int
	)

	h.Logger.Info("api handle driver set active")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if id, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	dl := &resources.DriverLocation{
		DriverID:  id,
		Latitude:  req.Latitude,
		Longitude: req.Longitude,
		IsActive:  req.IsActive,
	}

	if err = h.Storage.UpsertDriverLocation(dl); err != nil {
		h.Logger.Error("failed to set driver active status", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to update status"})
		return
	}

	writeJSON(w, http.StatusOK, map[string]interface{}{"is_active": req.IsActive, "message": "Status updated"})
}

func (h *Handler) handleDriverGetStatus(w http.ResponseWriter, r *http.Request) {
	var (
		claims *resources.Claims
		err    error
		id     int
		dl     *resources.DriverLocation
	)

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if id, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if dl, err = h.Storage.GetDriverLocation(id); err != nil {
		writeJSON(w, http.StatusOK, map[string]interface{}{"is_active": false, "latitude": 0, "longitude": 0})
		return
	}

	writeJSON(w, http.StatusOK, dl)
}

func (h *Handler) handleDriverAvailableOrders(w http.ResponseWriter, r *http.Request) {
	var (
		claims   *resources.Claims
		err      error
		driverID int
		dl       *resources.DriverLocation
		orders   []*resources.Order
		nearby   []*resources.Order
	)

	h.Logger.Info("api handle driver available orders")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if driverID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if dl, err = h.Storage.GetDriverLocation(driverID); err != nil || !dl.IsActive {
		writeJSON(w, http.StatusOK, []*resources.Order{})
		return
	}

	if orders, err = h.Storage.GetDriverPendingDispatches(driverID); err != nil {
		h.Logger.Error("failed to fetch driver dispatches", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch orders"})
		return
	}

	maxKm := h.Config.GetFloat64("max-drivers-distance")

	for _, o := range orders {
		rest, err := h.Storage.GetRestaurantByID(o.RestaurantID)

		if err != nil {
			h.Logger.Warn("failed to fetch restaurant for proximity check",
				zap.Int("order_id", o.ID),
				zap.Int("restaurant_id", o.RestaurantID),
				zap.Error(err))
			continue
		}

		distKm := haversineKm(dl.Latitude, dl.Longitude, rest.Latitude, rest.Longitude)

		if distKm > maxKm {
			h.Logger.Debug("order filtered out: restaurant too far",
				zap.Int("order_id", o.ID),
				zap.Float64("distance_km", distKm),
				zap.Float64("max_km", maxKm))
			continue
		}

		o.Restaurant = rest

		if items, err := h.Storage.GetOrderItems(o.ID); err == nil {
			o.Items = items
		}

		nearby = append(nearby, o)
	}

	if nearby == nil {
		nearby = []*resources.Order{}
	}

	writeJSON(w, http.StatusOK, nearby)
}

func (h *Handler) handleDriverAcceptOrder(w http.ResponseWriter, r *http.Request) {
	var (
		claims   *resources.Claims
		err      error
		driverID int
		orderID  int
		order    *resources.Order
	)

	h.Logger.Info("api handle driver accept order")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if driverID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orderID, err = strconv.Atoi(chi.URLParam(r, "orderID")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid order id"})
		return
	}

	notified, err := h.Storage.HasDriverBeenNotified(orderID, driverID)
	if err != nil || !notified {
		writeJSON(w, http.StatusForbidden, map[string]string{"error": "Order not dispatched to this driver"})
		return
	}

	if order, err = h.Storage.GetOrderByID(orderID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Order not found"})
		return
	}

	if order.DriverID != nil {
		writeJSON(w, http.StatusConflict, map[string]string{"error": "Order already assigned"})
		return
	}

	if order.Status != "ready for pickup" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Order cannot be accepted"})
		return
	}

	if err = h.Storage.AssignDriverToOrder(order.ID, driverID); err != nil {
		h.Logger.Error("failed to assign driver", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to accept order"})
		return
	}

	_ = h.Storage.MarkDriverAccepted(order.ID, driverID)

	order.DriverID = &driverID
	order.Status = "in delivery"

	if err = h.Storage.UpdateOrder(order); err != nil {
		h.Logger.Error("failed to update order status", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to update order"})
		return
	}

	h.Logger.Info("driver accepted order",
		zap.Int("order_id", orderID),
		zap.Int("driver_id", driverID),
	)

	writeJSON(w, http.StatusOK, map[string]interface{}{
		"order_id": orderID,
		"message":  "Order accepted",
	})
}

func (h *Handler) handleDriverRejectOrder(w http.ResponseWriter, r *http.Request) {
	var (
		claims   *resources.Claims
		orderID  int
		driverID int
		err      error
	)

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if driverID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orderID, err = strconv.Atoi(chi.URLParam(r, "orderID")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid order id"})
		return
	}

	notified, err := h.Storage.HasDriverBeenNotified(orderID, driverID)
	if err != nil || !notified {
		writeJSON(w, http.StatusForbidden, map[string]string{"error": "Order not dispatched to this driver"})
		return
	}

	if err = h.Storage.MarkDriverRejected(orderID, driverID); err != nil {
		h.Logger.Error("failed to reject dispatch", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to reject order"})
		return
	}

	h.Logger.Info("driver rejected order",
		zap.Int("order_id", orderID),
		zap.Int("driver_id", driverID),
	)

	writeJSON(w, http.StatusOK, map[string]string{"message": "Order skipped"})
}

func (h *Handler) handleDriverActiveOrders(w http.ResponseWriter, r *http.Request) {
	var (
		claims *resources.Claims
		err    error
		id     int
		orders []*resources.Order
	)

	h.Logger.Debug("get active orders request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if id, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orders, err = h.Storage.GetOrdersByDriverID(id, []string{"in delivery"}); err != nil {
		h.Logger.Error("failed to fetch driver active orders", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch orders"})
		return
	}

	if orders == nil {
		orders = []*resources.Order{}
	}

	for _, o := range orders {
		if items, err := h.Storage.GetOrderItems(o.ID); err == nil {
			o.Items = items
		}
		if rest, err := h.Storage.GetRestaurantByID(o.RestaurantID); err == nil {
			o.Restaurant = rest
		}
	}

	writeJSON(w, http.StatusOK, orders)
}

func (h *Handler) handleDriverCompletedOrders(w http.ResponseWriter, r *http.Request) {
	var (
		claims *resources.Claims
		err    error
		id     int
		orders []*resources.Order
	)

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if id, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orders, err = h.Storage.GetOrdersByDriverID(id, []string{"delivered"}); err != nil {
		h.Logger.Error("failed to fetch driver completed orders", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch orders"})
		return
	}

	if orders == nil {
		orders = []*resources.Order{}
	}

	for _, o := range orders {
		if items, err := h.Storage.GetOrderItems(o.ID); err == nil {
			o.Items = items
		}
		if rest, err := h.Storage.GetRestaurantByID(o.RestaurantID); err == nil {
			o.Restaurant = rest
		}
	}

	writeJSON(w, http.StatusOK, orders)
}

func (h *Handler) handleDriverUpdateOrderStatus(w http.ResponseWriter, r *http.Request) {
	var (
		claims  *resources.Claims
		err     error
		id      int
		orderID int
		order   *resources.Order
		req     map[string]string
	)

	h.Logger.Info("api handle driver update order status")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if id, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orderID, err = strconv.Atoi(chi.URLParam(r, "orderID")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid order id"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	status, ok := req["status"]
	if !ok || status == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Status is required"})
		return
	}

	if status != "delivered" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid status for driver"})
		return
	}

	if order, err = h.Storage.GetOrderByID(orderID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Order not found"})
		return
	}

	if order.DriverID == nil || *order.DriverID != id {
		writeJSON(w, http.StatusForbidden, map[string]string{"error": "Not authorized to update this order"})
		return
	}

	order.Status = status

	if err = h.Storage.UpdateOrder(order); err != nil {
		h.Logger.Error("failed to update order status", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to update order"})
		return
	}

	_ = h.sendNotificationToUser(
		order.CustomerID,
		"Zap Delivery => Order Delivered",
		"Enjoy your meal!",
		map[string]string{
			"type":     "order_status_update",
			"order_id": strconv.Itoa(orderID),
			"status":   status,
		},
	)

	h.Logger.Info("driver updated order status", zap.Int("order_id", orderID), zap.String("status", status))

	writeJSON(w, http.StatusOK, map[string]interface{}{"order_id": orderID, "status": status})
}

func (h *Handler) handleDriverGetOrderDetails(w http.ResponseWriter, r *http.Request) {
	var (
		claims  *resources.Claims
		err     error
		id      int
		orderID int
		order   *resources.Order
	)

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if id, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orderID, err = strconv.Atoi(chi.URLParam(r, "orderID")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid order id"})
		return
	}

	if order, err = h.Storage.GetOrderByID(orderID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Order not found"})
		return
	}

	if order.DriverID != nil && *order.DriverID != id {
		writeJSON(w, http.StatusForbidden, map[string]string{"error": "Not authorized"})
		return
	}

	resp := &resources.OrderDetailsResponse{
		ID:                order.ID,
		CustomerID:        order.CustomerID,
		RestaurantID:      order.RestaurantID,
		DriverID:          order.DriverID,
		Status:            order.Status,
		TotalAmount:       order.TotalAmount,
		DeliveryFee:       order.DeliveryFee,
		RestaurantPayout:  order.RestaurantPayout,
		DeliveryAddress:   order.DeliveryAddress,
		DeliveryLatitude:  order.DeliveryLatitude,
		DeliveryLongitude: order.DeliveryLongitude,
		Notes:             order.Notes,
		CreatedAt:         order.CreatedAt,
	}

	if customer, err := h.Storage.GetAccountByID(order.CustomerID); err == nil {
		resp.Customer = customer
	}

	if rest, err := h.Storage.GetRestaurantByID(order.RestaurantID); err == nil {
		resp.Restaurant = rest
	}

	if order.DriverID != nil {
		if driver, err := h.Storage.GetAccountByID(*order.DriverID); err == nil {
			resp.Driver = driver
		}
	}

	if items, err := h.Storage.GetOrderItems(order.ID); err == nil {
		resp.Items = items
	}

	writeJSON(w, http.StatusOK, resp)
}

func haversineKm(lat1, lon1, lat2, lon2 float64) float64 {
	const earthR = 6371.0
	dLat := (lat2 - lat1) * math.Pi / 180
	dLon := (lon2 - lon1) * math.Pi / 180
	lat1R := lat1 * math.Pi / 180
	lat2R := lat2 * math.Pi / 180

	a := math.Sin(dLat/2)*math.Sin(dLat/2) +
		math.Cos(lat1R)*math.Cos(lat2R)*
			math.Sin(dLon/2)*math.Sin(dLon/2)

	return earthR * 2 * math.Atan2(math.Sqrt(a), math.Sqrt(1-a))
}
