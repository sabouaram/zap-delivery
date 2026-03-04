//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"database/sql"
	"errors"
	"fmt"

	"github.com/sabouaram/zap-app/resources"
)

func (p *PGSQLStorage) CreateRestaurant(r *resources.Restaurant) (int, error) {
	var id int

	query := fmt.Sprintf(`INSERT INTO %s (owner_id, name, address, latitude, longitude, phone_number, is_open, logo_url, type)
	                       VALUES ($1,$2,$3,$4,$5,$6,$7,$8, $9) RETURNING id`, p.Tables["restaurants"])

	err := p.DbConnection.QueryRow(query, r.OwnerID, r.Name, r.Address,
		r.Latitude, r.Longitude, r.PhoneNumber, r.IsOpen, r.LogoURL, r.Type).Scan(&id)

	return id, err
}

func (p *PGSQLStorage) GetRestaurantByID(id int) (*resources.Restaurant, error) {
	var r = &resources.Restaurant{}

	query := fmt.Sprintf(`SELECT id, owner_id, name, address, latitude, longitude, phone_number, is_open, created_at, logo_url, type
	                       FROM %s WHERE id=$1`, p.Tables["restaurants"])
	err := p.DbConnection.QueryRow(query, id).Scan(&r.ID, &r.OwnerID, &r.Name, &r.Address, &r.Latitude,
		&r.Longitude, &r.PhoneNumber, &r.IsOpen, &r.CreatedAt, &r.LogoURL, &r.Type)

	return r, err
}

func (p *PGSQLStorage) GetNearbyRestaurantsWithMenus(lat float64, lng float64, maxKm float64) ([]*resources.Restaurant, error) {

	var (
		restaurants []*resources.Restaurant
		categories  []*resources.MenuCategory
		items       []*resources.MenuItem
		rows        *sql.Rows
		err         error
	)

	query := fmt.Sprintf(`
		SELECT
			id, owner_id, name, address,
			latitude, longitude, phone_number,
			is_open, created_at, type, logo_url, distance
		FROM (
			SELECT
				id, owner_id, name, address,
				latitude, longitude, phone_number,
				is_open, created_at, type, logo_url,
				(6371 * acos(
					cos(radians($1)) * cos(radians(latitude)) *
					cos(radians(longitude) - radians($2)) +
					sin(radians($1)) * sin(radians(latitude))
				)) AS distance
			FROM %s
		) r
		WHERE distance <= $3
		ORDER BY distance ASC
	`, p.Tables["restaurants"])

	if rows, err = p.DbConnection.Query(query, lat, lng, maxKm); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var r resources.Restaurant

		if err = rows.Scan(
			&r.ID,
			&r.OwnerID,
			&r.Name,
			&r.Address,
			&r.Latitude,
			&r.Longitude,
			&r.PhoneNumber,
			&r.IsOpen,
			&r.CreatedAt,
			&r.Type,
			&r.LogoURL,
			&r.DistanceKm,
		); err != nil {
			return nil, err
		}

		if categories, err = p.GetMenuCategoriesByRestaurant(r.ID); err != nil {
			return nil, err
		}

		for _, c := range categories {
			if items, err = p.GetMenuItemsByCategory(c.ID); err != nil {
				return nil, err
			}
			c.Items = items
		}

		r.Categories = categories
		restaurants = append(restaurants, &r)
	}

	if err = rows.Err(); err != nil {
		return nil, err
	}

	return restaurants, nil
}

func (p *PGSQLStorage) GetRestaurantsByOwnerID(ownerID int) ([]*resources.Restaurant, error) {
	var (
		restaurants []*resources.Restaurant
		rows        *sql.Rows
		err         error
	)

	query := fmt.Sprintf(`SELECT id, owner_id, name, address, latitude, longitude, phone_number, is_open, created_at, logo_url, type
	                       FROM %s WHERE owner_id=$1`, p.Tables["restaurants"])

	if rows, err = p.DbConnection.Query(query, ownerID); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var r resources.Restaurant
		if err := rows.Scan(&r.ID, &r.OwnerID, &r.Name, &r.Address, &r.Latitude,
			&r.Longitude, &r.PhoneNumber, &r.IsOpen, &r.CreatedAt, &r.LogoURL, &r.Type); err != nil {
			return nil, err
		}
		restaurants = append(restaurants, &r)
	}

	if err = rows.Err(); err != nil {
		return nil, err
	}

	return restaurants, nil
}

