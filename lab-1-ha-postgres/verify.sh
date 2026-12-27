#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p evidence
exec > >(tee "evidence/run-$(date +%Y%m%d-%H%M%S).log") 2>&1
sql() { docker compose exec -T -e PGPASSWORD=postgres "$1" psql -X -w -v ON_ERROR_STOP=1 -h "$2" -U postgres -d postgres -At -c "$3"; }
role() { sql "$1" "$1" 'SELECT pg_is_in_recovery();' 2>/dev/null; }
wait_for() { local n; for ((n=0;n<150;n++)); do if "$@"; then return 0; fi; sleep 2; done; echo 'Timeout'; return 1; }
ready() { local a b; a=$(role pg-master) || return 1; b=$(role pg-slave) || return 1; [[ "$a $b" == 'f t' || "$a $b" == 't f' ]]; }
proxy_ready() { [[ $(sql "$1" haproxy 'SELECT pg_is_in_recovery();' 2>/dev/null) == f ]]; }
sync_ready() { [[ $(sql "$1" "$1" "SELECT count(*) FROM pg_stat_replication WHERE sync_state='sync';" 2>/dev/null) == 1 ]]; }
row_exists() { [[ $(sql "$1" "$1" "SELECT count(*) FROM lab_replication WHERE id=$2 AND message='$3';" 2>/dev/null) == 1 ]]; }
echo '=== 1. Start ==='
docker compose up -d --build
wait_for ready
if [[ $(role pg-master) == f ]]; then leader=pg-master; replica=pg-slave; else leader=pg-slave; replica=pg-master; fi
wait_for sync_ready "$leader"
wait_for proxy_ready "$leader"
docker compose ps
docker compose exec -T "$leader" patronictl -c /$( [[ $leader == pg-master ]] && echo postgres0 || echo postgres1 ).yml list
printf 'Leader=%s Replica=%s\n' "$leader" "$replica"
echo '=== 2. Replication ==='
# Reset only the dedicated lab table.
sql "$leader" haproxy "CREATE TABLE IF NOT EXISTS lab_replication(id integer PRIMARY KEY, message text NOT NULL); TRUNCATE lab_replication; INSERT INTO lab_replication VALUES (1,'before failover');"
wait_for row_exists "$replica" 1 'before failover'
sql "$replica" "$replica" 'TABLE lab_replication;'
if output=$(sql "$replica" "$replica" "INSERT INTO lab_replication VALUES (99,'invalid write');" 2>&1); then echo 'ERROR: replica accepted write'; exit 1; fi
printf '%s\n' "$output"
[[ "$output" == *'read-only transaction'* ]]
echo '=== 3. Failover ==='
start=$(date +%s)
docker compose stop "$leader"
wait_for proxy_ready "$replica"
[[ $(role "$replica") == f ]]
echo "Failover observed after $(($(date +%s)-start)) seconds"
sql "$replica" haproxy "TABLE lab_replication;"
sql "$replica" haproxy "INSERT INTO lab_replication VALUES (2,'during outage');"
sql "$replica" haproxy 'TABLE lab_replication;'
echo '=== 4. Automatic recovery ==='
docker compose start "$leader"
wait_for ready
[[ $(role "$leader") == t ]]
wait_for row_exists "$leader" 2 'during outage'
wait_for sync_ready "$replica"
sql "$leader" "$leader" 'TABLE lab_replication;'
sql "$replica" "$replica" 'SELECT application_name,state,sync_state FROM pg_stat_replication;'
docker compose logs --no-color --tail=150 > evidence/cluster.log
echo 'PASS: replication, read-only replica, failover and automatic recovery'
