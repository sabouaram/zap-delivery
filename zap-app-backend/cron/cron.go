//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package cron

import (
	"context"
	"time"

	firebase "firebase.google.com/go"
	"firebase.google.com/go/messaging"
	"github.com/robfig/cron/v3"
	"github.com/sabouaram/zap-app/internal/db"
	"github.com/spf13/viper"
	"go.uber.org/zap"
	"google.golang.org/api/option"
)

type OrderCronJobs struct {
	Storage *db.PGSQLStorage
	Logger  *zap.Logger
	Cron    *cron.Cron
	Fcm     *messaging.Client
	Cfg     *viper.Viper
}

func NewOrderCronJobs(storage *db.PGSQLStorage, logger *zap.Logger, config *viper.Viper) *OrderCronJobs {
	var (
		app    *firebase.App
		client *messaging.Client
		err    error
	)

	if config == nil || storage == nil || logger == nil {
		return nil
	}

	c := cron.New(cron.WithLocation(time.UTC),
		cron.WithChain(cron.SkipIfStillRunning(cron.PrintfLogger(zap.NewStdLog(logger)))))

	opt := option.WithCredentialsFile("firebase-admin-sdk.json")

	if app, err = firebase.NewApp(context.Background(), nil, opt); err != nil {
		return nil
	}

	if client, err = app.Messaging(context.Background()); err != nil {
		return nil
	}

	return &OrderCronJobs{
		Storage: storage,
		Logger:  logger,
		Cron:    c,
		Fcm:     client,
		Cfg:     config,
	}
}

func (ocj *OrderCronJobs) StartJobs() {
	var (
		err error
	)

	ocj.Logger.Info("starting order cron jobs")

	if _, err = ocj.Cron.AddFunc("* * * * *", ocj.CheckPendingOrdersTimeout); err != nil {
		ocj.Logger.Fatal("failed to add cron job", zap.Error(err))
	}

	if _, err := ocj.Cron.AddFunc("@every 5s", ocj.DispatchOrders); err != nil {
		ocj.Logger.Fatal("failed to add cron job", zap.Error(err))
	}

	ocj.Cron.Start()

	ocj.Logger.Info("order cron jobs started", zap.String("schedule", "every minute (UTC)"))
}

func (ocj *OrderCronJobs) StopJobs() {
	ocj.Logger.Info("stopping order cron jobs")
	ocj.Cron.Stop()
}
