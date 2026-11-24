# AWS Results — Interpretation & Projection

Stack: 1 writer + 2 read replicas (`db.r6g.xlarge`, 4 vCPU each), ProxySQL on
`m6i.2xlarge`, `us-east-1`. CPU values are CloudWatch 1-minute averages (they
understate in-burst load, so read them as a floor).

## Sandbox baselines (local Docker)

These low-rate runs validate the stack end-to-end (app, ProxySQL routing, Redis)
before the AWS load tests. Both are error-free.

| Test     | Load          | Throughput          | Latency (avg / p95) | Errors | Notes            |
|----------|---------------|---------------------|---------------------|-------:|------------------|
| k6       | 20 req/s, 30s | 601 reqs (20 req/s) | 7 ms / 24 ms        | 0%     | 60% cache hit    |
| sysbench | 16 threads    | ~1,230 tps / ~4,540 qps | 13 ms / —       | 0      | r/w/o ≈ 2,885/1,500/120 |

- **k6** is a correctness smoke test of the API + Redis path, not a throughput
  test — it confirms the app and cache behave.
- **sysbench** confirms the read/write mix and ProxySQL routing work on a laptop
  before scaling to AWS.

Because both are clean, the AWS numbers below reflect infrastructure limits, not
stack bugs.

## Reads (replicas, HG 20)

| Threads | Reads/s | Avg (ms) | p95 (ms) |
|--------:|--------:|---------:|---------:|
| 64      | 28,340  | 4.16     | 12.75    |
| 128     | 28,522  | 8.27     | 25.74    |
| 192     | 27,969  | 12.62    | 40.37    |

- Replica CPU ~66–86% at peak; writer idle.
- Throughput flat 64→192 threads while latency climbs → **replica CPU saturated**.
- Query rewrites took reads from ~3,100/s to ~28,000/s. **PASS** (gate 10k, ~2.8×).

## Writes (writer, HG 10)

| Threads | Writes/s | Avg (ms) | p95 (ms) |
|--------:|---------:|---------:|---------:|
| 32      | 1,015    | 31.50    | 38.25    |
| 64      | 1,382    | 46.21    | 65.65    |
| 96      | 1,716    | 55.87    | 78.60    |

- Writer CPU only ~24–27% at top rate → **not CPU-bound**; limit is the ~28 ms
  double-fsync `COMMIT`.
- Batching inserts (~39→~11 round-trips/tx) nearly doubled throughput. **PASS**
  (gate 1k, at 32 threads).

## Projection to 85% CPU (idealized linear)

| Tier  | Measured | Busy CPU | @ 85% CPU |
|-------|---------:|---------:|----------:|
| Reads | 28,340/s | ~75%     | **~32,000/s** |
| Writes| 1,716/s  | ~27%     | **~5,400/s** |

- **Reads** are already near 85% — little headroom on these two replicas; real
  scaling needs more replicas.
- **Writes** have CPU room (~5k/s plausible), but the commit-fsync latency floor,
  not CPU, is the real governor.

**Bottom line:** the wins came from software (query rewrites + insert batching),
not hardware. Reads are now CPU-bound on the replica pool; writes are bound by
commit durability, which is a config/storage choice, not instance size.

## Long-term stack


- **Reads:** replica pool grows from 2× `db.r6g.xlarge` (8 vCPU) to 5×
  `db.r6g.2xlarge` (40 vCPU) → **5×**.
- **Writes:** writer grows from `db.r6g.xlarge` (4 vCPU) to `db.r6g.4xlarge`
  (16 vCPU) → **4×**.

Reads (replicas, HG 20):

| Threads | Reads/s | Avg (ms) | p95 (ms) |
|--------:|--------:|---------:|---------:|
| 64      | 117,926 | 3.28     | 9.41     |
| 128     | 136,084 | 5.47     | 16.83    |
| 192     | 122,437 | 9.15     | 29.74    |

Writes (writer, HG 10):

| Threads | Writes/s | Avg (ms) | p95 (ms) |
|--------:|---------:|---------:|---------:|
| 32      | 3,528    | 24.91    | 33.76    |
| 64      | 4,641    | 39.54    | 58.03    |
| 96      | 6,109    | 46.77    | 69.42    |

Throughput does not follow the vCPU increase one-for-one. Reads peak at 128
threads (~4.8× the short-term rate) and slip at 192 as the proxy, not the
replica pool, starts to queue. Writes land between ~3.4× and ~3.6×: the larger
writer cuts commit latency (about 25–47 ms versus 32–56 ms before), but the
fsync on `COMMIT` still caps the gain. Average latency is lower at every step
and still rises with thread count.

At these sizes the stack clears the gates by a wide margin — reads ~**136k/s**
(~13.6×) and writes ~**6.1k/s** (~6.1×) — with the clustered Redis cache absorbing
hot reads on top.
