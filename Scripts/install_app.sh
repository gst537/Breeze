#!/bin/bash
set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." >/dev/null 2>&1 && pwd )"
cd "$DIR"

echo "================================================================="
echo "Building & Installing YT Music.app to /Applications"
echo "================================================================="

# 1. Regenerate Xcode project
echo "==> Regenerating Xcode project with xcodegen..."
xcodegen generate

# 2. Build Release configuration
echo "==> Compiling Release binary..."
xcodebuild -scheme YouTubeMusicNative -configuration Release build -quiet

DERIVED_DATA_APP=$(ls -d /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Release/YouTubeMusicNative.app 2>/dev/null | head -n 1)

if [ -z "$DERIVED_DATA_APP" ] || [ ! -d "$DERIVED_DATA_APP" ]; then
    echo "Error: Release build product not found!"
    exit 1
fi

# 3. Stop running instances and clean stale state
echo "==> Stopping any running instances..."
killall YouTubeMusicNative 2>/dev/null || true
pkill -f "YT Music" 2>/dev/null || true

# 3.1 Clean conflicting legacy Safari WebApp if present
if [ -d "$HOME/Applications/YT Music.app" ]; then
    echo "==> Cleaning conflicting legacy Safari WebApp in ~/Applications..."
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$HOME/Applications/YT Music.app" 2>/dev/null || true
    mv "$HOME/Applications/YT Music.app" "$HOME/.Trash/YT Music (Old Safari WebApp).app" 2>/dev/null || true
fi

# 3.2 Clear bad autosaved window frame positions
defaults delete com.tarungs.YouTubeMusicNative "NSWindow Frame YTMMainWindow" 2>/dev/null || true

# 4. Deploy to /Applications/YT Music.app
APP_DEST="/Applications/YT Music.app"
echo "==> Installing to $APP_DEST..."
rm -rf "$APP_DEST"
cp -R "$DERIVED_DATA_APP" "$APP_DEST"

# 4.1 Set executable and bundle name to YT Music
if [ -f "$APP_DEST/Contents/MacOS/YouTubeMusicNative" ]; then
    mv "$APP_DEST/Contents/MacOS/YouTubeMusicNative" "$APP_DEST/Contents/MacOS/YT Music"
    /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable 'YT Music'" "$APP_DEST/Contents/Info.plist"
fi

# 4.2 Strip quarantine attributes
xattr -cr "$APP_DEST"

# 5. Codesign ad-hoc with entitlements
echo "==> Code signing application bundle..."
codesign --force --deep --sign - "$APP_DEST"

# 6. Register with macOS LaunchServices & Spotlight
echo "==> Registering with LaunchServices & Spotlight..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f -R -trusted "$APP_DEST"
mdimport "$APP_DEST" 2>/dev/null || true

echo "================================================================="
echo "YT Music.app successfully installed in /Applications!"
echo "Bundle ID: com.tarungs.YouTubeMusicNative"
echo "Display Name: YT Music"
echo "================================================================="

# 7. Launch
echo "==> Launching YT Music..."
open "$APP_DEST"
