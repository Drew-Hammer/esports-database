# terraform/short-term/

AWS sizing for the **near-term** SLOs.

| Metric | Target |
|---|---|
| Reads / sec | 10,000 |
| Writes / sec | 1,000 |
| Average latency | < 25 ms |
| P95 latency | < 40 ms |
| Concurrent users | 1,000 |

This is long-term ÷ 10 on throughput, +15 ms on both latency numbers, 1,000 users.

## Planned files (not created yet)

| File | Contents |
|---|---|
| `main.tf` | Module calls only |
| `variables.tf` | Region, name prefix |
| `outputs.tf` | Proxy endpoint, cache endpoint, replica endpoints (private) |
| `terraform.tfvars.example` | Example values, no secrets |
| `backend.tf` | State location (local or S3 — decide at implement time) |

All real resources come from `terraform/modules/*`.

## Intended capacity

| Component | Spec | Why |
|---|---|---|
| Writer | `db.r6g.xlarge`, Multi-AZ, 500 GB gp3 | 1k writes/s of narrow inserts; 32 GB RAM for InnoDB buffer pool |
| Read replicas | **2 × `db.r6g.xlarge`** | 10k reads/s split across two replicas after cache |
| ProxySQL | 1× EC2, pool sized for 1,000 clients | Same proxy as Docker; R/W split + multiplexing |
| ElastiCache | Redis 7, **1 node** `cache.r6g.large`, Multi-AZ optional | Hot keys; single shard is enough at this QPS |
| VPC | 2 AZs, private DB subnets | Matches Multi-AZ writer |

Replica count **2** matches `docker/docker-compose.yml` (when written).

## Connection math

- 1,000 concurrent users ≠ 1,000 MySQL threads
- ProxySQL holds client connections and multiplexes onto ~100–200 server connections
- Parameter group `max_connections` on the writer should sit above that multiplexed pool, with headroom for admin and replication

## Alarms (short-term thresholds)

| Signal | Fire when |
|---|---|
| Writer CPU | > 70% for 5 min |
| Replica lag | > 2 s |
| Proxy client connections | > 900 |
| Cache hit rate | < 70% |
| Freeable memory (writer) | < 2 GB |

Latency SLOs are proven by **k6 → bench-app**. DB-tier QPS is proven by **sysbench**. CloudWatch watches health of the shape.

## Success criteria for this environment

When (if) applied and warmed:

- sysbench holds 10k / 1k QPS and 1,000 connections through ProxySQL
- k6 → bench-app meets avg < 25 ms and P95 < 40 ms
- Writes never route to a replica
- Replica lag stays under 2 s during the write load
