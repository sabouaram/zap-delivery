//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package main

import (
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"github.com/sabouaram/zap-app/config"
	"github.com/sabouaram/zap-app/internal/db"
	"github.com/sabouaram/zap-app/internal/http/api"
	"github.com/sabouaram/zap-app/internal/http/api/handlers"
	viper "github.com/spf13/viper"

	"go.uber.org/zap"
	"go.uber.org/zap/zapcore"
)

var (
	logger *zap.Logger
	err    error
)

func init() {
	encoderConfig := zapcore.EncoderConfig{
		TimeKey:        "ts",
		LevelKey:       "level",
		CallerKey:      "caller",
		MessageKey:     "msg",
		StacktraceKey:  "stacktrace",
		LineEnding:     zapcore.DefaultLineEnding,
		EncodeLevel:    customLevelEncoder,
		EncodeTime:     zapcore.TimeEncoderOfLayout(time.RFC3339),
		EncodeDuration: zapcore.StringDurationEncoder,
		EncodeCaller:   zapcore.ShortCallerEncoder,
	}

	logLevel := zapcore.DebugLevel

	if lvl := strings.ToLower(os.Getenv("LOG_LEVEL")); lvl != "" {
		if err := logLevel.Set(lvl); err != nil {
			panic("invalid LOG_LEVEL: " + lvl)
		}
	}

	cfg := zap.Config{
		Level:            zap.NewAtomicLevelAt(logLevel),
		Development:      logLevel == zapcore.DebugLevel,
		Encoding:         "console",
		EncoderConfig:    encoderConfig,
		OutputPaths:      []string{"stdout"},
		ErrorOutputPaths: []string{"stderr"},
	}

	logger, err = cfg.Build(zap.AddCaller(), zap.AddStacktrace(zapcore.ErrorLevel))
	if err != nil {
		panic(err)
	}
}

func customLevelEncoder(level zapcore.Level, enc zapcore.PrimitiveArrayEncoder) {
	switch level {
	case zapcore.DebugLevel:
		enc.AppendString("\x1b[36mDEBUG\x1b[0m")
	case zapcore.InfoLevel:
		enc.AppendString("\x1b[34mINFO\x1b[0m")
	case zapcore.WarnLevel:
		enc.AppendString("\x1b[33mWARN\x1b[0m")
	case zapcore.ErrorLevel:
		enc.AppendString("\x1b[31mERROR\x1b[0m")
	case zapcore.FatalLevel:
		enc.AppendString("\x1b[35mFATAL\x1b[0m")
	default:
		enc.AppendString(level.String())
	}
}

func main() {
	var (
		cfg *viper.Viper
		stg *db.PGSQLStorage
		hdl *handlers.Handler
	)

	logger.Info("application starting",
		zap.String("log_level", logger.Level().String()),
	)

	if cfg, err = config.ReadConfig(); err != nil {
		logger.Fatal("config error", zap.Error(err))
	}

	if err = db.MigratePGSQL(cfg, true, logger); err != nil {
		logger.Fatal("postgres migration error", zap.Error(err))
	}

	if stg, err = db.NewStorage(cfg, logger); err != nil {
		logger.Fatal("storage init error", zap.Error(err))
	}

	if hdl, err = api.NewAPIHandler(cfg, stg, logger); err != nil {
		logger.Fatal("api init error", zap.Error(err))
	}

	go hdl.Serve()

	sigChan := make(chan os.Signal, 1)

	signal.Notify(sigChan, syscall.SIGINT, syscall.SIGTERM)

	<-sigChan

	logger.Info("shutting down services")

	hdl.Shutdown()
}
