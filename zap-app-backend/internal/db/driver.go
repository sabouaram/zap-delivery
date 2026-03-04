//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"database/sql"
	"fmt"

	"github.com/lib/pq"
	"github.com/sabouaram/zap-app/resources"
)

func (p *PGSQLStorage) UpsertDriverLocation(dl *resources.DriverLocation) error {
	query := fmt.Sprintf(`
		INSERT INTO %s (driver_id, latitude, longitude, is_active, updated_at)
		VALUES ($1, $2, $3, $4, NOW())
		ON CONFLICT (driver_id)
		DO UPDATE SET latitude = $2, longitude = $3, is_active = $4, updated_at = NOW()
	`, p.Tables["driver_locations"])

	_, err := p.DbConnection.Exec(query, dl.DriverID, dl.Latitude, dl.Longitude, dl.IsActive)
	return err
}

func (p *PGSQLStorage) GetDriverLocation(driverID int) (*resources.DriverLocation, error) {
	dl := &resources.DriverLocation{}

	query := fmt.Sprintf(`SELECT id, driver_id, latitude, longitude, is_active,
	 updated_at FROM %s WHERE driver_id=$1`, p.Tables["driver_locations"])

	err := p.DbConnection.QueryRow(query, driverID).Scan(&dl.ID, &dl.DriverID,
		&dl.Latitude, &dl.Longitude, &dl.IsActive, &dl.UpdatedAt)

	return dl, err
}

func (p *PGSQLStorage) GetNearbyActiveDrivers(lat float64, lng float64, maxKm float64, limit int) ([]*resources.DriverLocation, error) {
	var (
		drivers []*resources.DriverLocation
		rows    *sql.Rows
		err     error
	)

	query := fmt.Sprintf(`
		SELECT id, driver_id, latitude, longitude, is_active, updated_at
		FROM (
			SELECT id, driver_id, latitude, longitude, is_active, updated_at,
				(6371 * acos(
					cos(radians($1)) * cos(radians(latitude)) *
					cos(radians(longitude) - radians($2)) +
					sin(radians($1)) * sin(radians(latitude))
				)) AS distance
			FROM %s
			WHERE is_active = true
		) d
		WHERE distance <= $3
		ORDER BY distance ASC
		LIMIT $4
	`, p.Tables["driver_locations"])

	if rows, err = p.DbConnection.Query(query, lat, lng, maxKm, limit); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		dl := &resources.DriverLocation{}
		if err = rows.Scan(&dl.ID, &dl.DriverID, &dl.Latitude, &dl.Longitude, &dl.IsActive, &dl.UpdatedAt); err != nil {
			return nil, err
		}
		drivers = append(drivers, dl)
	}

	return drivers, rows.Err()
}

func (p *PGSQLStorage) SetDriverActive(driverID int, isActive bool) error {
	query := fmt.Sprintf("UPDATE %s SET is_active=$1, updated_at=NOW() WHERE driver_id=$2", p.Tables["driver_locations"])
	_, err := p.DbConnection.Exec(query, isActive, driverID)
	return err
}

func (p *PGSQLStorage) GetOrdersByDriverID(driverID int, statuses []string) ([]*resources.Order, error) {
	var (
		orders []*resources.Order
		args   = []any{driverID}
		rows   *sql.Rows
		err    error
	)

	query := fmt.Sprintf(`SELECT id, customer_id, restaurant_id, status, total_amount, delivery_address,
			delivery_latitude, delivery_longitude, notes, created_at, driver_id, delivery_fee, restaurant_payout
		FROM %s
		WHERE driver_id = $1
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
		var driverID sql.NullInt64

		if err = rows.Scan(
			&o.ID, &o.CustomerID, &o.RestaurantID, &o.Status, &o.TotalAmount,
			&o.DeliveryAddress, &o.DeliveryLatitude, &o.DeliveryLongitude,
			&o.Notes, &o.CreatedAt, &driverID, &o.DeliveryFee, &o.RestaurantPayout,
		); err != nil {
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

func (p *PGSQLStorage) AssignDriverToOrder(orderID int, driverID int) error {
	query := fmt.Sprintf("UPDATE %s SET driver_id=$1 WHERE id=$2", p.Tables["orders"])
	_, err := p.DbConnection.Exec(query, driverID, orderID)
	return err
}

func (p *PGSQLStorage) HasDriverBeenNotified(orderID int, driverID int) (bool, error) {
	var exists bool

	query := fmt.Sprintf(`
		SELECT EXISTS(
			SELECT 1 FROM %s
			WHERE order_id=$1 AND driver_id=$2
		)
	`, p.Tables["order_dispatches"])

	err := p.DbConnection.QueryRow(query, orderID, driverID).Scan(&exists)
	return exists, err
}

func (p *PGSQLStorage) CreateOrderDispatch(orderID int, driverID int) error {
	query := fmt.Sprintf(`
		INSERT INTO %s (order_id, driver_id)
		VALUES ($1,$2)
		ON CONFLICT (order_id, driver_id) DO NOTHING
	`, p.Tables["order_dispatches"])

	_, err := p.DbConnection.Exec(query, orderID, driverID)
	return err
}

func (p *PGSQLStorage) GetDriverPendingDispatches(driverID int) ([]*resources.Order, error) {
	var (
		orders []*resources.Order
		rows   *sql.Rows
		err    error
	)

	query := fmt.Sprintf(`
		SELECT o.id, o.customer_id, o.restaurant_id, o.status,
		       o.total_amount, o.delivery_address,
		       o.delivery_latitude, o.delivery_longitude,
		       o.notes, o.created_at,
		       o.driver_id, o.delivery_fee, o.restaurant_payout
		FROM %s o
		JOIN %s od ON o.id = od.order_id
		WHERE od.driver_id = $1
		  AND od.accepted = false
		  AND od.rejected = false
		  AND o.status = 'ready for pickup'
		  AND o.driver_id IS NULL
		ORDER BY od.notified_at DESC
	`, p.Tables["orders"], p.Tables["order_dispatches"])

	if rows, err = p.DbConnection.Query(query, driverID); err != nil {
		return nil, err
	}
	defer rows.Close()

	for rows.Next() {
		o := &resources.Order{}
		var driverID sql.NullInt64

		if err = rows.Scan(
			&o.ID, &o.CustomerID, &o.RestaurantID, &o.Status,
			&o.TotalAmount, &o.DeliveryAddress,
			&o.DeliveryLatitude, &o.DeliveryLongitude,
			&o.Notes, &o.CreatedAt,
			&driverID, &o.DeliveryFee, &o.RestaurantPayout,
		); err != nil {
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

func (p *PGSQLStorage) MarkDriverAccepted(orderID int, driverID int) error {
	query := fmt.Sprintf(`
		UPDATE %s
		SET accepted = true
		WHERE order_id = $1 AND driver_id = $2
	`, p.Tables["order_dispatches"])

	_, err := p.DbConnection.Exec(query, orderID, driverID)
	return err
}

func (p *PGSQLStorage) MarkDriverRejected(orderID int, driverID int) error {
	query := fmt.Sprintf(`
		UPDATE %s
		SET rejected = true
		WHERE order_id = $1 AND driver_id = $2
	`, p.Tables["order_dispatches"])

	_, err := p.DbConnection.Exec(query, orderID, driverID)
	return err
}
