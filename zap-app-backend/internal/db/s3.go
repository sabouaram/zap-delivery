//   _____   _    ____   //
//  |__  /  / \  |  _ \  //
//    / /  / _ \ | |_) | //
//   / /_ / ___ \|  __/  //
//  /____/_/   \_\_|    //

package db

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"net/url"

	"github.com/minio/minio-go/v7"
	"github.com/minio/minio-go/v7/pkg/credentials"
	"github.com/spf13/viper"
	"go.uber.org/zap"
)

type MinioClient struct {
	client *minio.Client
	logger *zap.Logger
	cfg    *viper.Viper
	scheme string
	host   string
	region string
}

func NewMinioClient(cfg *viper.Viper, logger *zap.Logger) (*MinioClient, error) {
	var (
		parsed       *url.URL
		err          error
		scheme, host string
	)

	if cfg == nil || logger == nil {
		return nil, errors.New("S3 client error: config &/ logger instances are nil")
	}

	endpoint := cfg.GetString("minio.endpoint")
	accessKey := cfg.GetString("minio.access-key")
	secretKey := cfg.GetString("minio.secret-key")
	region := cfg.GetString("minio.region")

	if parsed, err = url.Parse(endpoint); err != nil {
		return nil, fmt.Errorf("failed to parse minio endpoint %q: %w", endpoint, err)
	}

	scheme = parsed.Scheme
	host = parsed.Host

	if scheme == "" {
		scheme = "http"
		host = endpoint
	}

	secure := scheme == "https"

	client, err := minio.New(host, &minio.Options{
		Creds:  credentials.NewStaticV4(accessKey, secretKey, ""),
		Secure: secure,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to create MinIO client: %w", err)
	}

	return &MinioClient{
		client: client,
		logger: logger,
		cfg:    cfg,
		scheme: scheme,
		host:   host,
		region: region,
	}, nil
}

func getBucketName(userID int) string {
	return fmt.Sprintf("zap-app-bucket-%d", userID)
}

func (s *MinioClient) objectURL(bucket, key string) string {
	return fmt.Sprintf("%s://%s/%s/%s", s.scheme, s.host, bucket, key)
}

func (s *MinioClient) CreateBucket(userID int, ctx context.Context) (err error) {
	bucketName := getBucketName(userID)

	if err = s.client.MakeBucket(ctx, bucketName, minio.MakeBucketOptions{
		Region: s.region,
	}); err != nil {
		exists, bucketErr := s.client.BucketExists(ctx, bucketName)
		if bucketErr == nil && exists {
			s.logger.Info("Bucket already exists", zap.String("bucket", bucketName))
		} else {
			return fmt.Errorf("failed to create bucket: %w", err)
		}
	}
	policy := fmt.Sprintf(`{
		"Version": "2012-10-17",
		"Statement": [
			{
				"Effect": "Allow",
				"Principal": "*",
				"Action": ["s3:GetObject"],
				"Resource": ["arn:aws:s3:::%s/*"]
			}
		]
	}`, bucketName)

	if err = s.client.SetBucketPolicy(ctx, bucketName, policy); err != nil {
		return fmt.Errorf("failed to apply bucket policy: %w", err)
	}

	s.logger.Info("MinIO bucket created with public-read policy", zap.String("bucket", bucketName))
	return nil
}

func (s *MinioClient) CheckBucket(userID int, ctx context.Context) (buckName string, err error) {
	var exists bool

	buckName = getBucketName(userID)

	if exists, err = s.client.BucketExists(ctx, buckName); err != nil {
		return "", fmt.Errorf("failed to check bucket: %w", err)
	}

	if !exists {
		return "", errors.New("bucket does not exist")
	}

	return buckName, nil
}

func (s *MinioClient) DeleteBucket(userID int, ctx context.Context) error {
	bucketName := getBucketName(userID)

	if err := s.client.RemoveBucket(ctx, bucketName); err != nil {
		return fmt.Errorf("failed to delete bucket: %w", err)
	}

	s.logger.Info("Bucket deleted successfully", zap.String("bucket", bucketName))
	return nil
}

func (s *MinioClient) Update(userID int, key string, content []byte, ctx context.Context) (string, error) {
	bucketName := getBucketName(userID)

	if _, err := s.client.PutObject(ctx, bucketName, key, bytes.NewReader(content), int64(len(content)), minio.PutObjectOptions{
		ContentType: "application/octet-stream",
	}); err != nil {
		return "", fmt.Errorf("failed to upsert object: %w", err)
	}

	url := s.objectURL(bucketName, key)
	s.logger.Info("Object upserted",
		zap.String("bucket", bucketName),
		zap.String("key", key),
		zap.String("url", url),
	)

	return url, nil
}