func (p *PGSQLStorage) UpdateRestaurant(r *resources.Restaurant) error {
	query := fmt.Sprintf(`UPDATE %s SET name=$1, address=$2, latitude=$3, longitude=$4, phone_number=$5, 
	
	is_open=$6 , logo_url=$7 , type=$8 WHERE id=$9`, p.Tables["restaurants"])

	_, err := p.DbConnection.Exec(query, r.Name, r.Address, r.Latitude, r.Longitude, r.PhoneNumber, r.IsOpen, r.LogoURL, r.Type, r.ID)

	return err
}

func (p *PGSQLStorage) DeleteRestaurant(id int) error {

	query := fmt.Sprintf(`DELETE FROM %s WHERE id=$1`, p.Tables["restaurants"])

	_, err := p.DbConnection.Exec(query, id)

	return err
}

func (p *PGSQLStorage) GetRestaurantByIDWithMenus(id int) (*resources.Restaurant, error) {
	var (
		r          resources.Restaurant
		err        error
		categories []*resources.MenuCategory
		items      []*resources.MenuItem
	)

	query := fmt.Sprintf(`
		SELECT id, owner_id, name, address, latitude, longitude, phone_number, is_open, created_at, type
		FROM %s WHERE id=$1
	`, p.Tables["restaurants"])

	if err = p.DbConnection.QueryRow(query, id).Scan(
		&r.ID,
		&r.OwnerID,
		&r.Name,
		&r.Address,
		&r.Latitude,
		&r.Longitude,
		&r.PhoneNumber,
		&r.IsOpen,
		&r.CreatedAt,
		&r.Type,
	); err != nil {
		return nil, err
	}

	if categories, err = p.GetMenuCategoriesByRestaurant(r.ID); err != nil {
		return nil, err
	}

	for _, c := range categories {
		if items, err = p.GetMenuItemsByCategory(c.ID); err != nil {
			if errors.Is(err, sql.ErrNoRows) {
				c.Items = []*resources.MenuItem{}
			} else {
				return nil, err
			}
		} else {
			c.Items = items
		}
	}

	r.Categories = categories

	return &r, nil
}

func (p *PGSQLStorage) GetAllRestaurants() ([]*resources.Restaurant, error) {

	var (
		err         error
		rows        *sql.Rows
		restaurants []*resources.Restaurant
	)

	query := fmt.Sprintf(`SELECT id, owner_id, name, address, latitude, longitude, phone_number, is_open, created_at, type
	                      FROM %s ORDER BY created_at DESC`, p.Tables["restaurants"])

	if rows, err = p.DbConnection.Query(query); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var r resources.Restaurant
		if err = rows.Scan(&r.ID, &r.OwnerID, &r.Name, &r.Address, &r.Latitude,
			&r.Longitude, &r.PhoneNumber, &r.IsOpen, &r.CreatedAt, &r.Type); err != nil {
			return nil, err
		}

		restaurants = append(restaurants, &r)
	}

	if err = rows.Err(); err != nil {
		return nil, err
	}

	return restaurants, nil
}

func (p *PGSQLStorage) GetAllRestaurantswithMenus() ([]*resources.Restaurant, error) {

	var (
		restaurants []*resources.Restaurant
		categories  []*resources.MenuCategory
		items       []*resources.MenuItem
		err         error
		rows        *sql.Rows
	)

	query := fmt.Sprintf(`SELECT id, owner_id, name, address, latitude, longitude, phone_number, is_open, created_at, type
	                      FROM %s ORDER BY created_at DESC`, p.Tables["restaurants"])

	if rows, err = p.DbConnection.Query(query); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var r resources.Restaurant

		if err = rows.Scan(&r.ID, &r.OwnerID, &r.Name, &r.Address, &r.Latitude,
			&r.Longitude, &r.PhoneNumber, &r.IsOpen, &r.CreatedAt, &r.Type); err != nil {
			return nil, err
		}

		if categories, err = p.GetMenuCategoriesByRestaurant(r.ID); err != nil {
			return nil, err
		}

		for _, c := range categories {
			if items, err = p.GetMenuItemsByCategory(c.ID); err != nil {
				return nil, err
			}
			c.Items = items
		}

		r.Categories = categories
		restaurants = append(restaurants, &r)
	}

	if err = rows.Err(); err != nil {
		return nil, err
	}

	return restaurants, nil
}
