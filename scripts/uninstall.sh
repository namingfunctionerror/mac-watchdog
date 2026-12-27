#!/bin/sh
# Remove the watchdog with its settings, state and logs.
set -eu

# A function, because the script may delete itself.
main() {
  # shellcheck source=scripts/paths.sh
  . "$(dirname "$0")/paths.sh"
  domain="gui/$(id -u)"
  if launchctl print "$domain/$MW_LABEL" >/dev/null 2>&1; then
    launchctl bootout "$domain/$MW_LABEL" || true
  fi
  "$MW_LSREGISTER" -u "$MW_APP" >/dev/null 2>&1 || true
  rm -f "$MW_PLIST"
  rm -rf "$MW_HOME" "$MW_LOGS"
  echo "Removed."
  exit 0
}

main
