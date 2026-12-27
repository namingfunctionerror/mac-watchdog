// "Mac Watchdog" TITLE BODY CLICK: shows one notification. CLICK is what a click on it opens:
// "processes" (the window) or "disk" (the storage settings).
// "Mac Watchdog" --check: runs one check. The LaunchAgent starts this and not the shell,
// so that macOS lists Mac Watchdog among the background items.
// Without arguments: started by a click on a notification, or by the user.
// Exit code 0: handed to macOS. 1: not allowed, failed or no answer in time.
import AppKit
import UserNotifications

func finish(_ error: String?) -> Never {
  if let error { FileHandle.standardError.write(Data((error + "\n").utf8)) }
  exit(error == nil ? 0 : 1)
}

final class Delegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
  private let arguments = CommandLine.arguments
  private var sends: Bool { arguments.count == 4 }
  private var clicked = false
  private var guessed = false
  private let started = Date()
  private lazy var window = ProcessWindow()

  func applicationDidFinishLaunching(_: Notification) {
    UNUserNotificationCenter.current().delegate = self
    if sends {
      send()
    } else {
      // macOS reports the click right after the start. No click: the user opened the app.
      DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
        if !self.clicked {
          self.guessed = true
          self.window.show()
        }
      }
    }
  }

  private func send() {
    let center = UNUserNotificationCenter.current()
    center.requestAuthorization(options: [.alert, .sound]) { allowed, error in
      guard allowed else { finish(error?.localizedDescription ?? "notifications are not allowed") }
      let content = UNMutableNotificationContent()
      content.title = self.arguments[1]
      content.body = self.arguments[2]
      content.userInfo = ["click": self.arguments[3]]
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

  func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
    if !sends { window.show() }
    return false
  }

  func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool { !sends }

  func userNotificationCenter(
    _: UNUserNotificationCenter, willPresent _: UNNotification,
    withCompletionHandler show: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    show([.banner, .list, .sound])
  }

  func userNotificationCenter(
    _: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler done: @escaping () -> Void
  ) {
    let click = response.notification.request.content.userInfo["click"] as? String
    DispatchQueue.main.async {
      let wasClicked = self.clicked || Date().timeIntervalSince(self.started) > 10
      self.clicked = true
      if click == "disk" {
        NSWorkspace.shared.open(
          URL(string: "x-apple.systempreferences:com.apple.settings.Storage")!)
        // On a slow Mac the click may come after the window was opened by mistake.
        if self.guessed && !wasClicked { self.window.hide() }
        if !self.sends && !self.window.isVisible {
          DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            if !self.window.isVisible { finish(nil) }
          }
        }
      } else if self.sends {
        // This process ends in a moment and the check waits for it: open the window in another.
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration)
      } else {
        self.window.show()
      }
      done()
    }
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
