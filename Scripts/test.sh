#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cp "$ROOT/Tests/verify.swift" "$TMP/main.swift"
swiftc \
  "$ROOT/Sources/Soundscape/Models.swift" \
  "$ROOT/Sources/Soundscape/SoundGenerator.swift" \
  "$ROOT/Sources/Soundscape/SleepTimer.swift" \
  "$TMP/main.swift" \
  -o "$TMP/verify"
"$TMP/verify"
