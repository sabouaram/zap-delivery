//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"fmt"

	"github.com/sabouaram/zap-app/resources"
)

func (p *PGSQLStorage) CreateAccount(a *resources.Account) (int, error) {
	var (
		id    int
		query string
		err   error
	)

	query = fmt.Sprintf(`INSERT INTO %s (type, full_name, phone_number, latitude, longitude, signin_type, confirmed) 
	VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id`, p.Tables["accounts"])

	err = p.DbConnection.QueryRow(query, a.Type, a.FullName, a.PhoneNumber, a.Latitude, a.Longitude, a.SigninType,
		a.Confirmed).Scan(&id)

	return id, err
}

func (p *PGSQLStorage) GetAccountByID(id int) (*resources.Account, error) {
	var (
		a     = &resources.Account{}
		query string
		err   error
	)

	query = fmt.Sprintf(`SELECT id, type, full_name, phone_number, latitude, longitude, 
	confirmed, signin_type ,created_at, attempts FROM %s WHERE id=$1`, p.Tables["accounts"])
	err = p.DbConnection.QueryRow(query, id).Scan(&a.ID, &a.Type, &a.FullName, &a.PhoneNumber,
		&a.Latitude, &a.Longitude, &a.Confirmed, &a.SigninType, &a.CreatedAt, &a.Attempts)

	return a, err
}

func (p *PGSQLStorage) GetAccountByPhoneNumber(number string, typ string) (*resources.Account, error) {
	a := &resources.Account{}

	query := fmt.Sprintf(`
		SELECT id, type, phone_number, full_name, latitude, longitude, confirmed, signin_type, created_at, attempts
		FROM %s
		WHERE phone_number = $1 AND type = $2
	`, p.Tables["accounts"])

	err := p.DbConnection.QueryRow(query, number, typ).Scan(
		&a.ID,
		&a.Type,
		&a.PhoneNumber,
		&a.FullName,
		&a.Latitude,
		&a.Longitude,
		&a.Confirmed,
		&a.SigninType,
		&a.CreatedAt,
		&a.Attempts,
	)

	return a, err
}

func (p *PGSQLStorage) UpdateAccount(a *resources.Account) error {
	query := fmt.Sprintf(`UPDATE %s SET type=$1, full_name=$2, phone_number=$3, 
	latitude=$4, longitude=$5, confirmed=$6, signin_type=$7 WHERE id=$8`, p.Tables["accounts"])

	_, err := p.DbConnection.Exec(query, a.Type, a.FullName, a.PhoneNumber, a.Latitude,
		a.Longitude, a.Confirmed, a.SigninType,
		a.ID)

	return err
}

func (p *PGSQLStorage) UpdateAccountAttempts(id int, attempts int) error {
	query := fmt.Sprintf(`UPDATE %s SET attempts=$1 WHERE id=$2`, p.Tables["accounts"])

	_, err := p.DbConnection.Exec(query, attempts, id)

	return err
}

func (p *PGSQLStorage) DeleteAccount(id int) error {
	query := fmt.Sprintf(`DELETE FROM %s WHERE id=$1`, p.Tables["accounts"])

	_, err := p.DbConnection.Exec(query, id)

	return err
}

func (p *PGSQLStorage) GetAccountActivationCode(id int) (code string, err error) {
	var (
		query string
	)

	query = fmt.Sprintf(`SELECT activation_code FROM %s WHERE id=$1`, p.Tables["accounts"])

	err = p.DbConnection.QueryRow(query, id).Scan(&code)

	return code, err
}

func (p *PGSQLStorage) UpdateAccountActivationCode(code string, id int) error {
	query := fmt.Sprintf(`UPDATE %s SET activation_code = $1 where id=$2`, p.Tables["accounts"])

	_, err := p.DbConnection.Exec(query, code, id)

	return err

}
