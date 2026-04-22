#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="AI Notifier"
EXEC_NAME="AINotifier"
BUILD_DIR="build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

SOURCES=$(find Sources -name "*.swift" -type f)

SDK_PATH=$(xcrun --sdk macosx --show-sdk-path)

echo "Compiling Swift sources..."
xcrun swiftc \
    -O \
    -target arm64-apple-macos14 \
    -swift-version 5 \
    -sdk "$SDK_PATH" \
    -framework AppKit \
    -framework SwiftUI \
    -framework ServiceManagement \
    -o "$MACOS_DIR/$EXEC_NAME" \
    $SOURCES

cp Resources/Info.plist "$CONTENTS/Info.plist"
printf 'APPL????' > "$CONTENTS/PkgInfo"

echo "Ad-hoc signing..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo
echo "Built: $APP_BUNDLE"
echo "Launch: open \"$APP_BUNDLE\""
