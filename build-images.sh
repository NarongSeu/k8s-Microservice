#!/usr/bin/env bash
# Build (and optionally push) the container images used by the Kubernetes manifests.
# Run build-jars.sh first.
#
#   ./deployment/build-images.sh                                  # istad/<svc>:local
#   REGISTRY=ghcr.io/your-user TAG=v1 PUSH=1 ./deployment/build-images.sh
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"          # deployment/ is the build context
TAG="${TAG:-local}"
PREFIX="${REGISTRY:+$REGISTRY/}istad"

for svc in oauth2-server gateway customer-service order-service; do
  [ -f "artifacts/$svc.jar" ] || { echo "Missing artifacts/$svc.jar - run build-jars.sh first" >&2; exit 1; }
  image="$PREFIX/$svc:$TAG"
  docker build -f Dockerfile --build-arg "JAR_FILE=artifacts/$svc.jar" -t "$image" .
  if [ "${PUSH:-0}" = "1" ]; then docker push "$image"; fi
done

echo "Built images with prefix '$PREFIX' and tag '$TAG'."
