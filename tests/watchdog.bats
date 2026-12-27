#!/usr/bin/env bats

load helper

setup() {
  setup_mac
  setup_installed
  proc 42 1000 /usr/sbin/BTLEServer
  check
}

@test "a check writes one line to the log" {
  [ "$(wc -l <"$LOG")" -eq 1 ]
  grep -q ' check' "$LOG"
}

@test "a process at 90% in three checks in a row is reported with name, load and duration" {
  burn 3 90
  [ "$(cat "$FAKE/shown")" = "BTLEServer is using a lot of CPU|90% of a core for 30 minutes (PID 42)" ]
  [ "$(cat "$FAKE/click")" = processes ]
  grep -q 'BTLEServer' "$LOG"
}

@test "one minute is written in the singular" {
  sed -i '' 's/^CPU_CHECKS=.*/CPU_CHECKS=1/' "$MW_HOME/settings.env"
  after 60
  proc 42 1060 /usr/sbin/BTLEServer
  check
  grep -q 'for 1 minute (' "$FAKE/shown"
}

@test "two busy checks are not enough" {
  burn 2 100
  [ "$(shown)" -eq 0 ]
}

@test "a process at 89% is not reported" {
  burn 5 89
  [ "$(shown)" -eq 0 ]
}

@test "a calm check in between starts the count again" {
  burn 2 100
  burn 1 10
  burn 2 100
  [ "$(shown)" -eq 0 ]
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "a process that uses several cores is reported with its whole load" {
  burn 3 250
  grep -q '250% of a core' "$FAKE/shown"
}

@test "a reused PID does not inherit the history" {
  burn 2 100
  after 600
  proc 42 9000 /usr/sbin/BTLEServer 59
  check
  [ "$(shown)" -eq 0 ]
}

@test "an interval with sleep counts neither for nor against a process" {
  burn 2 100
  after 600
  echo $(($(cat "$FAKE/now") - 60)) >"$FAKE/wake"
  check
  [ "$(shown)" -eq 0 ]
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "an interval that is too long does not count" {
  burn 2 100
  after 3600
  check
  [ "$(shown)" -eq 0 ]
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "a clock that went back does not break the check" {
  burn 2 100
  after -5000
  check
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "two checks within a minute do not disturb the measurement" {
  burn 2 100
  after 5
  check
  [ "$(shown)" -eq 0 ]
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "the same process is reported again only after 4 hours" {
  burn 26 100
  [ "$(shown)" -eq 1 ]
  burn 1 100
  [ "$(shown)" -eq 2 ]
}

@test "a problem that went away and came back is reported without waiting" {
  burn 3 100
  burn 1 0
  burn 3 100
  [ "$(shown)" -eq 2 ]
}

@test "a notification that failed is tried again at the next check" {
  touch "$FAKE/notify-fails"
  burn 3 100
  [ "$(shown)" -eq 0 ]
  grep -q 'error' "$LOG"
  rm "$FAKE/notify-fails"
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "a process in the ignore list is not reported" {
  echo BTLEServer >>"$MW_HOME/ignore.txt"
  burn 5 100
  [ "$(shown)" -eq 0 ]
}

@test "a name that is not ASCII is shown correctly and can be ignored" {
  NAME=/Applications/Приложение burn 3 100
  grep -q '^Приложение is using' "$FAKE/shown"
  : >"$FAKE/shown"
  echo Приложение >>"$MW_HOME/ignore.txt"
  NAME=/Applications/Приложение burn 30 100
  [ "$(shown)" -eq 0 ]
}

@test "a very long name can be ignored" {
  long=$(printf 'x%.0s' $(seq 70))
  echo "$long" >>"$MW_HOME/ignore.txt"
  NAME="/bin/$long" burn 3 100
  [ "$(shown)" -eq 0 ]
}

@test "the default ignore list has kernel_task" {
  grep -qx kernel_task "$ROOT/config/ignore.txt"
}

@test "a new time zone keeps the history" {
  burn 2 100
  echo 21 >"$FAKE/hour"
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "a clock that went back does not silence a process" {
  burn 3 100
  after -86400
  check
  burn 1 100
  [ "$(shown)" -eq 2 ]
}

@test "a disk notification that failed is tried again" {
  echo 14000000 >"$FAKE/free_kb"
  touch "$FAKE/notify-fails"
  check
  rm "$FAKE/notify-fails"
  check
  [ "$(shown)" -eq 1 ]
}

@test "names with spaces and special characters stay text" {
  # shellcheck disable=SC2016 # must not be expanded
  NAME='/Applications/A.app/My App $(touch pwned) "x"' burn 3 100
  # shellcheck disable=SC2016
  grep -qF 'My App $(touch pwned) "x" is using' "$FAKE/shown"
  [ ! -e pwned ]
}

@test "two busy processes are both reported" {
  add_proc 43 0 /bin/other
  check
  for i in 1 2 3; do
    after 600
    proc 42 $((1000 + i * 600)) /usr/sbin/BTLEServer
    add_proc 43 $((i * 600)) /bin/other
    check
  done
  after 600
  proc 42 3400 /usr/sbin/BTLEServer
  add_proc 43 2400 /bin/other
  check
  [ "$(shown)" -eq 2 ]
  grep -q '^other is using' "$FAKE/shown"
  grep -q '^BTLEServer is using' "$FAKE/shown"
}

@test "low disk space is reported once in 4 hours" {
  echo 14000000 >"$FAKE/free_kb"
  check
  [ "$(cat "$FAKE/shown")" = "The disk is almost full|14 GB free, the limit is 15 GB" ]
  [ "$(cat "$FAKE/click")" = disk ]
  after 14399
  check
  [ "$(shown)" -eq 1 ]
  after 1
  check
  [ "$(shown)" -eq 2 ]
}

@test "enough disk space is not reported, and a new shortage is reported at once" {
  echo 14650000 >"$FAKE/free_kb"
  check
  [ "$(shown)" -eq 0 ]
  echo 14000000 >"$FAKE/free_kb"
  check
  echo 90000000 >"$FAKE/free_kb"
  check
  echo 14000000 >"$FAKE/free_kb"
  check
  [ "$(shown)" -eq 2 ]
}

@test "changed settings work from the next check" {
  sed -i '' 's/^CPU_PERCENT=.*/CPU_PERCENT=50/; s/^CPU_CHECKS=.*/CPU_CHECKS=1/' "$MW_HOME/settings.env"
  burn 1 60
  [ "$(shown)" -eq 1 ]
}

@test "a broken setting falls back to the default and is logged" {
  sed -i '' 's/^CPU_PERCENT=.*/CPU_PERCENT=lots/' "$MW_HOME/settings.env"
  burn 3 100
  [ "$(shown)" -eq 1 ]
  grep -q 'error.*CPU_PERCENT' "$LOG"
}

@test "a failing process list is logged and keeps the history" {
  burn 2 100
  touch "$FAKE/ps-fails"
  check
  grep -q 'error' "$LOG"
  rm "$FAKE/ps-fails"
  burn 1 100
  [ "$(shown)" -eq 1 ]
}

@test "all logs together stay within the limit and the newest lines survive" {
  sed -i '' 's/^LOG_MAX_MB=.*/LOG_MAX_MB=1/' "$MW_HOME/settings.env"
  for n in '' .1 .2 .3 .4 .5 .6 .7 .8 .9 .10; do
    head -c 200000 /dev/zero | tr '\0' x >"$LOG$n"
  done
  check
  [ "$(cat "$MW_LOGS"/* | wc -c)" -le 1000000 ]
  tail -1 "$LOG" | grep -q ' check'
  [ -e "$LOG.1" ]
}

@test "an unreadable disk size is an error, not a warning about space" {
  touch "$FAKE/df-fails"
  check
  [ "$(shown)" -eq 0 ]
  grep -q 'error.*disk' "$LOG"
}

@test "a check that breaks off is logged" {
  cp -R "$ROOT/scripts" "$BATS_TEST_TMPDIR/broken"
  rm "$BATS_TEST_TMPDIR/broken/measure.awk"
  after 600
  run -2 sh "$BATS_TEST_TMPDIR/broken/watchdog.sh"
  grep -q 'error: the check broke off.*measure.awk' "$LOG"
  [ -z "$(find "$MW_HOME/state" -name 'tmp.*')" ]
}

@test "nothing in the program can end a process or use the network" {
  run -1 grep -nEw 'kill|killall|pkill|sudo|curl|nc|ssh' "$ROOT"/scripts/watchdog.sh "$ROOT"/scripts/busy.sh "$ROOT"/scripts/*.awk
  run -1 grep -nE 'kill\(|terminate\(|URLSession' "$ROOT"/notifier/*.swift
}
