#!/usr/bin/env bash
# One config = (mode, sleep). Idle 30 s, then 200 pings at random 50-400 ms gaps.
set -u
cd "$(dirname "$0")"
D="docker compose exec -T"
q() { docker compose exec -T db psql -U app -d app -At -F'|' -c "$1"; }
q "CREATE EXTENSION IF NOT EXISTS pg_stat_statements" >/dev/null
$D app php bin/console messenger:setup-transports -q
for rep in 1 2; do
 for cfg in "notify 1" "notify 0.1" "poll 1" "poll 0.1"; do
  set -- $cfg; mode=$1; slp=$2
  [ "$mode" = notify ] && un=1 || un=0
  tag="${mode}-sleep${slp}-rep${rep}"
  q "TRUNCATE messenger_messages" >/dev/null
  $D app rm -f /tmp/lat.csv
  $D -e USE_NOTIFY=$un app php bin/console messenger:consume async --sleep=$slp --time-limit=100 --no-ansi -q &
  W=$!
  sleep 5
  q "SELECT pg_stat_statements_reset()" >/dev/null
  q "SELECT xact_commit+xact_rollback FROM pg_stat_database WHERE datname='app'" > runs/$tag.x0
  sleep 30
  q "SELECT calls, replace(left(query,90), E'\n', ' ') FROM pg_stat_statements WHERE query NOT LIKE '%pg_stat%' AND query NOT LIKE '%pg_database%' ORDER BY calls DESC" > runs/$tag.idle
  q "SELECT xact_commit+xact_rollback FROM pg_stat_database WHERE datname='app'" > runs/$tag.x1
  $D -e USE_NOTIFY=$un app php bin/console app:send 200 $rep -q
  sleep 3
  $D app cat /tmp/lat.csv > runs/$tag.lat
  wait $W
  echo "$tag done: $(wc -l < runs/$tag.lat) latencies" | tee -a runs/log.txt
 done
done
echo ALLDONE >> runs/log.txt
