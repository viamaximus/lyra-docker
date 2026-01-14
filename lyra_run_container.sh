#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

# Required env vars for compose build args + parallel builds
export NPROC="$(nproc)"
export LOCAL_UID="$(id -u)"
export LOCAL_GID="$(id -g)"

echo "Project dir: $PROJECT_DIR"
echo "LOCAL_UID:GID = ${LOCAL_UID}:${LOCAL_GID}"
echo "NPROC         = ${NPROC}"

mkdir -p .cache .ccache

# Avoid bake/buildx warning if COMPOSE_BAKE is enabled in your environment
export COMPOSE_BAKE=false

if [[ "${1:-}" == "--no-cache" ]]; then
  echo "Building image (no cache)..."
  docker compose build --no-cache
else
  echo "Building image (with cache if available)..."
  docker compose build
fi

echo "Starting container..."
exec docker compose run --rm lyra
