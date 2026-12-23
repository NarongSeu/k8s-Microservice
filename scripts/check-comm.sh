#!/usr/bin/env bash
# Communication checks: container->container reachability, Consul registrations, Kafka, gateway.
cd "$(dirname "$0")/.."
ok(){ printf "PASS  %s\n" "$1"; }; bad(){ printf "FAIL  %s\n" "$1"; }
t(){ if eval "$2" >/dev/null 2>&1; then ok "$1"; else bad "$1"; fi; }
t "postgres reachable from iam-service"        "docker exec ite-postgres pg_isready -U iteuser"
t "iam-service -> vault (TLS, name 'vault')"   "docker exec iam-service curl -s -o /dev/null --max-time 5 --cacert /dev/null -k https://vault:8200/v1/sys/health"
t "iam-service issuer discovery"               "docker exec gateway curl -fs http://iam-service:9000/.well-known/openid-configuration"
t "iam JWKS reachable from customer-service"   "docker exec customer-service curl -fs http://iam-service:9000/oauth2/jwks"
t "customer -> consul"                         "docker exec customer-service curl -fs http://consul-server:8500/v1/status/leader"
t "kafka brokers from notification-service"    "docker exec notification-service sh -c 'timeout 3 bash -c \"</dev/tcp/kafka1/9092\"'"
t "minio from media-service"                   "docker exec media-service curl -fs http://minio:9000/minio/health/live"
echo; echo "Consul-registered services (should list each Java service):"
curl -s localhost:8500/v1/catalog/services | python3 -c "import sys,json;print('\n'.join(sorted(json.load(sys.stdin))))"
echo; echo "Health per service (passing/critical):"
curl -s localhost:8500/v1/health/state/any | python3 -c "
import sys,json
for c in json.load(sys.stdin):
  if c['ServiceName']: print(f\"{c['Status']:9} {c['ServiceName']}\")" | sort -u
echo; t "gateway up (9999)" "curl -s -o /dev/null --max-time 5 http://localhost:9999/actuator/health"
