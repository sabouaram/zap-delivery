//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"database/sql"
	"fmt"
	"time"

	"github.com/lib/pq"
	"github.com/sabouaram/zap-app/resources"
)

func (p *PGSQLStorage) CreateOrder(o *resources.Order) (int, error) {
	var id int

	query := fmt.Sprintf(`INSERT INTO %s (customer_id, restaurant_id, status, total_amount, delivery_address,
	 delivery_latitude, delivery_longitude, notes, driver_id, delivery_fee, restaurant_payout)
	                       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) RETURNING id`, p.Tables["orders"])
	err := p.DbConnection.QueryRow(query, o.CustomerID, o.RestaurantID, o.Status, o.TotalAmount, o.DeliveryAddress,
		o.DeliveryLatitude, o.DeliveryLongitude, o.Notes, o.DriverID, o.DeliveryFee, o.RestaurantPayout).Scan(&id)

	return id, err
}

func (p *PGSQLStorage) GetOrderByID(id int) (*resources.Order, error) {
	var (
		o        = &resources.Order{}
		driverID sql.NullInt64
	)

	query := fmt.Sprintf(`SELECT id, customer_id, restaurant_id, status, total_amount, delivery_address, 
	delivery_latitude, delivery_longitude, notes, created_at, driver_id, delivery_fee, 
	restaurant_payout FROM %s WHERE id=$1`, p.Tables["orders"])

	err := p.DbConnection.QueryRow(query, id).Scan(&o.ID, &o.CustomerID, &o.RestaurantID,
		&o.Status, &o.TotalAmount, &o.DeliveryAddress, &o.DeliveryLatitude, &o.DeliveryLongitude, &o.Notes, &o.CreatedAt,
		&driverID, &o.DeliveryFee, &o.RestaurantPayout)

	if driverID.Valid {
		did := int(driverID.Int64)
		o.DriverID = &did
	}

	return o, err
}

func (p *PGSQLStorage) UpdateOrder(o *resources.Order) error {
	query := fmt.Sprintf(`UPDATE %s SET status=$1, total_amount=$2, delivery_address=$3, 
	delivery_latitude=$4, delivery_longitude=$5, notes=$6, driver_id=$7, delivery_fee=$8,
	 restaurant_payout=$9 WHERE id=$10`, p.Tables["orders"])

	_, err := p.DbConnection.Exec(query, o.Status, o.TotalAmount, o.DeliveryAddress,
		o.DeliveryLatitude, o.DeliveryLongitude, o.Notes, o.DriverID, o.DeliveryFee, o.RestaurantPayout, o.ID)

	return err
}

func (p *PGSQLStorage) DeleteOrder(id int) error {
	query := fmt.Sprintf(`DELETE FROM %s WHERE id=$1`, p.Tables["orders"])

	_, err := p.DbConnection.Exec(query, id)

	return err
}

func (p *PGSQLStorage) GetOrdersByCustomerID(customerID int, statuses []string) ([]*resources.Order, error) {
	var (
		orders []*resources.Order
		args   = []any{customerID}
		rows   *sql.Rows
		err    error
	)

	query := fmt.Sprintf(`
		SELECT 
			id,
			customer_id,
			restaurant_id,
			status,
			total_amount,
			delivery_address,
			delivery_latitude,
			delivery_longitude,
			notes,
			created_at,
			driver_id,
			delivery_fee,
			restaurant_payout
		FROM %s
		WHERE customer_id = $1
	`, p.Tables["orders"])

	if len(statuses) > 0 {
		query += " AND status = ANY($2)"
		args = append(args, pq.Array(statuses))
	}

	query += " ORDER BY created_at DESC"

	if rows, err = p.DbConnection.Query(query, args...); err != nil {
		return nil, err
	}
	defer rows.Close()

	for rows.Next() {
		o := &resources.Order{}

		var (
			lat      sql.NullFloat64
			lng      sql.NullFloat64
			notes    sql.NullString
			ct       time.Time
			driverID sql.NullInt64
		)

		if err = rows.Scan(
			&o.ID,
			&o.CustomerID,
			&o.RestaurantID,
			&o.Status,
			&o.TotalAmount,
			&o.DeliveryAddress,
			&lat,
			&lng,
			&notes,
			&ct,
			&driverID,
			&o.DeliveryFee,
			&o.RestaurantPayout,
		); err != nil {
			return nil, err
		}

		if lat.Valid {
			o.DeliveryLatitude = lat.Float64
		}
		if lng.Valid {
			o.DeliveryLongitude = lng.Float64
		}
		if notes.Valid {
			o.Notes = notes.String
		}
		if driverID.Valid {
			did := int(driverID.Int64)
			o.DriverID = &did
		}

		o.CreatedAt = ct.Format(time.RFC3339)

		orders = append(orders, o)
	}

	return orders, rows.Err()
}

