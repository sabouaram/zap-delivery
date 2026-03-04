//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"net/http"
	"strconv"

	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
)

func (h *Handler) handleGetCurrentAccount(w http.ResponseWriter, r *http.Request) {
	var (
		claims = middlewares.GetClaimsFromContext(r)
		err    error
		userID int
		acc    *resources.Account
	)

	h.Logger.Info("handle get current account request")

	if claims == nil {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "unauthorized"})
		return
	}

	if userID, err = strconv.Atoi(claims.UserID); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid user id"})
		return
	}

	if acc, err = h.Storage.GetAccountByID(userID); err != nil || acc == nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "failed to fetch account"})
		return
	}

	h.Logger.Info("handle get current account request success")

	writeJSON(w, http.StatusOK, acc)
}
