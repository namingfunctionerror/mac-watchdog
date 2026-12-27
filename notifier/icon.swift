// Draws the icon: swift notifier/icon.swift OUTPUT.iconset
// Then: iconutil -c icns OUTPUT.iconset -o notifier/AppIcon.icns
import AppKit

let folder = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)

func png(_ pixels: Int) -> Data {
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
    bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  let unit = CGFloat(pixels) / 1024
  let shape = NSBezierPath(
    roundedRect: NSRect(x: 100 * unit, y: 100 * unit, width: 824 * unit, height: 824 * unit),
    xRadius: 185 * unit, yRadius: 185 * unit)
  NSGradient(
    starting: NSColor(red: 0.10, green: 0.16, blue: 0.27, alpha: 1),
    ending: NSColor(red: 0.18, green: 0.32, blue: 0.50, alpha: 1))!.draw(in: shape, angle: 90)
  // A pulse that jumps: the load of a process
  let line = NSBezierPath()
  let points: [(CGFloat, CGFloat)] = [
    (210, 470), (360, 470), (430, 590), (520, 290), (620, 760), (690, 470), (814, 470),
  ]
  line.move(to: NSPoint(x: points[0].0 * unit, y: points[0].1 * unit))
  for point in points.dropFirst() { line.line(to: NSPoint(x: point.0 * unit, y: point.1 * unit)) }
  line.lineWidth = 58 * unit
  line.lineCapStyle = .round
  line.lineJoinStyle = .round
  NSColor(red: 1.0, green: 0.62, blue: 0.22, alpha: 1).setStroke()
  line.stroke()
  NSGraphicsContext.restoreGraphicsState()
  return bitmap.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
  try png(size).write(to: URL(fileURLWithPath: "\(folder)/icon_\(size)x\(size).png"))
  try png(size * 2).write(to: URL(fileURLWithPath: "\(folder)/icon_\(size)x\(size)@2x.png"))
}
