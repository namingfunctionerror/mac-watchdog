#!/bin/sh
# Paths of the installed watchdog. Sourced by the other scripts.
# shellcheck disable=SC2034 # used by the scripts that source this file
MW_LABEL=local.mac-watchdog
MW_HOME="$HOME/Library/Application Support/mac-watchdog"
MW_LOGS="$HOME/Library/Logs/mac-watchdog"
MW_PLIST="$HOME/Library/LaunchAgents/$MW_LABEL.plist"
MW_APP="$MW_HOME/Mac Watchdog.app"
MW_NOTIFY="$MW_APP/Contents/MacOS/notify"
