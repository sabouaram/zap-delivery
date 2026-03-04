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

func (p *PGSQLStorage) CreateMenuItem(i *resources.MenuItem) (int, error) {
	var id int

	query := fmt.Sprintf(`INSERT INTO %s (category_id, name, description, price, is_available, image_url) 
	                      VALUES ($1, $2, $3, $4, $5, $6) RETURNING id`, p.Tables["menu_items"])

	err := p.DbConnection.QueryRow(query, i.CategoryID, i.Name, i.Description,
		i.Price, i.IsAvailable, i.ImageUrl).Scan(&id)

	return id, err
}

func (p *PGSQLStorage) UpdateMenuItem(i *resources.MenuItem) error {
	query := fmt.Sprintf(`UPDATE %s SET name=$1, description=$2, price=$3, 
	is_available=$4, image_url=$5 WHERE id=$6`, p.Tables["menu_items"])

	_, err := p.DbConnection.Exec(query, i.Name, i.Description, i.Price, i.IsAvailable, i.ImageUrl, i.ID)

	return err
}

func (p *PGSQLStorage) DeleteMenuItem(itemID int) error {
	query := fmt.Sprintf(`DELETE FROM %s WHERE id=$1`, p.Tables["menu_items"])

	_, err := p.DbConnection.Exec(query, itemID)

	return err
}

func (p *PGSQLStorage) GetMenuItemsByCategory(categoryID int) ([]*resources.MenuItem, error) {

	var (
		items []*resources.MenuItem
		rows  *sql.Rows
		err   error
	)

	query := fmt.Sprintf(`
		SELECT id, category_id, name, description, price, is_available, image_url
		FROM %s WHERE category_id=$1
	`, p.Tables["menu_items"])

	if rows, err = p.DbConnection.Query(query, categoryID); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var i resources.MenuItem
		if err = rows.Scan(
			&i.ID,
			&i.CategoryID,
			&i.Name,
			&i.Description,
			&i.Price,
			&i.IsAvailable,
			&i.ImageUrl,
		); err != nil {
			return nil, err
		}
		items = append(items, &i)
	}

	if err = rows.Err(); err != nil {
		return nil, err
	}

	if len(items) == 0 {
		return []*resources.MenuItem{}, nil
	}

	return items, nil
}

func (p *PGSQLStorage) GetMenuItemByID(itemID int) (*resources.MenuItem, error) {
	var a = &resources.MenuItem{}

	query := fmt.Sprintf(`
		SELECT id, category_id, name, description, price, is_available, image_url
		FROM %s WHERE id=$1
	`, p.Tables["menu_items"])

	err := p.DbConnection.QueryRow(query, itemID).Scan(&a.ID, &a.CategoryID,
		&a.Name, &a.Description, &a.Price, &a.IsAvailable,
		&a.ImageUrl)

	return a, err
}
