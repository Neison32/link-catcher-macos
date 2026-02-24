import AppKit
import Foundation

// Builds a macOS-style icon plate:
// - centers and crops the source to square
// - applies rounded corners
// - places it inside a padded canvas (default 1024->824)
//
// Usage:
//   style_icon.swift <input> <output_png> [canvas_px] [plate_px] [corner_ratio]

func die(_ message: String, code: Int32 = 1) -> Never {
    fputs("error: \(message)\n", stderr)
    exit(code)
}

let args = CommandLine.arguments
guard args.count >= 3 else {
    die("Usage: style_icon.swift <input> <output_png> [canvas_px] [plate_px] [corner_ratio]", code: 2)
}

let inputPath = args[1]
let outputPath = args[2]
let canvasSize = args.count >= 4 ? max(256, Int(args[3]) ?? 1024) : 1024
let plateSize = args.count >= 5 ? max(128, min(canvasSize, Int(args[4]) ?? 824)) : 824
let cornerRatio = args.count >= 6 ? max(0.05, min(0.5, Double(args[5]) ?? 0.225)) : 0.225

guard let sourceImage = NSImage(contentsOfFile: inputPath) else {
    die("Could not read input image: \(inputPath)")
}

guard let sourceData = sourceImage.tiffRepresentation, let sourceRep = NSBitmapImageRep(data: sourceData) else {
    die("Could not decode input image: \(inputPath)")
}

let sourceWidth = sourceRep.pixelsWide
let sourceHeight = sourceRep.pixelsHigh
let cropSide = min(sourceWidth, sourceHeight)
let cropX = (sourceWidth - cropSide) / 2
let cropY = (sourceHeight - cropSide) / 2
let sourceCropRect = NSRect(x: cropX, y: cropY, width: cropSide, height: cropSide)

guard let outputRep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: canvasSize,
    pixelsHigh: canvasSize,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    die("Could not allocate output bitmap.")
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: outputRep)

let canvasRect = NSRect(x: 0, y: 0, width: canvasSize, height: canvasSize)
NSColor.clear.setFill()
canvasRect.fill()

let inset = (canvasSize - plateSize) / 2
let plateRect = NSRect(x: inset, y: inset, width: plateSize, height: plateSize)
let radius = CGFloat(Double(plateSize) * cornerRatio)
let platePath = NSBezierPath(roundedRect: plateRect, xRadius: radius, yRadius: radius)
platePath.addClip()

sourceImage.draw(
    in: plateRect,
    from: sourceCropRect,
    operation: .sourceOver,
    fraction: 1.0,
    respectFlipped: false,
    hints: nil
)

NSGraphicsContext.current?.flushGraphics()
NSGraphicsContext.restoreGraphicsState()

guard let png = outputRep.representation(using: .png, properties: [:]) else {
    die("Could not encode output PNG.")
}

do {
    try png.write(to: URL(fileURLWithPath: outputPath), options: .atomic)
    print("Styled icon written to \(outputPath)")
} catch {
    die("Failed to write output image: \(error.localizedDescription)")
}
