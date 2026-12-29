#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Building SnowballGame (release)..."
swift build -c release

APP_DIR="$SCRIPT_DIR/dist/SnowballGame.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp "$SCRIPT_DIR/.build/release/SnowballGame" "$APP_DIR/Contents/MacOS/SnowballGame"
cp "$SCRIPT_DIR/Info.plist" "$APP_DIR/Contents/Info.plist"
chmod +x "$APP_DIR/Contents/MacOS/SnowballGame"

# Package snowball-logo.jpg into AppIcon.icns using native macOS tools
LOGO_SRC="$SCRIPT_DIR/assets/snowball-logo.jpg"
if [[ -f "$LOGO_SRC" ]] && command -v sips >/dev/null 2>&1 && command -v iconutil >/dev/null 2>&1; then
  ICONSET_DIR="$SCRIPT_DIR/.build/AppIcon.iconset"
  rm -rf "$ICONSET_DIR"
  mkdir -p "$ICONSET_DIR"
  for size in 16 32 128 256 512; do
    double=$((size * 2))
    sips -s format png -z "$size" "$size" "$LOGO_SRC" --out "$ICONSET_DIR/icon_${size}x${size}.png" >/dev/null
    sips -s format png -z "$double" "$double" "$LOGO_SRC" --out "$ICONSET_DIR/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET_DIR" -o "$APP_DIR/Contents/Resources/AppIcon.icns"
  rm -rf "$ICONSET_DIR"
  echo "Bundled AppIcon.icns"
fi

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign - "$APP_DIR"
fi

# Optionally create a distributable ZIP for GitHub Releases
DIST_ZIP="$SCRIPT_DIR/dist/SnowballGame-macOS.zip"
if command -v ditto >/dev/null 2>&1; then
  rm -f "$DIST_ZIP"
  ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$DIST_ZIP"
  echo "Release archive ready at: $DIST_ZIP"
fi

echo "App bundle ready at: $APP_DIR"
echo "Launch with: open \"$APP_DIR\""
