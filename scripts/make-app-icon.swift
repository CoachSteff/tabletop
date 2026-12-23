// Draws the Tabletop icon candidates and builds every shipped icon from one of them (B-142).
// Run from anywhere:
//   swift scripts/make-app-icon.swift candidates   the three candidates and the contact sheet
//   swift scripts/make-app-icon.swift a            app icon and website icons from candidate a (or b, c)
//   swift scripts/make-app-icon.swift old          the same files from the old plaid artwork
//
// Candidate a also gets Tabletop/AppIcon.icon, the layered Icon Composer file that macOS 26, iOS 26
// and later draw in Liquid Glass (B-148). Xcode prefers it over the flat AppIcon set of the same
// name, so every other choice removes it.
//
// All art is drawn at 1024 full bleed. iOS and apple-touch get that square without alpha, because
// the system masks it. macOS gets a continuous-corner tile of 824 px on the 1024 grid with a
// 100 px margin and a soft shadow. At 32 px and below a simpler, heavier glyph is drawn; macOS does
// not show it while the layered icon is there (B-152, see design/icon-candidates/README.md).
import AppKit
import SwiftUI

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let appIcon = root.appendingPathComponent("Tabletop/Assets.xcassets/AppIcon.appiconset")
let layeredIcon = root.appendingPathComponent("Tabletop/AppIcon.icon")
let candidatesFolder = root.appendingPathComponent("design/icon-candidates")
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
let full = CGRect(x: 0, y: 0, width: 1024, height: 1024)

func rgb(_ hex: UInt32) -> (Double, Double, Double) {
    (Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255)
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    let (r, g, b) = rgb(hex)
    return CGColor(colorSpace: srgb, components: [r, g, b, alpha])!
}

/// A canvas with y running down, like a design tool.
func canvas(_ width: Int, _ height: Int, opaque: Bool) -> CGContext {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                        bitmapInfo: (opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue)!
    ctx.interpolationQuality = .high
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func place(_ image: CGImage, in rect: CGRect, on ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: rect.minX, y: rect.maxY)
    ctx.scaleBy(x: 1, y: -1)
    ctx.draw(image, in: CGRect(origin: .zero, size: rect.size))
    ctx.restoreGState()
}

func write(_ image: CGImage, to url: URL) {
    let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
    try! data.write(to: url)
    print("Wrote \(url.path.replacingOccurrences(of: root.path + "/", with: ""))")
}

func load(_ url: URL) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

// MARK: Backgrounds

struct Blob { let x, y, spread, weight: Double; let hex: UInt32 }

/// A soft mesh: every pixel is the weighted average of the colour blobs around it.
func mesh(_ blobs: [Blob]) -> CGImage {
    let ctx = canvas(1024, 1024, opaque: true)
    let pixels = ctx.data!.bindMemory(to: UInt8.self, capacity: ctx.bytesPerRow * 1024)
    let colors = blobs.map { rgb($0.hex) }
    for py in 0..<1024 {
        for px in 0..<1024 {
            let x = Double(px) / 1023, y = Double(py) / 1023
            var r = 0.0, g = 0.0, b = 0.0, total = 0.0
            for i in 0..<blobs.count {
                let dx = x - blobs[i].x, dy = y - blobs[i].y, s = blobs[i].spread
                let w = blobs[i].weight * exp(-(dx * dx + dy * dy) / (s * s))
                r += w * colors[i].0; g += w * colors[i].1; b += w * colors[i].2; total += w
            }
            let at = py * ctx.bytesPerRow + px * 4
            pixels[at] = UInt8((r / total * 255).rounded())
            pixels[at + 1] = UInt8((g / total * 255).rounded())
            pixels[at + 2] = UInt8((b / total * 255).rounded())
            pixels[at + 3] = 255
        }
    }
    return ctx.makeImage()!
}

// MARK: Glyphs, drawn in the 1024 square

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    RoundedRectangle(cornerRadius: radius, style: .continuous).path(in: rect).cgPath
}

func fill(_ ctx: CGContext, _ rect: CGRect, _ radius: CGFloat, _ paint: CGColor = color(0xFFFFFF), tilt degrees: CGFloat = 0) {
    ctx.saveGState()
    ctx.translateBy(x: rect.midX, y: rect.midY)
    ctx.rotate(by: degrees * .pi / 180)
    ctx.translateBy(x: -rect.midX, y: -rect.midY)
    ctx.addPath(rounded(rect, radius))
    ctx.setFillColor(paint)
    ctx.fillPath()
    ctx.restoreGState()
}

