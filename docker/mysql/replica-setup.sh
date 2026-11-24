#!/bin/bash
# One-shot: wait for primary + replicas, then attach both replicas via GTID.
set -euo pipefail

ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-rootpass}"
REPL_PASSWORD="${MYSQL_REPL_PASSWORD:-replpass}"
PRIMARY_HOST="${PRIMARY_HOST:-mysql-primary}"
REPLICAS="${REPLICAS:-mysql-replica-1 mysql-replica-2}"

mysql_q() {
  local host="$1"; shift
  mysql -h"${host}" -uroot -p"${ROOT_PASSWORD}" --protocol=TCP "$@"
}

wait_mysql() {
  local host="$1"
  echo "[replica-setup] waiting for ${host}"
  # Windows Docker Desktop / first-boot seed can be slow — allow ~6 minutes.
  for _ in $(seq 1 180); do
    if mysqladmin ping -h"${host}" -uroot -p"${ROOT_PASSWORD}" --protocol=TCP --silent 2>/dev/null; then
      return 0
    fi
    sleep 2
  done
  echo "[replica-setup] timed out waiting for ${host}" >&2
  return 1
}

wait_mysql "${PRIMARY_HOST}"

echo "[replica-setup] waiting for primary schema"
schema_ok=0
for _ in $(seq 1 180); do
  if mysql_q "${PRIMARY_HOST}" -Nse "SELECT COUNT(*) FROM esports_db.GAME;" 2>/dev/null | grep -q '[1-9]'; then
    schema_ok=1
    break
  fi
  sleep 2
done
if [[ "${schema_ok}" -ne 1 ]]; then
  echo "[replica-setup] timed out waiting for esports_db.GAME on ${PRIMARY_HOST}" >&2
  echo "[replica-setup] check: docker compose logs mysql-primary" >&2
  exit 1
fi
mysql_q "${PRIMARY_HOST}" -Nse "SELECT COUNT(*) FROM esports_db.GAME;" >/dev/null
echo "[replica-setup] primary schema ready"

for host in ${REPLICAS}; do
  wait_mysql "${host}"

  io_running="$(mysql_q "${host}" -Nse "SHOW REPLICA STATUS;" 2>/dev/null | awk -F'\t' '{print $1}' || true)"
  # SHOW REPLICA STATUS as vertical is easier:
  if mysql_q "${host}" -e "SHOW REPLICA STATUS\G" 2>/dev/null | grep -q "Replica_IO_Running: Yes"; then
    echo "[replica-setup] ${host} already replicating"
    continue
  fi

  echo "[replica-setup] configuring ${host}"
  mysql_q "${host}" -e "
    STOP REPLICA;
    CHANGE REPLICATION SOURCE TO
      SOURCE_HOST='${PRIMARY_HOST}',
      SOURCE_PORT=3306,
      SOURCE_USER='repl',
      SOURCE_PASSWORD='${REPL_PASSWORD}',
      SOURCE_AUTO_POSITION=1,
      GET_SOURCE_PUBLIC_KEY=1;
    START REPLICA;
  "

  echo "[replica-setup] ${host} waiting for IO thread"
  ok=0
  for _ in $(seq 1 60); do
    if mysql_q "${host}" -e "SHOW REPLICA STATUS\G" 2>/dev/null | grep -q "Replica_IO_Running: Yes"; then
      ok=1
      break
    fi
    sleep 2
  done

  echo "[replica-setup] ${host} status:"
  mysql_q "${host}" -e "SHOW REPLICA STATUS\G" | \
    grep -E 'Source_Host|Replica_IO_Running|Replica_SQL_Running|Seconds_Behind_Source|Last_IO_Errno|Last_IO_Error|Last_Errno|Last_Error' || true

  if [[ "${ok}" -ne 1 ]]; then
    echo "[replica-setup] ${host} failed to start replication IO thread" >&2
    echo "[replica-setup] full replica status follows:" >&2
    mysql_q "${host}" -e "SHOW REPLICA STATUS\G" >&2 || true
    exit 1
  fi
done

echo "[replica-setup] done"
