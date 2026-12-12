#!/usr/bin/env bash
# Long idle window: one LISTEN/NOTIFY worker, no messages, 150 s. get_notify_timeout is 60 s, so two or three timeout wake-ups fit.
set -u
cd "$(dirname "$0")"
D="docker compose exec -T"
q() { docker compose exec -T db psql -U app -d app -At -F'|' -c "$1"; }
q "TRUNCATE messenger_messages" >/dev/null
$D -e USE_NOTIFY=1 app php bin/console messenger:consume async --sleep=1 --time-limit=200 --no-ansi -q &
W=$!
sleep 5
q "SELECT pg_stat_statements_reset()" >/dev/null
sleep 150
q "SELECT calls, replace(left(query,90), E'\n', ' ') FROM pg_stat_statements WHERE query NOT LIKE '%pg_stat%' AND query NOT LIKE '%pg_database%' ORDER BY calls DESC" > runs/notify-long-idle150.idle
wait $W
echo "long idle done" | tee -a runs/log.txt
