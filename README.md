# Esports Database

MySQL database for competitive esports, plus the topology required to meet explicit read/write and latency targets.

This repo is **database and scale infrastructure first**. There is no production application. A minimal Go harness (`benchmarks/bench-app/`) exists so **k6** can exercise the Redis cache-aside path. An optional demo UI may live under `frontend/` and must only speak HTTP to that harness — see below.

**Docker sandboxes the scaling topology (the shape)** — one writer, N readers, a proxy, a cache — so that graph can be run and inspected locally without AWS. It is not a production database and it is not how the QPS targets are proven.

**Terraform** is that same shape sized for AWS at two capacity tiers. **sysbench** proves the MySQL + proxy tier. **k6 → bench-app** proves the cache-assisted latency tier.

## Service objectives

| Metric | Short-term | Long-term |
|---|---|---|
| Reads / sec | 10,000 | 100,000 |
| Writes / sec | 1,000 | 10,000 |
| Average latency | < 25 ms | < 10 ms |
| P95 latency | < 40 ms | < 25 ms |
| Concurrent users | 1,000 | 10,000 |

Read:write ratio is 10:1 at both tiers. Short-term is long-term ÷ 10 on throughput, +15 ms on both latency budgets, and 1,000 concurrent users.

These numbers are **SLOs** (service level objectives): published numeric gates, not aspirations. A tier passes only when a named load client holds them for a sustained run. See `benchmarks/`.

Schema (`sql/esports_schema.sql`), indexes, replica count, the proxy, and Redis exist to hit them. Redis is a **read accelerator** (hot keys: standings, scoreboards, form, season averages). It does not scale writes. Writes still go to the MySQL primary; the write path deletes the affected keys.

## Proving the SLOs — two load clients, two claims

sysbench speaks SQL only. It cannot check Redis first. The latency SLOs assume cache-aside, so one tool cannot prove both halves.

| Claim | Client | Path | What it may pass |
|---|---|---|---|
| DB + proxy capacity | **sysbench** | SQL → ProxySQL → primary / replicas | Raw read/write QPS and concurrent connections. **Not** required to beat 10 ms / 25 ms. |
| Cache-assisted latency | **k6** → **Go bench-app** | HTTP → Redis hit, or miss → ProxySQL → replica; writes → primary then `DEL` keys | Average / P95 latency and the 10:1 mix with hot keys in front |

Rules:

- sysbench never talks to Redis.
- k6 never talks SQL. It only hits bench-app over HTTP.
- bench-app is a Go cache-aside harness (five read routes, one write route — see `benchmarks/bench-app/`). It is not a product API. In production this process is the API; k6 stands in for clients (a standings window, etc.).

```
   k6  ──HTTP──►  bench-app ──► Redis          (hit: latency SLO path)
                      │
                      └── miss / write ──► ProxySQL ──► replicas / primary

   sysbench ──SQL─────────────────────────► ProxySQL ──► replicas / primary
```

### What happens on one request

k6 sends HTTP. bench-app talks Redis and MySQL. k6 gets an HTTP **response** on the same connection. ProxySQL never touches Redis. MySQL never touches Redis.

**Cache hit** (hot path; this is how average &lt; 10 ms is supposed to happen):

1. k6 → HTTP `GET /tournaments/7/standings`
2. bench-app → Redis `GET tournament:7:standings` (found)
3. bench-app → HTTP `200` + body back to k6

No ProxySQL, no replica.

**Cache miss:**

1. k6 → HTTP `GET /tournaments/7/standings`
2. bench-app → Redis `GET tournament:7:standings` (empty)
3. bench-app → ProxySQL → replica `SELECT` `TOURNAMENT_TEAM` joined to `TEAM` for that tournament
4. bench-app → Redis `SET tournament:7:standings` (so the next GET hits)
5. bench-app → HTTP `200` + body back to k6

**Write:**

1. k6 → HTTP `POST /matches`
2. bench-app → ProxySQL → primary `INSERT` into `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (plus the matching game-specific extension when applicable), and `TEAM_MATCH_STATS`
3. bench-app → Redis `DEL` the affected keys (standings, scoreboard, form, …)
4. bench-app → HTTP `201` back to k6

The next standings GET is a miss, then a hit. sysbench never takes these paths; it only sends SQL to ProxySQL.

## Scaling shape

Same components in Docker and in AWS. Only instance size, replica count, and cache width change.

```
                    ┌─────────────────┐
                    │ ProxySQL        │  read/write split
                    │                 │  + connection pooling
                    └────────┬────────┘
                             │
              writes         │          reads
                 ┌───────────┴───────────┐
                 ▼                       ▼
         ┌──────────────┐        ┌──────────────┐
         │ MySQL        │───────►│ MySQL        │
         │ primary      │ binlog │ replicas     │
         └──────────────┘        └──────────────┘

         ┌──────────────┐
         │ Redis        │  read accelerator (hot keys)
         │              │  bench-app hits this first;
         │              │  sysbench never does
         └──────────────┘
