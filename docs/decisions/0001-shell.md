# Write the watchdog in POSIX sh

Status: accepted
Date: 2026-12-27

## Context

One check every 10 minutes: read the process list, compare, notify.

## Options

- sh and awk: nothing to install, same tools as the neighbouring project.
- Swift: one program, but more code and a build after each change.
- Python: easier to extend, but depends on the Python of Xcode or a separate one.

## Decision

sh and awk, tested with bats.

## Consequences

The logic must stay small. If it grows much, reconsider Swift.
