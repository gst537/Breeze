#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "Building release app..."
./Scripts/build-app.sh release unsigned

APP_BUNDLE="$ROOT/.build/app/Breeze.app"
DEST="/Applications/Breeze.app"

echo "Stopping any running instance..."
killall "Breeze" 2>/dev/null || killall "YT Music" 2>/dev/null || killall "Kaset" 2>/dev/null || true
sleep 1

echo "Installing to $DEST..."
rm -rf "$DEST"
cp -R "$APP_BUNDLE" "$DEST"

echo "Signing installed app..."
codesign --force --deep --sign - "$DEST"

echo "Launching $DEST..."
open "$DEST"

echo "Done! Breeze is running from $DEST"

