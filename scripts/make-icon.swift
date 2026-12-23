// SUPERSEDED (B-020): the app icon now comes from design/tabletop-icon.png via
// scripts/make-icon-from-png.sh. Kept for reference; running it overwrites the new icon.
// Draws the Tabletop app icon and writes every size into the asset catalog.
// Run from the repo root: swift scripts/make-icon.swift
import AppKit

let out = "Tabletop/Assets.xcassets/AppIcon.appiconset"

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// One 1024 canvas. `mac` draws the rounded tile with the standard macOS margin;
/// otherwise the art fills the square and iOS applies its own mask.
func draw(mac: Bool) -> CGImage {
    let size = 1024
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // CoreGraphics starts bottom-left; flip so y runs down like a design tool.
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: 1, y: -1)

    let tile = mac ? CGRect(x: 100, y: 100, width: 824, height: 824) : CGRect(x: 0, y: 0, width: 1024, height: 1024)
    let unit = tile.width / 1024
    let tilePath = mac ? CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil) : CGPath(rect: tile, transform: nil)

    if mac {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 10), blur: 24, color: color(0x000000, 0.3))
        ctx.addPath(tilePath)
        ctx.setFillColor(color(0x17503F))
        ctx.fillPath()
        ctx.restoreGState()
    }

    // Felt table: a soft green gradient.
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    let felt = CGGradient(colorsSpace: nil, colors: [color(0x2E7A5E), color(0x15493A)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(felt, start: CGPoint(x: tile.midX, y: tile.minY), end: CGPoint(x: tile.midX, y: tile.maxY), options: [])

    // Three cards, the top one done.
    let cardW = 640 * unit, cardH = 168 * unit, gap = 44 * unit
    let total = cardH * 3 + gap * 2
    let x0 = tile.midX - cardW / 2
    var y = tile.midY - total / 2
    let pills: [UInt32] = [0x3DBE7A, 0xF2A33A, 0xB9C2BD]
    for i in 0..<3 {
        let card = CGRect(x: x0 + CGFloat(i == 1 ? 18 : 0) * unit, y: y, width: cardW, height: cardH)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 12 * unit), blur: 22 * unit, color: color(0x000000, 0.28))
        ctx.addPath(CGPath(roundedRect: card, cornerWidth: 40 * unit, cornerHeight: 40 * unit, transform: nil))
        ctx.setFillColor(color(0xFBF7EE))
        ctx.fillPath()
        ctx.restoreGState()

        // Status circle.
        let d = 84 * unit
        let circle = CGRect(x: card.minX + 44 * unit, y: card.midY - d / 2, width: d, height: d)
        if i == 0 {
            ctx.setFillColor(color(pills[0]))
            ctx.fillEllipse(in: circle)
            ctx.setStrokeColor(color(0xFFFFFF))
            ctx.setLineWidth(13 * unit)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.move(to: CGPoint(x: circle.minX + d * 0.27, y: circle.minY + d * 0.53))
            ctx.addLine(to: CGPoint(x: circle.minX + d * 0.44, y: circle.minY + d * 0.70))
            ctx.addLine(to: CGPoint(x: circle.minX + d * 0.74, y: circle.minY + d * 0.34))
            ctx.strokePath()
        } else {
            ctx.setStrokeColor(color(pills[i]))
            ctx.setLineWidth(11 * unit)
            ctx.strokeEllipse(in: circle.insetBy(dx: 5.5 * unit, dy: 5.5 * unit))
        }

        // Two text lines.
        let textX = circle.maxX + 40 * unit
        let lines: [(CGFloat, CGFloat)] = [(-22, i == 0 ? 300 : 360), (24, i == 2 ? 200 : 250)]
        for (dy, w) in lines {
            let bar = CGRect(x: textX, y: card.midY + dy * unit - 11 * unit, width: w * unit, height: 22 * unit)
            ctx.addPath(CGPath(roundedRect: bar, cornerWidth: 11 * unit, cornerHeight: 11 * unit, transform: nil))
            ctx.setFillColor(color(i == 0 ? 0xC9CFCB : (dy < 0 ? 0x2B3A34 : 0x9AA59F)))
            ctx.fillPath()
        }
        y += cardH + gap
    }
    ctx.restoreGState()
    return ctx.makeImage()!
}

func write(_ image: CGImage, pixels: Int, to name: String, opaque: Bool) {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: (opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name)"))
}

try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
let ios = draw(mac: false)
let mac = draw(mac: true)

var images: [[String: String]] = [
    ["idiom": "universal", "platform": "ios", "size": "1024x1024", "filename": "ios-1024.png"]
]
write(ios, pixels: 1024, to: "ios-1024.png", opaque: true)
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
try! Data(#"{"info":{"author":"xcode","version":1}}"#.utf8)
    .write(to: URL(fileURLWithPath: "Tabletop/Assets.xcassets/Contents.json"))
print("Wrote \(images.count) icons to \(out)")
