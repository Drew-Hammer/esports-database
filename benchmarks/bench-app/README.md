# benchmarks/bench-app/

Cache latency tier. A small **Go** harness implements cache-aside. **k6** generates HTTP requests at it.

k6 never opens a SQL connection. The harness is the only process that talks to both Redis and ProxySQL.

This claim: hot-key reads with Redis in front meet the average / P95 SLOs. Redis is a **read accelerator**. Writes still go to MySQL; the harness then `DEL`s the affected keys.

## Why a harness exists

sysbench cannot do `GET key` then `SELECT` on miss. Without this process, Redis is in the Docker graph but not in any measured request path.

This is not a product API. Five read routes, one write route, no auth, no HTML.

Go so the harness itself is unlikely to be the thing that fails 100k simple cache-hit GETs. Python/Node would become the bottleneck before Redis or MySQL.

## Request path

```
k6  --HTTP-->  bench-app (Go)
                  |-- GET Redis --> hit --> 200
                  |-- miss --> ProxySQL --> replica --> SET Redis --> 200
                  |-- POST write --> ProxySQL --> primary --> DEL keys --> 201
```

## Files

| File | Status | Contents |
|---|---|---|
| `cmd/bench-app/main.go` | **exists** | HTTP server, Redis client, MySQL client via ProxySQL |
| `internal/cache/` | **exists** | cache-aside + TTL + invalidation |
| `internal/store/` | **exists** | table queries and match insert |
| `k6/mix.js` | **exists** | Weighted mix (same table as `../README.md`) |
| `k6/run_sandbox.sh` | **exists** | 20 events/s, 5 VUs, 30 seconds — shape check only |
| `k6/run_short_term.sh` | **exists** | 20k events/s, 1,000 VUs, avg < 25 ms, P95 < 40 ms, hit rate > 80% |
| `k6/run_long_term.sh` | **exists** | 200k events/s, 10,000 VUs, avg < 10 ms, P95 < 25 ms, hit rate > 80% |

Run against the Docker sandbox (ProxySQL `:6033`, Redis `:6379`):

```bash
cd benchmarks/bench-app
go run ./cmd/bench-app
```

Listens on `:8080`. Override with `HTTP_ADDR`, `MYSQL_DSN`, or `REDIS_ADDR`. `REDIS_PASSWORD` is empty on Docker. Set `REDIS_CLUSTER=1` when the address is an ElastiCache cluster-mode endpoint.

Cacheable responses set `X-Cache: HIT` or `MISS`. The date filter sets `BYPASS` and is left out of the hit-rate gate. Start the harness, then:

```bash
cd benchmarks/bench-app/k6
./run_sandbox.sh
```

## Routes

| Method | Path | Cache | Miss / write source |
|---|---|---|---|
| GET | `/matches/{id}/scoreboard` | `match:{id}:scoreboard` | `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` |
| GET | `/tournaments/{id}/standings` | `tournament:{id}:standings` | `TOURNAMENT_TEAM` joined to `TEAM` |
| GET | `/players/{id}/season/{sid}` | `player:{id}:season:{sid}` | `PLAYER_MAP_STATS` for that season |
| GET | `/teams/{id}/form` | `team:{id}:form` | `MATCH_TEAM` joined to `` `MATCH` `` |
| GET | `/tournaments/{id}/matches?from=&to=` | none (forced miss) | `` `MATCH` `` by `tournament_id` + `match_date` |
| POST | `/matches` | write + `DEL` related keys | inserts `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (+ game extension), `TEAM_MATCH_STATS` |

## k6

k6 is the only official generator for this tier. It owns average, P95, VUs, and the weighted mix. Do not substitute wrk, Apache Bench, or a loop inside the Go process — those hide client-side percentiles or cannot express the mix.

## What this run is allowed to claim

- Average / P95 latency from the root SLO table
- Cache hit rate on the hot keys
- Write invalidation (next read after POST is a miss, then a hit)

What it must **not** claim: raw MySQL capacity with Redis removed. That is `../sysbench/`.
