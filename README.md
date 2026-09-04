# Esports Database

MySQL database for competitive esports, plus the topology required to meet explicit read/write and latency targets.

This repo is **database and scale infrastructure only**. There is no application, API, or frontend. Docker runs the same scaling shape locally at miniature size. Terraform describes that same shape on AWS at two capacity tiers.

## Service objectives

| Metric | Short-term | Long-term |
|---|---|---|
| Reads / sec | 10,000 | 100,000 |
| Writes / sec | 1,000 | 10,000 |
| Average latency | < 25 ms | < 10 ms |
| P95 latency | < 40 ms | < 25 ms |
| Concurrent users | 1,000 | 10,000 |

Read:write ratio is 10:1 at both tiers. Short-term is long-term ÷ 10 on throughput, +15 ms on both latency budgets, and 1,000 concurrent users.

These numbers are the project differentiator. Schema, indexes, cache, and replica count exist to hit them. See `benchmarks/` for how they will be measured.

## Scaling shape

Same components in Docker and in AWS. Only instance size, replica count, and cache width change.

```
                    ┌─────────────────┐
   clients / bench  │  connection     │  read/write split
 ─────────────────► │  proxy          │
                    └────────┬────────┘
                             │
              writes         │          reads
                 ┌───────────┴───────────┐
                 ▼                       ▼
         ┌──────────────┐        ┌──────────────┐
         │ MySQL        │───────►│ MySQL        │
         │ primary      │ binlog │ replicas     │
         └──────────────┘        └──────────────┘
                 │
                 │  hot keys (standings, profiles, recent matches)
                 ▼
         ┌──────────────┐
         │ Redis cache  │
         └──────────────┘
```

- **Primary:** all writes.
- **Replicas:** scale reads. Replica count is the main horizontal lever.
- **Proxy:** connection pooling for concurrent users, plus routing writes to primary and reads to replicas.
- **Cache:** required for the latency budgets. A cache miss at 100k reads/s cannot stay under a 10 ms average on MySQL joins alone. Hot paths are cached; misses go to replicas.

Docker is a small version of this graph. Terraform is the same graph with real AWS managed services.

| Role | Docker (miniature) | AWS (Terraform) |
|---|---|---|
| Primary | `mysql-primary` | RDS MySQL Multi-AZ writer |
| Replicas | `mysql-replica-N` | RDS MySQL read replicas |
| Proxy | ProxySQL | Amazon RDS Proxy |
| Cache | Redis | ElastiCache Redis |

## Directory map

| Path | Purpose |
|---|---|
| `sql/` | Schema, indexes, views, seed data |
| `docker/` | Local miniature of the scaling topology |
| `terraform/` | AWS topology at short-term and long-term capacity |
| `terraform/short-term/` | 10k / 1k QPS tier |
| `terraform/long-term/` | 100k / 10k QPS tier |
| `benchmarks/` | Load tests that prove or fail the SLOs |

Each directory has a spec README. Implementation comes later.

## Assumptions

1. **Engine:** MySQL 8, InnoDB, `utf8mb4`.
2. **Game model:** multi-game, matching `esports_database_schema.excalidraw`. Stats stay at match level (`PLAYER_MATCH_STATS`, `TEAM_MATCH_STATS`) unless the schema spec is revised.
3. **Cache is in scope.** Average < 10 ms at 100k reads/s is not a MySQL-only target. Redis is part of the scaling structure, not an application feature.
4. **Docker is not production.** It proves topology and local development. It will not hit long-term QPS. Terraform describes the production-sized version; applying long-term Terraform will cost real money.
5. **`MATCH_TEAM` will be added** so a match has participating teams before stats rows exist. The Excalidraw diagram only reaches teams through `TEAM_MATCH_STATS`.
6. **No Kubernetes, ECS, or app servers.** Clients in this project are benchmark tools and ad-hoc SQL.

## Open items

These do not block the directory specs. They block attribute-level SQL later.

- Which title is the primary dataset (Valorant, League, CS, mixed)? That decides stat columns.
- Whether player stats should hang off `MATCH_MAP` instead of `MATCH` for map-based titles.
- Whether Terraform will ever be applied to a real AWS account, or stay as an infrastructure spec.

## What is not in this repo yet

No Compose file, no `.tf` files, no `.sql` files. Specs in each directory list the files that will be added when implementation starts.
