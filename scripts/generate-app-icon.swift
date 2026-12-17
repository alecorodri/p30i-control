// Run from the repository root: swift scripts/generate-app-icon.swift
import AppKit
import CoreGraphics
import Foundation

let directory = URL(fileURLWithPath: "Sources/P30iControl/Assets.xcassets/AppIcon.appiconset")
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
let gradient = CGGradient(colorsSpace: rgb, colors: [
    CGColor(red: 0.15, green: 0.22, blue: 0.46, alpha: 1),
    CGColor(red: 0.04, green: 0.07, blue: 0.16, alpha: 1),
] as CFArray, locations: [0, 1])!

// Paint an original headphone mark and waveform on a rounded macOS tile.
for pixels in [16, 32, 64, 128, 256, 512, 1024] {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                        bytesPerRow: 0, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 80, y: 80, width: 864, height: 864),
                       cornerWidth: 208, cornerHeight: 208, transform: nil))
    ctx.clip()
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 180, y: 940), end: CGPoint(x: 840, y: 80),
                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.setLineCap(.round)
    ctx.setLineWidth(66)
    ctx.setStrokeColor(CGColor(red: 0.82, green: 0.97, blue: 1, alpha: 1))
    ctx.addArc(center: CGPoint(x: 512, y: 485), radius: 232, startAngle: 0, endAngle: .pi, clockwise: false)
    ctx.strokePath()
    ctx.setFillColor(CGColor(red: 0.82, green: 0.97, blue: 1, alpha: 1))
    for x in [CGFloat(240), 674] {
        ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: 313, width: 110, height: 194),
                           cornerWidth: 50, cornerHeight: 50, transform: nil))
        ctx.fillPath()
    }
    ctx.setStrokeColor(CGColor(red: 0.39, green: 0.98, blue: 0.79, alpha: 1))
    ctx.setLineWidth(39)
    for (x, height) in [(CGFloat(420), CGFloat(83)), (512, 174), (604, 117)] {
        ctx.move(to: CGPoint(x: x, y: 435 - height / 2))
        ctx.addLine(to: CGPoint(x: x, y: 435 + height / 2))
        ctx.strokePath()
    }
    let bitmap = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try bitmap.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent("icon-\(pixels).png"))
}

let images = [16, 32, 128, 256, 512].flatMap { size in
    [1, 2].map { scale in
        ["size": "\(size)x\(size)", "idiom": "mac", "scale": "\(scale)x", "filename": "icon-\(size * scale).png"]
    }
}
let manifest: [String: Any] = ["images": images, "info": ["version": 1, "author": "xcode"]]
let json = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys])
try (json + Data([10])).write(to: directory.appendingPathComponent("Contents.json"))
