//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"encoding/json"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/sabouaram/zap-app/internal/http/middlewares"
	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (h *Handler) handleCreateAddress(w http.ResponseWriter, r *http.Request) {
	var (
		req       resources.Address
		err       error
		claims    = middlewares.GetClaimsFromContext(r)
		accID, id int
	)

	h.Logger.Info("creating address request")

	if claims == nil {
		h.Logger.Warn("no claims found in context")
		http.Error(w, "unauthorized", http.StatusUnauthorized)
		return
	}

	if err = json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.Logger.Error("failed to decode request body", zap.Error(err))
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	if accID, err = strconv.Atoi(claims.UserID); err != nil {
		h.Logger.Error("invalid account id in token", zap.String("user_id", claims.UserID), zap.Error(err))
		http.Error(w, "invalid account id in token", http.StatusUnauthorized)
		return
	}

	req.AccountID = accID

	if id, err = h.Storage.CreateAddress(&req); err != nil {
		h.Logger.Error("failed to create address", zap.Error(err))
		http.Error(w, "failed to create address", http.StatusInternalServerError)
		return
	}

	resp := map[string]int{"id": id}

	h.Logger.Info("creating address request success")

	json.NewEncoder(w).Encode(resp)
}

func (h *Handler) handleGetAddresses(w http.ResponseWriter, r *http.Request) {

	var (
		err    error
		claims = middlewares.GetClaimsFromContext(r)
		accID  int
		addrs  []*resources.Address
	)

	h.Logger.Info("get addresses for account")

	if claims == nil {
		http.Error(w, "unauthorized", http.StatusUnauthorized)
		return
	}

	if accID, err = strconv.Atoi(claims.UserID); err != nil {
		http.Error(w, "invalid account id in token", http.StatusUnauthorized)
		return
	}

	if addrs, err = h.Storage.GetAddressesByAccount(accID); err != nil {
		http.Error(w, "failed to fetch addresses", http.StatusInternalServerError)
		return
	}

	h.Logger.Info("get addresses for account success")

	writeJSON(w, http.StatusOK, addrs)

}

func (h *Handler) handleGetAddressByID(w http.ResponseWriter, r *http.Request) {

	var (
		idStr     = chi.URLParam(r, "id")
		id, accID int
		err       error
		claims    = middlewares.GetClaimsFromContext(r)
		addr      *resources.Address
	)

	h.Logger.Info("get address by id request", zap.String("id", idStr))

	if claims == nil {
		http.Error(w, "unauthorized", http.StatusUnauthorized)
		return
	}

	if id, err = strconv.Atoi(idStr); err != nil {
		http.Error(w, "invalid id", http.StatusBadRequest)
		return
	}

	if addr, err = h.Storage.GetAddressByID(id); err != nil {
		http.Error(w, "failed to fetch address", http.StatusInternalServerError)
		return
	}

	accID, _ = strconv.Atoi(claims.UserID)

	if addr.AccountID != accID {
		http.Error(w, "forbidden", http.StatusForbidden)
		return
	}

	h.Logger.Info("get address by id request success")

	writeJSON(w, http.StatusOK, addr)
}

func (h *Handler) handleDeleteAddress(w http.ResponseWriter, r *http.Request) {
	var (
		idStr     = chi.URLParam(r, "id")
		id, accID int
		err       error
		claims    = middlewares.GetClaimsFromContext(r)
		addr      *resources.Address
	)

	h.Logger.Info("deleting address", zap.String("id", idStr))

	if claims == nil {
		http.Error(w, "unauthorized", http.StatusUnauthorized)
		return
	}

	if id, err = strconv.Atoi(idStr); err != nil {
		http.Error(w, "invalid id", http.StatusBadRequest)
		return
	}

	accID, _ = strconv.Atoi(claims.UserID)

	if addr, err = h.Storage.GetAddressByID(id); err != nil {
		http.Error(w, "failed to fetch address", http.StatusInternalServerError)
		return
	}

	if addr.AccountID != accID {
		http.Error(w, "forbidden", http.StatusForbidden)
		return
	}

	if err = h.Storage.DeleteAddress(id); err != nil {
		http.Error(w, "failed to delete address", http.StatusInternalServerError)
		return
	}

	h.Logger.Info("deleting address success")

	w.WriteHeader(http.StatusNoContent)
}
