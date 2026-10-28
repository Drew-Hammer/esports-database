#!/bin/sh
# Read-only tier test. Target: sustain reads/s against the replicas.
# The number to watch is the "read:" line in SQL statistics (reads/s),
# not events/s. One event issues up to 3 SELECTs, so events/s < reads/s.
# Tune THREADS until read/s reaches the goal while p95 stays under budget.
set -eu
cd "$(dirname "$0")"

sysbench esports_reads.lua \
  --db-driver=mysql \
  --mysql-host="${MYSQL_HOST:-127.0.0.1}" \
  --mysql-port="${MYSQL_PORT:-6033}" \
  --mysql-user="${MYSQL_USER:-esports}" \
  --mysql-password="${MYSQL_PASSWORD:-esportspass}" \
  --mysql-db="${MYSQL_DB:-esports_db}" \
  --mysql-ssl="${MYSQL_SSL:-off}" \
  --threads="${THREADS:-128}" \
  --time="${TIME:-60}" \
  --report-interval="${REPORT_INTERVAL:-10}" \
  run