func line(_ ctx: CGContext, _ points: [CGPoint], width: CGFloat, _ paint: CGColor = color(0xFFFFFF)) {
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setLineWidth(width)
    ctx.setStrokeColor(paint)
    ctx.addLines(between: points)
    ctx.strokePath()
}

func outline(_ ctx: CGContext, _ rect: CGRect, _ radius: CGFloat, width: CGFloat) {
    ctx.addPath(rounded(rect, radius))
    ctx.setLineWidth(width)
    ctx.setStrokeColor(color(0xFFFFFF))
    ctx.strokePath()
}

/// The rectangle with its edges moved to whole pixels, so small sizes stay crisp.
func snapped(_ ctx: CGContext, _ rect: CGRect) -> CGRect {
    let device = ctx.convertToDeviceSpace(rect)
    let x = device.minX.rounded(), y = device.minY.rounded()
    return ctx.convertToUserSpace(CGRect(x: x, y: y, width: max(1, device.maxX.rounded() - x), height: max(1, device.maxY.rounded() - y)))
}

func block(_ ctx: CGContext, _ rect: CGRect) {
    fill(ctx, snapped(ctx, rect), 26)
}

/// A frame one or more whole pixels thick, inside `rect`.
func frame(_ ctx: CGContext, _ rect: CGRect, _ radius: CGFloat, width: CGFloat) {
    let outer = snapped(ctx, rect)
    let pixel = ctx.convertToUserSpace(CGSize(width: 1, height: 1)).width
    let thick = max(1, (width / pixel).rounded()) * pixel
    ctx.addPath(rounded(outer, radius))
    ctx.addPath(rounded(outer.insetBy(dx: thick, dy: thick), max(0, radius - thick)))
    ctx.setFillColor(color(0xFFFFFF))
    ctx.fillPath(using: .evenOdd)
}

/// The measurements of candidate a, shared by the flat glyph and the layers of the .icon file.
enum Table {
    static let radius: CGFloat = 38, tilt: CGFloat = 14, width: CGFloat = 48
    static let cards = [CGRect(x: 222, y: 462, width: 172, height: 132), CGRect(x: 222, y: 296, width: 172, height: 132),
                        CGRect(x: 426, y: 462, width: 172, height: 132)]
    static let lifted = CGRect(x: 638, y: 262, width: 172, height: 132)
    static let lines = [[CGPoint(x: 186, y: 652), CGPoint(x: 838, y: 652)],
                        [CGPoint(x: 290, y: 652), CGPoint(x: 264, y: 792)],
                        [CGPoint(x: 734, y: 652), CGPoint(x: 760, y: 792)]]
}

/// A table seen from the front with columns of cards on it; the last card is being picked up.
func tableGlyph(_ ctx: CGContext, small: Bool) {
    if small {
        block(ctx, CGRect(x: 232, y: 296, width: 152, height: 304))
        block(ctx, CGRect(x: 436, y: 448, width: 152, height: 152))
        block(ctx, CGRect(x: 640, y: 220, width: 152, height: 152))
        block(ctx, CGRect(x: 152, y: 664, width: 720, height: 84))
        block(ctx, CGRect(x: 232, y: 730, width: 88, height: 134))
        block(ctx, CGRect(x: 704, y: 730, width: 88, height: 134))
        return
    }
    for card in Table.cards { fill(ctx, card, Table.radius) }
    fill(ctx, Table.lifted, Table.radius, tilt: Table.tilt)
    for points in Table.lines { line(ctx, points, width: Table.width) }
}

