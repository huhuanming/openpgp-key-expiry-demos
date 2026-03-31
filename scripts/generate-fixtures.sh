#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TMP_DIR="$ROOT_DIR/.tmp"
GNUPG_DIR="$TMP_DIR/gnupg"
FIXTURE_DIR="$ROOT_DIR/fixtures"

rm -rf "$TMP_DIR"
mkdir -p "$GNUPG_DIR" "$FIXTURE_DIR"
chmod 700 "$GNUPG_DIR"

export GNUPGHOME="$GNUPG_DIR"

gpg --batch --pinentry-mode loopback --passphrase '' \
  --faked-system-time 20250101T000000 \
  --quick-generate-key 'expiry-demo <demo@example.invalid>' rsa4096 sign 20250102T000000

cat > "$FIXTURE_DIR/message.json" <<'EOF'
{
  "kind": "openpgp-key-expiry-demo",
  "note": "This is a fake fixture generated for cross-platform verification demos.",
  "createdForTest": "2025-01-01T12:00:00Z",
  "expectedBehavior": "signature was created before key expiry"
}
EOF

gpg --batch --yes --armor --export 'expiry-demo <demo@example.invalid>' > "$FIXTURE_DIR/public_key.asc"

gpg --batch --yes --pinentry-mode loopback --passphrase '' \
  --faked-system-time 20250101T120000 \
  --armor --clearsign \
  --output "$FIXTURE_DIR/signed_before_expiry.asc" \
  "$FIXTURE_DIR/message.json"

KEY_COLONS="$(gpg --show-keys --with-colons "$FIXTURE_DIR/public_key.asc" | awk -F: '/^pub:/ { print; exit }')"
export KEY_COLONS
export FIXTURE_DIR

python3 - <<'PY'
import json
import os

line = os.environ["KEY_COLONS"].split(":")
created = int(line[5])
expires = int(line[6])
out = {
    "uid": "expiry-demo <demo@example.invalid>",
    "keyCreatedUnix": created,
    "keyExpiresUnix": expires,
    "note": "Fake public key for local verification demos only.",
}
with open(os.path.join(os.environ["FIXTURE_DIR"], "fixture-info.json"), "w", encoding="utf-8") as f:
    json.dump(out, f, indent=2)
    f.write("\n")
PY

echo "Fixtures regenerated in $FIXTURE_DIR"
