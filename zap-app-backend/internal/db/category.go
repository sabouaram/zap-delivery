//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"database/sql"
	"fmt"

	"github.com/sabouaram/zap-app/resources"
)

func (p *PGSQLStorage) CreateMenuCategory(c *resources.MenuCategory) (int, error) {

	var id int

	query := fmt.Sprintf(`INSERT INTO %s (restaurant_id, name) VALUES ($1, $2) RETURNING id`, p.Tables["menu_categories"])

	err := p.DbConnection.QueryRow(query, c.RestaurantID, c.Name).Scan(&id)

	return id, err
}

func (p *PGSQLStorage) GetMenuCategoriesByRestaurant(restaurantID int) ([]*resources.MenuCategory, error) {

	var (
		err        error
		rows       *sql.Rows
		categories []*resources.MenuCategory
	)

	query := fmt.Sprintf(`SELECT id, restaurant_id ,name FROM %s WHERE restaurant_id=$1`, p.Tables["menu_categories"])

	if rows, err = p.DbConnection.Query(query, restaurantID); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var c resources.MenuCategory

		if err = rows.Scan(&c.ID, &c.RestaurantID, &c.Name); err != nil {
			return nil, err
		}

		categories = append(categories, &c)
	}

	return categories, rows.Err()
}

func (p *PGSQLStorage) DeleteMenuCategory(categoryID int) error {

	var (
		tx  *sql.Tx
		err error
	)

	if tx, err = p.DbConnection.Begin(); err != nil {
		return err
	}

	defer func() {
		if err != nil {
			tx.Rollback()
		}
	}()

	if _, err = tx.Exec(fmt.Sprintf(`DELETE FROM %s WHERE category_id=$1`,
		p.Tables["menu_items"]), categoryID); err != nil {
		return err
	}

	if _, err = tx.Exec(fmt.Sprintf(`DELETE FROM %s WHERE id=$1`,
		p.Tables["menu_categories"]), categoryID); err != nil {
		return err
	}

	if err = tx.Commit(); err != nil {
		return err
	}

	return nil
}

func (p *PGSQLStorage) DeleteMenuByRestaurant(restaurantID int) error {

	var (
		tx          *sql.Tx
		rows        *sql.Rows
		categoryIDs []int
		err         error
	)

	if tx, err = p.DbConnection.Begin(); err != nil {
		return err
	}

	defer func() {
		if err != nil {
			tx.Rollback()
		}
	}()

	if rows, err = tx.Query(fmt.Sprintf(`SELECT id FROM %s WHERE restaurant_id=$1`,
		p.Tables["menu_categories"]), restaurantID); err != nil {
		return err
	}

	defer rows.Close()

	for rows.Next() {
		var id int

		if err = rows.Scan(&id); err != nil {
			return err
		}

		categoryIDs = append(categoryIDs, id)
	}

	for _, categoryID := range categoryIDs {
		if _, err = tx.Exec(fmt.Sprintf(`DELETE FROM %s WHERE category_id=$1`,
			p.Tables["menu_items"]), categoryID); err != nil {
			return err
		}
	}

	if _, err = tx.Exec(fmt.Sprintf(`DELETE FROM %s WHERE restaurant_id=$1`,
		p.Tables["menu_categories"]), restaurantID); err != nil {
		return err
	}

	if err = tx.Commit(); err != nil {
		return err
	}

	return nil
}