/// A board drawn in line, with one card lifted out of it and dots in the section colours.
func boardGlyph(_ ctx: CGContext, small: Bool) {
    if small {
        frame(ctx, CGRect(x: 152, y: 222, width: 720, height: 580), 130, width: 80)
        block(ctx, CGRect(x: 300, y: 376, width: 152, height: 274))
        block(ctx, CGRect(x: 572, y: 376, width: 152, height: 140))
        return
    }
    outline(ctx, CGRect(x: 226, y: 292, width: 572, height: 500), 96, width: 40)
    line(ctx, [CGPoint(x: 417, y: 392), CGPoint(x: 417, y: 692)], width: 24, color(0xFFFFFF, 0.55))
    line(ctx, [CGPoint(x: 607, y: 440), CGPoint(x: 607, y: 692)], width: 24, color(0xFFFFFF, 0.55))
    let dots: [(CGFloat, CGFloat, UInt32)] = [(322, 420, 0xFFC857), (322, 542, 0xFFC857), (322, 664, 0xFFC857),
                                              (512, 542, 0x5CC8FF), (512, 664, 0x5CC8FF), (702, 664, 0xFF8A70)]
    for (x, y, hex) in dots {
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 26, color: color(hex, 0.9))
        ctx.setFillColor(color(hex))
        ctx.fillEllipse(in: CGRect(x: x - 32, y: y - 32, width: 64, height: 64))
        ctx.restoreGState()
    }
    // Cut a gap around the lifted card, so it reads as loose from the frame.
    ctx.setBlendMode(.clear)
    fill(ctx, CGRect(x: 548, y: 178, width: 326, height: 232), 74, tilt: 12)
    ctx.setBlendMode(.normal)
    fill(ctx, CGRect(x: 576, y: 206, width: 270, height: 176), 46, tilt: 12)
}

/// A stack of cards, the front one checked off.
func stackGlyph(_ ctx: CGContext, small: Bool) {
    if small {
        block(ctx, CGRect(x: 292, y: 152, width: 440, height: 84))
        frame(ctx, CGRect(x: 152, y: 304, width: 720, height: 560), 130, width: 80)
        line(ctx, [CGPoint(x: 392, y: 592), CGPoint(x: 480, y: 676), CGPoint(x: 640, y: 508)], width: 84)
        return
    }
    line(ctx, [CGPoint(x: 372, y: 226), CGPoint(x: 652, y: 226)], width: 40)
    line(ctx, [CGPoint(x: 304, y: 314), CGPoint(x: 720, y: 314)], width: 40)
    outline(ctx, CGRect(x: 232, y: 402, width: 560, height: 394), 96, width: 44)
    line(ctx, [CGPoint(x: 398, y: 604), CGPoint(x: 480, y: 682), CGPoint(x: 632, y: 520)], width: 56)
}

// MARK: Artwork

struct Art {
    let name: String
    let square: CGImage
    var glyph: ((CGContext, Bool) -> Void)?
    var glyphShadow: CGColor?

    /// Fills the current 1024 square of `ctx`; `device` is how many pixels that square covers.
    func draw(on ctx: CGContext, device: CGFloat, small: Bool) {
        place(square, in: full, on: ctx)
        guard let glyph else { return }
        ctx.saveGState()
        // Shadows ignore the transform, so they are sized in device pixels.
        if !small, let glyphShadow {
            ctx.setShadow(offset: CGSize(width: 0, height: -8 * device / 1024), blur: 26 * device / 1024, color: glyphShadow)
        }
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        glyph(ctx, small)
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    func fullBleed(_ pixels: Int) -> CGImage {
        let ctx = canvas(pixels, pixels, opaque: true)
        ctx.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        draw(on: ctx, device: CGFloat(pixels), small: pixels <= 32)
        return ctx.makeImage()!
    }

    /// The rounded tile; `margin` is on the 1024 grid, 100 for a Mac icon and 0 for the favicon.
    func tile(_ pixels: Int, margin: CGFloat = 100) -> CGImage {
        let ctx = canvas(pixels, pixels, opaque: false)
        let unit = CGFloat(pixels) / 1024
        ctx.scaleBy(x: unit, y: unit)
        // Small tiles start on a whole pixel, otherwise their edges blur.
        let margin = pixels <= 32 ? (margin * unit).rounded(.down) / unit : margin
        let side = 1024 - 2 * margin
        let shape = rounded(CGRect(x: margin, y: margin, width: side, height: side), 185 * side / 824)
        if margin > 0 {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10 * unit), blur: 24 * unit, color: color(0x000000, 0.3))
            ctx.addPath(shape)
            ctx.setFillColor(color(0x808080))
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.addPath(shape)
        ctx.clip()
        ctx.translateBy(x: margin, y: margin)
        ctx.scaleBy(x: side / 1024, y: side / 1024)
        draw(on: ctx, device: CGFloat(pixels) * side / 1024, small: pixels <= 32)
        return ctx.makeImage()!
    }
}

