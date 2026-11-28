#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="containerization:1.0"

docker build -t "$IMAGE" "$ROOT/app"

echo "---- image ----"
docker images "$IMAGE"
echo "---- history (final image has no Go toolchain) ----"
docker history "$IMAGE"
echo "---- smoke ----"
docker run --rm "$IMAGE" read
