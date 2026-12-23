#!/bin/sh
# Builds every AppIcon size from Steff's artwork, design/tabletop-icon.png (B-020).
# Run from the repo root: sh scripts/make-icon-from-png.sh
#
# The artwork is a full-bleed 1024 square whose light areas are partly transparent, so it is
# flattened onto white first. iOS gets that square with no alpha (the system applies its mask).
# macOS gets it clipped to the standard rounded tile: 824 px on the 1024 grid, 100 px margin,
# with a soft drop shadow, as in Apple's macOS icon template.
set -eu
cd "$(dirname "$0")/.."

swift - design/tabletop-icon.png Tabletop/Assets.xcassets/AppIcon.appiconset <<'SWIFT'
import AppKit

let source = CommandLine.arguments[1]
let out = CommandLine.arguments[2]
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

guard let art = NSImage(contentsOfFile: source)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fatalError("Cannot read \(source)")
}

func canvas(_ pixels: Int, opaque: Bool) -> CGContext {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                        bitmapInfo: (opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue)!
    ctx.interpolationQuality = .high
    return ctx
}

// The artwork on white, full bleed.
func flattened() -> CGImage {
    let ctx = canvas(1024, opaque: true)
    let full = CGRect(x: 0, y: 0, width: 1024, height: 1024)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fill(full)
    ctx.draw(art, in: full)
    return ctx.makeImage()!
}

// The flattened artwork inside the macOS rounded tile, on a transparent 1024 canvas.
func macTile(_ square: CGImage) -> CGImage {
    let ctx = canvas(1024, opaque: false)
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let path = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.3))
    ctx.addPath(path)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(path)
    ctx.clip()
    ctx.draw(square, in: tile)
    return ctx.makeImage()!
}

func write(_ image: CGImage, pixels: Int, to name: String, opaque: Bool) {
    let ctx = canvas(pixels, opaque: opaque)
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name)"))
}

let square = flattened()
let mac = macTile(square)

var images: [[String: String]] = [
    ["idiom": "universal", "platform": "ios", "size": "1024x1024", "filename": "ios-1024.png"]
]
write(square, pixels: 1024, to: "ios-1024.png", opaque: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "mac-\(points)@\(scale)x.png"
        write(mac, pixels: points * scale, to: name, opaque: false)
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
    }
}

let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
let json = try! JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
try! json.write(to: URL(fileURLWithPath: "\(out)/Contents.json"))
print("Wrote \(images.count) icons to \(out)")
SWIFT