/// Candidate a's background for the dark look: the same mesh in deep tones.
let darkTable = mesh([
    Blob(x: 0.00, y: 0.00, spread: 0.60, weight: 1.0, hex: 0x06222C),
    Blob(x: 1.00, y: 0.00, spread: 0.60, weight: 1.0, hex: 0x08313A),
    Blob(x: 0.45, y: 0.45, spread: 0.45, weight: 0.8, hex: 0x07362F),
    Blob(x: 0.00, y: 1.00, spread: 0.50, weight: 1.0, hex: 0x0E4A35),
    Blob(x: 0.65, y: 1.05, spread: 0.45, weight: 0.9, hex: 0x2C6A3A),
    Blob(x: 1.05, y: 0.95, spread: 0.40, weight: 1.0, hex: 0x5E7A35)
])

func candidate(_ letter: String) -> Art {
    switch letter {
    case "a":
        return Art(name: "A: cards on the table", square: mesh([
            Blob(x: 0.00, y: 0.00, spread: 0.60, weight: 1.0, hex: 0x0A6E8C),
            Blob(x: 1.00, y: 0.00, spread: 0.60, weight: 1.0, hex: 0x0FA3A8),
            Blob(x: 0.45, y: 0.45, spread: 0.45, weight: 0.8, hex: 0x12997F),
            Blob(x: 0.00, y: 1.00, spread: 0.50, weight: 1.0, hex: 0x2FBF71),
            Blob(x: 0.65, y: 1.05, spread: 0.45, weight: 0.9, hex: 0x8FD65A),
            Blob(x: 1.05, y: 0.95, spread: 0.40, weight: 1.0, hex: 0xE3E45C)
        ]), glyph: tableGlyph, glyphShadow: color(0x053B3A, 0.35))
    case "b":
        return Art(name: "B: the lifted card", square: mesh([
            Blob(x: 0.50, y: 0.50, spread: 0.30, weight: 1.6, hex: 0x2BB98C),
            Blob(x: 0.50, y: 0.50, spread: 0.55, weight: 0.5, hex: 0x0C5A4C),
            Blob(x: 0.00, y: 0.00, spread: 0.70, weight: 0.5, hex: 0x03201F),
            Blob(x: 1.00, y: 0.00, spread: 0.70, weight: 0.5, hex: 0x03201F),
            Blob(x: 0.00, y: 1.00, spread: 0.70, weight: 0.5, hex: 0x03201F),
            Blob(x: 1.00, y: 1.00, spread: 0.70, weight: 0.5, hex: 0x03201F)
        ]), glyph: boardGlyph, glyphShadow: color(0x021413, 0.45))
    case "c":
        return Art(name: "C: the checked stack", square: mesh([
            Blob(x: 0.00, y: 0.00, spread: 0.55, weight: 1.0, hex: 0xFFB02E),
            Blob(x: 1.00, y: 0.00, spread: 0.55, weight: 1.0, hex: 0xFF7A3D),
            Blob(x: 0.50, y: 0.55, spread: 0.45, weight: 0.8, hex: 0xF0562F),
            Blob(x: 0.00, y: 1.00, spread: 0.55, weight: 1.0, hex: 0xD93A3A),
            Blob(x: 1.00, y: 1.00, spread: 0.55, weight: 1.0, hex: 0x9C1F4B)
        ]), glyph: stackGlyph, glyphShadow: color(0x5A1020, 0.35))
    default:
        // The old artwork has see-through areas, so it sits on white.
        guard let art = load(root.appendingPathComponent("design/tabletop-icon.png")) else {
            fatalError("Cannot read design/tabletop-icon.png")
        }
        let ctx = canvas(1024, 1024, opaque: true)
        ctx.setFillColor(color(0xFFFFFF))
        ctx.fill(full)
        place(art, in: full, on: ctx)
        return Art(name: "Old: plaid TT", square: ctx.makeImage()!)
    }
}

// MARK: Layered icon

/// White shapes on the 1024 square, as an SVG layer for Icon Composer.
func svg(_ paths: [CGPath]) -> Data {
    func n(_ value: CGFloat) -> String { String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), value) }
    let shapes = paths.map { path in
        var d = ""
        path.applyWithBlock { element in
            let p = element.pointee.points
            func points(_ count: Int) -> String { (0..<count).map { "\(n(p[$0].x)) \(n(p[$0].y))" }.joined(separator: " ") }
            switch element.pointee.type {
            case .moveToPoint: d += "M" + points(1)
            case .addLineToPoint: d += "L" + points(1)
            case .addQuadCurveToPoint: d += "Q" + points(2)
            case .addCurveToPoint: d += "C" + points(3)
            default: d += "Z"
            }
        }
        return "  <path fill=\"#FFFFFF\" d=\"\(d)\"/>\n"
    }
    return Data("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"1024\" height=\"1024\" viewBox=\"0 0 1024 1024\">\n\(shapes.joined())</svg>\n".utf8)
}

