#!/bin/sh
# One check of the Mac: see docs/requirements.md.
set -eu
# UTF-8, or ps garbles names that are not ASCII. Dates and numbers stay as in C.
unset LC_ALL
export LANG=C LC_TIME=C LC_NUMERIC=C LC_CTYPE=en_US.UTF-8

here=$(dirname "$0")
# shellcheck source=scripts/paths.sh
. "$here/paths.sh"

state="$MW_HOME/state"
log="$MW_LOGS/watchdog.log"
mkdir -p "$state" "$MW_LOGS"
tmp=$(mktemp -d "$state/tmp.XXXXXX")
exec 2>"$tmp/stderr"
trap 'finish $?' EXIT
trap 'exit 1' HUP INT TERM

log() {
  printf '%s %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$1" >>"$log"
}

finish() {
  if [ "$1" -ne 0 ]; then
    log "error: the check broke off with code $1: $(head -c 500 "$tmp/stderr" | tr '\n' ' ')"
  fi
  rm -rf "$tmp"
}

# setting NAME DEFAULT: a whole number from the settings file
setting() {
  value=$(sed -n "s/^$1=//p" "$MW_HOME/settings.env" 2>/dev/null | tail -1)
  case $value in
  '' | *[!0-9]* | 0* | ???????*)
    log "error: $1 in settings.env is not a number from 1 to 999999, using $2"
    value=$2
    ;;
  esac
  echo "$value"
}

# notify TITLE BODY CLICK: CLICK is what a click opens, processes or disk
notify() {
  if "$MW_NOTIFY" "$1" "$2" "$3" >/dev/null 2>"$tmp/notify-error"; then
    log "notified: $1: $2"
  else
    log "error: could not notify: $1: $2 $(head -c 300 "$tmp/notify-error" | tr '\n' ' ')"
    return 1
  fi
}

# The current file and 9 older ones.
rotate_logs() {
  [ -e "$log" ] || return 0
  [ "$(wc -c <"$log")" -ge $((log_max / 10)) ] || return 0
  n=9
  while [ "$n" -gt 1 ]; do
    [ ! -e "$log.$((n - 1))" ] || mv "$log.$((n - 1))" "$log.$n"
    n=$((n - 1))
  done
  mv "$log" "$log.1"
}

# Also needed when the limit in the settings was lowered.
prune_logs() {
  for old in "$log".??*; do
    [ ! -e "$old" ] || rm "$old"
  done
  for n in 9 8 7 6 5 4 3 2 1; do
    [ "$(cat "$log"* | wc -c)" -gt "$log_max" ] || return 0
    rm -f "$log.$n"
  done
}

check_processes() {
  # In UTC, because the start time identifies a process also after a journey.
  if ! TZ=UTC ps -Axo pid=,lstart=,time=,comm= >"$tmp/ps" || [ ! -s "$tmp/ps" ]; then
    log "error: could not read the process list"
    return 0
  fi
  previous=$(sed -n '1s/^time	//p' "$state/processes" 2>/dev/null || true)
  since=$((now - ${previous:-0}))
  if [ "$since" -ge 0 ] && [ "$since" -lt "$min_gap" ]; then
    log "check: too soon after the last one"
    return 0
  fi
  [ -e "$state/processes" ] || : >"$state/processes"
  [ -e "$MW_HOME/ignore.txt" ] || : >"$MW_HOME/ignore.txt"
  wake=$(sysctl -n kern.waketime | sed -n 's/^{ sec = \([0-9]*\),.*/\1/p')
  awk -v now="$now" -v wake="${wake:-0}" -v min_gap="$min_gap" -v max_gap="$max_gap" \
    -v percent="$cpu_percent" -v checks="$cpu_checks" -v repeat="$repeat" -v alerts="$tmp/alerts" \
    -f "$here/common.awk" -f "$here/measure.awk" \
    which=1 "$state/processes" which=2 "$MW_HOME/ignore.txt" which=3 "$tmp/ps" >"$tmp/processes"

  : >"$tmp/failed"
  while IFS='	' read -r key title body; do
    if [ "$key" = summary ]; then
      log "$title"
    elif ! notify "$title" "$body" processes; then
      echo "$key" >>"$tmp/failed"
    fi
  done <"$tmp/alerts"
  # Forget the time of a report that was not shown, so that the next check tries again.
  awk 'BEGIN { FS = OFS = "\t" } which == 1 { failed[$1] = 1; next } $1 in failed { $5 = 0 } { print }' \
    which=1 "$tmp/failed" which=2 "$tmp/processes" >"$tmp/new"
  mv "$tmp/new" "$state/processes"
}

check_disk() {
  free=$(df -k /System/Volumes/Data | awk 'NR == 2 { printf "%d", $4 * 1024 / 1000000 }')
  if [ -z "$free" ]; then
    log "error: could not read the free disk space"
    return 0
  fi
  if [ "$free" -ge $((disk_min * 1000)) ]; then
    rm -f "$state/disk"
    return 0
  fi
  reported=$(cat "$state/disk" 2>/dev/null || echo 0)
  if [ $((now - reported)) -ge "$repeat" ] || [ "$reported" -gt "$now" ]; then
    if notify "The disk is almost full" "$((free / 1000)) GB free, the limit is $disk_min GB" disk; then
      echo "$now" >"$state/disk"
    fi
  fi
}

min_gap=60
now=$(date +%s)
log_max=$(($(setting LOG_MAX_MB 100) * 1000000))
rotate_logs
cpu_percent=$(setting CPU_PERCENT 90)
cpu_checks=$(setting CPU_CHECKS 3)
disk_min=$(setting DISK_MIN_GB 15)
repeat=$(($(setting REPEAT_HOURS 4) * 3600))
max_gap=$(($(setting MAX_GAP_MINUTES 20) * 60))

check_processes
check_disk
prune_logs
