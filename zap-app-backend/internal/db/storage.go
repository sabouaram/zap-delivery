//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"errors"

	"github.com/spf13/viper"
	"go.uber.org/zap"
)

func NewStorage(cfg *viper.Viper, logger *zap.Logger) (*PGSQLStorage, error) {

	if cfg == nil || logger == nil {
		return nil, errors.New("storage instances arguments are nil")
	}

	return NewPGSQLStorage(cfg, logger)

}
