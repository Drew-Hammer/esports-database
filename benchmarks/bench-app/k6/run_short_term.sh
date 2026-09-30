#!/bin/sh
# Official cache-tier gate: 10k reads/s, 1k writes/s, 1,000 VUs.
# The script makes 5% of events writes, so 20k events/s clears both
# gates (about 19k reads and 1k writes). Average < 25 ms, P95 < 40 ms.
set -eu
cd "$(dirname "$0")"

BASE_URL="${BASE_URL:-http://127.0.0.1:8080}" \
RATE=20000 \
VUS=1000 \
DURATION=10m \
CHECK_LATENCY=1 \
AVG_MS=25 \
P95_MS=40 \
k6 run mix.js
