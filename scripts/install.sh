#!/bin/sh
# Install or update the watchdog for the current user.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=scripts/paths.sh
. "$here/paths.sh"
domain="gui/$(id -u)"

mkdir -p "$MW_HOME" "$(dirname "$MW_PLIST")"
new=$(mktemp -d "$MW_HOME/new.XXXXXX")
trap 'rm -rf "$new"' EXIT
trap 'exit 1' HUP INT TERM

# Everything that can fail comes first, so that the old version keeps running.
if [ -d "$here/../app/Mac Watchdog.app" ]; then
  # A release archive brings the app along (ADR 0004).
  cp -R "$here/../app/Mac Watchdog.app" "$new/app"
else
  echo "Building the notifier..."
  "$here/build-notifier.sh" "$new/app"
fi
mkdir "$new/bin"
cp "$here/paths.sh" "$here/watchdog.sh" "$here/busy.sh" "$here/"*.awk "$here/status.sh" "$here/uninstall.sh" "$new/bin/"
cp "$here/../config/agent.plist" "$here/../config/settings.env" "$here/../config/ignore.txt" "$new/"
plutil -insert ProgramArguments.0 -string "$MW_NOTIFY" "$new/agent.plist"
# Files of a downloaded archive carry a mark that keeps macOS from running them (ADR 0004).
xattr -dr com.apple.quarantine "$new" 2>/dev/null || true

if launchctl print "$domain/$MW_LABEL" >/dev/null 2>&1; then
  # Its exit code says little; whether the new agent starts is checked below.
  launchctl bootout "$domain/$MW_LABEL" || true
fi
rm -rf "${MW_HOME:?}/bin" "$MW_APP"
mv "$new/bin" "$MW_HOME/bin"
mv "$new/app" "$MW_APP"
"$MW_LSREGISTER" -f "$MW_APP"
mv "$new/agent.plist" "$MW_PLIST"
for file in settings.env ignore.txt; do
  [ -e "$MW_HOME/$file" ] || mv "$new/$file" "$MW_HOME/$file"
done

# After bootout macOS may need a moment before it accepts the agent again.
tries=1
until launchctl bootstrap "$domain" "$MW_PLIST"; do
  [ "$tries" -lt 5 ] || {
    echo "Could not start the agent." >&2
    exit 1
  }
  tries=$((tries + 1))
  sleep 1
done
echo "Installed. A check runs every 10 minutes."

echo "Showing a test notification. If macOS asks, allow notifications."
if ! "$MW_NOTIFY" "Mac Watchdog is running" "This is how it reports a busy process or a full disk" processes; then
  echo "The notification was not shown. Allow it in System Settings > Notifications > Mac Watchdog and run this again."
fi
