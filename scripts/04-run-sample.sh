#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SAMPLE_REPO="$ROOT/third_party/devops-helpers"
SAMPLE_APP="$SAMPLE_REPO/sample-app"
IMAGE="sample-app:dockerfile-method"

mkdir -p "$ROOT/logs" "$ROOT/third_party"

if [[ ! -f "$SAMPLE_APP/GraphAnalysis.py" ]]; then
  git clone --depth 1 https://github.com/elisska/devops-helpers.git "$SAMPLE_REPO"
fi

docker build \
  -f "$SAMPLE_APP/Dockerfile" \
  -t "$IMAGE" \
  "$SAMPLE_APP"

docker rm -f sample-default >/dev/null 2>&1 || true
docker run -d \
  --name sample-default \
  -p 8050:8050 \
  "$IMAGE"

echo "waiting for http://127.0.0.1:8050"
ready=0
for _ in $(seq 1 40); do
  if curl -fsS http://127.0.0.1:8050/_dash-layout | grep -q "SQL Object Dependencies"; then
    ready=1
    break
  fi
  sleep 3
done

docker ps --filter name=sample-default
echo "---- logs ----"
docker logs sample-default
if [[ "$ready" -ne 1 ]]; then
  echo "sample UI did not become ready" >&2
  exit 1
fi
echo "---- layout nodes from the image csv ----"
curl -fsS http://127.0.0.1:8050/_dash-layout | grep -oE '[A-Z]+(\*[A-Z0-9_]+){2}' | sort -u
echo "task 4 ready: http://127.0.0.1:8050"
