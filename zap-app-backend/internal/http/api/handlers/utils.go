//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package handlers

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strings"
)

func writeJSON(w http.ResponseWriter, status int, payload interface{}) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(payload)
}

func (h *Handler) sendWhatsApp(to string, message string) error {
	var (
		accountSID = h.Config.GetString("twilio.account_sid")
		authToken  = h.Config.GetString("twilio.auth_token")
		from       = h.Config.GetString("twilio.whatsapp_from")
		client     = &http.Client{}
		req        *http.Request
		res        *http.Response
		err        error
	)

	if accountSID == "" || authToken == "" || from == "" {
		return fmt.Errorf("missing required environment variables")
	}

	endpoint := fmt.Sprintf(
		"https://api.twilio.com/2010-04-01/Accounts/%s/Messages.json",
		accountSID,
	)

	data := url.Values{}
	data.Set("From", from)
	data.Set("To", "whatsapp:"+to)
	data.Set("Body", message)

	if req, err = http.NewRequest("POST", endpoint, strings.NewReader(data.Encode())); err != nil {
		return err
	}

	req.SetBasicAuth(accountSID, authToken)
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")

	if res, err = client.Do(req); err != nil {
		return err
	}

	defer res.Body.Close()

	if res.StatusCode < 200 || res.StatusCode >= 300 {
		return fmt.Errorf("twilio request failed: status=%d", res.StatusCode)
	}

	return nil
}
