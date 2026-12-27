#!/bin/sh
# Build the release archive: package.sh OUTPUT_FOLDER
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$1"
out=$(cd "$1" && pwd)
version=$(plutil -extract CFBundleShortVersionString raw "$root/notifier/Info.plist")
name="mac-watchdog-$version"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
mkdir -p "$tmp/$name/app" "$tmp/$name/scripts"
MW_SIGN=- "$root/scripts/build-notifier.sh" "$tmp/$name/app/Mac Watchdog.app"
cp "$root/LICENSE" "$root/README.md" "$tmp/$name/"
cp -R "$root/config" "$tmp/$name/config"
for script in install uninstall status watchdog paths; do
  cp "$root/scripts/$script.sh" "$tmp/$name/scripts/"
done
cp "$root/scripts/measure.awk" "$tmp/$name/scripts/"

rm -f "$out/$name.zip"
ditto -c -k --keepParent "$tmp/$name" "$out/$name.zip"
(cd "$out" && shasum -a 256 "$name.zip" >"$name.zip.sha256")
echo "$out/$name.zip"
