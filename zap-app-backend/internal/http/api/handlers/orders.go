//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"encoding/json"
	"fmt"
	"math"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (h *Handler) handlePlaceOrder(w http.ResponseWriter, r *http.Request) {

	type resolvedItem struct {
		menuItem *resources.MenuItem
		quantity int
	}

	var (
		req           resources.PlaceOrderRequest
		order         *resources.Order
		err           error
		claims        *resources.Claims
		menuItem      *resources.MenuItem
		restaurant    *resources.Restaurant
		custID        int
		itemsTotal    float64
		resolvedItems []resolvedItem
	)

	h.Logger.Info("api handle place order request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if custID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Info("invalid request", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		h.Logger.Info("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Validation failed"})
		return
	}

	if restaurant, err = h.Storage.GetRestaurantByID(req.RestaurantID); err != nil {
		h.Logger.Error("failed to get restaurant", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Restaurant not found"})
		return
	}

	for _, item := range req.Items {
		if menuItem, err = h.Storage.GetMenuItemByID(item.MenuItemID); err != nil {
			h.Logger.Error("failed to get menu item", zap.Int("item_id", item.MenuItemID), zap.Error(err))
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": fmt.Sprintf("Menu item %d not found", item.MenuItemID)})
			return
		}
		itemsTotal += menuItem.Price * float64(item.Quantity)
		resolvedItems = append(resolvedItems, resolvedItem{menuItem: menuItem, quantity: item.Quantity})
	}

	deliveryFee := req.TotalAmount - itemsTotal
	if deliveryFee < 0 {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid total amount"})
		return
	}

	restaurantPayout := itemsTotal

	order = &resources.Order{
		CustomerID:        custID,
		RestaurantID:      req.RestaurantID,
		Status:            "pending",
		TotalAmount:       req.TotalAmount,
		DeliveryFee:       math.Round(deliveryFee*100) / 100,
		RestaurantPayout:  math.Round(restaurantPayout*100) / 100,
		DeliveryAddress:   req.DeliveryAddress,
		DeliveryLatitude:  req.DeliveryLatitude,
		DeliveryLongitude: req.DeliveryLongitude,
		Notes:             req.Notes,
	}

	if order.ID, err = h.Storage.CreateOrder(order); err != nil {
		h.Logger.Error("failed to create order", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to create order"})
		return
	}

	for _, ri := range resolvedItems {
		orderItem := &resources.OrderItem{
			OrderID:     order.ID,
			MenuItemID:  ri.menuItem.ID,
			Name:        ri.menuItem.Name,
			Description: ri.menuItem.Description,
			ImageUrl:    ri.menuItem.ImageUrl,
			Quantity:    ri.quantity,
			Price:       ri.menuItem.Price,
		}
		if _, err = h.Storage.CreateOrderItem(orderItem); err != nil {
			h.Logger.Error("failed to create order item", zap.Error(err))
		}
	}

	_ = h.sendNotificationToUser(
		restaurant.OwnerID,
		"Zap Delivery => New Order Received! 🔔",
		fmt.Sprintf("Order #%d", order.ID),
		map[string]string{
			"type":          "new_order",
			"order_id":      strconv.Itoa(order.ID),
			"restaurant_id": strconv.Itoa(order.RestaurantID),
		},
	)

	h.Logger.Info("order placed successfully", zap.Int("order_id", order.ID))
	writeJSON(w, http.StatusOK, map[string]interface{}{
		"order_id":          order.ID,
		"status":            "pending",
		"total":             req.TotalAmount,
		"delivery_fee":      order.DeliveryFee,
		"restaurant_payout": order.RestaurantPayout,
	})
}

func (h *Handler) handleGetActiveOrders(w http.ResponseWriter, r *http.Request) {

	var (
		orders []*resources.Order
		err    error
		claims *resources.Claims
		items  []*resources.OrderItem
		rest   *resources.Restaurant
		custID int
	)

	h.Logger.Info("api handle get active orders request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if custID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orders, err = h.Storage.GetOrdersByCustomerID(custID, []string{"pending", "confirmed",
		"preparing", "in delivery", "ready for pickup"}); err != nil {
		h.Logger.Error("failed to fetch active orders", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch orders"})
		return
	}

	if orders == nil {
		orders = []*resources.Order{}
	}

	for _, o := range orders {
		if items, err = h.Storage.GetOrderItems(o.ID); err == nil {
			o.Items = items
		}
		if rest, err = h.Storage.GetRestaurantByID(o.RestaurantID); err == nil {
			o.Restaurant = rest
		}
	}

	h.Logger.Info("active orders fetched successfully", zap.Int("count", len(orders)))

	writeJSON(w, http.StatusOK, orders)
}

func (h *Handler) handleGetCompletedOrders(w http.ResponseWriter, r *http.Request) {
	var (
		orders []*resources.Order
		err    error
		claims *resources.Claims
		custID int
		rest   *resources.Restaurant
		items  []*resources.OrderItem
	)

	h.Logger.Info("api handle get completed orders request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if custID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orders, err = h.Storage.GetOrdersByCustomerID(custID, []string{"delivered", "cancelled"}); err != nil {
		h.Logger.Error("failed to fetch completed orders", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch orders"})
		return
	}

	if orders == nil {
		orders = []*resources.Order{}
	}

	for _, o := range orders {
		if items, err = h.Storage.GetOrderItems(o.ID); err == nil {
			o.Items = items
		}
		if rest, err = h.Storage.GetRestaurantByID(o.RestaurantID); err == nil {
			o.Restaurant = rest
		}
	}

	h.Logger.Info("completed orders fetched successfully", zap.Int("count", len(orders)))

	writeJSON(w, http.StatusOK, orders)
}

func (h *Handler) handleGetRestaurantActiveOrders(w http.ResponseWriter, r *http.Request) {
	var (
		orders, allOrders []*resources.Order
		err               error
		claims            *resources.Claims
		ownerID           int
		restaurants       []*resources.Restaurant
	)

	h.Logger.Info("api handle get restaurant active orders request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if ownerID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if restaurants, err = h.Storage.GetRestaurantsByOwnerID(ownerID); err != nil {
		h.Logger.Error("failed to fetch restaurants", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch restaurant"})
		return
	}

	if len(restaurants) == 0 {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "No restaurants found"})
		return
	}

	for _, res := range restaurants {
		if orders, err = h.Storage.GetOrdersByRestaurantID(res.ID, []string{"pending", "confirmed",
			"preparing", "ready for pickup"}); err != nil {
			h.Logger.Error("failed to fetch restaurant active orders", zap.Error(err))
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch orders"})
			return
		}

		allOrders = append(allOrders, orders...)
	}

	for _, o := range allOrders {
		if items, err := h.Storage.GetOrderItems(o.ID); err == nil {
			o.Items = items
		}
		if rest, err := h.Storage.GetRestaurantByID(o.RestaurantID); err == nil {
			o.Restaurant = rest
		}
	}

	h.Logger.Info("restaurant active orders fetched successfully", zap.Int("count", len(orders)))

	writeJSON(w, http.StatusOK, allOrders)
}

func (h *Handler) handleGetRestaurantCompletedOrders(w http.ResponseWriter, r *http.Request) {
	var (
		orders, allOrders []*resources.Order
		err               error
		claims            *resources.Claims
		ownerID           int
		restaurants       []*resources.Restaurant
	)

	h.Logger.Info("api handle get restaurant completed orders request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if ownerID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if restaurants, err = h.Storage.GetRestaurantsByOwnerID(ownerID); err != nil {
		h.Logger.Error("failed to fetch restaurants", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch restaurant"})
		return
	}

	if len(restaurants) == 0 {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "No restaurants found"})
		return
	}

	for _, res := range restaurants {

		if orders, err = h.Storage.GetOrdersByRestaurantID(res.ID, []string{"delivered", "cancelled"}); err != nil {
			h.Logger.Error("failed to fetch restaurant active orders", zap.Error(err))
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to fetch orders"})
			return
		}

		allOrders = append(allOrders, orders...)
	}

	if orders == nil {
		orders = []*resources.Order{}
	}

	for _, o := range allOrders {
		if items, err := h.Storage.GetOrderItems(o.ID); err == nil {
			o.Items = items
		}

		if rest, err := h.Storage.GetRestaurantByID(o.RestaurantID); err == nil {
			o.Restaurant = rest
		}
	}

	h.Logger.Info("restaurant completed orders fetched successfully", zap.Int("count", len(orders)))

	writeJSON(w, http.StatusOK, orders)
}

func (h *Handler) handleUpdateOrderStatus(w http.ResponseWriter, r *http.Request) {
	var (
		orderID     int
		err         error
		order       *resources.Order
		claims      *resources.Claims
		ownerID     int
		restaurants []*resources.Restaurant
		req         map[string]string
		found       bool
		title, body string
	)

	h.Logger.Info("api handle update order status request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if ownerID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user id"})
		return
	}

	if orderID, err = strconv.Atoi(chi.URLParam(r, "orderID")); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid order id"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Info("invalid request", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	status, ok := req["status"]

	if !ok || status == "" {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Status is required"})
		return
	}

	if order, err = h.Storage.GetOrderByID(orderID); err != nil {
		h.Logger.Error("failed to fetch order", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Order not found"})
		return
	}

	if restaurants, err = h.Storage.GetRestaurantsByOwnerID(ownerID); err != nil {
		h.Logger.Error("failed to fetch restaurants", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to verify ownership"})
		return
	}

	for _, rest := range restaurants {
		if rest.ID == order.RestaurantID {
			found = true
			break
		}
	}

	if !found {
		writeJSON(w, http.StatusForbidden, map[string]string{"error": "Not authorized to update this order"})
		return
	}

	order.Status = status

	if err = h.Storage.UpdateOrder(order); err != nil {
		h.Logger.Error("failed to update order status", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to update order"})
		return
	}

	switch order.Status {
	case "confirmed":
		title = "Zap Delivery => Order Confirmed"
		body = "Your order has been confirmed by the restaurant"
	case "preparing":
		title = "Zap Delivery => Preparing Your Order"
		body = "Your food is being prepared"
	case "ready for pickup":
		title = "Zap Delivery => Your Order is ready to be collected"
		body = "Your food is ready"
	}

	_ = h.sendNotificationToUser(
		order.CustomerID,
		title,
		body,
		map[string]string{
			"type":     "order_status_update",
			"order_id": strconv.Itoa(orderID),
			"status":   order.Status,
		},
	)

	h.Logger.Info("order status updated successfully", zap.Int("order_id", orderID), zap.String("status", status))

	writeJSON(w, http.StatusOK, map[string]interface{}{"order_id": orderID, "status": status})
}
