#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="containerization:1.0"
NETWORK="hw-net"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  "$ROOT/scripts/08-build-multistage.sh"
fi

docker rm -f notes-a notes-b >/dev/null 2>&1 || true
docker network rm "$NETWORK" >/dev/null 2>&1 || true
docker network create "$NETWORK"

docker run -d \
  --name notes-a \
  --hostname notes-a \
  --network "$NETWORK" \
  "$IMAGE" \
  serve
docker run -d \
  --name notes-b \
  --hostname notes-b \
  --network "$NETWORK" \
  "$IMAGE" \
  serve

echo "waiting for both containers"
ready=0
for _ in $(seq 1 20); do
  if docker run --rm --network "$NETWORK" "$IMAGE" fetch http://notes-a:8080/health \
    && docker run --rm --network "$NETWORK" "$IMAGE" fetch http://notes-b:8080/health; then
    ready=1
    break
  fi
  sleep 1
done

echo "---- container on hw-net reaches notes-a by DNS name ----"
docker run --rm --network "$NETWORK" --name notes-client "$IMAGE" fetch http://notes-a:8080/health

echo "---- same name is not visible on the default bridge ----"
if docker run --rm "$IMAGE" fetch http://notes-a:8080/health; then
  echo "notes-a resolved outside hw-net" >&2
  exit 1
else
  echo "OK: notes-a has no DNS name outside hw-net"
fi

echo "---- network members ----"
docker network inspect "$NETWORK" --format '{{range .Containers}}{{.Name}} {{.IPv4Address}}{{println}}{{end}}'
docker ps --filter name=notes-

if [[ "$ready" -ne 1 ]]; then
  echo "network services did not become ready" >&2
  exit 1
fi
