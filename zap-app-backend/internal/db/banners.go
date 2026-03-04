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

func (p *PGSQLStorage) GetActiveBanners(limit int) ([]*resources.Banner, error) {
	var (
		banners []*resources.Banner
		rows    *sql.Rows
		err     error
	)

	query := fmt.Sprintf("SELECT id, image_url, link_url, is_active, sort_order,"+
		"created_at FROM %s WHERE is_active = true ORDER BY sort_order ASC, created_at DESC LIMIT $1", p.Tables["banners"])

	if rows, err = p.DbConnection.Query(query, limit); err != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var (
			b       = &resources.Banner{}
			linkURL sql.NullString
		)

		if err = rows.Scan(&b.ID, &b.ImageURL, &linkURL, &b.IsActive, &b.SortOrder, &b.CreatedAt); err != nil {
			return nil, err
		}

		if linkURL.Valid {
			b.LinkURL = linkURL.String
		}

		banners = append(banners, b)
	}

	if banners == nil {
		banners = []*resources.Banner{}
	}

	return banners, rows.Err()
}
