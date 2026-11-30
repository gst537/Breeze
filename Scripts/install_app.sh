#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/gst537/Breeze.git"
SCRIPT_PATH="${BASH_SOURCE[0]:-}"

if [[ -n "$SCRIPT_PATH" && -f "$SCRIPT_PATH" ]]; then
    ROOT="$(cd "$(dirname "$SCRIPT_PATH")/.." && pwd)"
else
    ROOT=""
fi

if [[ -z "$ROOT" || ! -f "$ROOT/Package.swift" ]]; then
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TMP_DIR"' EXIT
    echo "Downloading Breeze source..."
    git clone --depth 1 "$REPO_URL" "$TMP_DIR/Breeze"
    exec "$TMP_DIR/Breeze/Scripts/install_app.sh"
fi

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
