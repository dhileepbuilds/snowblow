#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

VERSION="${1:-${VERSION:-}}"
if [[ -z "$VERSION" ]]; then
  if command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    VERSION="$(git tag --list 'v[0-9]*.[0-9]*.[0-9]*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sed 's/^v//' | sort -t. -k1,1n -k2,2n -k3,3n | tail -n1 || true)"
  fi
fi
VERSION="${VERSION:-1.0.0}"
VERSION="${VERSION#v}"

BUILD_NUMBER="${BUILD_NUMBER:-}"
if [[ -z "$BUILD_NUMBER" ]]; then
  if command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
  else
    BUILD_NUMBER="1"
  fi
fi

echo "Building SnowballGame v${VERSION} (${BUILD_NUMBER}) (release)..."
swift build -c release

APP_DIR="$SCRIPT_DIR/dist/SnowballGame.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$SCRIPT_DIR/dist"

cp "$SCRIPT_DIR/.build/release/SnowballGame" "$APP_DIR/Contents/MacOS/SnowballGame"
cp "$SCRIPT_DIR/Info.plist" "$APP_DIR/Contents/Info.plist"
chmod +x "$APP_DIR/Contents/MacOS/SnowballGame"

if [[ -x /usr/libexec/PlistBuddy ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP_DIR/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$APP_DIR/Contents/Info.plist"
fi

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

# Package versioned DMG installer (drag-to-Applications)
DIST_DMG="$SCRIPT_DIR/dist/SnowballGame-${VERSION}.dmg"
if command -v hdiutil >/dev/null 2>&1; then
  DMG_STAGING="$SCRIPT_DIR/.build/dmg-staging"
  rm -rf "$DMG_STAGING" "$DIST_DMG"
  mkdir -p "$DMG_STAGING"
  cp -R "$APP_DIR" "$DMG_STAGING/SnowballGame.app"
  ln -s /Applications "$DMG_STAGING/Applications"
  hdiutil create \
    -volname "Snowball Game ${VERSION}" \
    -srcfolder "$DMG_STAGING" \
    -ov -format UDZO \
    "$DIST_DMG" >/dev/null
  rm -rf "$DMG_STAGING"
  echo "Release DMG ready at: $DIST_DMG"
fi

# Package versioned PKG installer (standard macOS Installer package into /Applications)
DIST_PKG="$SCRIPT_DIR/dist/SnowballGame-${VERSION}.pkg"
if command -v pkgbuild >/dev/null 2>&1; then
  PKG_ROOT="$SCRIPT_DIR/.build/pkg-root"
  rm -rf "$PKG_ROOT" "$DIST_PKG"
  mkdir -p "$PKG_ROOT/Applications"
  cp -R "$APP_DIR" "$PKG_ROOT/Applications/SnowballGame.app"
  pkgbuild \
    --root "$PKG_ROOT" \
    --identifier "local.snowballgame.app" \
    --version "$VERSION" \
    --install-location "/" \
    "$DIST_PKG" >/dev/null
  rm -rf "$PKG_ROOT"
  echo "Release PKG ready at: $DIST_PKG"
fi

echo "App bundle ready at: $APP_DIR"
echo "Launch with: open \"$APP_DIR\""
