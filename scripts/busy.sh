#!/bin/sh
# The busiest processes right now, for the window of the app. Changes nothing.
set -eu
# As in watchdog.sh.
unset LC_ALL
export LANG=C LC_TIME=C LC_NUMERIC=C LC_CTYPE=en_US.UTF-8

here=$(dirname "$0")
# shellcheck source=scripts/paths.sh
. "$here/paths.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

# setting NAME DEFAULT: watchdog.sh reports wrong values, here the default is enough
setting() {
  value=$(sed -n "s/^$1=//p" "$MW_HOME/settings.env" 2>/dev/null | tail -1)
  case $value in
  '' | *[!0-9]* | 0* | ???????*) value=$2 ;;
  esac
  echo "$value"
}

wait=2
cp "$MW_HOME/state/processes" "$tmp/state" 2>/dev/null || : >"$tmp/state"
TZ=UTC ps -Axo pid=,lstart=,time=,comm= >"$tmp/before"
sleep "$wait"
TZ=UTC ps -Axo pid=,lstart=,time=,comm= >"$tmp/after"
wake=$(sysctl -n kern.waketime | sed -n 's/^{ sec = \([0-9]*\),.*/\1/p')
awk -v now="$(date +%s)" -v wake="${wake:-0}" -v wait="$wait" \
  -v max_gap="$(($(setting MAX_GAP_MINUTES 20) * 60))" -v percent="$(setting CPU_PERCENT 90)" \
  -f "$here/common.awk" -f "$here/busy.awk" \
  which=1 "$tmp/state" which=2 "$tmp/before" which=3 "$tmp/after" >"$tmp/table"
sort -t '	' -k 3,3nr "$tmp/table" | head -10
