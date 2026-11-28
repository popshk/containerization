#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SAMPLE_APP="$ROOT/third_party/devops-helpers/sample-app"
BASE_IMAGE="sample-app:dockerfile-method"
IMAGE="sample-app:entrypoint"

if ! docker image inspect "$BASE_IMAGE" >/dev/null 2>&1; then
  "$ROOT/scripts/04-run-sample.sh"
fi

docker build \
  -f "$ROOT/sample/Dockerfile-entrypoint" \
  -t "$IMAGE" \
  "$ROOT/sample"

stage="$ROOT/third_party/bind-mount"
rm -rf "$stage"
mkdir -p "$stage"
cp "$SAMPLE_APP/GraphAnalysis.py" "$stage/"
cp "$ROOT/data/obj_dependency_data2.csv" "$stage/"
chmod 755 "$stage"
chmod 644 "$stage"/*

docker rm -f sample-bind >/dev/null 2>&1 || true
docker run -d \
  --name sample-bind \
  --read-only \
  --tmpfs /tmp \
  -e PYTHONDONTWRITEBYTECODE=1 \
  -v "$stage":/app \
  -p 8052:8050 \
  "$IMAGE" \
  obj_dependency_data2.csv

echo "waiting for http://127.0.0.1:8052"
ready=0
for _ in $(seq 1 40); do
  if curl -fsS http://127.0.0.1:8052/_dash-layout | grep -q "RPT_REVENUE"; then
    ready=1
    break
  fi
  sleep 3
done

echo "---- mounted csv ----"
cat "$stage/obj_dependency_data2.csv"
docker ps --filter name=sample-bind
echo "---- logs ----"
docker logs sample-bind
if [[ "$ready" -ne 1 ]]; then
  echo "bind-mount UI did not become ready" >&2
  exit 1
fi
echo "---- layout nodes from the mounted file ----"
curl -fsS http://127.0.0.1:8052/_dash-layout | grep -oE '[A-Z]+(\*[A-Z0-9_]+){2}' | sort -u
echo "task 5 ready: http://127.0.0.1:8052"
