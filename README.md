# OpenPGP Key Expiry Demos

This repository contains three small demos that verify the same cleartext-signed fixture with:

- Node + OpenPGP.js
- iOS + Gopenpgp
- JVM BouncyCastle, matching the Android verification style

The included fixture set is fake test data only:

- fake public key
- fake signed message
- no production armored key content
- no production signed message block content

## What This Repo Demonstrates

The fixture was signed before the test key expired.

That means:

- the key is expired at verification time
- the signature creation time is earlier than the key expiry time
- all three demos should still verify successfully

This repository is for expiry-behavior research. It does not ship any production key material.

## Layout

- `fixtures/`
  - shared fake public key and fake signed message
- `node/`
  - OpenPGP.js demo
- `ios/`
  - Swift Package demo using `Gopenpgp.xcframework`
- `android-jvm/`
  - JVM demo using BouncyCastle jars
- `scripts/`
  - helper scripts to regenerate fixtures and run all demos

## Quick Start

### 1. Node

```bash
cd node
npm install
node verify.mjs
```

### 2. Android/JVM

```bash
cd android-jvm
./run.sh
```

### 3. iOS

Boot an iOS simulator first, then run:

```bash
cd ios
./run-on-simulator.sh
```

## Regenerate Fake Fixtures

If you want a fresh fake key and a fresh fake signed sample:

```bash
./scripts/generate-fixtures.sh
```

That script uses `gpg --faked-system-time` to create a historical signature that predates key expiry.

## Notes

- The Android demo here is a plain JVM probe, not a Gradle Android app.
- The iOS demo vendors `Gopenpgp.xcframework` so it can run without depending on the original monorepo.
- The signed JSON field values are not important for verification behavior. The OpenPGP signature packet timestamp is what matters for this experiment.
