# docker/

**Sandbox of the scaling topology (the shape).** Same graph as Terraform — one writer, N readers, a proxy, a cache — isolated in local containers so the shape can be run, inspected, and pointed at by sysbench without AWS.

This directory does not exist to hit 10k or 100k QPS on a laptop. It exists so the production topology can be developed and demonstrated in a box.

If Terraform says “one writer, N readers, a proxy, a cache,” this directory sandboxes that sentence.

## Topology

```
                    ┌─────────────────┐
                    │ proxysql        │  :6033  (app/bench port)
                    │                 │  :6032  (admin)
                    └────────┬────────┘
                             │
              writes         │          reads
                 ┌───────────┴───────────┐
                 ▼                       ▼
         ┌──────────────┐        ┌──────────────┐
         │ mysql-       │───────►│ mysql-       │
         │ primary      │        │ replica-1    │
         │ :3306        │        │ replica-2    │
         └──────────────┘        └──────────────┘
                 │
                 ▼
         ┌──────────────┐
         │ redis        │  :6379
         └──────────────┘
```

Short-term miniature: primary + **2** replicas + ProxySQL + Redis.
Long-term miniature (optional Compose override): primary + **5** replicas, same proxy and cache. Replica count is the only structural difference, matching Terraform.

## Planned files (not created yet)

| File | Contents |
|---|---|
| `docker-compose.yml` | Default (short-term miniature) stack |
| `docker-compose.long-term.yml` | Override that adds replicas 3–5 |
| `mysql/primary.cnf` | Writer mysqld settings |
| `mysql/replica.cnf` | Replica mysqld settings |
| `mysql/init/` | Replication user, grants; mounts `../sql/` on first boot |
| `proxysql/proxysql.cnf` | Host groups: writer HG 10, reader HG 20, query rules |
| `.env.example` | Root password, repl user, database name |

Compose project name: `esports`.

## Service contracts

### mysql-primary

- Image: `mysql:8.4`
- Role: only writer
- Binary logging on, `gtid_mode=ON`, `enforce_gtid_consistency=ON`
- Database `esports` created on first start
- SQL from `../sql/` applied in numeric order after the server is ready
- Exposed on host `3306` for Workbench / debugging (sysbench should use ProxySQL)

### mysql-replica-N

- Same image
- `read_only=ON`
- Replicate from primary via GTID
- Not required on the host network except for debugging
- Healthcheck: replica `Seconds_Behind_Source = 0` (or < 2s)

### proxysql

- Image: official ProxySQL
- Host group 10 → primary (writes: `INSERT`, `UPDATE`, `DELETE`, `BEGIN`, `COMMIT`)
- Host group 20 → replicas (reads: `SELECT`)
- Connection pool sized for **1,000** concurrent clients in the default stack (short-term SLO)
- Long-term override raises `max_connections` toward **10,000** multiplexed clients
- This container is the RDS Proxy stand-in

### redis

- Image: `redis:7`
- No persistence required locally (`--save ''`)
- This container is the ElastiCache stand-in
- Used by the sysbench harness to show cache-hit vs cache-miss latency, not by MySQL itself

MySQL does not talk to Redis. The cache sits beside the database. The benchmark harness checks Redis first, then misses to ProxySQL.

## Resource envelope (laptop, not SLOs)

These are **fit-on-a-machine** limits. They do not claim short-term or long-term QPS.

| Service | Suggested cap |
|---|---|
| mysql-primary | 2 CPU, 2 GB RAM |
| mysql-replica | 1 CPU, 1 GB RAM each |
| proxysql | 0.5 CPU, 256 MB |
| redis | 0.5 CPU, 256 MB |

Do not put SLO pass/fail on this sandbox. Put **shape correctness** on Docker: writes land on the primary, reads can be served from replicas, proxy multiplexes connections, Redis is reachable. sysbench may run here to confirm the graph, not to certify QPS.

## Startup sequence (when implemented)

1. `docker compose up -d` from this directory
2. Primary healthy → `sql/01`–`04` applied
3. Replicas connect and catch up
4. ProxySQL discovers backends and marks them `ONLINE`
5. Redis accepts connections
6. sysbench (see `benchmarks/`) may run against `localhost:6033` (MySQL via proxy) and `localhost:6379`

## Mapping to Terraform

| Docker service | Terraform resource |
|---|---|
| `mysql-primary` | `aws_db_instance` writer (Multi-AZ) |
| `mysql-replica-N` | `aws_db_instance` read replicas |
| `proxysql` | `aws_db_proxy` + target group |
| `redis` | `aws_elasticache_replication_group` |
| Compose networks / ports | VPC, subnets, security groups |

Same names, same arrows, different size. See `terraform/README.md`.

## Out of scope

- Building or publishing custom images beyond config bind-mounts
- Docker Swarm / Kubernetes
- Running this stack as the AWS database (RDS replaces these containers in the cloud)
