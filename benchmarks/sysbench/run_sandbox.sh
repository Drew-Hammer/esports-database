#!/bin/sh
# Shape check against Docker ProxySQL. Not an SLO pass.
set -eu
cd "$(dirname "$0")"

sysbench esports_oltp.lua \
  --db-driver=mysql \
  --mysql-host="${MYSQL_HOST:-127.0.0.1}" \
  --mysql-port="${MYSQL_PORT:-6033}" \
  --mysql-user="${MYSQL_USER:-esports}" \
  --mysql-password="${MYSQL_PASSWORD:-esportspass}" \
  --mysql-db="${MYSQL_DB:-esports_db}" \
  --threads=16 \
  --time=30 \
  --report-interval=5 \
  run
