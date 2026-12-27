#!/bin/sh
# Build "Mac Watchdog.app": build-notifier.sh APP_FOLDER
set -eu

source=$(cd "$(dirname "$0")/../notifier" && pwd)
app=$1
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$source/Info.plist" "$app/Contents/"
cp "$source/AppIcon.icns" "$app/Contents/Resources/"

# One program for Apple silicon and Intel.
parts=$(mktemp -d)
trap 'rm -rf "$parts"' EXIT
trap 'exit 1' HUP INT TERM
for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos13.0" "$source/main.swift" "$source/window.swift" -o "$parts/$arch"
done
lipo -create "$parts/arm64" "$parts/x86_64" -output "$app/Contents/MacOS/Mac Watchdog"

# With this certificate macOS keeps the permission between builds (ADR 0003).
# It contains the name of its owner, so a release is signed without it: MW_SIGN=-
identity=${MW_SIGN:-$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')}
codesign --force --sign "${identity:--}" "$app"
