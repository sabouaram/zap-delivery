//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package resources

import (
	"github.com/golang-jwt/jwt/v5"
)

type Claims struct {
	UserID string `json:"user_id"`
	Name   string `json:"full_name"`
	jwt.RegisteredClaims
}
