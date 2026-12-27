# mac-watchdog

Notices a process that burns a CPU core for half an hour, or a disk that fills up, and shows a notification. It only reports and never ends a process.

## Use

Needs macOS and Xcode or its command line tools.

```sh
make install    # install or update, shows a test notification
make status     # is it running, what did it see last
make uninstall  # remove everything, including settings and logs
```

macOS asks once whether Mac Watchdog may show notifications: allow it.

The installed copy does not need this folder. Without it, use `status.sh` and `uninstall.sh` in `~/Library/Application Support/mac-watchdog/bin/`.

Settings are in `~/Library/Application Support/mac-watchdog/`: thresholds in `settings.env`, processes to ignore in `ignore.txt`, one name per line. A change works from the next check, no new installation needed. Logs are in `~/Library/Logs/mac-watchdog/`, at most 100 MB together.

## Develop

Needs `bats-core`, `shellcheck` and `shfmt` (`brew install bats-core shellcheck shfmt`).

```sh
make check
```

- [Requirements](docs/requirements.md)
- [Decisions](docs/decisions/)
