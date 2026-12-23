#!/usr/bin/env bash
# Build the Spring Boot jars and stage them in deployment/artifacts/ for `docker build`.
#
# Requirements: JDK 25 installed locally (the build's Java toolchain is 25) and
# access to Maven Central / the Gradle distribution.
#
# Run from anywhere:   ./deployment/build-jars.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# One Gradle invocation from the repo root (the composite build): the root
# settings.gradle includes istad-common, microservices (which nests the four
# service builds) and infrastructure. bootJar does not run tests.
./gradlew \
  :infrastructure:oauth2-server:bootJar \
  :infrastructure:gateway:bootJar \
  :customer-service:customer-service-main:bootJar \
  :order-service:order-service-main:bootJar \
  :product-service:bootJar

# If Gradle reports an unknown task path for a nested build, run the same
# `bootJar` task from IntelliJ's Gradle tool window instead - the jars land in
# the same build/libs folders that are staged below.

mkdir -p deployment/artifacts

stage() { # stage <build/libs dir> <artifact name>
  local jar
  jar="$(ls "$1"/*.jar 2>/dev/null | grep -v -- '-plain\.jar$' | head -n1 || true)"
  if [ -z "$jar" ]; then
    echo "ERROR: no bootJar found in $1" >&2
    exit 1
  fi
  cp "$jar" "deployment/artifacts/$2.jar"
  echo "staged $2  <-  $jar"
}

stage infrastructure/oauth2-server/build/libs                      oauth2-server
stage infrastructure/gateway/build/libs                            gateway
stage microservices/customer-service/customer-service-main/build/libs customer-service
stage microservices/order-service/order-service-main/build/libs       order-service
stage microservices/product-service/build/libs                     product-service

echo "Done. Next: docker compose -f deployment/docker-compose.full.yml up -d --build"
