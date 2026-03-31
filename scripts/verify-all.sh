#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "[node]"
(
  cd "$ROOT_DIR/node"
  npm install
  node verify.mjs
)

echo
echo "[android-jvm]"
(
  cd "$ROOT_DIR/android-jvm"
  ./run.sh
)

echo
echo "[ios]"
(
  cd "$ROOT_DIR/ios"
  ./run-on-simulator.sh
)
