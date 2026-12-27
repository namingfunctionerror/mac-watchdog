#!/bin/sh
# Show whether the watchdog runs and what it saw last. Exit code 1: not loaded.
set -eu

# shellcheck source=scripts/paths.sh
. "$(dirname "$0")/paths.sh"

code=0
if launchctl print "gui/$(id -u)/$MW_LABEL" >/dev/null 2>&1; then
  echo "Agent: loaded"
else
  echo "Agent: not loaded"
  code=1
fi
log="$MW_LOGS/watchdog.log"
if [ -e "$log" ]; then
  printf 'Last check: %s\n' "$(cat "$log.1" "$log" 2>/dev/null | grep ' check: ' | tail -1)"
  echo "Notifications and errors:"
  events=$(cat "$log.1" "$log" 2>/dev/null | grep -E ' (notified|error): ' | tail -5)
  printf '%s\n' "${events:-none}"
  echo "Logs: $(du -sh "$MW_LOGS" | cut -f1) in $MW_LOGS"
fi
exit "$code"
