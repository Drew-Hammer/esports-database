#!/bin/sh
# Shape check against the Go harness on :8080. Not an SLO pass.
# Start the harness first: cd benchmarks/bench-app && go run ./cmd/bench-app
set -eu
cd "$(dirname "$0")"

BASE_URL="${BASE_URL:-http://127.0.0.1:8080}" \
RATE=20 \
VUS=5 \
DURATION=30s \
k6 run mix.js
