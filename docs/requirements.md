# Requirements

A small watchdog for a Mac. It notices a process that hangs and burns a CPU core, or a disk that fills up, and shows a notification. The reason: `BTLEServer` once used a whole core for weeks and nobody noticed.

## 1. Checks

- 1.1 A check runs every 10 minutes and once after login, without the user starting anything.
- 1.2 The load of a process is the CPU time it used between two checks, divided by the time between them. 100% is one core.
- 1.3 If a process is at or above 90% in 3 checks in a row, the user gets a notification with its name, load and duration.
- 1.4 A process is identified by PID and start time, so a reused PID never inherits history.
- 1.5 If the Mac slept or rebooted between two checks, or the checks are too far apart, that interval counts neither for nor against a process.
- 1.6 If less than 15 GB (10^9 bytes) is free on the data volume, the user gets a notification.

## 2. Repeats

- 2.1 The same problem is reported at most once in 4 hours.
- 2.2 If the problem goes away and comes back, it is reported again without waiting for the 4 hours.
- 2.3 If a notification could not be shown, the next check tries again.
- 2.4 A click on a notification about a process opens a window with a table of the up to 10 processes that use the most CPU at that moment: name, PID, load, how long it has been busy, how long it has been running. The load is measured anew, and again every 5 seconds while the window can be seen. It is a share of the whole Mac, so that no process is above 100% and all together are about 100% at most.
- 2.5 "Busy for" is known only for processes at or above the threshold; the others get a dash.
- 2.6 The window has one button, which opens Activity Monitor on the CPU tab. If Activity Monitor is already open, it keeps its tab. While the window is open, the app is in the Dock. It opens only after a click or when the user starts the app.
- 2.7 A click on a notification about the disk opens the storage settings of macOS.

## 3. Settings

- 3.1 All thresholds are in one settings file.
- 3.2 Processes named in the ignore list are never reported. It starts with `kernel_task`, which macOS uses to hold back heat.
- 3.3 A new installation keeps the user's settings and ignore list.

## 4. Logs

- 4.1 Each check writes one line; each notification and error writes one more.
- 4.2 All log files together never take more than 100 MB. The oldest are deleted.

## 5. Installation

- 5.1 `make install` installs or updates everything and shows a test notification.
- 5.2 `make uninstall` removes everything, including settings and logs.
- 5.3 `make status` shows whether the agent is loaded, the last check and the size of the logs.
- 5.4 Notifications carry the name and icon of Mac Watchdog.
- 5.5 Among the background items of macOS it is listed as Mac Watchdog, not as `sh`.

- 5.6 A release has an archive that installs with one command and needs no compiler. It runs on Apple silicon and Intel from macOS 13.
- 5.7 The archive is built and tested by the pipeline, from a tag that matches the version of the app.

## 6. Limits

- 6.1 It never ends or changes a process.
- 6.2 It needs no `sudo` and no network.

## Out of scope

A menu bar icon, history charts, watching other Macs, notarization by Apple, memory and swap warnings.

## Assumptions

- It is tested on macOS 27 with Apple silicon. Xcode or its command line tools are needed only to build it.
- A long build or a transcription may cause a notification. The ignore list is the answer to that.
