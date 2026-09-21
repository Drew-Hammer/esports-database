# benchmarks/

Two SLO claims, two clients. Schema and Terraform do not count as a pass until the matching client says so.

| Claim | Directory | Client | Speaks | Redis |
|---|---|---|---|---|
| DB + proxy capacity | `sysbench/` | sysbench | MySQL protocol | never |
| Cache-assisted latency | `bench-app/` | k6 → Go harness | HTTP | yes (cache-aside) |

sysbench cannot prove the latency SLOs. Those numbers assume a cache hit path that sysbench cannot take. k6 cannot prove raw MySQL capacity. It never opens a SQL connection.

Docker is a sandbox of the shape. Official pass/fail is against Terraform-sized AWS when that environment is applied. A sandbox run only shows that each client can connect and that traffic routes correctly.

## Targets

Same table as the root README.

| Tier | Read/s | Write/s | Avg | P95 | Concurrent |
|---|---|---|---|---|---|
| Short-term | 10,000 | 1,000 | < 25 ms | < 40 ms | 1,000 |
| Long-term | 100,000 | 10,000 | < 10 ms | < 25 ms | 10,000 |

Which client owns which number:

- **Throughput + concurrency (DB tier):** sysbench against ProxySQL. Latency on this path is diagnostic, not the 10 ms / 25 ms gate.
- **Average / P95 latency (cache tier):** k6 against bench-app. This is the only path allowed to claim those latency SLOs.
- **10:1 read/write mix:** both clients use the same weights (see below).

Latency is measured at the **client** (sysbench or k6), end to end, not as MySQL `query_time` alone.

## Shared traffic mix

Operations map onto `sql/esports_schema.sql` (and planned views in `sql/views.sql`).

| Weight | Operation | Backing tables / view | Cached in bench-app |
|---|---|---|---|
| 40% | Match scoreboard by `match_id` | `v_match_scoreboard` ← `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (+ game extension) | yes |
| 20% | Tournament standings | `v_tournament_standings` ← `TOURNAMENT_TEAM.placement` | yes |
| 15% | Player season averages | `v_player_season_averages` ← `PLAYER_MAP_STATS` via match → tournament → season | yes |
| 10% | Team recent form | `v_team_form` ← `MATCH_TEAM` | yes |
| 10% | Filter matches by tournament + date | `` `MATCH`(tournament_id, match_date) `` | no (forced miss) |
| 5% | Write: new match + teams + maps + player/team stats | `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (+ game-specific), `TEAM_MATCH_STATS` | n/a (write + `DEL` keys) |

Reads : writes stay **10 : 1**.

## What to run where

| Environment | sysbench | k6 → bench-app |
|---|---|---|
| Docker sandbox | Shape: writes to primary, reads to replicas | Shape: Redis hit/miss + invalidation |
| Terraform short-term | Official DB-tier pass/fail | Official cache-tier pass/fail |
| Terraform long-term | Official DB-tier pass/fail | Official cache-tier pass/fail |

If AWS is never applied: say the SLOs are designed and sized, not load-tested at full QPS. Do not imply Docker proved 100k reads/s.

## Pass / fail (per claim)

A claim **passes** only over a sustained run (≥ 10 minutes, after warmup):

**sysbench (DB tier)**

- achieved read QPS ≥ target
- achieved write QPS ≥ target
- concurrent clients ≥ target without connection errors
- replica lag inside the environment alarm (2 s short-term, 1 s long-term)
- zero write-on-replica events

**k6 → bench-app (cache tier)**

- achieved read QPS ≥ target
- achieved write QPS ≥ target
- average latency ≤ target
- P95 latency ≤ target
- concurrent VUs ≥ target without HTTP errors
- cache hit rate high enough that the latency gate is not carried by misses (start at 80%)

A single warm query is not a pass.

## Out of scope

- One tool doing both jobs
- A production API
- Chaos / AZ-failure drills
