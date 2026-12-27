# Run from a copy in the Library

Status: accepted
Date: 2026-12-27

## Context

macOS may deny background programs access to the Documents folder, where this project lives.

## Options

- Run from the project folder: no copy, but it needs a privacy permission for the shell.
- Copy to `~/Library/Application Support/mac-watchdog`.

## Decision

Copy on `make install`.

## Consequences

After a change in the project, `make install` must run again. The project folder can be moved or deleted.
