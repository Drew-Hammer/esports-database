# Esports Database

MySQL esports schema plus the scaling topology that sits in front of it: one writer, read replicas, ProxySQL, and Redis.

Docker is a laptop sandbox of that shape. Terraform sizes the same shape for AWS. **sysbench** proves raw MySQL + proxy capacity (SQL only, no Redis). **k6 → Go bench-app** proves cache-assisted latency (HTTP, Redis cache-aside). There is no production application.

Design detail, SLOs, and request paths: [`ARCHITECTURE.md`](ARCHITECTURE.md).

## Prerequisites

- Docker Desktop (or another Docker Engine with Compose)
- [Go](https://go.dev/dl/) 1.22+ (bench-app)
- [sysbench](https://github.com/akopytov/sysbench) (DB-tier load)
- [k6](https://k6.io/docs/get-started/installation/) (cache-tier load)
- Optional AWS path: Terraform ≥ 1.5, AWS CLI credentials, and an account that can create RDS / EC2 / ElastiCache

## Local sandbox (Docker)

Start Docker Desktop, then:

```bash
cd docker
cp .env.example .env   # optional; defaults match compose
docker compose up -d
docker compose ps
```

| Service | Host port | Use |
|---|---|---|
| mysql-primary | `3306` | Debug / Workbench only |
| ProxySQL | `6033` | sysbench and bench-app (`esports` / `esportspass`) |
| ProxySQL admin | `6032` | `admin` / `adminpass` |
| Redis | `6379` | bench-app only |

```bash
# Schema + seed loaded?
docker exec esports-mysql-primary mysql -uroot -prootpass -Nse \
  "SELECT COUNT(*) FROM esports_db.TEAM;"

# Through ProxySQL?
docker exec esports-proxysql mysql -h127.0.0.1 -P6033 -uesports -pesportspass -e \
  "SELECT COUNT(*) FROM esports_db.GAME;"
```

`docker compose down` keeps volumes. `docker compose down -v` wipes data and re-runs init on the next `up`.

More detail: [`docker/README.md`](docker/README.md).

## Benchmarks (against Docker)

With the stack healthy, prove the two claims separately.

### DB + proxy (sysbench)

```bash
cd benchmarks/sysbench
./run_sandbox.sh
```

Talks MySQL to `127.0.0.1:6033`. Never uses Redis. Short-term / long-term scripts are in the same directory; they are the QPS gates, not laptop demos.

### Cache latency (k6 → Go harness)

Terminal 1 — start the harness:

```bash
cd benchmarks/bench-app
go run ./cmd/bench-app
```

Terminal 2 — load:

```bash
cd benchmarks/bench-app/k6
./run_sandbox.sh
```

The harness listens on `:8080` and uses ProxySQL `:6033` plus Redis `:6379` by default. Override with `HTTP_ADDR`, `MYSQL_DSN`, or `REDIS_ADDR`.

More detail: [`benchmarks/README.md`](benchmarks/README.md).

## Optional demo UI

Titles-only React app. Not part of the SLO path.

```bash
cd frontend
npm install
npm run dev
```

## AWS (Terraform)

The Terraform configs describe the same topology sized for the short-term and long-term SLOs. They have been `terraform validate`d; they have **not** been applied end-to-end in AWS for this project. Expect real cost: short-term is roughly $2–3 per hour while it exists. Destroy when finished. Do not apply `long-term/` for a class demo unless you accept the higher bill (`i_accept_long_term_cost = true`).

```bash
cd terraform/short-term
cp terraform.tfvars.example terraform.tfvars
# set client_cidr to your public IP as a /32
terraform init
terraform plan
terraform apply
```

After apply:

```bash
# App password (random; not the Docker sandbox password)
aws ssm get-parameter \
  --name /esports-short/db/app_password \
  --with-decryption \
  --query Parameter.Value \
  --output text

terraform output proxy_public_ip
terraform output cache_address
```

Point sysbench at the proxy public IP, port `6033`, user `esports`. Run bench-app on the proxy host (SSM Session Manager, or SSH if you set `ssh_public_key`) with `MYSQL_DSN` aimed at `127.0.0.1:6033` and `REDIS_ADDR` from `cache_address`. Set `REDIS_CLUSTER=1` only for the long-term cache.

```bash
terraform destroy
```

More detail: [`terraform/README.md`](terraform/README.md).

## Directory map

| Path | Purpose |
|---|---|
| [`ARCHITECTURE.md`](ARCHITECTURE.md) | Design, SLOs, request paths |
| `sql/` | Schema and seed |
| `docker/` | Local shape sandbox |
| `terraform/` | AWS short-term / long-term |
| `benchmarks/sysbench/` | SQL load client |
| `benchmarks/bench-app/` | Go harness + k6 |
| `frontend/` | Optional demo UI |

## Current project status

Schema, seed, Docker sandbox, Terraform configs, Go harness, k6, and sysbench are implemented. The database uses deterministic mock data from `sql/generate_mock_data.py`; reads hit the tables directly (no views).

GRID API access is still pending. If granted, GRID data may supplement or replace the synthetic dataset.

Current work: validate relationships and queries, integrate components, and measure performance against the published targets. Terraform has been validated but not applied end-to-end in AWS.
