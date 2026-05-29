#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/.build/release"
APP_DIR="$ROOT_DIR/dist/Iwa.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
SOURCE_RESOURCES_DIR="$ROOT_DIR/Resources"

cd "$ROOT_DIR"
swift build -c release

rm -rf "$APP_DIR"
rm -rf "$ROOT_DIR/dist/AllList.app"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BUILD_DIR/Iwa" "$MACOS_DIR/Iwa"
cp "$SOURCE_RESOURCES_DIR/logo.icns" "$RESOURCES_DIR/logo.icns"
cp "$SOURCE_RESOURCES_DIR/logo.png" "$RESOURCES_DIR/logo.png"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Iwa</string>
    <key>CFBundleIdentifier</key>
    <string>com.chaordex.Iwa</string>
    <key>CFBundleName</key>
    <string>Iwa</string>
    <key>CFBundleDisplayName</key>
    <string>Iwa</string>
    <key>CFBundleIconFile</key>
    <string>logo</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "$APP_DIR"
