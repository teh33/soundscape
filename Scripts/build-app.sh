#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP="$ROOT/dist/Soundscape.app"
BINARY="$ROOT/.build/release/Soundscape"

cd "$ROOT"
swift build -c release
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BINARY" "$APP/Contents/MacOS/Soundscape"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp -R "$ROOT/Resources/Audio" "$APP/Contents/Resources/Audio"
cp "$ROOT/Resources/AUDIO_SOURCES.md" "$APP/Contents/Resources/AUDIO_SOURCES.md"
cp "$ROOT/LICENSE" "$APP/Contents/Resources/LICENSE"
codesign --force --sign - "$APP"
printf 'Created %s\n' "$APP"
