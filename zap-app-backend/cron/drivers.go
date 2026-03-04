//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package cron

import (
	"context"
	"fmt"

	"firebase.google.com/go/messaging"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (ocj *OrderCronJobs) DispatchOrders() {
	var (
		orders      []*resources.Order
		err         error
		maxKm       = ocj.Cfg.GetFloat64("max-drivers-distance")
		driverLimit = 150
		ctx         = context.Background()
	)

	ocj.Logger.Debug("starting DispatchOrders cron job")

	if orders, err = ocj.Storage.GetReadyOrders(); err != nil {
		ocj.Logger.Error("cron dispatch: failed to fetch ready orders", zap.Error(err))
		return
	}

	ocj.Logger.Debug("fetched ready orders", zap.Int("count", len(orders)))

	for _, order := range orders {
		var (
			rest    *resources.Restaurant
			drivers []*resources.DriverLocation
		)

		ocj.Logger.Debug("processing order", zap.Int("order_id", order.ID))

		if order.DriverID != nil {
			ocj.Logger.Debug("skipping order already assigned", zap.Int("order_id", order.ID))
			continue
		}

		if rest, err = ocj.Storage.GetRestaurantByID(order.RestaurantID); err != nil {
			ocj.Logger.Debug("failed to fetch restaurant", zap.Int("restaurant_id", order.RestaurantID), zap.Error(err))
			continue
		}

		ocj.Logger.Debug("fetched restaurant", zap.Int("restaurant_id", rest.ID), zap.String("name", rest.Name))

		if drivers, err = ocj.Storage.GetNearbyActiveDrivers(rest.Latitude, rest.Longitude, maxKm, driverLimit); err != nil {
			ocj.Logger.Debug("failed to fetch nearby drivers", zap.Int("restaurant_id", rest.ID), zap.Error(err))
			continue
		}

		ocj.Logger.Debug("fetched nearby drivers", zap.Int("count", len(drivers)))

		for _, dl := range drivers {
			var (
				notified bool
				token    string
			)

			ocj.Logger.Debug("checking driver", zap.Int("driver_id", dl.DriverID))

			if notified, err = ocj.Storage.HasDriverBeenNotified(order.ID, dl.DriverID); err != nil {
				ocj.Logger.Debug("error checking driver notification", zap.Int("driver_id", dl.DriverID), zap.Int("order_id", order.ID), zap.Error(err))
				continue
			}

			if notified {
				ocj.Logger.Debug("driver already notified", zap.Int("driver_id", dl.DriverID), zap.Int("order_id", order.ID))
				continue
			}

			if token, err = ocj.Storage.GetFCMTokenByAccountID(dl.DriverID); err != nil || token == "" {
				ocj.Logger.Debug("failed to get FCM token", zap.Int("driver_id", dl.DriverID), zap.Error(err))
				continue
			}

			msg := &messaging.Message{
				Token: token,
				Notification: &messaging.Notification{
					Title: "New Order Available!",
					Body:  fmt.Sprintf("Order #%d from %s is ready for pickup nearby", order.ID, rest.Name),
				},
				Data: map[string]string{
					"type":          "new_order_available",
					"order_id":      fmt.Sprintf("%d", order.ID),
					"restaurant_id": fmt.Sprintf("%d", rest.ID),
				},
				Android: &messaging.AndroidConfig{
					Priority: "high",
					Notification: &messaging.AndroidNotification{
						ChannelID: "orders",
						Sound:     "default",
					},
				},
			}

			if _, err = ocj.Fcm.Send(ctx, msg); err != nil {
				ocj.Logger.Warn("cron dispatch: FCM send failed",
					zap.Int("driver_id", dl.DriverID),
					zap.Int("order_id", order.ID),
					zap.Error(err))
				continue
			}

			ocj.Logger.Debug("FCM sent successfully", zap.Int("driver_id", dl.DriverID), zap.Int("order_id", order.ID))

			if err = ocj.Storage.CreateOrderDispatch(order.ID, dl.DriverID); err != nil {
				ocj.Logger.Warn("failed to save dispatch record",
					zap.Int("driver_id", dl.DriverID),
					zap.Int("order_id", order.ID),
					zap.Error(err))
				continue
			}

			ocj.Logger.Debug("dispatch record created", zap.Int("driver_id", dl.DriverID), zap.Int("order_id", order.ID))

			ocj.Logger.Info("driver notified once",
				zap.Int("driver_id", dl.DriverID),
				zap.Int("order_id", order.ID))
		}
	}

	ocj.Logger.Debug("DispatchOrders cron job finished")
}
