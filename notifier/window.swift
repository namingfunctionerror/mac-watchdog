// The window with the busiest processes. The numbers come from busy.sh.
import SwiftUI

struct Row: Identifiable {
  let name, pid, load, busy, age: String
  var id: String { pid }
}

final class Processes: ObservableObject {
  @Published var rows: [Row] = []
  @Published var measuring = false
  @Published var failed = false

  func measure() {
    guard !measuring else { return }
    measuring = true
    DispatchQueue.global(qos: .userInitiated).async {
      let result = Self.read()
      DispatchQueue.main.async {
        self.rows = result ?? []
        self.failed = result == nil
        self.measuring = false
      }
    }
  }

  private static func read() -> [Row]? {
    let script = Process()
    let output = Pipe()
    script.executableURL = URL(fileURLWithPath: "/bin/sh")
    script.arguments = [
      Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("bin/busy.sh").path
    ]
    script.standardOutput = output
    guard (try? script.run()) != nil else { return nil }
    let data = output.fileHandleForReading.readDataToEndOfFile()
    script.waitUntilExit()
    guard script.terminationStatus == 0 else { return nil }
    return String(decoding: data, as: UTF8.self).split(separator: "\n").compactMap { line in
      let field = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
      guard field.count == 5 else { return nil }
      return Row(
        name: field[0], pid: field[1], load: field[2] + "%",
        busy: field[3] == "-" ? "–" : field[3], age: field[4] + " ago")
    }
  }
}

struct ProcessView: View {
  @ObservedObject var processes: Processes

  var body: some View {
    VStack(spacing: 0) {
      Table(processes.rows) {
        TableColumn("Process") { Text($0.name).help($0.name) }.width(min: 140, ideal: 210)
        TableColumn("PID") { Text($0.pid).monospacedDigit() }.width(56)
        TableColumn("CPU") { Text($0.load).monospacedDigit() }.width(50)
        TableColumn("Busy for", value: \.busy).width(84)
        TableColumn("Started", value: \.age).width(100)
      }
      .overlay {
        if processes.measuring {
          ProgressView("Measuring…")
        } else if processes.failed {
          Text("Could not read the process list.").foregroundStyle(.secondary)
        } else if processes.rows.isEmpty {
          Text("Nothing is using much CPU right now.").foregroundStyle(.secondary)
        }
      }
      Divider()
      HStack {
        Text("100% is one CPU core.").font(.callout).foregroundStyle(.secondary)
        Spacer()
        Button("Open Activity Monitor") {
          // The CPU tab, for this start only: its own settings stay as they are.
          let configuration = NSWorkspace.OpenConfiguration()
          configuration.arguments = ["-SelectedTab", "0"]
          NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"),
            configuration: configuration)
        }
        .keyboardShortcut(.defaultAction)
      }
      .padding(12)
    }
    .frame(minWidth: 560, minHeight: 240)
  }
}

final class ProcessWindow {
  private let processes = Processes()
  private lazy var window: NSWindow = {
    let window = NSWindow(contentViewController: NSHostingController(
      rootView: ProcessView(processes: processes)))
    window.title = "Busy Processes"
    window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
    window.isReleasedWhenClosed = false
    window.setContentSize(NSSize(width: 600, height: 340))
    window.center()
    return window
  }()
  private(set) var isVisible = false

  func show() {
    isVisible = true
    addMenu()
    processes.measure()
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  func hide() {
    isVisible = false
    window.orderOut(nil)
  }

  // The app has no menu bar, but Command-W and Command-Q need a menu to work.
  private func addMenu() {
    guard NSApp.mainMenu == nil else { return }
    let menu = NSMenu()
    menu.addItem(
      withTitle: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w")
    menu.addItem(
      withTitle: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    let item = NSMenuItem()
    item.submenu = menu
    NSApp.mainMenu = NSMenu()
    NSApp.mainMenu?.addItem(item)
  }
}
