#!/usr/bin/env bash
cd "$(dirname "$0")"
C="docker compose -f docker-compose.full.yml"
[ -f docker-compose.swagger.yml ] && C="$C -f docker-compose.swagger.yml"
FAILED=0
res(){ if [ "$1" = 0 ]; then echo "  [PASS] $2"; else echo "  [FAIL] $2"; FAILED=1; fi; }
jget(){ python3 -c "import sys,json;print(json.load(sys.stdin)$1)" 2>/dev/null; }

echo "postgres"
$C exec -T postgres pg_isready -U iteuser >/dev/null 2>&1; res $? "accepts connections"
n=$($C exec -T postgres psql -U iteuser -d postgres -tAc "select count(*) from pg_database where datname in ('oauth2','order_db')" 2>/dev/null)
[ "$n" = 2 ]; res $? "databases oauth2 + order_db exist"
t=$($C exec -T postgres psql -U iteuser -d order_db -tAc "select count(*) from information_schema.tables where table_schema='public'" 2>/dev/null)
[ "${t:-0}" -gt 0 ] 2>/dev/null; res $? "order_db has tables (Liquibase ran)"

echo "mongodb"
m=$($C exec -T mongodb sh -c 'mongosh --quiet -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --eval "db.adminCommand({ping:1}).ok"' 2>/dev/null | tail -1)
[ "$m" = 1 ]; res $? "authenticated ping"

echo "consul"
[ -n "$(curl -s localhost:8500/v1/status/leader | tr -d '"')" ]; res $? "has a leader"
for s in gateway customer-service order-service; do
  p=$(curl -s "localhost:8500/v1/health/service/$s?passing" | python3 -c 'import sys,json;print(len(json.load(sys.stdin)))' 2>/dev/null)
  [ "${p:-0}" -ge 1 ]; res $? "$s registered and passing"
done

echo "oauth2-server"
iss=$(curl -s localhost:9000/.well-known/openid-configuration | jget '["issuer"]')
[ "$iss" = "http://oauth2-server:9000" ]; res $? "issuer is http://oauth2-server:9000 (got: ${iss:-nothing})"
TOKEN=$(curl -s -u order-service-client:secret123 -d grant_type=client_credentials -d 'scope=customer.read customer.write' localhost:9000/oauth2/token | jget '["access_token"]')
[ -n "$TOKEN" ]; res $? "issues access tokens"

echo "gateway"
g=$(curl -s localhost:9999/actuator/health | jget '["status"]')
[ "$g" = UP ]; res $? "health is UP"

echo "end to end"
code=$(curl -s -o /dev/null -w '%{http_code}' localhost:9999/customer-service/api/customers -H "Authorization: Bearer $TOKEN")
[ "$code" = 200 ]; res $? "customer-service via gateway with token (HTTP $code)"
code=$(curl -s -o /dev/null -w '%{http_code}' localhost:9999/customer-service/api/customers)
[ "$code" = 401 ]; res $? "customer-service rejects requests without a token (HTTP $code)"
code=$(curl -s -o /dev/null -w '%{http_code}' localhost:9999/api/orders/api/customers)
[ "$code" = 200 ]; res $? "order-service -> customer-service call (HTTP $code)"

echo
[ "$FAILED" = 0 ] && echo "ALL CHECKS PASSED" || echo "SOME CHECKS FAILED - see the FAIL lines above"
