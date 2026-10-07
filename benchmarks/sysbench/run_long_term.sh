#!/bin/sh
# Official DB-tier gate: 100k reads/s, 10k writes/s, 10,000 clients.
# Do not run this against the Docker sandbox and call it a pass.
set -eu
cd "$(dirname "$0")"

sysbench esports_oltp.lua \
  --db-driver=mysql \
  --mysql-host="${MYSQL_HOST:-127.0.0.1}" \
  --mysql-port="${MYSQL_PORT:-6033}" \
  --mysql-user="${MYSQL_USER:-esports}" \
  --mysql-password="${MYSQL_PASSWORD:-esportspass}" \
  --mysql-db="${MYSQL_DB:-esports_db}" \
  --threads=10000 \
  --rate=200000 \
  --time=600 \
  --report-interval=10 \
  run
