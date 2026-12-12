#!/usr/bin/env bash
# Sparse traffic: 40 pings with random gaps of 1200-3000 ms (longer than --sleep=1). No idle measurement.
set -u
cd "$(dirname "$0")"
D="docker compose exec -T"
q() { docker compose exec -T db psql -U app -d app -At -F'|' -c "$1"; }
for rep in 1 2; do
 for cfg in "notify 1" "poll 1"; do
  set -- $cfg; mode=$1; slp=$2
  [ "$mode" = notify ] && un=1 || un=0
  tag="sparse-${mode}-sleep${slp}-rep${rep}"
  q "TRUNCATE messenger_messages" >/dev/null
  $D app rm -f /tmp/lat.csv
  $D -e USE_NOTIFY=$un app php bin/console messenger:consume async --sleep=$slp --time-limit=110 --no-ansi -q &
  W=$!
  sleep 5
  $D -e USE_NOTIFY=$un app php bin/console app:send 40 $rep 1200 3000 -q
  sleep 3
  $D app cat /tmp/lat.csv > runs/$tag.lat
  wait $W
  echo "$tag done: $(wc -l < runs/$tag.lat) latencies" | tee -a runs/log.txt
 done
done
echo SPARSEDONE >> runs/log.txt
