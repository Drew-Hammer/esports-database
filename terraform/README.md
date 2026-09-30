# terraform/

AWS copy of the Docker-sandboxed scaling graph. Two environments, one shape.

Docker sandboxes the shape locally. This directory sizes that same shape to the published SLOs.

## Shared shape

Every environment creates:

1. VPC with public + private subnets across 2+ AZs (short-term may stay simple; long-term stays Multi-AZ)
2. MySQL **writer** (Multi-AZ)
3. MySQL **read replicas** (count is the environment’s main knob)
4. **ProxySQL on EC2** in front of the cluster (same proxy as Docker; not RDS Proxy — RDS Proxy does not split read/write)
5. **ElastiCache Redis** beside the database (read accelerator; Docker Redis counterpart)
6. Security groups: proxy → writer/replicas, sysbench → proxy, bench-app → proxy + cache, no public MySQL
7. CloudWatch alarms on replica lag, CPU, free memory, proxy connections, and cache hit rate

No Kubernetes, no ECS, no production API. bench-app is a Go benchmark harness, not an app server fleet. The database topology *is* the product.

## Environment map

| | `short-term/` | `long-term/` |
|---|---|---|
| Reads / s | 10,000 | 100,000 |
| Writes / s | 1,000 | 10,000 |
| Avg / P95 | < 25 ms / < 40 ms | < 10 ms / < 25 ms |
| Concurrent users | 1,000 | 10,000 |
| Writer | 1 Multi-AZ RDS MySQL | 1 Multi-AZ RDS MySQL (larger) |
| Replicas | 2 | 5 |
| Cache | single-node Redis | Redis cluster, 3 shards |
| Docker twin | `docker-compose.yml` | `docker-compose.yml` + `docker-compose.long-term.yml` |

Details and instance classes live in each environment spec.

## Planned files (not created yet)

Shared, when implementation starts:

| File | Contents |
|---|---|
| `versions.tf` | `terraform` + `hashicorp/aws` pins |
| `modules/network/` | VPC, subnets, NAT (if needed), SG skeleton |
| `modules/mysql/` | writer, replicas, parameter group, subnet group |
| `modules/proxy/` | ProxySQL on EC2, SG, config |
| `modules/cache/` | ElastiCache subnet group + replication group |
| `modules/observability/` | CloudWatch alarms + dashboard |

Each environment directory will be a thin root module: backend, `tfvars`, and module calls. **Do not duplicate resource blocks** between `short-term/` and `long-term/`. Difference is variables: instance class, replica count, cache node count, proxy connection settings.

## Engine and parameters

- Engine: **MySQL 8.0 on Amazon RDS** (not Aurora, so the Terraform graph stays 1:1 with Docker primary + replicas)
- Schema applied from `sql/esports_schema.sql` (database **`esports_db`**), then `sql/seed.sql`. No views; the same table queries as Docker
- Parameter group (both environments, values may differ):
  - `innodb_buffer_pool_size` ≈ 75% of instance RAM
  - `max_connections` set for the proxy, not for raw user count
  - `sync_binlog`, `innodb_flush_log_at_trx_commit` left durable (1 / 1) unless a write-SLO test proves commit latency is the limiter
- Storage: gp3, autoscale enabled
- Backups: 7-day retention, Multi-AZ writer covers short failure

ProxySQL multiplexes the 1,000 / 10,000 concurrent users down to a smaller server-side pool and sends writes to the primary and reads to replicas. Never size `max_connections` as “one MySQL thread per user.” A load balancer cannot do that split — it does not read SQL.

## How latency is supposed to work on AWS

```
sysbench  → ProxySQL (~1 ms) → primary / replica     (DB-tier QPS; not the 10 ms gate)

k6 → bench-app → ElastiCache hit   (target: 1–2 ms; this is how avg < 10 ms happens)
              → ProxySQL → replica (miss; stay inside remaining SLO)
```

Budget for **long-term average < 10 ms**:

| Hop | Budget |
|---|---|
| Cache hit | ≤ 2 ms |
| Proxy + replica on a well-indexed point lookup / small view | ≤ 8–15 ms |
| Heavy join miss | will miss P95 if it is common; those queries must be cached or rewritten |

A high cache hit rate is an SLO dependency, not an optional extra. Alarms should fire if hit rate drops below a threshold (start at 80%, tune after first benchmark).

## Cost and apply policy

- **Do not apply `long-term/`** without an explicit decision. Five large replicas + Redis cluster is expensive.
- `short-term/` is still paid RDS. Expect tens of dollars per day if left up, not free tier.
- Default story for the class: Terraform is the sized scaling spec; Docker is the sandbox of the shape. Apply only if a demo on AWS is required.

## Mapping back to Docker

See the table in `docker/README.md`. Resource names in Terraform should stay recognizable (`mysql_primary`, `mysql_replica`, `proxy`, `cache`) so a grader can put the two diagrams on one slide.

## Out of scope

- Aurora (would break the 1:1 Docker replica story; revisit only if a single RDS writer cannot hold 10k writes/s)
- Cross-region replicas
- Sharding
- App / Lambda / API Gateway
