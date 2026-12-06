#!/usr/bin/env bash
# Packages a built Breeze.app into distributable .dmg, .zip, SHA256SUMS, and Homebrew Cask.

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

source "$ROOT/version.env"

VERSION="${RELEASE_VERSION:-$MARKETING_VERSION}"
VERSION="${VERSION#v}"
APP_BUNDLE="${1:-$ROOT/.build/app/Breeze.app}"
OUT_DIR="${OUT_DIR:-$ROOT/.build/release}"
REPO_SLUG="${REPO_SLUG:-gst537/YT_music}"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "ERROR: App bundle not found at $APP_BUNDLE" >&2
  echo "Run ./Scripts/build-app.sh release first." >&2
  exit 1
fi

DMG_NAME="Breeze-v${VERSION}-macOS.dmg"
ZIP_NAME="Breeze-v${VERSION}-macOS.zip"
DMG_PATH="$OUT_DIR/$DMG_NAME"
ZIP_PATH="$OUT_DIR/$ZIP_NAME"
STAGING_DIR="$OUT_DIR/dmg-staging"

rm -rf "$STAGING_DIR" "$DMG_PATH" "$ZIP_PATH"
mkdir -p "$OUT_DIR" "$STAGING_DIR"

echo "📦 Packaging Breeze v${VERSION}..."
ditto "$APP_BUNDLE" "$STAGING_DIR/Breeze.app"
ln -s /Applications "$STAGING_DIR/Applications"

# Compressed drag-to-Applications DMG
hdiutil create \
  -volname "Breeze" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH" >/dev/null

# Zipped app bundle fallback
ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_PATH"
rm -rf "$STAGING_DIR"

DMG_SHA256=$(shasum -a 256 "$DMG_PATH" | awk '{print $1}')
ZIP_SHA256=$(shasum -a 256 "$ZIP_PATH" | awk '{print $1}')

cat > "$OUT_DIR/SHA256SUMS.txt" <<SUMS
${DMG_SHA256}  ${DMG_NAME}
${ZIP_SHA256}  ${ZIP_NAME}
SUMS

# Generate Homebrew Cask formula for gst537/homebrew-breeze
mkdir -p "$ROOT/Casks"
cat > "$ROOT/Casks/breeze.rb" <<CASK
cask "breeze" do
  version "${VERSION}"
  sha256 "${DMG_SHA256}"

  url "https://github.com/${REPO_SLUG}/releases/download/v#{version}/Breeze-v#{version}-macOS.dmg"
  name "Breeze"
  desc "Native macOS YouTube Music player in Swift and SwiftUI"
  homepage "https://github.com/${REPO_SLUG}"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sequoia"

  app "Breeze.app"

  zap trash: [
    "~/Library/Application Support/com.breeze.music",
    "~/Library/Caches/com.breeze.music",
    "~/Library/Preferences/com.breeze.music.plist",
  ]

  caveats <<~EOS
    Breeze is ad-hoc signed without an Apple Developer ID certificate.
    Install with --no-quarantine or remove quarantine if Gatekeeper blocks launch:
      xattr -cr /Applications/Breeze.app
  EOS
end
CASK

cp "$ROOT/Casks/breeze.rb" "$OUT_DIR/breeze.rb"

echo "✅ Release artifacts created in $OUT_DIR:"
ls -lh "$DMG_PATH" "$ZIP_PATH" "$OUT_DIR/SHA256SUMS.txt" "$OUT_DIR/breeze.rb"
