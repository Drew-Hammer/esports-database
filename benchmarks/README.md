# benchmarks/

Proof that the SLOs are real. Schema and Terraform do not count as meeting 10k or 100k QPS until **sysbench** in this directory says pass or fail.

The load tool is **sysbench**. Custom Lua (or sysbench OLTP scripts pointed at this schema) drive the 10:1 read/write mix. Do not substitute mysqlslap or an ad-hoc client for the official SLO runs.

Docker sandboxes the shape — run sysbench there to confirm the graph (writes to primary, reads to replicas, proxy up). SLO pass/fail is against Terraform-sized AWS when that environment is applied.

## Targets

Use the same table as the root README.

| Tier | Read/s | Write/s | Avg | P95 | Concurrent |
|---|---|---|---|---|---|
| Short-term | 10,000 | 1,000 | < 25 ms | < 40 ms | 1,000 |
| Long-term | 100,000 | 10,000 | < 10 ms | < 25 ms | 10,000 |

Latency is measured at the **client**: time from sending the query (or cache lookup) to receiving the last byte of the result. Include proxy and cache hops. Do not measure only `query_time` inside MySQL.

## Planned files (not created yet)

| File | Contents |
|---|---|
| `esports_oltp.lua` | sysbench script: weighted read mix + match/stats writes |
| `run_short_term.sh` | sysbench invocation for the 10k / 1k / 1,000-user gate |
| `run_long_term.sh` | sysbench invocation for the 100k / 10k / 10,000-user gate |
| `run_sandbox.sh` | Low-QPS sysbench against the Docker sandbox (shape check only) |
| `expected.json` | Numeric SLO gates per tier |

sysbench reports average and percentile latency and QPS. Those are the numbers that pass or fail a tier. Cache-on vs cache-off is a harness wrapper around the same Lua (Redis lookup before MySQL on the read path, or skip Redis).

## Traffic mix

Approximate production shape (adjust once a title is chosen):

| Weight | Operation | Cache |
|---|---|---|
| 40% | Match scoreboard by `match_id` | yes |
| 20% | Tournament standings | yes |
| 15% | Player season averages | yes |
| 10% | Team recent form | yes |
| 10% | Ad-hoc miss: filter matches by tournament + date | no |
| 5% | Write: new match + team stats + player stats | n/a |

Reads : writes in the sysbench script must stay **10 : 1** (for example `sysbench ... --rate=` plus a 10:1 event mix inside the Lua).

Two required modes:

1. **Cache on** — the SLO mode. Hits Redis first.
2. **Cache off** — diagnostic. Shows what MySQL + replicas alone can do. Not required to pass long-term average < 10 ms.

## What to run where

| Environment | What you can claim |
|---|---|
| Docker sandbox | Shape works; sysbench can connect and route. **Not** an SLO pass. |
| Terraform short-term | Official short-term pass/fail (sysbench) |
| Terraform long-term | Official long-term pass/fail (sysbench) |

If AWS is never applied, the writeup must say: SLOs are designed and sized; they were not load-tested at full QPS. Do not imply the Docker sandbox proved 100k reads/s.

## Pass / fail

A tier **passes** only if, over a sustained run (≥ 10 minutes, after warmup):

- achieved read QPS ≥ target
- achieved write QPS ≥ target
- average latency ≤ target
- P95 latency ≤ target
- concurrent clients ≥ target without connection errors
- replica lag stays inside the environment’s alarm (2 s short-term, 1 s long-term)
- zero write-on-replica events

A single warm query is not a pass.

## Out of scope

- A different load tool than sysbench for official runs
- Testing an application (there isn’t one)
- Chaos / AZ-failure drills (nice later, not required for the spec)
