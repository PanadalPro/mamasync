#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_PATH="$ROOT_DIR/build/macos/Build/Products/Release/mamasync.app"
OUTPUT_DIR="$ROOT_DIR/dist/macos"

cd "$ROOT_DIR"

flutter pub get
flutter build macos --release "$@"

codesign --verify --deep --strict --verbose=2 "$APP_PATH"

VERSION="$(/usr/libexec/PlistBuddy \
    -c 'Print :CFBundleShortVersionString' \
    "$APP_PATH/Contents/Info.plist")"
DMG_PATH="$OUTPUT_DIR/MamaSync-$VERSION.dmg"
STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/mamasync-dmg.XXXXXX")"
trap 'rm -rf "$STAGING_DIR"' EXIT

mkdir -p "$OUTPUT_DIR"
ditto "$APP_PATH" "$STAGING_DIR/MamaSync.app"
ln -s /Applications "$STAGING_DIR/Applications"

hdiutil create \
    -volname MamaSync \
    -srcfolder "$STAGING_DIR" \
    -format UDZO \
    -ov \
    "$DMG_PATH"

echo "Created $DMG_PATH"
