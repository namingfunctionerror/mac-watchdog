// The window with the busiest processes. The numbers come from busy.sh.
import SwiftUI

struct Row: Identifiable {
  // The place in the table: rows that change places upset the table of macOS.
  let id: Int
  let name, pid, load, busy, age: String

  // Grey bars while the first measurement runs.
  static let placeholders = [18, 12, 22, 9, 15, 20, 11, 16].enumerated().map { index, length in
    Row(
      id: index, name: String(repeating: "x", count: length), pid: "\(10000 + index)", load: "00.0%",
      busy: "–", age: "00 minutes ago")
  }
}

final class Processes: ObservableObject {
  @Published var rows: [Row] = []
  @Published var measuring = false
  @Published var failed = false
  private var running = false

  // Quietly: the numbers change without the loading state.
  func measure(quietly: Bool = false) {
    if !quietly { measuring = true }
    guard !running else { return }
    running = true
    DispatchQueue.global(qos: .userInitiated).async {
      let result = Self.read()
      DispatchQueue.main.async {
        self.rows = result ?? []
        self.failed = result == nil
        self.measuring = false
        self.running = false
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
    return String(decoding: data, as: UTF8.self).split(separator: "\n").enumerated().compactMap { index, line in
      let field = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
      guard field.count == 5 else { return nil }
      return Row(
        id: index, name: field[0], pid: field[1], load: field[2] + "%",
        busy: field[3] == "-" ? "–" : field[3], age: field[4] + " ago")
    }
  }
}

struct ProcessView: View {
  @ObservedObject var processes: Processes

  private static let oneCore = String(
    format: "%.1f", 100 / Double(ProcessInfo.processInfo.activeProcessorCount))
  private var waitsForFirst: Bool { processes.measuring && processes.rows.isEmpty }

  var body: some View {
    VStack(spacing: 0) {
      Table(waitsForFirst ? Row.placeholders : processes.rows) {
        TableColumn("Process") { Text($0.name).help($0.name) }.width(min: 140, ideal: 210)
        TableColumn("PID") { Text($0.pid).monospacedDigit() }.width(56)
        TableColumn("CPU") { Text($0.load).monospacedDigit() }.width(50)
        TableColumn("Busy for", value: \.busy).width(84)
        TableColumn("Started", value: \.age).width(100)
      }
      .redacted(reason: waitsForFirst ? .placeholder : [])
      .accessibilityHidden(processes.measuring)
      .blur(radius: processes.measuring ? 4 : 0)
      .clipped()
      .allowsHitTesting(!processes.measuring)
      .overlay {
        if processes.measuring {
          VStack(spacing: 10) {
            ProgressView()
            Text("Measuring CPU load…").font(.headline)
            Text("This takes about 2 seconds").font(.callout).foregroundStyle(.secondary)
          }
          .padding(.horizontal, 28)
          .padding(.vertical, 20)
          .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
          .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
          .transition(.opacity)
        } else if processes.failed {
          Text("Could not read the process list.").foregroundStyle(.secondary)
        } else if processes.rows.isEmpty {
          Text("Nothing is using much CPU right now.").foregroundStyle(.secondary)
        }
      }
      .animation(.easeOut(duration: 0.25), value: processes.measuring)
      Divider()
      HStack {
        Text("Updates every 5 seconds. 100% is the whole Mac, one core is \(Self.oneCore)%.").font(.callout).foregroundStyle(.secondary)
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
  private var updates: Timer?

  func show() {
    isVisible = true
    // In the Dock and the app switcher while the window is open.
    NSApp.setActivationPolicy(.regular)
    addMenu()
    processes.measure()
    window.makeKeyAndOrderFront(nil)
    updates?.invalidate()
    updates = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
      // Nobody looks at a minimized or fully covered window.
      guard let self, self.window.occlusionState.contains(.visible) else { return }
      self.processes.measure(quietly: true)
    }
    NSApp.activate(ignoringOtherApps: true)
  }

  func hide() {
    isVisible = false
    NSApp.setActivationPolicy(.accessory)
    updates?.invalidate()
    window.orderOut(nil)
  }

  // Command-W and Command-Q need a menu to work.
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
