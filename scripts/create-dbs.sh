#!/usr/bin/env bash
# Create the extra databases on an already-running ite-postgres (safe to re-run).
set -euo pipefail
for db in order_db customer_db iam-service product_db media payment_db analytics_db; do
  exists=$(docker exec ite-postgres psql -U iteuser -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$db'")
  if [ "$exists" != "1" ]; then docker exec ite-postgres psql -U iteuser -d postgres -c "CREATE DATABASE \"$db\""; echo "created $db"; else echo "exists  $db"; fi
done
