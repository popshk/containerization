#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$ROOT/logs"

run() {
  local name="$1"
  shift
  echo "======== $name ========"
  "$@" 2>&1 | tee "$ROOT/logs/${name}.log"
}

run 08-build-multistage "$ROOT/scripts/08-build-multistage.sh"
run 04-run-sample "$ROOT/scripts/04-run-sample.sh"
run 05-bind-mount "$ROOT/scripts/05-bind-mount.sh"
run 06-volume "$ROOT/scripts/06-volume.sh"
run 07-network "$ROOT/scripts/07-network.sh"
