//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"net/http"

	"github.com/sabouaram/zap-app/resources"
	"go.uber.org/zap"
)

func (h *Handler) handleGetBanners(w http.ResponseWriter, r *http.Request) {
	var (
		banners []*resources.Banner
		err     error
	)

	h.Logger.Info("handler banners request")

	if banners, err = h.Storage.GetActiveBanners(5); err != nil {
		h.Logger.Error("failed to fetch banners", zap.Error(err))
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "Could not retrieve banners"})
		return
	}

	h.Logger.Info("handler banners request success")

	writeJSON(w, http.StatusOK, banners)
}
