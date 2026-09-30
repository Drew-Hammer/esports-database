#!/bin/sh
# Official cache-tier gate: 100k reads/s, 10k writes/s, 10,000 VUs.
# Average < 10 ms, P95 < 25 ms. Do not run this against Docker and call it a pass.
set -eu
cd "$(dirname "$0")"

BASE_URL="${BASE_URL:-http://127.0.0.1:8080}" \
RATE=200000 \
VUS=10000 \
DURATION=10m \
CHECK_LATENCY=1 \
AVG_MS=10 \
P95_MS=25 \
k6 run mix.js
