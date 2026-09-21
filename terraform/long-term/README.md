# terraform/long-term/

AWS sizing for the **target** SLOs. Same graph as short-term: bigger boxes, more replicas, wider cache.

| Metric | Target |
|---|---|
| Reads / sec | 100,000 |
| Writes / sec | 10,000 |
| Average latency | < 10 ms |
| P95 latency | < 25 ms |
| Concurrent users | 10,000 |

## Planned files (not created yet)

Same layout as `../short-term/`: `main.tf`, `variables.tf`, `outputs.tf`, `terraform.tfvars.example`, `backend.tf`. Different `tfvars` only.

## Intended capacity

| Component | Spec | Why |
|---|---|---|
| Writer | `db.r6g.4xlarge`, Multi-AZ, 2 TB gp3, storage autoscaling | 10k writes/s needs CPU for redo/binlog and a large buffer pool (128 GB RAM class) |
| Read replicas | **5 × `db.r6g.2xlarge`** | 100k reads/s after cache; five nodes keep miss traffic off the writer |
| ProxySQL | 1× larger EC2, pool sized for 10,000 clients | Same role as short-term; still one writer, N readers |
| ElastiCache | Redis 7 **cluster mode, 3 shards**, `cache.r6g.xlarge` per shard, 1 replica per shard | Hit-path for average < 10 ms; cluster width avoids a single-threaded Redis bottleneck |
| VPC | 3 AZs, private DB + cache subnets | Replica and cache placement |

Replica count **5** matches `docker-compose.long-term.yml` (when written).

## Why the average can be 10 ms here and 25 ms in short-term

The extra 15 ms in short-term is mostly “smaller cache + fewer replicas + colder buffer pools.” Long-term assumes:

- Cache hit rate high enough that a large fraction of the 100k reads never touch MySQL
- Remaining misses are point lookups / small views on indexed keys, spread across 5 replicas
- Writes stay on the writer and do not block the read path

If cache hit rate is poor, **add replicas will not save P95**. Fix the query or the cache key first.

## Write-path risk

10,000 writes/s on one RDS MySQL writer is the hardest number in this project. Mitigations, in order:

1. Narrow inserts into `` `MATCH` `` / `MATCH_TEAM` / `MATCH_MAP` / `PLAYER_MAP_STATS` (+ one game-specific row) / `TEAM_MATCH_STATS` — no triggers
2. Batched inserts from the benchmark / future ingest
3. gp3 IOPS / throughput raised if disk is the limiter
4. Only if a writer still saturates: revisit Aurora MySQL (document the Docker mapping change before doing it)

Do not shard in v1.

## Alarms (long-term thresholds)

| Signal | Fire when |
|---|---|
| Writer CPU | > 65% for 5 min |
| Writer write IOPS saturation | at provisioned limit |
| Replica lag | > 1 s |
| Proxy client connections | > 9,000 |
| Cache hit rate | < 80% |
| Redis `evicted_keys` | > 0 sustained |

Tighter lag and hit-rate alarms than short-term because the latency budget is 15 ms smaller.

## Cost

This environment is a **spec and a sizing exercise** unless someone explicitly applies it. Five `r6g.2xlarge` replicas plus a `4xlarge` writer plus a 3-shard Redis cluster is a serious monthly bill. Class demos should use Docker or, at most, `short-term/`.

## Success criteria

- sysbench holds 100k / 10k QPS and 10,000 connections through ProxySQL
- k6 → bench-app meets avg < 10 ms and P95 < 25 ms
- Replica lag < 1 s
- Cache hit rate holds the alarm floor
- Topology still matches Docker: 1 writer, 5 readers, 1 proxy, 1 clustered cache
