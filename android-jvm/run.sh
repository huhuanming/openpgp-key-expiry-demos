#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
LIB_DIR="$ROOT_DIR/lib"
SRC_DIR="$ROOT_DIR/src"

javac --release 17 -cp "$LIB_DIR/*" "$SRC_DIR/VerifyAndroidBC.java"
java -cp "$SRC_DIR:$LIB_DIR/*" VerifyAndroidBC
