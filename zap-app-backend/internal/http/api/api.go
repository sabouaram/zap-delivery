//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package api

import (
	"context"
	"errors"
	"fmt"

	firebase "firebase.google.com/go"
	"firebase.google.com/go/messaging"
	"github.com/go-chi/chi/v5"
	"github.com/go-playground/validator/v10"
	"github.com/sabouaram/zap-app/cron"
	"github.com/sabouaram/zap-app/internal/db"
	"github.com/sabouaram/zap-app/internal/http/api/handlers"
	"github.com/spf13/viper"
	"go.uber.org/zap"
	"google.golang.org/api/option"
)

func NewAPIHandler(cfg *viper.Viper, stg *db.PGSQLStorage, logger *zap.Logger) (*handlers.Handler, error) {
	var (
		minio    *db.MinioClient
		err      error
		cronJobs *cron.OrderCronJobs
		app      *firebase.App
		client   *messaging.Client
	)

	if logger == nil || cfg == nil || stg == nil {
		return nil, errors.New("api handler instances arguments are nil")
	}

	if minio, err = db.NewMinioClient(cfg, logger); err != nil || minio == nil {
		return nil, fmt.Errorf("minio svc error %v", err)
	}

	cronJobs = cron.NewOrderCronJobs(stg, logger, cfg)
	cronJobs.StartJobs()

	opt := option.WithCredentialsFile("firebase-admin-sdk.json")

	if app, err = firebase.NewApp(context.Background(), nil, opt); err != nil {
		return nil, fmt.Errorf("firebase svc error %v", err)
	}

	if client, err = app.Messaging(context.Background()); err != nil {
		return nil, fmt.Errorf("firebase svc error %v", err)
	}

	v := validator.New()

	return &handlers.Handler{
		Mux:       chi.NewMux(),
		Config:    cfg,
		Validator: v,
		Fcm:       client,
		S3:        minio,
		CronJobs:  cronJobs,
		Logger:    logger,
		Storage:   stg,
	}, nil

}
