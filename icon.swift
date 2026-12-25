// Draws AppIcon.icns: `swift icon.swift`. Only needed when changing the icon.
import AppKit

func arrow(x: CGFloat, tail: CGFloat, tip: CGFloat, color: NSColor) {
    let path = NSBezierPath()
    let head: CGFloat = tip < tail ? 110 : -110
    path.move(to: NSPoint(x: x, y: tail))
    path.line(to: NSPoint(x: x, y: tip))
    path.move(to: NSPoint(x: x - 110, y: tip + head))
    path.line(to: NSPoint(x: x, y: tip))
    path.line(to: NSPoint(x: x + 110, y: tip + head))
    path.lineWidth = 64
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    color.setStroke()
    path.stroke()
}

func png(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    NSGradient(starting: NSColor(white: 0.26, alpha: 1), ending: NSColor(white: 0.11, alpha: 1))!.draw(in: tile, angle: -90)
    arrow(x: 372, tail: 690, tip: 334, color: .white)                       // written
    arrow(x: 652, tail: 334, tip: 690, color: NSColor(white: 0.55, alpha: 1)) // read
    return rep.representation(using: .png, properties: [:])!
}

let set = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try png(size).write(to: set.appendingPathComponent("icon_\(size)x\(size).png"))
    try png(size * 2).write(to: set.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
let iconutil = try Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"),
                               arguments: ["-c", "icns", set.path, "-o", "AppIcon.icns"])
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