/// Candidate a as an Icon Composer file: background, table with its cards, and the lifted card in front.
/// The system adds the glass, the highlights and the shadows, so the layers hold only plain shapes.
func buildLayered(_ art: Art) {
    let assets = layeredIcon.appendingPathComponent("Assets")
    try! FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
    write(art.square, to: assets.appendingPathComponent("background.png"))
    write(darkTable, to: assets.appendingPathComponent("background-dark.png"))

    let strokes = Table.lines.map { points in
        let path = CGMutablePath()
        path.addLines(between: points)
        return path.copy(strokingWithWidth: Table.width, lineCap: .round, lineJoin: .round, miterLimit: 10)
    }
    let table = strokes.dropFirst().reduce(strokes[0]) { $0.union($1) }
    try! svg(Table.cards.map { rounded($0, Table.radius) } + [table]).write(to: assets.appendingPathComponent("table.svg"))

    let middle = CGPoint(x: Table.lifted.midX, y: Table.lifted.midY)
    var turn = CGAffineTransform(translationX: middle.x, y: middle.y).rotated(by: Table.tilt * .pi / 180)
        .translatedBy(x: -middle.x, y: -middle.y)
    let lifted = rounded(Table.lifted, Table.radius).copy(using: &turn)!
    try! svg([lifted]).write(to: assets.appendingPathComponent("lifted-card.svg"))

    // White in every look; left to itself the system recolours the glyph on dark, and the cards turn dim.
    let white = ["solid": "srgb:1.00000,1.00000,1.00000,1.00000"]
    func glyph(_ name: String, _ image: String) -> [String: Any] {
        ["name": name,
         "layers": [["name": name, "image-name": image, "glass": true,
                     "fill-specializations": [["value": white], ["appearance": "dark", "value": white],
                                              ["appearance": "tinted", "value": white]]]],
         "lighting": "individual", "specular": true,
         "shadow": ["kind": "neutral", "opacity": 0.5],
         "translucency-specializations": [["value": ["enabled": true, "value": 0.2]],
                                          ["appearance": "tinted", "value": ["enabled": false, "value": 0]]]]
    }
    let background: [String: Any] = [
        "name": "Background",
        "layers": [["name": "Background", "glass": false,
                    "image-name-specializations": [["value": "background.png"], ["appearance": "dark", "value": "background-dark.png"]],
                    "hidden-specializations": [["value": false], ["appearance": "tinted", "value": true]]]],
        "shadow": ["kind": "none", "opacity": 0], "specular": false, "translucency": ["enabled": false, "value": 0]
    ]
    // Front to back. The fill is the canvas behind the background layer; clear and tinted looks bring their own.
    let icon: [String: Any] = [
        "fill": ["linear-gradient": ["srgb:0.03922,0.43137,0.54902,1.00000", "srgb:0.56078,0.83922,0.35294,1.00000"]],
        "groups": [glyph("Lifted card", "lifted-card.svg"), glyph("Table", "table.svg"), background],
        "supported-platforms": ["squares": "shared"]
    ]
    let json = try! JSONSerialization.data(withJSONObject: icon, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    try! json.write(to: layeredIcon.appendingPathComponent("icon.json"))
    print("Wrote Tabletop/AppIcon.icon")
}

// MARK: Outputs

func build(_ art: Art) {
    var images = [["idiom": "universal", "platform": "ios", "size": "1024x1024", "filename": "ios-1024.png"]]
    write(art.fullBleed(1024), to: appIcon.appendingPathComponent("ios-1024.png"))
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let name = "mac-\(points)@\(scale)x.png"
            write(art.tile(points * scale), to: appIcon.appendingPathComponent(name))
            images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
        }
    }
    let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
    let json = try! JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    try! json.write(to: appIcon.appendingPathComponent("Contents.json"))

    let website = root.appendingPathComponent("website")
    write(art.tile(32, margin: 0), to: website.appendingPathComponent("favicon-32.png"))
    write(art.fullBleed(180), to: website.appendingPathComponent("apple-touch-icon.png"))
    write(art.tile(512), to: website.appendingPathComponent("img/icon.png"))
}

