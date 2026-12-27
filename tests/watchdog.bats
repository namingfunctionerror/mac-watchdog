#!/usr/bin/env bats

load helper

setup() {
  setup_mac
}

@test "a check writes one line to the log" {
  sh "$ROOT/scripts/watchdog.sh"
  [ "$(grep -c ' check' "$LOG")" -eq 1 ]
}