```

Load-client wiring is in “Proving the SLOs” above. On a bench-app write: insert on the primary, then `DEL` the hot keys.

- **Primary:** all writes.
- **Replicas:** scale reads. Replica count is the main horizontal lever. Kept in sync via binlog replication (asynchronous — replicas are eventually, not strictly, consistent).
- **Proxy (ProxySQL):** MySQL-aware connection pooling and query routing (writes → primary, reads → replicas). Not a load balancer — see `docker/README.md` / the project writeup. Same tool in Docker and AWS (self-hosted). RDS Proxy pools connections but does not split read/write, so it is not a substitute.
- **Cache (Redis):** read accelerator for hot keys. Misses fall through to replicas. Writes still hit MySQL; Redis is updated only by invalidation + TTL.

### Cache invalidation strategy

Two mechanisms, deliberately layered:

- **Write invalidation (fast path):** on a write to the primary, the write path explicitly deletes the affected cache key(s). Corrects the cache immediately — no waiting.
- **TTL (backstop):** every cached key also expires on its own after a fixed window, independent of invalidation. This covers writes that bypass the invalidation path entirely (seed scripts, ad-hoc SQL, future batch jobs) and the dual-write gap — the MySQL write and the Redis delete are two separate network calls, not one atomic operation, so the delete can fail or be delayed even when the write succeeds.

TTL length is chosen per data type based on read frequency vs. change frequency (e.g. standings: read constantly, changes rarely → longer TTL; live in-progress match stats: changes constantly → shorter TTL or invalidation-only). Specific TTL values are set when `benchmarks/bench-app/` is implemented, not fixed in this spec.

Redis's single-threaded command execution means invalidation deletes and concurrent reads never race or corrupt state — commands are simply processed in arrival order. At long-term scale (100k reads/sec + 10k writes/sec ≈ 110k ops/sec total against Redis), this is well within a single instance's typical throughput headroom, so invalidation traffic is not expected to contend with read traffic.

| Role | Docker (sandbox) | AWS (Terraform) |
|---|---|---|
| Primary | `mysql-primary` | RDS MySQL Multi-AZ writer |
| Replicas | `mysql-replica-N` | RDS MySQL read replicas |
| Proxy | ProxySQL | ProxySQL (self-hosted on EC2) |
| Cache | Redis | ElastiCache Redis |

## Directory map

| Path | Purpose |
|---|---|
| `sql/` | Schema, indexes, seed data. Reads are queries on those tables, not views |
| `docker/` | Sandbox of the scaling shape (local containers) |
| `terraform/` | AWS topology at short-term and long-term capacity |
| `terraform/short-term/` | 10k / 1k QPS tier |
| `terraform/long-term/` | 100k / 10k QPS tier |
| `benchmarks/` | How the two SLO claims are proven |
| `benchmarks/sysbench/` | sysbench → ProxySQL (DB + proxy tier, no Redis) |
| `benchmarks/bench-app/` | Go cache-aside harness + k6 scripts (cache latency tier) |
| `frontend/` | Optional demo UI; HTTP client of bench-app routes only |

Each directory has a spec README. Implementation comes later.

## Assumptions

1. **Engine:** MySQL 8, InnoDB, `utf8mb4`. Database name: **`esports_db`**.
2. **Game model:** three titles — VALORANT, Rainbow Six Siege, Counter-Strike 2 — as in `sql/esports_schema.sql`. Player stats are **map-grained** (`PLAYER_MAP_STATS` + game-specific 1:1 tables). Team aggregates stay at match grain (`TEAM_MATCH_STATS`). Matches relate to teams via `MATCH_TEAM`.
3. **Cache is in scope as a read accelerator.** Average < 10 ms at 100k reads/s is not a MySQL-only target. Redis does not increase write QPS.
4. **Docker sandboxes the shape.** Same arrows as AWS (writer, replicas, proxy, cache) at laptop size. It will not hit long-term QPS. Terraform describes the production-sized version; applying long-term Terraform will cost real money.
5. **No Kubernetes, ECS, or production app servers.** `benchmarks/bench-app/` is a Go harness so k6 can hit Redis. The load clients are **sysbench** (SQL) and **k6** (HTTP). Ad-hoc SQL is for debugging only.

## Open items

- Whether Terraform will ever be applied to a real AWS account, or stay as an infrastructure spec.
- Specific TTL values per cached entity (standings, scoreboards, form, season averages) — set during `benchmarks/bench-app/` implementation.

## Current Project Status

The database schema, synthetic seed data, Docker sandbox, Terraform
configurations, Go benchmark harness, k6 scripts, and sysbench scripts
have been implemented.

The database is currently populated with deterministic mock esports data
generated by `generate_mock_data.py`. Reads operate directly on the
normalized database tables without requiring `views.sql`.

GRID API access is still pending. If access is granted, GRID data may be
used to supplement or replace the synthetic dataset.

Current work is focused on validating database relationships, testing
queries, integrating project components, and evaluating database
performance against the project's defined performance targets.
