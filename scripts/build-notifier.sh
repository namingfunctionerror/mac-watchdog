#!/bin/sh
# Build "Mac Watchdog.app": build-notifier.sh APP_FOLDER
set -eu

source=$(cd "$(dirname "$0")/../notifier" && pwd)
app=$1
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$source/Info.plist" "$app/Contents/"
cp "$source/AppIcon.icns" "$app/Contents/Resources/"
swiftc -O "$source/notify.swift" -o "$app/Contents/MacOS/Mac Watchdog"

# With this certificate macOS keeps the permission between builds (ADR 0003).
identity=$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')
codesign --force --sign "${identity:--}" "$app"
