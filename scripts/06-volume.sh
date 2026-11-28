#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="containerization:1.0"
VOLUME="hw-share"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  "$ROOT/scripts/08-build-multistage.sh"
fi

docker volume rm -f "$VOLUME" >/dev/null 2>&1 || true
docker volume create "$VOLUME"
docker run --rm -v "$VOLUME":/data alpine:3.21.10 chown 10001:10001 /data

echo "---- writer (container 1, image $IMAGE) ----"
docker run --rm \
  --name notes-writer \
  -v "$VOLUME":/data \
  "$IMAGE" \
  write "shared from container 1"

echo "---- reader (container 2, same image, same volume) ----"
docker run --rm \
  --name notes-reader \
  -v "$VOLUME":/data \
  "$IMAGE" \
  read

echo "---- volume ----"
docker volume inspect "$VOLUME"
