#!/bin/bash
# Shared set-up: a temporary home and fake macOS commands.

setup_mac() {
  ROOT=$(cd "$BATS_TEST_DIRNAME/.." && pwd)
  export HOME="$BATS_TEST_TMPDIR/home"
  export FAKE="$BATS_TEST_TMPDIR/fake"
  export PATH="$ROOT/tests/fake-mac:$PATH"
  mkdir -p "$HOME" "$FAKE"
  # shellcheck source=scripts/paths.sh
  . "$ROOT/scripts/paths.sh"
  export LOG="$MW_LOGS/watchdog.log"
}
