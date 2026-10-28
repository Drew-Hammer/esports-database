#!/bin/sh
# Write-only tier test. Target: 1,000 writes/s on the primary.
# One event == one write transaction, so --rate is in writes/s.
# The number to watch is "transactions:" (write transactions/s).
# RATE caps the offered load; keep THREADS well above RATE*latency so the
# rate can be met without the event queue filling.
set -eu
cd "$(dirname "$0")"

sysbench esports_writes.lua \
  --db-driver=mysql \
  --mysql-host="${MYSQL_HOST:-127.0.0.1}" \
  --mysql-port="${MYSQL_PORT:-6033}" \
  --mysql-user="${MYSQL_USER:-esports}" \
  --mysql-password="${MYSQL_PASSWORD:-esportspass}" \
  --mysql-db="${MYSQL_DB:-esports_db}" \
  --mysql-ssl="${MYSQL_SSL:-off}" \
  --threads="${THREADS:-64}" \
  --rate="${RATE:-1000}" \
  --time="${TIME:-60}" \
  --report-interval="${REPORT_INTERVAL:-10}" \
  run
