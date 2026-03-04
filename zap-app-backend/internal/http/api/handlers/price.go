//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import "net/http"

func (h *Handler) priceRate(w http.ResponseWriter, r *http.Request) {
	var priceRate float64 = 0.25

	h.Logger.Info("Health price rate endpoint hit")

	if h.Config.Get("price-rate-km") != "" {
		priceRate = h.Config.GetFloat64("price-rate-km")
	}

	w.Header().Set("Content-Type", "application/json")

	writeJSON(w, http.StatusOK, map[string]interface{}{"price-rate": priceRate})
}
