# Mac Watchdog

<img src="docs/icon.png" width="96" align="right" alt="">

Tells you when something on your Mac goes quietly wrong:

- a process has kept a CPU core busy for half an hour, for example a system service that hangs and heats up the Mac
- the disk is almost full

It checks every 10 minutes, shows a normal macOS notification and does nothing else. It never ends a process, needs no `sudo` and does not use the network.

## Install

Needs macOS 13 or later, Apple silicon or Intel. Tested on macOS 27 with Apple silicon.

1. Download `mac-watchdog-<version>.zip` from the [latest release](https://github.com/namingfunctionerror/mac-watchdog/releases/latest) and open it.
2. In Terminal, go to the unpacked folder and start the installation:

   ```sh
   cd ~/Downloads/mac-watchdog-1.2.0
   sh scripts/install.sh
   ```

3. macOS asks whether Mac Watchdog may show notifications: allow it. A test notification appears. After that you can delete the downloaded folder.

**The release is not notarized by Apple**, because that needs a paid developer account. The installation script therefore removes the download mark from the files it installs, so that macOS starts it without a check. If you would rather not trust a finished build, read the code and build it yourself: `make install` in a clone of this repository, with Xcode or its command line tools.

To check the download, put the `.sha256` file next to the archive and run `shasum -a 256 -c mac-watchdog-1.2.0.zip.sha256`. Safari unpacks a download and moves the archive to the Trash: take it from there.

To update, install the new version over the old one. Settings stay.

## Use

Click a notification to see more:

- **A busy process:** a small window with the processes that use the most CPU right now, how long they have been busy and how long they have been running. It updates every 5 seconds and opens only when you click.
- **A full disk:** System Settings > General > Storage.

The scripts are in `~/Library/Application Support/mac-watchdog/bin`:

```sh
cd ~/Library/Application\ Support/mac-watchdog/bin
./status.sh      # is it running, what did it see last
./uninstall.sh   # remove everything, including settings and logs
```

If there are no notifications, look at System Settings > Notifications > Mac Watchdog, and at your Focus.

## Settings

In `~/Library/Application Support/mac-watchdog/`. A change works from the next check.

| `settings.env` | Default | Meaning |
|---|---|---|
| `CPU_PERCENT` | 90 | Report a process from this load, in percent of one core |
| `CPU_CHECKS` | 3 | ... in this many checks in a row |
| `DISK_MIN_GB` | 15 | Report when less than this is free |
| `REPEAT_HOURS` | 4 | Report the same problem at most once in this time |
| `MAX_GAP_MINUTES` | 20 | Skip an interval between checks that is longer |
| `LOG_MAX_MB` | 100 | Limit for all log files together |

`ignore.txt` has the processes that are never reported, one name per line, exactly as the notification shows them. If a name is longer than 60 characters, the notification cuts it: use the full file name of the program. Long builds or video exports are good candidates.

Logs are in `~/Library/Logs/mac-watchdog/`. They stay on your Mac and contain process names.

## Develop

Plain sh and awk, and a small Swift app that shows the notifications.

```sh
brew install bats-core shellcheck shfmt
make check     # lint, format check and tests
make install   # build and install on this Mac
make package   # release archive in build/
```

To release, raise the version in `notifier/Info.plist` and in the installation steps above, and push a tag `v<version>`.

- [Requirements](docs/requirements.md)
- [Decisions](docs/decisions/)

## License

[MIT](LICENSE)
