//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"database/sql"
	"fmt"
)

func (p *PGSQLStorage) GetFCMTokenByAccountID(accountID int) (string, error) {
	var token string

	query := fmt.Sprintf("SELECT fcm_token FROM %s WHERE account_id=$1 LIMIT 1", p.Tables["fcm"])

	err := p.DbConnection.QueryRow(query, accountID).Scan(&token)

	return token, err
}

func (p *PGSQLStorage) SaveOrUpdateFCMToken(accountID int, token string) error {
	var (
		tx  *sql.Tx
		err error
	)

	if tx, err = p.DbConnection.Begin(); err != nil {
		return err
	}

	defer tx.Rollback()

	deleteQuery := fmt.Sprintf(
		"DELETE FROM %s WHERE account_id = $1",
		p.Tables["fcm"],
	)

	if _, err = tx.Exec(deleteQuery, accountID); err != nil {
		return err
	}

	insertQuery := fmt.Sprintf(
		"INSERT INTO %s (account_id, fcm_token) VALUES ($1, $2)",
		p.Tables["fcm"],
	)

	if _, err = tx.Exec(insertQuery, accountID, token); err != nil {
		return err
	}

	return tx.Commit()
}

func (p *PGSQLStorage) DeleteFCM(accountID int) error {
	query := fmt.Sprintf("DELETE FROM %s WHERE account_id=$1", p.Tables["fcm"])

	_, err := p.DbConnection.Exec(query, accountID)

	return err
}
