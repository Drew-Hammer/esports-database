# benchmarks/

Proof that the SLOs are real. Schema and Terraform do not count as meeting 10k or 100k QPS until this directory says pass or fail.

Docker is for topology. These tests are for numbers. Run them against ProxySQL locally (correctness + small load) and against RDS Proxy if an AWS environment is applied (SLO pass/fail).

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
| `README` run notes | How to point at Docker vs AWS endpoints |
| `read_mix.sql` | Weighted read queries (views + point lookups) |
| `write_mix.sql` | Inserts into `MATCH` / stats (and required parents) |
| `load.sh` or equivalent | Driver: concurrency, duration, target QPS, cache on/off |
| `expected.json` | Numeric SLO gates per tier |

Tool choice at implement time: `sysbench`, `mysqlslap`, or a small scripted client. Requirement is reproducible QPS + percentile latency, not a particular brand.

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

Reads : writes in the driver must stay **10 : 1**.

Two required modes:

1. **Cache on** — the SLO mode. Hits Redis first.
2. **Cache off** — diagnostic. Shows what MySQL + replicas alone can do. Not required to pass long-term average < 10 ms.

## What to run where

| Environment | What you can claim |
|---|---|
| Docker miniature | Topology works; maybe a few hundred QPS. **Not** an SLO pass. |
| Terraform short-term | Official short-term pass/fail |
| Terraform long-term | Official long-term pass/fail |

If AWS is never applied, the writeup must say: SLOs are designed and sized; they were not load-tested at full QPS. Do not imply Docker proved 100k reads/s.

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

- UI dashboards beyond whatever the chosen load tool prints
- Testing an application (there isn’t one)
- Chaos / AZ-failure drills (nice later, not required for the spec)
