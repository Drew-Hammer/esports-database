#!/bin/sh
# Official DB-tier gate: 10k reads/s, 1k writes/s, 1,000 clients.
# The Lua file makes 5% of events writes, so 20k events/s is what
# clears both gates (about 19k reads and 1k writes).
# Latency here is diagnostic. The 25 ms / 40 ms gates belong to k6.
set -eu
cd "$(dirname "$0")"

sysbench esports_oltp.lua \
  --db-driver=mysql \
  --mysql-host="${MYSQL_HOST:-127.0.0.1}" \
  --mysql-port="${MYSQL_PORT:-6033}" \
  --mysql-user="${MYSQL_USER:-esports}" \
  --mysql-password="${MYSQL_PASSWORD:-esportspass}" \
  --mysql-db="${MYSQL_DB:-esports_db}" \
  --threads=1000 \
  --rate=20000 \
  --time=600 \
  --report-interval=10 \
  run
