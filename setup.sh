#!/usr/bin/env bash
# Starts PostgreSQL, installs the Symfony application and creates the queue table. Run once, from this directory.
set -eu
cd "$(dirname "$0")"
docker compose build
docker compose up -d
docker compose exec -T db psql -U app -d app -c "CREATE EXTENSION IF NOT EXISTS pg_stat_statements"
docker compose exec -T app composer install --no-interaction
cat > app/.env.local <<'ENV'
DATABASE_URL="postgresql://app:app@db:5432/app?serverVersion=19&charset=utf8"
USE_NOTIFY=1
ENV
docker compose exec -T app php bin/console messenger:setup-transports
mkdir -p runs
echo "ready: ./run.sh (about 14 minutes), ./run3.sh (about 8 minutes), ./run4.sh (about 3 minutes)"
