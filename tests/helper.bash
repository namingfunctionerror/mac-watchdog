#!/bin/bash
# Shared set-up: a temporary home and fake macOS commands.

bats_require_minimum_version 1.5.0

setup_mac() {
  ROOT=$(cd "$BATS_TEST_DIRNAME/.." && pwd)
  export HOME="$BATS_TEST_TMPDIR/home"
  export FAKE="$BATS_TEST_TMPDIR/fake"
  export PATH="$ROOT/tests/fake-mac:$PATH"
  mkdir -p "$HOME" "$FAKE"
  # shellcheck source=scripts/paths.sh
  . "$ROOT/scripts/paths.sh"
  export LOG="$MW_LOGS/watchdog.log"
  export MW_LSREGISTER="$ROOT/tests/fake-mac/lsregister"
}

# An installed copy with a notifier that writes to $FAKE/shown.
setup_installed() {
  mkdir -p "$(dirname "$MW_NOTIFY")"
  cp "$ROOT/config/settings.env" "$ROOT/config/ignore.txt" "$MW_HOME/"
  cat >"$MW_NOTIFY" <<'EOF'
#!/bin/sh
[ ! -e "$FAKE/notify-fails" ] || exit 1
printf '%s|%s\n' "$1" "$2" >>"$FAKE/shown"
echo "${3:-}" >>"$FAKE/click"
EOF
  chmod +x "$MW_NOTIFY"
  : >"$FAKE/shown"
  : >"$FAKE/ps"
  echo 1000000 >"$FAKE/now"
  echo 0 >"$FAKE/wake"
  echo 100000000 >"$FAKE/free_kb"
}

# proc PID CPU_SECONDS NAME [START_SECOND]: the only process in the list
proc() {
  : >"$FAKE/ps"
  add_proc "$@"
}

add_proc() {
  printf '%5d Wed Sep 30 18:01:%02d 2026     %d:%02d.00 %s\n' \
    "$1" "${4:-27}" "$(($2 / 60))" "$(($2 % 60))" "$3" >>"$FAKE/ps"
}

check() {
  sh "$ROOT/scripts/watchdog.sh"
}

# after SECONDS: move the clock
after() {
  echo $(($(cat "$FAKE/now") + $1)) >"$FAKE/now"
}

# burn COUNT PERCENT: that many checks, 10 minutes apart, for process 42
burn() {
  burned=${burned:-1000}
  for _ in $(seq "$1"); do
    burned=$((burned + 6 * $2))
    after 600
    proc 42 "$burned" "${NAME:-/usr/sbin/BTLEServer}"
    check
  done
}

shown() {
  wc -l <"$FAKE/shown" | tr -d ' '
}
