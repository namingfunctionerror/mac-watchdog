#!/bin/sh
# One check of the Mac: see docs/requirements.md.
set -eu
export LC_ALL=C

# shellcheck source=scripts/paths.sh
. "$(dirname "$0")/paths.sh"

log() {
  mkdir -p "$MW_LOGS"
  printf '%s %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$1" >>"$MW_LOGS/watchdog.log"
}

log "check"
