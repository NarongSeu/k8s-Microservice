#!/usr/bin/env bash
# Build bootJars. Dependencies come from the repo's Nexus (localhost:8087) — see DEPLOY-A07.md step 2.
# Usage: bash deploy-a07/scripts/build-jars.sh [service ...]   (default: all Java services)
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"; OUT="$REPO/deploy-a07/artifacts"; mkdir -p "$OUT"
EXTRA=(${GRADLE_EXTRA:-})   # e.g. GRADLE_EXTRA="-Pnexus.user=admin -Pnexus.password=xxx"
build(){ # name build-dir gradle-task jar-search-dir
  echo "=== $1"; "$REPO/gradlew" -p "$REPO/$2" "$3" "${EXTRA[@]}" -x test
  jar=$(find "$REPO/${4:-$2}" -path '*build/libs/*.jar' ! -name '*plain*' | head -1)
  [ -n "$jar" ] && cp "$jar" "$OUT/$1.jar" && echo "-> $OUT/$1.jar" || { echo "NO JAR for $1"; return 1; }; }
ALL="config-server gateway-server iam-service customer-service order-service product-service media-service notification-service business-service"
for s in ${@:-$ALL}; do
  case $s in
    config-server|gateway-server) build $s infrastructure ":$s:bootJar" infrastructure/$s ;;
    iam-service)   build $s microservices/iam-service :iam-main:bootJar microservices/iam-service/iam-main ;;
    customer-service|order-service|media-service) build $s microservices/$s ":$s-main:bootJar" microservices/$s/$s-main ;;
    *) build $s microservices/$s bootJar ;;
  esac
done