func (p *PGSQLStorage) GetOrdersByRestaurantID(restaurantID int, statuses []string) ([]*resources.Order, error) {

	var (
		orders = make([]*resources.Order, 0)
		err    error
		rows   *sql.Rows
	)

	query := fmt.Sprintf(`
		SELECT
			id,
			customer_id,
			restaurant_id,
			status,
			total_amount,
			delivery_address,
			delivery_latitude,
			delivery_longitude,
			notes,
			created_at,
			driver_id,
			delivery_fee,
			restaurant_payout
		FROM %s
		WHERE restaurant_id = $1 AND status = $2
		ORDER BY created_at DESC
	`, p.Tables["orders"])

	for _, status := range statuses {

		if rows, err = p.DbConnection.Query(query, restaurantID, status); err != nil {
			return nil, err
		}

		for rows.Next() {
			o := new(resources.Order)
			var driverID sql.NullInt64

			if err = rows.Scan(
				&o.ID,
				&o.CustomerID,
				&o.RestaurantID,
				&o.Status,
				&o.TotalAmount,
				&o.DeliveryAddress,
				&o.DeliveryLatitude,
				&o.DeliveryLongitude,
				&o.Notes,
				&o.CreatedAt,
				&driverID,
				&o.DeliveryFee,
				&o.RestaurantPayout,
			); err != nil {
				rows.Close()
				return nil, err
			}

			if driverID.Valid {
				did := int(driverID.Int64)
				o.DriverID = &did
			}

			orders = append(orders, o)
		}

		if err = rows.Err(); err != nil {
			rows.Close()
			return nil, err
		}

		rows.Close()
	}

	return orders, nil
}

func (p *PGSQLStorage) GetPendingOrders() ([]*resources.Order, error) {
	var (
		orders []*resources.Order
		rows   *sql.Rows
		err    error
	)

	query := fmt.Sprintf(`SELECT id, customer_id, restaurant_id, status, total_amount, delivery_address, 
	delivery_latitude, delivery_longitude, notes, created_at, driver_id, delivery_fee, restaurant_payout
	 FROM %s WHERE status='pending' ORDER BY created_at ASC`, p.Tables["orders"])

	if rows, err = p.DbConnection.Query(query); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		o := new(resources.Order)
		var driverID sql.NullInt64
		if err = rows.Scan(&o.ID, &o.CustomerID, &o.RestaurantID, &o.Status, &o.TotalAmount,
			&o.DeliveryAddress, &o.DeliveryLatitude, &o.DeliveryLongitude, &o.Notes, &o.CreatedAt,
			&driverID, &o.DeliveryFee, &o.RestaurantPayout); err != nil {
			return nil, err
		}
		if driverID.Valid {
			did := int(driverID.Int64)
			o.DriverID = &did
		}
		orders = append(orders, o)
	}
	return orders, rows.Err()
}

func (p *PGSQLStorage) GetReadyOrders() ([]*resources.Order, error) {
	var (
		orders []*resources.Order
		rows   *sql.Rows
		err    error
	)

	query := fmt.Sprintf(`SELECT id, customer_id, restaurant_id, status, total_amount, delivery_address, 
	delivery_latitude, delivery_longitude, notes, created_at, driver_id, delivery_fee, 
	restaurant_payout FROM %s WHERE status='ready for pickup' ORDER BY created_at ASC`, p.Tables["orders"])

	if rows, err = p.DbConnection.Query(query); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		o := new(resources.Order)
		var driverID sql.NullInt64
		if err = rows.Scan(&o.ID, &o.CustomerID, &o.RestaurantID, &o.Status, &o.TotalAmount,
			&o.DeliveryAddress, &o.DeliveryLatitude, &o.DeliveryLongitude, &o.Notes, &o.CreatedAt,
			&driverID, &o.DeliveryFee, &o.RestaurantPayout); err != nil {
			return nil, err
		}
		if driverID.Valid {
			did := int(driverID.Int64)
			o.DriverID = &did
		}
		orders = append(orders, o)
	}
	return orders, rows.Err()
}

func (p *PGSQLStorage) CreateOrderItem(oi *resources.OrderItem) (int, error) {
	var id int

	query := fmt.Sprintf(`INSERT INTO %s (order_id, menu_item_id, name, description, image_url, quantity, price) 
	                      VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id`, p.Tables["order_items"])

	err := p.DbConnection.QueryRow(query,
		oi.OrderID,
		oi.MenuItemID,
		oi.Name,
		oi.Description,
		oi.ImageUrl,
		oi.Quantity,
		oi.Price,
	).Scan(&id)

	return id, err
}

func (p *PGSQLStorage) GetOrderItems(orderID int) ([]*resources.OrderItem, error) {
	var (
		items []*resources.OrderItem
		rows  *sql.Rows
		err   error
	)

	query := fmt.Sprintf(`
		SELECT id, order_id, menu_item_id, name, description, image_url, quantity, price
		FROM %s
		WHERE order_id=$1
	`, p.Tables["order_items"])

	if rows, err = p.DbConnection.Query(query, orderID); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {

		var (
			oi          = &resources.OrderItem{}
			menuItemID  sql.NullInt64
			description sql.NullString
			imageUrl    sql.NullString
		)

		if err = rows.Scan(
			&oi.ID,
			&oi.OrderID,
			&menuItemID,
			&oi.Name,
			&description,
			&imageUrl,
			&oi.Quantity,
			&oi.Price,
		); err != nil {
			return nil, err
		}

		if menuItemID.Valid {
			oi.MenuItemID = int(menuItemID.Int64)
		}
		if description.Valid {
			oi.Description = description.String
		}
		if imageUrl.Valid {
			oi.ImageUrl = imageUrl.String
		}

		items = append(items, oi)
	}

	return items, rows.Err()
}
