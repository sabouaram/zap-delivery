//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import "net/http"

func (h *Handler) healthCheck(w http.ResponseWriter, r *http.Request) {
	h.Logger.Info("Health check endpoint hit")
	w.Header().Set("Content-Type", "application/json")
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}
