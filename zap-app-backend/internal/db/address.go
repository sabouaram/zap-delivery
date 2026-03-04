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

func (p *PGSQLStorage) CreateAddress(a *resources.Address) (int, error) {
	var id int

	query := fmt.Sprintf(`INSERT INTO %s (account_id, label, address, latitude, 
	longitude, is_primary) VALUES ($1,$2,$3,$4,$5,$6) RETURNING id`, p.Tables["addresses"])

	err := p.DbConnection.QueryRow(query, a.AccountID, a.Label, a.Address, a.Latitude, a.Longitude, a.IsPrimary).Scan(&id)

	return id, err
}

func (p *PGSQLStorage) GetAddressesByAccount(accountID int) ([]*resources.Address, error) {
	var (
		addrs []*resources.Address
		rows  *sql.Rows
		err   error
	)

	query := fmt.Sprintf(`SELECT id, account_id, label, address, latitude, 
	longitude, is_primary, created_at FROM %s WHERE account_id=$1 ORDER 
	BY is_primary DESC, created_at DESC`, p.Tables["addresses"])

	if rows, err = p.DbConnection.Query(query, accountID); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		a := &resources.Address{}

		if err = rows.Scan(&a.ID, &a.AccountID, &a.Label, &a.Address,
			&a.Latitude, &a.Longitude, &a.IsPrimary, &a.CreatedAt); err != nil {
			return nil, err
		}

		addrs = append(addrs, a)
	}

	return addrs, rows.Err()
}

func (p *PGSQLStorage) GetAddressByID(id int) (*resources.Address, error) {
	var a = &resources.Address{}

	query := fmt.Sprintf(`SELECT id, account_id, label, address, 
	latitude, longitude, is_primary, created_at  FROM %s WHERE id=$1`, p.Tables["addresses"])

	err := p.DbConnection.QueryRow(query, id).Scan(&a.ID, &a.AccountID, &a.Label,
		&a.Address, &a.Latitude, &a.Longitude, &a.IsPrimary, &a.CreatedAt)

	return a, err
}

func (p *PGSQLStorage) UpdateAddress(a *resources.Address) error {
	query := fmt.Sprintf(`UPDATE %s SET label=$1, address=$2, latitude=$3, 
	longitude=$4, is_primary=$5 WHERE id=$6`, p.Tables["addresses"])

	_, err := p.DbConnection.Exec(query, a.Label, a.Address, a.Latitude, a.Longitude, a.IsPrimary, a.ID)

	return err
}

func (p *PGSQLStorage) DeleteAddress(id int) error {
	query := fmt.Sprintf(`DELETE FROM %s WHERE id=$1`, p.Tables["addresses"])

	_, err := p.DbConnection.Exec(query, id)

	return err
}
