# benchmarks/sysbench/

DB + proxy tier. **sysbench** speaks MySQL to ProxySQL. It never opens a Redis connection.

This claim: the primary, replicas, and proxy can take the raw read/write QPS and the concurrent-connection count. It does **not** have to beat the 10 ms / 25 ms latency SLOs. Those belong to `../bench-app/`.

## Files

| File | Status | Contents |
|---|---|---|
| `esports_oltp.lua` | **exists** | Weighted mix of the table queries in `sql/README.md`, plus inserts into `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (+ game extension), `TEAM_MATCH_STATS` |
| `run_sandbox.sh` | **exists** | Low QPS against Docker (`127.0.0.1:6033`) — shape check only |
| `run_short_term.sh` | **exists** | 20k events/s (about 19k reads and 1k writes), 1,000 threads, 10 minutes |
| `run_long_term.sh` | **exists** | 200k events/s, 10,000 threads, 10 minutes |

```bash
cd benchmarks/sysbench
./run_sandbox.sh
```

Target: ProxySQL on port 6033 (Docker) or the AWS ProxySQL endpoint. Do not point sysbench at a replica or at Redis.

## What this run is allowed to claim

- Primary absorbs all writes
- Replicas absorb `SELECT`s
- Proxy multiplexes 1,000 / 10,000 clients onto a smaller server pool
- Throughput gates from the root SLO table

What it must **not** claim: cache-hit latency, Redis hit rate, or “we met average < 10 ms.”
