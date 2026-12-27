#!/usr/bin/env bats

load helper

setup() {
  setup_mac
  : >"$FAKE/shown"
  VERSION=$(plutil -extract CFBundleShortVersionString raw "$ROOT/notifier/Info.plist")
  OUT="$BATS_TEST_TMPDIR/out"
  sh "$ROOT/scripts/package.sh" "$OUT"
  cd "$OUT"
}

@test "the release has an archive with a matching checksum" {
  shasum -a 256 -c "mac-watchdog-$VERSION.zip.sha256"
}

@test "the archive installs without a compiler and without the mark of a download" {
  touch "$FAKE/swiftc-fails"
  ditto -x -k "mac-watchdog-$VERSION.zip" unpacked
  xattr -w com.apple.quarantine '0081;0;Safari;' "unpacked/mac-watchdog-$VERSION/app/Mac Watchdog.app"
  "unpacked/mac-watchdog-$VERSION/scripts/install.sh"
  [ -x "$MW_NOTIFY" ]
  [ -e "$FAKE/loaded" ]
  [ "$(wc -l <"$FAKE/shown")" -eq 1 ]
  run ! xattr -p com.apple.quarantine "$MW_APP"
}

@test "the archive has only what a user needs" {
  ditto -x -k "mac-watchdog-$VERSION.zip" unpacked
  [ "$(find "unpacked/mac-watchdog-$VERSION" -mindepth 1 -maxdepth 1 -exec basename {} \; | LC_ALL=C sort | tr '\n' ' ')" = "LICENSE README.md app config scripts " ]
}
