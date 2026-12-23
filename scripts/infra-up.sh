#!/usr/bin/env bash
# Start shared infrastructure using the repo's OWN compose files, all attached to network ite-net.
# Usage: from repo root:  bash deploy-a07/scripts/infra-up.sh
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"; D="$REPO/deployment"; K="$REPO/deploy-a07"
docker network inspect ite-net >/dev/null 2>&1 || docker network create ite-net
cp -n "$K/init/03-a07-databases.sql" "$D/postgres/init_db/" || true
# Kafka brokers live on kafka-net only; attach them to ite-net too (override file)
cat > "$K/kafka.override.yml" <<'YML'
services:
  kafka1: {networks: [kafka-net, ite-net]}
  kafka2: {networks: [kafka-net, ite-net]}
  kafka3: {networks: [kafka-net, ite-net]}
networks:
  ite-net: {external: true}
YML
cat > "$K/vault.override.yml" <<'YML'
services:
  vault: {networks: [services_net, ite-net]}
networks:
  ite-net: {external: true}
YML
up(){ (cd "$D/$1" && shift && docker compose "$@"); }
up postgres -f docker-compose.yml up -d
up redis    -f docker-compose.yml up -d spring-redis
up minio    -f docker-compose.yml up -d
up consul   -f docker-compose.y*ml up -d
up mongodb  -f docker-compose.y*ml up -d
up kafka-cluster -f docker-compose.yml -f "$K/kafka.override.yml" up -d kafka1 kafka2 kafka3
up vault    -f docker-compose.yml -f "$K/vault.override.yml" up -d
sleep 8; bash "$K/scripts/create-dbs.sh"
docker ps --format 'table {{.Names}}\t{{.Status}}'
