#!/usr/bin/env bats

load helper

setup() {
  setup_mac
  echo 1000000 >"$FAKE/now"
  : >"$FAKE/shown"
}

install() {
  sh "$ROOT/scripts/install.sh"
}

@test "installing copies the program, starts the agent and shows a test notification" {
  install
  [ -x "$MW_NOTIFY" ]
  [ -e "$MW_HOME/settings.env" ]
  [ -e "$FAKE/loaded" ]
  [ "$(shown)" -eq 1 ]
}

@test "the agent runs the installed copy every 10 minutes and after login" {
  install
  plutil -lint "$MW_PLIST"
  [ "$(plutil -extract StartInterval raw "$MW_PLIST")" -eq 600 ]
  [ "$(plutil -extract RunAtLoad raw "$MW_PLIST")" = true ]
  [ "$(plutil -extract ProgramArguments raw "$MW_PLIST")" -eq 2 ]
  [ "$(plutil -extract ProgramArguments.0 raw "$MW_PLIST")" = "$MW_NOTIFY" ]
  [ "$(plutil -extract ProgramArguments.1 raw "$MW_PLIST")" = --check ]
  run -1 grep -rF "$ROOT" "$MW_HOME" "$MW_PLIST"
}

@test "macOS lists the agent as Mac Watchdog, not as a shell" {
  install
  [ "$(basename "$MW_NOTIFY")" = "Mac Watchdog" ]
  [ "$(plutil -extract CFBundleExecutable raw "$MW_APP/Contents/Info.plist")" = "Mac Watchdog" ]
  [ "$(plutil -extract AssociatedBundleIdentifiers raw "$MW_PLIST")" = \
    "$(plutil -extract CFBundleIdentifier raw "$MW_APP/Contents/Info.plist")" ]
}

@test "the installed copy can run a check" {
  install
  echo 0 >"$FAKE/wake"
  echo 100000000 >"$FAKE/free_kb"
  proc 42 1000 /bin/x
  sh "$MW_HOME/bin/watchdog.sh"
  grep -q ' check' "$LOG"
  run -1 grep error "$LOG"
}

@test "installing again keeps settings, ignore list and history and reloads the agent" {
  install
  echo CPU_PERCENT=77 >"$MW_HOME/settings.env"
  echo mine >"$MW_HOME/ignore.txt"
  mkdir -p "$MW_HOME/state"
  echo history >"$MW_HOME/state/processes"
  install
  [ "$(cat "$MW_HOME/settings.env")" = CPU_PERCENT=77 ]
  [ "$(cat "$MW_HOME/ignore.txt")" = mine ]
  [ "$(cat "$MW_HOME/state/processes")" = history ]
  [ "$(grep -c '^bootstrap' "$FAKE/launchctl")" -eq 2 ]
  [ "$(grep -c '^bootout' "$FAKE/launchctl")" -eq 1 ]
}

@test "a failed build leaves the installed version running" {
  install
  touch "$FAKE/swiftc-fails"
  run ! install
  [ -e "$FAKE/loaded" ]
  [ -x "$MW_NOTIFY" ]
}

@test "a refused notification does not stop the installation but is explained" {
  touch "$FAKE/notify-fails"
  run -0 install
  echo "$output" | grep -q 'System Settings'
  [ -e "$FAKE/loaded" ]
}

@test "uninstalling removes everything and can run twice" {
  install
  mkdir -p "$MW_LOGS"
  echo x >"$LOG"
  sh "$MW_HOME/bin/uninstall.sh"
  [ ! -e "$MW_HOME" ]
  [ ! -e "$MW_LOGS" ]
  [ ! -e "$MW_PLIST" ]
  [ ! -e "$FAKE/loaded" ]
  sh "$ROOT/scripts/uninstall.sh"
}

@test "uninstalling removes everything even if stopping the agent reports an error" {
  install
  touch "$FAKE/bootout-fails"
  sh "$ROOT/scripts/uninstall.sh"
  [ ! -e "$MW_HOME" ]
  [ ! -e "$MW_PLIST" ]
}

@test "status shows the agent, the last check and the size of the logs" {
  run -1 sh "$ROOT/scripts/status.sh"
  echo "$output" | grep -q 'not loaded'
  install
  mkdir -p "$MW_LOGS"
  echo '2026-01-01T00:00:00+0000 check: 600 s, busiest x 5%' >"$LOG"
  run -0 sh "$ROOT/scripts/status.sh"
  echo "$output" | grep -q 'Agent: loaded'
  echo "$output" | grep -q 'busiest x 5%'
  echo "$output" | grep -q 'Logs: '
}

@test "the app is registered with macOS before the first notification and unregistered at the end" {
  install
  grep -qF -- "-f $MW_APP" "$FAKE/lsregister"
  [ "$(cat "$FAKE/shown-before-register")" -eq 0 ]
  sh "$ROOT/scripts/uninstall.sh"
  grep -qF -- "-u $MW_APP" "$FAKE/lsregister"
}

@test "status says when there were no notifications or errors" {
  install
  mkdir -p "$MW_LOGS"
  echo '2026-01-01T00:00:00+0000 check: 600 s, busiest x 5%' >"$LOG"
  sh "$ROOT/scripts/status.sh" | grep -qx 'none'
}

@test "status prints process names as plain text" {
  install
  mkdir -p "$MW_LOGS"
  printf '%s\n' '2026-01-01T00:00:00+0000 check: 600 s, busiest x\033[31mRED\c 5%' >"$LOG"
  sh "$ROOT/scripts/status.sh" | grep -qF 'x\033[31mRED\c 5%'
}

@test "an update survives trouble with stopping and starting the agent" {
  install
  touch "$FAKE/bootout-fails" "$FAKE/bootstrap-busy"
  install
  [ -e "$FAKE/loaded" ]
}

@test "the app has its own name and icon" {
  [ "$(plutil -extract CFBundleName raw "$ROOT/notifier/Info.plist")" = "Mac Watchdog" ]
  [ -s "$ROOT/notifier/$(plutil -extract CFBundleIconFile raw "$ROOT/notifier/Info.plist").icns" ]
}
