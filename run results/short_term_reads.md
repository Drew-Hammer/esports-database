# Short-Term Read-Tier Test

**Path:** sysbench → ProxySQL `:6033` → replicas (hostgroup 20)
**Workload:** `esports_reads.lua` (reads only, after query simplification)
**Host:** proxy `m6i.2xlarge`, ProxySQL `threads=8`, 20s per thread count

Reads/s is the gate number — **10,000 reads/s required**.

## Results

| Threads | Reads/s | Avg (ms) | p95 (ms) |
|--------:|--------:|---------:|---------:|
| 64      | 28,340  | 4.16     | 12.75    |
| 128     | 28,522  | 8.27     | 25.74    |
| 192     | 27,969  | 12.62    | 40.37    |

**Result: PASS.** ~28,000 reads/s, far above the 10,000/s gate.
Throughput flattens from 64 threads up; more threads only add latency.
Sweet spot: **64–128 threads** (4–8 ms avg, 13–26 ms p95).

## Top read queries by total time (hostgroup 20 = replicas)

| Count   | Avg (ms) | Query |
|--------:|---------:|-------|
| 127,925 | 6.0 | `SELECT mt.team_id, t.team_name, mt.maps_won ...` (scoreboard 1/3) |
| 127,925 | 6.0 | `SELECT pms.player_id, p.username, pms.team_id ...` (scoreboard 2/3) |
| 127,925 | 6.0 | `SELECT mm.map_number, mm.map_id, m.map_name ...` (scoreboard 3/3) |
| 64,469  | 6.0 | `SELECT tt.placement, tt.prize_money, t.team_id ...` (standings) |
| 48,001  | 7.0 | `SELECT pms.match_map_id, pms.kills, pms.deaths ...` (player recent) |
| 32,066  | 7.0 | `SELECT match_id, match_date, match_round ...` (tournament matches) |

All remaining reads are 6–7 ms; none dominates.

## What changed to get here

Read workload only — no hardware changes:

- **Season average** (4-table `AVG` join, ~155 ms under load) → simple `PLAYER_MAP_STATS` lookup by `player_id` (`idx_player_map_stats_player`).
- **`read_form`** → `MATCH_TEAM` by `team_id`, no join, no filesort.
- **`read_matches`** → `MATCH` by `tournament_id`, no date-range scan.

## Progression at 64 threads

| Stage | Reads/s | Avg (ms) | p95 (ms) |
|-------|--------:|---------:|---------:|
| Original heavy query | 3,114 | 37.8 | 215 |
| After season simplified | 5,681 | 20.7 | 99 |
| After all three simplified | 28,340 | 4.2 | 13 |
