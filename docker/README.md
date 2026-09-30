# docker/

**Sandbox of the scaling topology (the shape).** Same graph as Terraform — one writer, N readers, a proxy, a cache — isolated in local containers so the shape can be run, inspected, and pointed at by **sysbench** (SQL → ProxySQL) and **k6 → bench-app** (HTTP → Redis / ProxySQL) without AWS.

This directory does not exist to hit 10k or 100k QPS on a laptop. It exists so the production topology can be developed and demonstrated in a box.

## Quick start

```bash
# Start Docker Desktop first, then:
cd docker
cp .env.example .env    # optional; compose already defaults to the same values
docker compose up -d
docker compose ps
```

Endpoints when healthy:

| Service | Host port | Use |
|---|---|---|
| mysql-primary | `3306` | Workbench / debug only |
| ProxySQL (MySQL) | `6033` | sysbench, bench-app (`esports` / `esportspass`) |
| ProxySQL (admin) | `6032` | `admin` / `adminpass` |
| Redis | `6379` | bench-app only |

```bash
# Schema present on primary?
docker exec esports-mysql-primary mysql -uroot -prootpass -Nse "SELECT game_name FROM esports_db.GAME;"

# Replica caught up?
docker exec esports-mysql-replica-1 mysql -uroot -prootpass -e "SHOW REPLICA STATUS\G" | grep -E 'Running|Seconds_Behind'

# Through ProxySQL?
docker exec esports-proxysql mysql -h127.0.0.1 -P6033 -uesports -pesportspass -e "SELECT COUNT(*) FROM esports_db.GAME;"
```

`docker compose down` keeps volumes (data + replication state).  
`docker compose down -v` wipes volumes and re-runs primary init (schema + users) on next `up`.

Sandbox passwords live in `.env.example`, `mysql/init/*.sql`, and `proxysql/proxysql.cnf`. If you change them, change all three.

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

         ┌──────────────┐
         │ redis        │  :6379  (beside DB; not under primary)
         └──────────────┘
```

Short-term miniature (this Compose file): primary + **2** replicas + ProxySQL + Redis.  
Long-term override (replicas 3–5): not written yet.

## Files

| File | Contents |
|---|---|
| `docker-compose.yml` | Short-term stack |
| `.env.example` | Root / repl / app passwords; database name |
| `mysql/primary.cnf` | Writer: binlog + GTID |
| `mysql/replica.cnf` | Reader GTID settings (`skip_replica_start`; no `read_only` in conf — that breaks first boot) |
| `mysql/replica-setup.sh` | One-shot job: GTID `CHANGE REPLICATION SOURCE` + `START REPLICA` on both replicas |
| `mysql/init/01_repl_monitor.sql` | `repl` + `monitor` users (primary first boot) |
| `../sql/esports_schema.sql` | Mounted as `02_…` on primary init |
| `../sql/seed.sql` | Mounted as `03_seed.sql` on primary init |
| `mysql/init/03_app_user.sql` | Mounted as `04_…`; `esports` app user after schema and seed |
| `proxysql/proxysql.cnf` | HG 10 writer, HG 20 readers, query rules |

Compose project name: `esports`.

## Service contracts

### mysql-primary

- Image: `mysql:8.4`
- Role: only writer
- Binary logging on, `gtid_mode=ON`, `enforce_gtid_consistency=ON`
- Database **`esports_db`** (from `sql/esports_schema.sql` on first boot)
- Init order: repl/monitor users → schema → seed → `esports` app user
- Exposed on host `3306` for Workbench / debugging (sysbench should use ProxySQL)

### mysql-replica-N

- Same image; `SERVER_ID` 2 and 3 via Compose `command`
- GTID auto-position from primary via one-shot **`replica-setup`** service (`GET_SOURCE_PUBLIC_KEY=1` for `caching_sha2_password`)
- Healthcheck: mysqld ping (replication is verified by `replica-setup` exit code)
- Replica host ports are not published; ProxySQL is the read path

### replica-setup

- Runs once after primary + both replicas are healthy, configures replication, exits 0
- ProxySQL waits for `service_completed_successfully`

### proxysql

- Image: `proxysql/proxysql:2.6.3`
- Host group 10 → primary (default / non-SELECT / `SELECT … FOR UPDATE`)
- Host group 20 → replicas (`SELECT`)
- Pool sized for short-term demo (`max_connections=1000` client-side in ProxySQL)
- Same role as ProxySQL on EC2 in Terraform (not RDS Proxy)

### redis

- Image: `redis:7`
- No persistence (`--save ''`)
- Read accelerator for **bench-app** only. sysbench never connects here.

## Resource envelope (laptop, not SLOs)

| Service | Cap in Compose |
|---|---|
| mysql-primary | 2 CPU, 2 GB |
| mysql-replica | 1 CPU, 1 GB each |
| proxysql | 0.5 CPU, 256 MB |
| redis | 0.5 CPU, 256 MB |

Do not put SLO pass/fail on this sandbox. Put **shape correctness** on Docker: writes land on the primary, reads can be served from replicas, proxy multiplexes connections, Redis is reachable.

## Mapping to Terraform

| Docker service | Terraform resource |
|---|---|
| `mysql-primary` | `aws_db_instance` writer (Multi-AZ) |
| `mysql-replica-N` | `aws_db_instance` read replicas |
| `proxysql` | ProxySQL on EC2 (same binary, sized) |
| `redis` | `aws_elasticache_replication_group` |
| Compose networks / ports | VPC, subnets, security groups |

## Out of scope

- `docker-compose.long-term.yml` (replicas 3–5) — later
- Building custom images beyond config bind-mounts
- Docker Swarm / Kubernetes
- Running this stack as the AWS database
