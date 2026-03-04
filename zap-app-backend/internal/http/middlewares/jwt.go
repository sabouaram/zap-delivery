//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package middlewares

import (
	"context"
	"crypto/rsa"
	"errors"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/sabouaram/zap-app/resources"
)

type contextKey string

const ClaimsKey contextKey = "claims"

func GenerateJWT(userID string, full_name string, subject string, duration time.Duration) (string, error) {
	var (
		tokenSt, dir, pKeyPath string
		rsaPRIVATE             *rsa.PrivateKey
		pKeyData               []byte
		err                    error
	)

	_, crFile, _, _ := runtime.Caller(0)

	dir = filepath.Dir(filepath.Dir(filepath.Dir(filepath.Dir(crFile))))

	pKeyPath = filepath.Join(dir, "runtime", "private.key")

	if pKeyData, err = os.ReadFile(pKeyPath); err != nil {
		return "", err
	}

	if rsaPRIVATE, err = jwt.ParseRSAPrivateKeyFromPEM(pKeyData); err != nil {
		return "", err
	}

	claims := resources.Claims{
		Name:   full_name,
		UserID: userID,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    "Zap Delivery App",
			IssuedAt:  jwt.NewNumericDate(time.Now()),
			ExpiresAt: jwt.NewNumericDate(time.Now().Add(duration)),
			Subject:   subject,
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)

	if tokenSt, err = token.SignedString(rsaPRIVATE); err != nil {
		return "", err
	}

	return tokenSt, nil
}

func ValidateJWT(token string) (claims *resources.Claims, ok bool) {

	var (
		err      error
		jwtToken *jwt.Token
		pKeyData []byte
		rsaPub   *rsa.PublicKey
	)

	_, crFile, _, _ := runtime.Caller(0)

	dir := filepath.Dir(filepath.Dir(filepath.Dir(filepath.Dir(crFile))))

	pKeyPath := filepath.Join(dir, "runtime", "public.pem")

	if pKeyData, err = os.ReadFile(pKeyPath); err != nil {
		return nil, false
	}

	if rsaPub, err = jwt.ParseRSAPublicKeyFromPEM(pKeyData); err != nil {
		return nil, false
	}

	jwtToken, err = jwt.ParseWithClaims(token, &resources.Claims{},
		func(token *jwt.Token) (interface{}, error) {
			if _, ok = token.Method.(*jwt.SigningMethodRSA); !ok {
				return nil, fmt.Errorf("unexpected signing method: %v %v", token.Header["alg"], err)
			}
			return rsaPub, nil
		},
	)

	if err != nil || !jwtToken.Valid {
		return nil, false
	}

	if claims, ok = jwtToken.Claims.(*resources.Claims); !ok {
		return nil, false
	}

	return claims, true
}

func ValidExpired(token string) (bool, *resources.Claims) {
	var (
		err      error
		jwtToken *jwt.Token
		pKeyData []byte
		rsaPub   *rsa.PublicKey
	)

	_, crFile, _, _ := runtime.Caller(0)
	dir := filepath.Dir(filepath.Dir(filepath.Dir(filepath.Dir(crFile))))
	pKeyPath := filepath.Join(dir, "runtime", "public.pem")

	if pKeyData, err = os.ReadFile(pKeyPath); err != nil {
		return false, nil
	}

	if rsaPub, err = jwt.ParseRSAPublicKeyFromPEM(pKeyData); err != nil {
		return false, nil
	}

	claims := &resources.Claims{}

	jwtToken, err = jwt.ParseWithClaims(
		token,
		claims,
		func(token *jwt.Token) (interface{}, error) {
			if _, ok := token.Method.(*jwt.SigningMethodRSA); !ok {
				return nil, fmt.Errorf("unexpected signing method: %v", token.Header["alg"])
			}
			return rsaPub, nil
		},
	)

	if err == nil && jwtToken.Valid {
		return false, claims
	}

	if err != nil && errors.Is(err, jwt.ErrTokenExpired) {
		return true, claims
	}

	return false, nil
}

func JwtMiddleware(next http.HandlerFunc) http.HandlerFunc {
	var (
		claims *resources.Claims
		ok     bool
	)

	return func(w http.ResponseWriter, r *http.Request) {
		authHeader := r.Header.Get("Authorization")

		if authHeader == "" {
			http.Error(w, "Authorization header missing", http.StatusUnauthorized)
			return
		}

		tokenSt := strings.TrimSpace(strings.TrimPrefix(authHeader, "Bearer"))

		if claims, ok = ValidateJWT(tokenSt); !ok {
			http.Error(w, "Invalid Token", http.StatusUnauthorized)
			return
		}

		ctx := context.WithValue(r.Context(), ClaimsKey, claims)

		r = r.WithContext(ctx)

		next.ServeHTTP(w, r)
	}
}

func GetClaimsFromContext(r *http.Request) *resources.Claims {

	claims, ok := r.Context().Value(ClaimsKey).(*resources.Claims)

	if !ok || claims == nil {
		return nil
	}

	return claims
}

func AdaptJwtMiddleware(mw func(http.HandlerFunc) http.HandlerFunc) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {

		fn := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			next.ServeHTTP(w, r)
		})

		return mw(fn)
	}
}
