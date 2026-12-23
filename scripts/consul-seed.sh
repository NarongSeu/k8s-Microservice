#!/usr/bin/env bash
# customer-service / order-service read their DB settings from Consul KV (config/<svc>/data, YAML). Seeds them.
set -euo pipefail; cd "$(dirname "$0")/.."; set -a; . ./.env; set +a
put(){ docker exec consul-server consul kv put "$1" "$2" >/dev/null && echo "seeded $1"; }
put config/customer-service/data "mongodb:
  host: mongodb
  port: 27017
  username: mongod
  password: ${MONGO_PASSWORD:?set MONGO_PASSWORD in .env (from deployment/mongodb compose)}
  authentication-database: admin
  database: customer_db"
put config/order-service/data "db:
  r2dbc:
    url: r2dbc:postgresql://ite-postgres:5432/order_db
    username: iteuser
    password: ${DB_PASSWORD}"
