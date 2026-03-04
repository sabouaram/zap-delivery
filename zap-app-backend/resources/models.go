//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package resources

import "time"

type Account struct {
	ID          int     `json:"id"`
	Type        string  `json:"type" validate:"required,oneof= customer restaurant driver admin "`
	FullName    string  `json:"full_name" validate:"required"`
	PhoneNumber string  `json:"phone_number" validate:"required"`
	Latitude    float64 `json:"latitude"`
	Longitude   float64 `json:"longitude"`
	SigninType  string
	Confirmed   bool      `json:"confirmed"`
	CreatedAt   time.Time `json:"created_at"`
	Attempts    int
}

type Restaurant struct {
	ID          int             `json:"id"`
	OwnerID     int             `json:"owner_id" validate:"required"`
	Name        string          `json:"name" validate:"required"`
	Address     string          `json:"address" validate:"required"`
	Latitude    float64         `json:"latitude" validate:"required"`
	Longitude   float64         `json:"longitude" validate:"required"`
	PhoneNumber string          `json:"phone_number"`
	Type        string          `json:"type"`
	IsOpen      bool            `json:"open"`
	CreatedAt   string          `json:"created_at"`
	LogoURL     string          `json:"logo_url"`
	DistanceKm  float64         `json:"distance_km,omitempty"`
	Categories  []*MenuCategory `json:"categories,omitempty"`
}

type MenuCategory struct {
	ID           int         `json:"id"`
	RestaurantID int         `json:"restaurant_id" validate:"required"`
	Name         string      `json:"name" validate:"required"`
	Items        []*MenuItem `json:"items,omitempty"`
}

type MenuItem struct {
	ID          int     `json:"id"`
	CategoryID  int     `json:"category_id" validate:"required"`
	Name        string  `json:"name" validate:"required"`
	Description string  `json:"description" validate:"required"`
	Price       float64 `json:"price" validate:"required"`
	IsAvailable bool    `json:"available" validate:"required"`
	ImageUrl    string  `json:"image_url"`
}

type Order struct {
	ID                int          `json:"id"`
	CustomerID        int          `json:"customer_id" validate:"required"`
	RestaurantID      int          `json:"restaurant_id" validate:"required"`
	Restaurant        *Restaurant  `json:"restaurant,omitempty"`
	DriverID          *int         `json:"driver_id,omitempty"`
	Driver            *Account     `json:"driver,omitempty"`
	Status            string       `json:"status"`
	TotalAmount       float64      `json:"total_amount" validate:"required"`
	DeliveryFee       float64      `json:"delivery_fee"`
	RestaurantPayout  float64      `json:"restaurant_payout"`
	DeliveryAddress   string       `json:"delivery_address" validate:"required"`
	DeliveryLatitude  float64      `json:"delivery_latitude" validate:"required"`
	DeliveryLongitude float64      `json:"delivery_longitude" validate:"required"`
	Notes             string       `json:"notes"`
	Items             []*OrderItem `json:"items,omitempty"`
	CreatedAt         string       `json:"created_at"`
}

type OrderItem struct {
	ID          int     `json:"id"`
	OrderID     int     `json:"order_id"`
	MenuItemID  int     `json:"menu_item_id"`
	Name        string  `json:"name"`
	Description string  `json:"description,omitempty"`
	ImageUrl    string  `json:"image_url,omitempty"`
	Quantity    int     `json:"quantity"`
	Price       float64 `json:"price"`
}

type Address struct {
	ID        int     `json:"id"`
	AccountID int     `json:"account_id"`
	Label     string  `json:"label"`
	Address   string  `json:"address"`
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
	IsPrimary bool    `json:"is_primary"`
	CreatedAt string  `json:"created_at"`
}

type FCM struct {
	ID        int
	AccountID int
	FCMToken  string
}

type Banner struct {
	ID        int    `json:"id"`
	ImageURL  string `json:"image_url"`
	LinkURL   string `json:"link_url"`
	IsActive  bool   `json:"is_active"`
	SortOrder int    `json:"sort_order"`
	CreatedAt string `json:"created_at"`
}

type LocationRequest struct {
	Latitude  float64 `json:"latitude" validate:"required"`
	Longitude float64 `json:"longitude" validate:"required"`
}

type InitLoginRequest struct {
	PhoneNumber string `json:"phone_number"     validate:"required"`
	Type        string `json:"type" validate:"required,oneof=customer restaurant driver"`
}

type LoginRequest struct {
	PhoneNumber string `json:"phone_number"     validate:"required"`
	Otp         string `json:"otp"     validate:"required"`
	Type        string `json:"type" validate:"required,oneof= customer restaurant driver admin "`
}

type OwnerLogin struct {
	Username string `json:"username" validate:"required"`
	Passcode string `json:"passcode" validate:"required"`
}

type PlaceOrderRequest struct {
	RestaurantID      int                 `json:"restaurant_id" validate:"required"`
	TotalAmount       float64             `json:"total_amount" validate:"required,min=0.01"`
	DeliveryAddress   string              `json:"delivery_address" validate:"required"`
	DeliveryLatitude  float64             `json:"delivery_latitude" validate:"required"`
	DeliveryLongitude float64             `json:"delivery_longitude" validate:"required"`
	Notes             string              `json:"notes"`
	Items             []PlaceOrderItemReq `json:"items" validate:"required,min=1"`
}

type PlaceOrderItemReq struct {
	MenuItemID int `json:"menu_item_id" validate:"required"`
	Quantity   int `json:"quantity" validate:"required,min=1"`
}

type OrderDetailsResponse struct {
	ID                int          `json:"id"`
	CustomerID        int          `json:"customer_id"`
	Customer          *Account     `json:"customer"`
	RestaurantID      int          `json:"restaurant_id"`
	Restaurant        *Restaurant  `json:"restaurant"`
	DriverID          *int         `json:"driver_id,omitempty"`
	Driver            *Account     `json:"driver,omitempty"`
	Status            string       `json:"status"`
	TotalAmount       float64      `json:"total_amount"`
	DeliveryFee       float64      `json:"delivery_fee"`
	RestaurantPayout  float64      `json:"restaurant_payout"`
	DeliveryAddress   string       `json:"delivery_address"`
	DeliveryLatitude  float64      `json:"delivery_latitude"`
	DeliveryLongitude float64      `json:"delivery_longitude"`
	Notes             string       `json:"notes"`
	Items             []*OrderItem `json:"items"`
	CreatedAt         string       `json:"created_at"`
}

type DriverLocation struct {
	ID        int     `json:"id"`
	DriverID  int     `json:"driver_id"`
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
	IsActive  bool    `json:"is_active"`
	UpdatedAt string  `json:"updated_at"`
}

type UpdateDriverLocationRequest struct {
	Latitude  float64 `json:"latitude" validate:"required"`
	Longitude float64 `json:"longitude" validate:"required"`
}

type SetDriverActiveRequest struct {
	IsActive  bool    `json:"is_active"`
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
}
