//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"context"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"go.uber.org/zap"
)

func (h *Handler) Serve() {
	if h.Storage == nil || h.S3 == nil || h.Logger == nil || h.Fcm == nil || h.CronJobs == nil || h.Config == nil {
		panic("api handler instances are nil")
	}

	listenAddress := h.Config.GetString("server.listen")

	h.Mux.Route("/health", func(r chi.Router) {
		r.Get("/", h.healthCheck)
	})

	h.Mux.Route("/price-rate", func(r chi.Router) {
		r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
		r.Get("/", h.priceRate)
	})

	h.Mux.Route("/auth/", func(r chi.Router) {
		r.Post("/signup", h.handleSignUp)
		r.Post("/login", h.handleLogin)
		r.Post("/init-login", h.handleInitLogin)
	})

	h.Mux.Route("/token", func(r chi.Router) {
		r.Post("/refresh", h.handleRefreshToken)
	})

	h.Mux.Route("/restaurants", func(r chi.Router) {
		r.Group(func(r chi.Router) {
			r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
			r.Get("/list-all", h.listAllRestaurants)
			r.Get("/list-owner", h.getRestaurantsByOwnerID)
			r.Post("/new-restaurant", h.createRestaurant)
			r.Put("/update-restaurant/{restaurantID}", h.updateRestaurant)
			r.Get("/is-closed/{restaurantID}", h.isRestaurantClosed)
			r.Route("/menu", func(r chi.Router) {
				r.Get("/{restaurantID}", h.getRestaurantMenu)
				r.Delete("/delete/{restaurantID}", h.deleteRestaurantMenu)
				r.Post("/new-category/{restaurantID}", h.createCategory)
				r.Delete("/delete-category/{categoryID}", h.deleteCategory)
				r.Get("/categories/{restaurantID}", h.getCategoriesByRestaurant)
				r.Get("/items/{categoryID}", h.getItemsByCategory)
				r.Post("/new-item/{restaurantID}/{categoryID}", h.createMenuItem)
				r.Put("/update-item/{restaurantID}/{itemID}", h.updateMenuItem)
				r.Delete("/delete-item/{restaurantID}/{itemID}", h.deleteMenuItem)
			})
		})
	})

	h.Mux.Route("/customer", func(r chi.Router) {
		r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
		r.Post("/set-location", h.handleSetLocation)
		r.Get("/list-nearby", h.handleListNearbyRestaurants)
		r.Route("/orders", func(r chi.Router) {
			r.Post("/place", h.handlePlaceOrder)
			r.Get("/active", h.handleGetActiveOrders)
			r.Get("/completed", h.handleGetCompletedOrders)
		})

		r.Get("/me", h.handleGetCurrentAccount)

		r.Route("/addresses", func(r chi.Router) {
			r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
			r.Post("/", h.handleCreateAddress)
			r.Get("/", h.handleGetAddresses)
			r.Get("/{id}", h.handleGetAddressByID)
			r.Delete("/{id}", h.handleDeleteAddress)
		})
	})

	h.Mux.Route("/restaurant", func(r chi.Router) {
		r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
		r.Route("/orders", func(r chi.Router) {
			r.Get("/active", h.handleGetRestaurantActiveOrders)
			r.Get("/completed", h.handleGetRestaurantCompletedOrders)
			r.Put("/{orderID}/status", h.handleUpdateOrderStatus)
		})
	})

	h.Mux.Route("/fcm", func(r chi.Router) {
		r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
		r.Post("/token", h.handleSaveFCMToken)
		r.Delete("/token", h.handleDeleteFCMToken)
	})

	h.Mux.Route("/driver", func(r chi.Router) {
		r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
		r.Post("/location", h.handleDriverUpdateLocation)
		r.Post("/active", h.handleDriverSetActive)
		r.Get("/status", h.handleDriverGetStatus)
		r.Route("/orders", func(r chi.Router) {
			r.Get("/available", h.handleDriverAvailableOrders)
			r.Get("/active", h.handleDriverActiveOrders)
			r.Get("/completed", h.handleDriverCompletedOrders)
			r.Get("/{orderID}", h.handleDriverGetOrderDetails)
			r.Post("/{orderID}/accept", h.handleDriverAcceptOrder)
			r.Post("/{orderID}/reject", h.handleDriverRejectOrder)
			r.Put("/{orderID}/status", h.handleDriverUpdateOrderStatus)
		})
	})

	h.Mux.Route("/banners", func(r chi.Router) {
		r.Use(middlewares.AdaptJwtMiddleware(middlewares.JwtMiddleware))
		r.Get("/", h.handleGetBanners)
	})

	adminToken := h.Config.GetString("admin.token")
	frontFQDN := h.Config.GetString("admin.fqdn")

	h.Mux.Route("/admin", func(r chi.Router) {
		r.Use(middlewares.CORSMiddleware(frontFQDN))
		r.Use(middlewares.AdminBearerMiddleware(adminToken))

		r.Get("/restaurants", h.AdminListRestaurants)
		r.Get("/restaurants/{id}/menu", h.AdminGetRestaurantMenu)
		r.Post("/restaurants", h.AdminCreateRestaurant)
		r.Put("/restaurants/{id}", h.AdminUpdateRestaurant)
		r.Delete("/restaurants/{id}", h.AdminDeleteRestaurant)
		r.Post("/restaurants/{id}/categories", h.AdminCreateCategory)
		r.Delete("/categories/{id}", h.AdminDeleteCategory)
		r.Post("/categories/{catID}/items", h.AdminCreateItem)
		r.Put("/items/{id}", h.AdminUpdateItem)
		r.Delete("/items/{id}", h.AdminDeleteItem)
		r.Get("/orders", h.AdminListOrders)
		r.Get("/orders/{id}", h.AdminGetOrder)
		r.Put("/orders/{id}/status", h.AdminUpdateOrderStatus)
		r.Get("/stats", h.AdminStats)
	})

	h.Logger.Info("API server listening on:", zap.Any("address", listenAddress))
	if err := http.ListenAndServe(listenAddress, h.Mux); err != nil {
		h.Logger.Fatal("Server error:", zap.Error(err))
	}
}

func (h *Handler) Shutdown() {

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)

	defer cancel()

	if h.CronJobs != nil {
		h.CronJobs.StopJobs()
	}

	server := &http.Server{
		Addr:    h.Config.GetString("server.listen"),
		Handler: h.Mux,
	}

	if err := server.Shutdown(ctx); err != nil {
		h.Logger.Error("server shutdown error:", zap.Error(err))
	}

	h.Logger.Info("handler shutdown complete")
}
