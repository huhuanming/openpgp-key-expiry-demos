#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
SIM_ID="$(xcrun simctl list devices booted | sed -n 's/.*(\([A-F0-9-]\{36\}\)) (Booted).*/\1/p' | head -n 1)"

if [[ -z "$SIM_ID" ]]; then
  echo "No booted iOS simulator found."
  echo "Boot a simulator first, then rerun this script."
  exit 1
fi

xcodebuild test \
  -scheme GPGExpiryIOSProbe \
  -destination "platform=iOS Simulator,id=$SIM_ID" \
  -only-testing:HarnessTests/HarnessTests/testProbe \
  2>&1 | sed -n '/PROBE_RESULT_BEGIN/,/PROBE_RESULT_END/p'
