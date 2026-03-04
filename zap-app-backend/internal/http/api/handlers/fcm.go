//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"strconv"

	"firebase.google.com/go/messaging"
	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (h *Handler) sendNotificationToUser(accountID int, title, body string, data map[string]string) error {
	var (
		token, response string
		err             error
	)

	h.Logger.Info("handle send firebase notification request")

	if token, err = h.Storage.GetFCMTokenByAccountID(accountID); err != nil {
		if err == sql.ErrNoRows {
			h.Logger.Warn("no FCM token found for user", zap.Int("account_id", accountID))
			return nil
		}
		h.Logger.Error("failed to get FCM token", zap.Int("account_id", accountID), zap.Error(err))
		return err
	}

	if token == "" {
		h.Logger.Warn("empty FCM token for user", zap.Int("account_id", accountID))
		return nil
	}

	message := &messaging.Message{
		Token: token,
		Notification: &messaging.Notification{
			Title: title,
			Body:  body,
		},
		Data: data,
		Android: &messaging.AndroidConfig{
			Priority: "high",
			Notification: &messaging.AndroidNotification{
				ChannelID: "orders",
				Priority:  messaging.PriorityHigh,
				Sound:     "default",
			},
		},
		APNS: &messaging.APNSConfig{
			Headers: map[string]string{
				"apns-priority": "10",
			},
			Payload: &messaging.APNSPayload{
				Aps: &messaging.Aps{
					ContentAvailable: true,
					Sound:            "default",
				},
			},
		},
	}

	if response, err = h.Fcm.Send(context.Background(), message); err != nil {
		h.Logger.Error("failed to send FCM notification",
			zap.Int("account_id", accountID),
			zap.Error(err))
		return err
	}

	h.Logger.Info("FCM notification sent successfully",
		zap.Int("account_id", accountID),
		zap.String("message_id", response))

	return nil
}

func (h *Handler) handleSaveFCMToken(w http.ResponseWriter, r *http.Request) {
	type request struct {
		FCMToken string `json:"fcm_token" validate:"required"`
	}

	var (
		req    request
		claims *resources.Claims
		userID int
		err    error
	)

	h.Logger.Info("handling save FCM token request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if userID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user ID"})
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Warn("failed to decode request body", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid request body"})
		return
	}

	if err = h.Validator.Struct(&req); err != nil {
		h.Logger.Warn("validation failed", zap.Error(err))
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "FCM token is required"})
		return
	}

	if err = h.Storage.SaveOrUpdateFCMToken(userID, req.FCMToken); err != nil {

		h.Logger.Error("failed to save FCM token", zap.Int("user_id", userID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not save FCM token"})
		return
	}

	h.Logger.Info("handling save FCM token request success")

	writeJSON(w, http.StatusOK, map[string]string{"message": "FCM token saved successfully"})
}

func (h *Handler) handleDeleteFCMToken(w http.ResponseWriter, r *http.Request) {
	var (
		claims *resources.Claims
		userID int
		err    error
	)

	h.Logger.Info("handling delete FCM token request")

	if claims = middlewares.GetClaimsFromContext(r); claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "Invalid jwt claims"})
		return
	}

	if userID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "Invalid user ID"})
		return
	}

	if err = h.Storage.DeleteFCM(userID); err != nil {
		h.Logger.Error("failed to delete FCM token", zap.Int("user_id", userID), zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not delete FCM token"})
		return
	}

	h.Logger.Info("FCM token deleted successfully", zap.Int("user_id", userID))

	writeJSON(w, http.StatusOK, map[string]string{"message": "FCM token deleted successfully"})
}
