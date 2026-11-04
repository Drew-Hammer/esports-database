# Short-Term Write-Tier Test

**Path:** sysbench → ProxySQL `:6033` → primary (hostgroup 10)
**Workload:** `esports_writes.lua` (writes only, after insert batching)
**Host:** proxy `m6i.2xlarge`, ProxySQL `threads=8`, 15s per thread count

One event = one `START TRANSACTION … COMMIT` match insert. Writes/s is the
transaction rate — **1,000 writes/s required**.

## Results

| Threads | Writes/s (tx) | Avg (ms) | p95 (ms) | Errors |
|--------:|--------------:|---------:|---------:|:------:|
| 32      | 1,015         | 31.50    | 38.25    | 0      |
| 64      | 1,382         | 46.21    | 65.65    | 0      |
| 96      | 1,716         | 55.87    | 78.60    | 0      |

**Result: PASS.** Clears 1,000 writes/s at just 32 threads (38 ms p95, 0 errors).
Throughput scales with threads; 32 threads is enough for the gate, 64–96 give headroom.

## Where each transaction spends its time (hostgroup 10 = primary)

| Statement | Per tx | Avg (ms) | Note |
|-----------|-------:|---------:|------|
| `COMMIT` | 1 | 28.0 | durability fsync floor (see below) |
| `INSERT PLAYER_MAP_STATS` (10 rows) | 1 | 9.0 | one multi-row insert |
| `SELECT LAST_INSERT_ID()` | 3 | 1.0 | down from 12 |
| `INSERT MATCH_MAP` | 1 | 2.0 | — |
| `INSERT MATCH_TEAM` (2 rows) | 1 | 1.0 | — |
| `INSERT TEAM_MATCH_STATS` (2 rows) | 1 | 1.0 | — |

The only remaining dominant cost is `COMMIT` at 28 ms, which is the disk flush
from `sync_binlog=1` + `innodb_flush_log_at_trx_commit=1`. It is not needed to
pass the gate; it only caps the ceiling.

## What changed to get here

App-side only — no hardware and no durability changes:

- Batched all **10 `PLAYER_MAP_STATS` rows** (both teams) into one multi-row insert.
- Batched the **10 game-specific stat rows** (Valorant/R6/CS2) into one insert, using the contiguous auto-increment ids from the player-stats insert.
- Collapsed the two `TEAM_MATCH_STATS` rows into one insert.
- Dropped the redundant `LAST_INSERT_ID()` calls (12 per tx → 3).
- Round-trips per transaction: **~39 → ~11**. Row volume unchanged (1 match, 2 match_team, 1 match_map, 10 player_map_stats, 10 game stats, 2 team stats).

## Progression at 64 threads

| Stage | Writes/s | Avg (ms) | p95 (ms) |
|-------|---------:|---------:|---------:|
| Original (one insert + LAST_INSERT_ID per row) | 878 | 72.8 | 101 |
| After batching inserts / fewer round-trips | 1,382 | 46.2 | 65.7 |

## Next lever (not required)

Relaxing `sync_binlog` and `innodb_flush_log_at_trx_commit` on the writer would
cut the 28 ms `COMMIT` and push the ceiling well past 1,716/s, at the cost of
losing roughly the last second of writes on a crash. Left at the strict (safe)
settings since the gate already passes.
