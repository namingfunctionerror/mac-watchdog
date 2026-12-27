#!/usr/bin/env bats
# The table in the window that a click on a notification opens.

load helper

setup() {
  setup_mac
  setup_installed
  burned=1000
  # 2026-12-27 12:00:00 UTC
  echo 1798372800 >"$FAKE/now"
}

# later PID CPU_SECONDS NAME: the same process after the wait
later() {
  mv "$FAKE/ps" "$FAKE/ps-now"
  [ ! -e "$FAKE/ps-later" ] || cp "$FAKE/ps-later" "$FAKE/ps"
  add_proc "$@"
  mv "$FAKE/ps" "$FAKE/ps-later"
  mv "$FAKE/ps-now" "$FAKE/ps"
}

busy() {
  sh "$ROOT/scripts/busy.sh"
}

@test "the table has name, PID, load now and age, the busiest first" {
  add_proc 7 10 /bin/quiet
  add_proc 42 100 "/usr/sbin/My Server"
  add_proc 43 100 /bin/idle
  later 7 11 /bin/quiet
  later 42 102 "/usr/sbin/My Server"
  later 43 100 /bin/idle
  run -0 busy
  [ "$output" = "$(printf 'My Server\t42\t100.0\t-\t88 days\nquiet\t7\t50.0\t-\t88 days')" ]
  [ "$(cat "$FAKE/sleep")" = 2 ]
}

@test "the table says how long a process has been busy, up to now" {
  echo $((1798372800 - 2100)) >"$FAKE/now"
  proc 42 1000 /usr/sbin/BTLEServer
  check
  burn 3 95
  after 300
  later 42 $((burned + 2)) /usr/sbin/BTLEServer
  run -0 busy
  [ "$(printf '%s' "$output" | cut -f4)" = "35 minutes" ]
}

@test "a process that has calmed down is not called busy" {
  echo $((1798372800 - 2100)) >"$FAKE/now"
  proc 42 1000 /usr/sbin/BTLEServer
  check
  burn 3 95
  later 42 $((burned + 1)) /usr/sbin/BTLEServer
  run -0 busy
  [ "$(printf '%s' "$output" | cut -f3,4)" = "$(printf '50.0\t-')" ]
}

@test "time asleep does not count as busy" {
  echo $((1798372800 - 2100)) >"$FAKE/now"
  proc 42 1000 /usr/sbin/BTLEServer
  check
  burn 3 95
  after 300
  cp "$FAKE/now" "$FAKE/wake"
  later 42 $((burned + 2)) /usr/sbin/BTLEServer
  run -0 busy
  [ "$(printf '%s' "$output" | cut -f4)" = "30 minutes" ]
}

@test "a duration from long ago is not shown" {
  echo $((1798372800 - 2100)) >"$FAKE/now"
  proc 42 1000 /usr/sbin/BTLEServer
  check
  burn 3 95
  after 86400
  later 42 $((burned + 2)) /usr/sbin/BTLEServer
  run -0 busy
  [ "$(printf '%s' "$output" | cut -f4)" = - ]
}

@test "the load is based on the time that really passed" {
  echo 4 >"$FAKE/took"
  proc 42 100 /bin/slow
  later 42 102 /bin/slow
  run -0 busy
  [ "$(printf '%s' "$output" | cut -f3)" = 50.0 ]
}

@test "the load is a share of the whole Mac, so that all together are at most 100%" {
  echo 8 >"$FAKE/cores"
  add_proc 42 100 /bin/four-cores
  add_proc 43 100 /bin/one-core
  later 42 108 /bin/four-cores
  later 43 102 /bin/one-core
  run -0 busy
  [ "$(printf '%s' "$output" | cut -f3)" = "$(printf '50.0\n12.5')" ]
}

@test "the threshold for busy is still counted in one core" {
  echo 8 >"$FAKE/cores"
  echo $((1798372800 - 2100)) >"$FAKE/now"
  proc 42 1000 /usr/sbin/BTLEServer
  check
  burn 3 95
  later 42 $((burned + 2)) /usr/sbin/BTLEServer
  run -0 busy
  [ "$(printf '%s' "$output" | cut -f3,4)" = "$(printf '12.5\t30 minutes')" ]
}

@test "the table has at most 10 processes" {
  for pid in 1 2 3 4 5 6 7 8 9 10 11 12; do
    add_proc "$pid" 10 "/bin/p$pid"
    later "$pid" 11 "/bin/p$pid"
  done
  run -0 busy
  [ "${#lines[@]}" -eq 10 ]
}

@test "the table changes nothing in the state of the checks" {
  proc 42 1000 /bin/any
  check
  before=$(cat "$MW_HOME/state/processes")
  busy
  [ "$(cat "$MW_HOME/state/processes")" = "$before" ]
  [ "$(ls "$MW_HOME/state")" = processes ]
}

@test "an unreadable process list is an error" {
  touch "$FAKE/ps-fails"
  run ! busy
}
