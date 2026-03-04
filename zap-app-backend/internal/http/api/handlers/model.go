//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"firebase.google.com/go/messaging"
	"github.com/go-chi/chi/v5"
	"github.com/go-playground/validator/v10"
	"github.com/sabouaram/zap-app/cron"
	"github.com/sabouaram/zap-app/internal/db"
	"github.com/spf13/viper"
	"go.uber.org/zap"
)

type Handler struct {
	Mux       *chi.Mux
	Config    *viper.Viper
	Storage   *db.PGSQLStorage
	S3        *db.MinioClient
	Validator *validator.Validate
	CronJobs  *cron.OrderCronJobs
	Fcm       *messaging.Client
	Logger    *zap.Logger
}
