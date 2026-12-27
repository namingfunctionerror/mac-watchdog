# Own app for notifications

Status: accepted
Date: 2026-12-27

## Context

Notifications of `osascript` are signed as Script Editor. The user wants proper ones.

## Options

- `osascript`: nothing to build, foreign name and icon.
- terminal-notifier: one more dependency.
- A small Swift app with its own name and icon, built on installation.

## Decision

Own Swift app. It is signed with the Apple Development certificate if there is one, so that macOS keeps the permission between builds; otherwise it is signed locally.

## Consequences

The LaunchAgent starts this app, and the app runs the check, so that macOS lists Mac Watchdog and not `sh` among the background items. Installation needs the Swift compiler. Without the certificate macOS may ask for the permission again after an update.
