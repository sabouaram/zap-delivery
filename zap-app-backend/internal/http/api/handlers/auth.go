//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"encoding/json"
	"fmt"
	"math/rand"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

const chars = "0123456789"

func (h *Handler) handleLogin(w http.ResponseWriter, r *http.Request) {
	var (
		req             resources.LoginRequest
		acc             *resources.Account
		err             error
		otp             string
		jwt             string
		sessionDuration = time.Duration(h.Config.GetInt("session.duration-minutes")) * time.Minute
	)

	h.Logger.Info("api handle login request")

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Info("invalid request", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		h.Logger.Info("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request data"})
		return
	}

	if acc, err = h.Storage.GetAccountByPhoneNumber(req.PhoneNumber, req.Type); err != nil || acc == nil {
		h.Logger.Info("invalid account", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid account"})
		return
	}

	if acc.Attempts >= 4 {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "blocked account"})
		return
	}

	if otp, err = h.Storage.GetAccountActivationCode(acc.ID); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Unable to get otp"})
		return
	}

	if otp != req.Otp {
		acc.Attempts++
		if err = h.Storage.UpdateAccountAttempts(acc.ID, acc.Attempts); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Unable to update account attempts"})
			return
		}
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid otp"})
		return
	}

	acc.Confirmed = true

	if err = h.Storage.UpdateAccount(acc); err != nil {
		h.Logger.Debug("", zap.Any("err", err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Unable to update account"})
		return

	}

	if jwt, err = middlewares.GenerateJWT(strconv.Itoa(acc.ID), acc.FullName, acc.Type, sessionDuration); err != nil {
		h.Logger.Error("jwt generation failed", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Server error. Please try again later."})
		return
	}

	writeJSON(w, http.StatusOK, map[string]interface{}{"jwt": jwt, "message": "Sign-in successful"})

	h.Logger.Info("Normal Log in success")

}

func (h *Handler) handleInitLogin(w http.ResponseWriter, r *http.Request) {
	var (
		req resources.InitLoginRequest
		acc *resources.Account
		otp string
		err error
	)

	h.Logger.Info("api handle init login request")

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Info("invalid request", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		h.Logger.Info("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request data"})
		return
	}

	if acc, err = h.Storage.GetAccountByPhoneNumber(req.PhoneNumber, req.Type); err != nil || acc == nil {
		h.Logger.Info("invalid account", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid account"})
		return
	}

	if acc.Attempts >= 3 {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "blocked account"})
		return
	}

	for i := 0; i < 6; i++ {
		otp += string(chars[rand.Intn(len(chars))])
	}

	if err = h.Storage.UpdateAccountActivationCode(otp, acc.ID); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to set account otp"})
		return
	}

	if err = h.sendWhatsApp(req.PhoneNumber, fmt.Sprintf(
		"Hello and welcome to Zap Delivery App 👋\n\n"+
			"Your OTP code is:\n\n"+
			"`%s`\n\n"+
			"This code expires in 5 minutes.",
		strings.Join(strings.Split(otp, ""), "\u200B"),
	)); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to send account otp"})
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"success": "init login request done"})
}

func (h *Handler) handleSignUp(w http.ResponseWriter, r *http.Request) {
	var (
		request resources.Account
		acc     *resources.Account
		err     error
		otp     string
		id      int
	)

	h.Logger.Info("api handle sign up request")

	if err = json.NewDecoder(r.Body).Decode(&request); err != nil {
		h.Logger.Info("invalid request", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	if err = h.Validator.Struct(&request); err != nil {
		h.Logger.Info("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request data"})
		return
	}

	if request.Type != "customer" && request.Type != "driver" {
		h.Logger.Info("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "type should be customer or driver"})
		return
	}

	if acc, err = h.Storage.GetAccountByPhoneNumber(request.PhoneNumber, request.Type); acc != nil && err == nil {

		if !acc.Confirmed {
			if err = h.Storage.DeleteAccount(acc.ID); err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "can't delete account"})
				return
			}

		} else {
			h.Logger.Info("account exists", zap.Error(err))
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Account already exists"})
			return
		}

	}

	for i := 0; i < 6; i++ {
		otp += string(chars[rand.Intn(len(chars))])
	}

	if id, err = h.Storage.CreateAccount(&resources.Account{
		Type:        request.Type,
		PhoneNumber: request.PhoneNumber,
		FullName:    request.FullName,
		Latitude:    request.Latitude,
		Longitude:   request.Longitude,
		SigninType:  "normal",
		Confirmed:   false,
	}); err != nil {
		h.Logger.Info("failed to create account", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to create the account"})
		return
	}

	if request.Type == "driver" {
		if err = h.Storage.UpsertDriverLocation(&resources.DriverLocation{
			DriverID:  id,
			Latitude:  0,
			Longitude: 0,
			IsActive:  false,
		}); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to create the driver location"})
			return
		}
	}

	if err = h.Storage.UpdateAccountActivationCode(otp, id); err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to set account activation code"})
		return
	}

	if err = h.sendWhatsApp(request.PhoneNumber, fmt.Sprintf(
		"Hello and welcome to Zap Delivery App 👋\n\n"+
			"Your OTP code is:\n\n"+
			"`%s`\n\n"+
			"This code expires in 5 minutes.",
		strings.Join(strings.Split(otp, ""), "\u200B"),
	)); err != nil {
		fmt.Println(err)
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Failed to send account otp"})
		return
	}

	writeJSON(w, http.StatusCreated, map[string]string{"message": "Account created sign up successfully"})

	h.Logger.Info("sign up success")
}

func (h *Handler) handleRefreshToken(w http.ResponseWriter, r *http.Request) {

	type request struct {
		Token string `json:"token" validate:"required"`
	}

	var (
		req             request
		err             error
		ok              bool
		claims          *resources.Claims
		jwt             string
		sessionDuration = time.Duration(h.Config.GetInt("session.duration-minutes")) * time.Minute
	)

	h.Logger.Info("api handle refresh token request")

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Info("invalid request", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		h.Logger.Info("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request data"})
		return
	}

	if ok, claims = middlewares.ValidExpired(req.Token); !ok {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid token or token not expired"})
		return
	}

	if jwt, err = middlewares.GenerateJWT(claims.UserID, claims.Name, claims.RegisteredClaims.Subject, sessionDuration); err != nil {
		h.Logger.Error("jwt generation failed", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Server error. Please try again later."})
		return
	}

	h.Logger.Info("api handle refresh token request success")

	writeJSON(w, http.StatusOK, map[string]interface{}{"jwt": jwt})

}
