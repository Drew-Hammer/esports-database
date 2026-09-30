package cache

import (
	"context"
	"time"

	"github.com/redis/go-redis/v9"
)

const (
	StandingsTTL  = 5 * time.Minute
	SeasonTTL     = 5 * time.Minute
	ScoreboardTTL = 30 * time.Second
	FormTTL       = 30 * time.Second
	FormLimit     = 5
)

type Aside struct {
	rdb *redis.Client
}

func New(addr string) *Aside {
	return &Aside{rdb: redis.NewClient(&redis.Options{Addr: addr})}
}

func (a *Aside) Ping(ctx context.Context) error {
	return a.rdb.Ping(ctx).Err()
}

func (a *Aside) GetOrLoad(ctx context.Context, key string, ttl time.Duration, load func(context.Context) ([]byte, error)) (body []byte, hit bool, err error) {
	body, err = a.rdb.Get(ctx, key).Bytes()
	if err == nil {
		return body, true, nil
	}
	if err != redis.Nil {
		return nil, false, err
	}
	body, err = load(ctx)
	if err != nil {
		return nil, false, err
	}
	if err := a.rdb.Set(ctx, key, body, ttl).Err(); err != nil {
		return nil, false, err
	}
	return body, false, nil
}

func (a *Aside) Del(ctx context.Context, keys ...string) error {
	if len(keys) == 0 {
		return nil
	}
	return a.rdb.Del(ctx, keys...).Err()
}