func label(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, _ paint: CGColor, on ctx: CGContext) {
    let font = CTFontCreateUIFontForLanguage(.system, size, nil)!
    let string = NSAttributedString(string: text, attributes: [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): paint
    ])
    ctx.saveGState()
    ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: x, y: y)
    CTLineDraw(CTLineCreateWithAttributedString(string), ctx)
    ctx.restoreGState()
}

/// Every icon as a Mac tile: 1024 scaled to 288, then 128, 32 and 16 at true size, then 32 and 16 enlarged.
func contactSheet(_ arts: [Art]) -> CGImage {
    var rows: [(String, (Int) -> CGImage)] = arts.map { art in (art.name, { art.tile($0) }) }
    for sibling in ["dayshade", "agentshade"] {
        let url = root.deletingLastPathComponent().appendingPathComponent("\(sibling)/Resources/icon-1024.png")
        guard let image = load(url) else {
            print("Skipped \(sibling): no \(url.path)")
            continue
        }
        rows.append((sibling.capitalized, { pixels in
            let ctx = canvas(pixels, pixels, opaque: false)
            place(image, in: CGRect(x: 0, y: 0, width: pixels, height: pixels), on: ctx)
            return ctx.makeImage()!
        }))
    }
    let half: CGFloat = 960, rowHeight: CGFloat = 330, top: CGFloat = 60
    let height = top + rowHeight * CGFloat(rows.count)
    let ctx = canvas(Int(half) * 2, Int(height), opaque: true)
    for (side, (paper, ink)) in [(color(0xF4F4F6), color(0x33363B)), (color(0x1C1D21), color(0xD5D7DC))].enumerated() {
        let x = CGFloat(side) * half
        ctx.setFillColor(paper)
        ctx.fill(CGRect(x: x, y: 0, width: half, height: height))
        let columns: [(String, CGFloat)] = [("1024 scaled", 24), ("128", 336), ("32", 488), ("16", 544), ("32 enlarged", 592), ("16 enlarged", 776)]
        for (title, dx) in columns { label(title, x: x + dx, y: 38, size: 16, ink, on: ctx) }
        for (i, (name, render)) in rows.enumerated() {
            let y = top + rowHeight * CGFloat(i), middle = y + 144
            let i32 = render(32), i16 = render(16)
            place(render(1024), in: CGRect(x: x + 24, y: y, width: 288, height: 288), on: ctx)
            place(render(128), in: CGRect(x: x + 336, y: middle - 64, width: 128, height: 128), on: ctx)
            ctx.interpolationQuality = .none
            place(i32, in: CGRect(x: x + 488, y: middle - 16, width: 32, height: 32), on: ctx)
            place(i16, in: CGRect(x: x + 544, y: middle - 8, width: 16, height: 16), on: ctx)
            place(i32, in: CGRect(x: x + 592, y: middle - 80, width: 160, height: 160), on: ctx)
            place(i16, in: CGRect(x: x + 776, y: middle - 80, width: 160, height: 160), on: ctx)
            ctx.interpolationQuality = .high
            label(name, x: x + 52, y: y + 304, size: 18, ink, on: ctx)
        }
    }
    return ctx.makeImage()!
}

switch CommandLine.arguments.dropFirst().first {
case "candidates":
    try! FileManager.default.createDirectory(at: candidatesFolder, withIntermediateDirectories: true)
    let arts = ["a", "b", "c", "old"].map(candidate)
    for (letter, art) in zip(["a", "b", "c"], arts) {
        write(art.fullBleed(1024), to: candidatesFolder.appendingPathComponent("candidate-\(letter).png"))
    }
    write(contactSheet(arts), to: candidatesFolder.appendingPathComponent("contact-sheet.png"))
case let choice? where ["a", "b", "c", "old"].contains(choice):
    build(candidate(choice))
    if choice == "a" {
        buildLayered(candidate(choice))
    } else if FileManager.default.fileExists(atPath: layeredIcon.path) {
        try! FileManager.default.removeItem(at: layeredIcon)
        print("Removed Tabletop/AppIcon.icon")
    }
default:
    print("Usage: swift scripts/make-app-icon.swift candidates | a | b | c | old")
    exit(1)
}
