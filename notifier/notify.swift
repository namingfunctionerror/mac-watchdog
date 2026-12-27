// "Mac Watchdog" TITLE BODY: shows one notification.
// "Mac Watchdog" --check: runs one check. The LaunchAgent starts this and not the shell,
// so that macOS lists Mac Watchdog among the background items.
// Exit code 0: handed to macOS. 1: not allowed, failed or no answer in time.
import AppKit
import UserNotifications

func finish(_ error: String?) -> Never {
  if let error { FileHandle.standardError.write(Data((error + "\n").utf8)) }
  exit(error == nil ? 0 : 1)
}

final class Delegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
  func applicationDidFinishLaunching(_: Notification) {
    let arguments = CommandLine.arguments
    // A click on a notification starts the app without a text: nothing to do.
    guard arguments.count == 3 else { finish(nil) }

    let center = UNUserNotificationCenter.current()
    center.delegate = self
    center.requestAuthorization(options: [.alert, .sound]) { allowed, error in
      guard allowed else { finish(error?.localizedDescription ?? "notifications are not allowed") }
      let content = UNMutableNotificationContent()
      content.title = arguments[1]
      content.body = arguments[2]
      content.sound = .default
      let request = UNNotificationRequest(
        identifier: UUID().uuidString, content: content, trigger: nil)
      center.add(request) { error in
        // Give macOS a moment to ask how to show it before the app ends.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { finish(error?.localizedDescription) }
      }
    }
    // The first question about permission disappears with the app and then counts as "no",
    // so leave the user enough time to answer it.
    DispatchQueue.main.asyncAfter(deadline: .now() + 300) { finish("no answer from macOS") }
  }

  func userNotificationCenter(
    _: UNUserNotificationCenter, willPresent _: UNNotification,
    withCompletionHandler show: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    show([.banner, .list, .sound])
  }
}

if CommandLine.arguments.dropFirst() == ["--check"] {
  let script = Bundle.main.bundleURL.deletingLastPathComponent()
    .appendingPathComponent("bin/watchdog.sh").path
  // Replaces this process, so that stopping the agent also stops the check.
  var arguments: [UnsafeMutablePointer<CChar>?] = [strdup("/bin/sh"), strdup(script), nil]
  execv("/bin/sh", &arguments)
  finish("could not start the check: \(String(cString: strerror(errno)))")
}

let delegate = Delegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.run()
