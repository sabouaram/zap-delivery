//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package cron

import (
	"time"

	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (ocj *OrderCronJobs) CheckPendingOrdersTimeout() {

	var (
		start     = time.Now().UTC()
		timeout   = 6 * time.Minute
		err       error
		orders    []*resources.Order
		createdAt time.Time
	)

	ocj.Logger.Debug("cron execution started",
		zap.Time("started_at", start),
		zap.Duration("timeout", timeout),
	)

	if orders, err = ocj.Storage.GetPendingOrders(); err != nil {
		ocj.Logger.Error("failed to fetch pending orders", zap.Error(err))
		return
	}

	ocj.Logger.Debug("pending orders fetched",
		zap.Int("count", len(orders)),
	)

	if len(orders) == 0 {
		ocj.Logger.Debug("no pending orders found")
		return
	}

	now := time.Now().UTC()

	for _, order := range orders {
		if order.CreatedAt == "" {
			ocj.Logger.Warn("order has empty created_at",
				zap.Int("order_id", order.ID),
			)
			continue
		}

		if createdAt, err = time.ParseInLocation(time.RFC3339,
			order.CreatedAt, time.UTC); err != nil {
			ocj.Logger.Warn("failed to parse order created_at",
				zap.Int("order_id", order.ID),
				zap.String("created_at_raw", order.CreatedAt),
				zap.Error(err),
			)
			continue
		}

		age := now.Sub(createdAt)

		ocj.Logger.Debug("order time check",
			zap.Int("order_id", order.ID),
			zap.Time("created_at", createdAt),
			zap.Time("now", now),
			zap.Duration("age", age),
		)

		if age <= timeout {
			continue
		}

		ocj.Logger.Info("cancelling pending order due to timeout",
			zap.Int("order_id", order.ID),
			zap.Duration("age", age),
		)

		order.Status = "cancelled"

		if err = ocj.Storage.UpdateOrder(order); err != nil {
			ocj.Logger.Error("failed to cancel order",
				zap.Int("order_id", order.ID),
				zap.Error(err),
			)
			continue
		}

		ocj.Logger.Info("order cancelled successfully",
			zap.Int("order_id", order.ID),
		)
	}

	ocj.Logger.Debug("cron execution finished",
		zap.Duration("execution_time", time.Since(start)),
	)
}
