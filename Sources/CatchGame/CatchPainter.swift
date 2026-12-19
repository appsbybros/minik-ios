import CoreText
import SwiftUI
import UIKit

// Android catchgame/CatchPainter.kt and the drawing of CatchViews.kt (f322517): the flying-Minik games drawn
// in code, so they fit every phone and tablet (as the Toy Store): the sky with its rainbow, clouds and hills,
// the progress bar, the instruction bubble, the cards, the shapes, the objects to count, and the six flying
// things with Minik on board. Everything is in points (Android dp) with the same shapes and colours.

/// The flying things the Minik ride: each Minik of a task gets another one.
enum CatchVehicle: Int, CaseIterable, Hashable, Sendable {
    case balloon
    case plane
    case cloud
    case rocket
    case bird
    case dragon
}

/// The fonts of the cards: Fredoka for print letters and numbers (as the whole app), Playpen Sans Hebrew
/// SemiBold for the Hebrew cursive (school handwriting). The cursive font ships in Resources/LanguageMedia
/// (OFL, PlaypenSansHebrew-OFL.txt) and is registered for the app's process the first time it is used.
enum CatchFonts {
    static let cursiveName = "PlaypenSansHebrew-SemiBold"
    static let cursiveFile = "playpen_sans_hebrew_semibold"

    private static let cursiveReady: Bool = {
        if UIFont(name: cursiveName, size: 12) != nil { return true }
        guard let url = Bundle.main.url(forResource: cursiveFile, withExtension: "ttf") else { return false }
        var error: Unmanaged<CFError>?
        _ = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
        return UIFont(name: cursiveName, size: 12) != nil
    }()

    /// True when the cursive font is there (Minik Plus and Minik Plus English bundle it).
    static var hasCursive: Bool { cursiveReady }

    static func print(_ size: CGFloat) -> UIFont {
        ToyStoreFonts.bold(size)
    }

    /// The cursive at `size`, with its contextual alternates off (Android fontFeatureSettings "'calt' 0"): a letter
    /// alone keeps its school form. Without the font, the print font.
    static func cursive(_ size: CGFloat) -> UIFont {
        guard cursiveReady else { return print(size) }
        let base = CTFontDescriptorCreateWithNameAndSize(cursiveName as CFString, size)
        let descriptor = CTFontDescriptorCreateCopyWithFeature(
            base,
            NSNumber(value: kContextualAlternatesType) as CFNumber,
            NSNumber(value: kContextualAlternatesOffSelector) as CFNumber
        )
        let font = CTFontCreateWithFontDescriptor(descriptor, size, nil)
        return font as UIFont
    }

    static func font(for glyph: CatchGlyph, size: CGFloat) -> UIFont {
        glyph == .cursive ? cursive(size) : print(size)
    }
}

enum CatchPainter {
    typealias P = ToyStorePainter

    static func hex(_ value: UInt32, alpha: Double = 1) -> Color {
        ToyStoreColors.hex(value, alpha: alpha)
    }

    static func argb(_ a: Int, _ r: Int, _ g: Int, _ b: Int) -> Color {
        ToyStoreColors.argb(a, r, g, b)
    }

    /// Android darker(): every channel times `f`, rounded down.
    static func darker(_ value: UInt32, _ f: CGFloat = 0.75) -> Color {
        let r = Int(CGFloat((value >> 16) & 0xFF) * f)
        let g = Int(CGFloat((value >> 8) & 0xFF) * f)
        let b = Int(CGFloat(value & 0xFF) * f)
        return argb(255, r, g, b)
    }

    static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: x, y: y)
    }

    static func oval(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat) -> Path {
        Path(ellipseIn: P.rect(left, top, right, bottom))
    }

    static let purple: UInt32 = 0x5B2DB0
    private static let cardFill: UInt32 = 0xFFFDF5
    private static let cardEdge: UInt32 = 0xF2B43C
    private static let cloudShade: UInt32 = 0xDCEEFF

    /// The shapes' colours (CatchRules.shapeColors of them): a fill and a darker edge each.
    static let shapeFills: [UInt32] = [0xF0524F, 0xFF9F1C, 0xF5C211, 0x36B36B, 0x3B8BEB, 0x8C5CF0, 0xF263A6, 0x13AFC0]
    static let shapeEdges: [UInt32] = [0xB8302E, 0xC96F00, 0xB88A00, 0x20804A, 0x2161B0, 0x5E35B8, 0xB83A78, 0x0B7F8C]

    // MARK: The sky

    /// Sky, rainbow, clouds and the hills with flowers, for `l`. `extraBottom` continues the hills under the
    /// screen's bottom edge (the home indicator's area).
    static func drawSky(_ context: GraphicsContext, _ l: CatchLayout, extraBottom: CGFloat = 0) {
        let w = l.width
        let h = l.height
        context.fill(Path(P.rect(0, 0, w, h + extraBottom)), with: P.vertical(hex(0x8ED2FF), hex(0xDDF3FF), 0, h))
        drawRainbow(context, l.rainbowX, l.rainbowY, l.rainbowR, feetClouds: false)
        let s = l.scale
        // Clouds at fixed places of the screen (behind everything).
        let clouds: [(CGFloat, CGFloat)] = [(0.16, 0.2), (0.84, 0.34), (0.12, 0.52), (0.9, 0.62), (0.5, 0.74), (0.2, 0.84)]
        for (i, place) in clouds.enumerated() {
            let cw = (i % 2 == 0 ? 96 : 76) * s
            drawCloud(context, place.0 * w - cw / 2, place.1 * h, cw, cw * 0.42, alpha: 200)
        }
        // Small twinkles.
        let twinkles: [(CGFloat, CGFloat)] = [(0.06, 0.42), (0.94, 0.48), (0.3, 0.66), (0.72, 0.8), (0.08, 0.72)]
        for place in twinkles {
            P.drawStar(context, place.0 * w, place.1 * h, 5 * s, fill: argb(220, 255, 236, 150), edge: nil)
        }
        drawHills(context, w, h, l.groundTop, s, extraBottom: extraBottom)
    }

    static func drawRainbow(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, feetClouds: Bool = true) {
        let colors: [(Int, Int, Int)] = [(0xFF, 0x6B, 0x6B), (0xFF, 0xA9, 0x4D), (0xFF, 0xE0, 0x66), (0x8C, 0xE9, 0x9A), (0x74, 0xC0, 0xFC), (0x97, 0x75, 0xFA)]
        let band = r * 0.075
        for (i, c) in colors.enumerated() {
            let rr = r - band * (CGFloat(i) + 0.5)
            var arc = Path()
            arc.addArc(center: pt(cx, cy), radius: rr, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            context.stroke(arc, with: .color(argb(185, c.0, c.1, c.2)), style: StrokeStyle(lineWidth: band, lineCap: .butt))
        }
        guard feetClouds else { return }
        // Clouds at the rainbow's feet.
        let cw = r * 0.62
        drawCloud(context, cx + r - band * 3 - cw / 2, cy - cw * 0.18, cw, cw * 0.42)
        drawCloud(context, cx - r + band * 3 - cw / 2, cy - cw * 0.18, cw, cw * 0.42)
    }

    /// A fluffy cloud in the box at (`left`, `top`) of `cw` x `ch` (the parts are one shape, Android's winding fill).
    static func drawCloud(_ context: GraphicsContext, _ left: CGFloat, _ top: CGFloat, _ cw: CGFloat, _ ch: CGFloat, alpha: Int = 255) {
        var shape = P.roundRect(P.rect(left, top + 0.45 * ch, left + cw, top + ch), 0.27 * ch)
        shape = shape.union(P.circle(left + 0.3 * cw, top + 0.52 * ch, 0.3 * ch * 1.15))
        shape = shape.union(P.circle(left + 0.52 * cw, top + 0.4 * ch, 0.4 * ch * 1.1))
        shape = shape.union(P.circle(left + 0.74 * cw, top + 0.56 * ch, 0.28 * ch * 1.15))
        context.fill(shape, with: P.vertical(argb(alpha, 255, 255, 255), argb(alpha, 222, 238, 255), top, top + ch))
    }

    private static func drawHills(_ context: GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ top: CGFloat, _ s: CGFloat, extraBottom: CGFloat) {
        let gh = h - top
        let bottom = h + extraBottom
        // A far light hill, then the near grass.
        var far = Path()
        far.move(to: pt(0, top + 0.35 * gh))
        far.addCurve(to: pt(0.62 * w, top + 0.05 * gh), control1: pt(0.25 * w, top - 0.25 * gh), control2: pt(0.45 * w, top + 0.2 * gh))
        far.addCurve(to: pt(w, top + 0.02 * gh), control1: pt(0.78 * w, top - 0.1 * gh), control2: pt(0.92 * w, top + 0.1 * gh))
        far.addLine(to: pt(w, bottom))
        far.addLine(to: pt(0, bottom))
        far.closeSubpath()
        context.fill(far, with: P.vertical(hex(0xA6E37A), hex(0x7CCB4E), top, h))
        var near = Path()
        near.move(to: pt(0, top + 0.55 * gh))
        near.addCurve(to: pt(w, top + 0.4 * gh), control1: pt(0.3 * w, top + 0.2 * gh), control2: pt(0.6 * w, top + 0.7 * gh))
        near.addLine(to: pt(w, bottom))
        near.addLine(to: pt(0, bottom))
        near.closeSubpath()
        context.fill(near, with: P.vertical(hex(0x7DD05A), hex(0x4FAF3A), top, h))
        // Flowers along the grass.
        let petals: [UInt32] = [0xFFFFFF, 0xFFB3D1, 0xFFE27A, 0xFFFFFF, 0xC7B3FF]
        var x = 18 * s
        var i = 0
        while x < w - 10 * s {
            let y = top + (0.62 + 0.18 * CGFloat((i * 37) % 5) / 5) * gh
            drawFlower(context, x, y, (6.5 + CGFloat(i % 3)) * s, hex(petals[i % petals.count]))
            x += (46 + CGFloat((i * 13) % 30)) * s
            i += 1
        }
    }

    static func drawFlower(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ petal: Color) {
        for k in 0..<5 {
            let a = 2 * Double.pi * Double(k) / 5 - Double.pi / 2
            context.fill(P.circle(cx + 0.55 * r * CGFloat(cos(a)), cy + 0.55 * r * CGFloat(sin(a)), 0.45 * r), with: .color(petal))
        }
        context.fill(P.circle(cx, cy, 0.36 * r), with: .color(hex(0xFFC93C)))
    }

    // MARK: The top: progress, bubble, prompt

    /// The progress bar (`fraction` of it filled, a star at its end) and the level badge with `level`.
    static func drawProgress(_ context: GraphicsContext, _ l: CatchLayout, fraction: CGFloat, level: Int) {
        let p = l.progress
        let r = p.height / 2
        context.fill(P.roundRect(p.rect, r), with: .color(hex(0xF3EFFF)))
        let f = min(max(fraction, 0), 1)
        if f > 0 {
            let inset = 0.16 * p.height
            let fillW = (p.width - 2 * inset) * f
            let left = l.rtl ? p.right - inset - fillW : p.left + inset
            let bar = P.rect(left, p.top + inset, left + fillW, p.bottom - inset)
            let shading = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [hex(0xFFD43B), hex(0xFF922B)]),
                startPoint: pt(bar.minX, 0),
                endPoint: pt(bar.maxX, 0)
            )
            context.fill(P.roundRect(bar, bar.height / 2), with: shading)
        }
        P.stroke(context, P.roundRect(p.rect, r), hex(0xA592F5), 0.1 * p.height)
        // The goal star at the bar's end.
        let starX = l.rtl ? p.left + 0.45 * p.height : p.right - 0.45 * p.height
        P.drawStar(context, starX, p.centerY, 0.62 * p.height, fill: hex(f >= 1 ? 0xFFD43B : 0xFFE89A), edge: hex(0xF0A818))
        // The level: a purple badge with its number.
        let b = l.badge
        context.fill(P.circle(b.centerX, b.centerY, b.width / 2), with: .color(hex(0x8C5CF0)))
        let ring = 0.08 * b.width
        P.stroke(context, P.circle(b.centerX, b.centerY, b.width / 2 - ring / 2), .white, ring)
        drawInkCentred(context, String(level), b.centerX, b.centerY, 0.5 * b.height, 0.6 * b.width, .white)
    }

    /// The instruction bubble: white with a purple edge, its tail towards the small Minik on a cloud.
    static func drawBubble(_ context: GraphicsContext, _ l: CatchLayout, minik: GraphicsContext.ResolvedImage?) {
        let b = l.bubble
        let s = l.scale
        let r = 20 * s
        context.fill(P.roundRect(P.rect(b.left, b.top + 3 * s, b.right, b.bottom + 3 * s), r), with: .color(argb(40, 60, 50, 140)))
        context.fill(P.roundRect(b.rect, r), with: .color(.white))
        let edge = hex(0x8C7CF0)
        P.stroke(context, P.roundRect(b.rect, r), edge, 3 * s)
        guard let m = l.bubbleMinik else { return }
        // The tail: from the bubble's side to the Minik.
        let towardsRight = m.centerX > b.centerX
        let baseX = towardsRight ? b.right : b.left
        let tipX = towardsRight ? m.left + 0.12 * m.width : m.right - 0.12 * m.width
        let y = b.centerY
        var tail = Path()
        tail.move(to: pt(baseX, y - 9 * s))
        tail.addLine(to: pt(tipX, y + 2 * s))
        tail.addLine(to: pt(baseX, y + 7 * s))
        tail.closeSubpath()
        context.fill(tail, with: .color(.white))
        P.stroke(context, tail, edge, 3 * s)
        let inside = towardsRight ? -2.2 * s : 2.2 * s
        P.line(context, baseX + inside, y - 7 * s, baseX + inside, y + 5 * s, .white, 4 * s)
        // The Minik on a cloud.
        drawCloud(context, m.left - 0.06 * m.width, m.bottom - 0.32 * m.height, 1.12 * m.width, 0.36 * m.height)
        if let minik {
            let mw = 0.86 * m.width
            let mh = mw / CatchGeometry.minikAspect
            let picture = P.rect(m.centerX - mw / 2, m.bottom - 0.12 * m.height - mh, m.centerX + mw / 2, m.bottom - 0.12 * m.height)
            var clipped = context
            clipped.clip(to: Path(P.rect(picture.minX - 2, picture.minY - 2, picture.maxX + 2, m.bottom - 0.22 * m.height)))
            clipped.draw(minik, in: picture)
            drawCloud(context, m.left + 0.04 * m.width, m.bottom - 0.26 * m.height, 0.92 * m.width, 0.27 * m.height)
        }
    }

    /// A card with `item` on it (the top's prompt, or the one a Minik carries).
    static func drawCard(_ context: GraphicsContext, _ b: CGRect, _ item: CatchItem) {
        let size = min(b.width, b.height)
        let r = 0.2 * size
        context.fill(P.roundRect(b.offsetBy(dx: 0, dy: 0.04 * size), r), with: .color(argb(45, 120, 70, 0)))
        context.fill(P.roundRect(b, r), with: .color(hex(cardFill)))
        let line = 0.065 * size
        P.stroke(context, P.roundRect(b.insetBy(dx: line / 2, dy: line / 2), r * 0.9), hex(cardEdge), line)
        if item.glyph == .shape {
            drawShape(context, b.midX, b.midY, 0.36 * size, item)
        } else {
            drawGlyph(context, item, b.midX, b.midY, size, hex(purple))
        }
    }

    /// The reference letter and part of the card a kind of letter takes: letters of one kind share one size and one
    /// base line (set by a reference letter: ה, the cursive א, H, x), so a final's tail (ך, ן) or a tall letter (ל, b)
    /// reaches past the others as on a ruled line, and ך never looks like ר.
    static func glyphReference(_ glyph: CatchGlyph) -> (reference: String, part: CGFloat) {
        switch glyph {
        case .cursive: return ("א", 0.42)
        case .print: return ("ה", 0.46)
        case .upper: return ("H", 0.56)
        case .lower: return ("x", 0.38)
        default: return ("8", 0.5)
        }
    }

    /// The letter or number of `item` in a card of `size` at (`cx`, `cy`): on its kind's base line, centred
    /// sideways on its own ink, its ink kept inside the card's inner 80%. Nil for nothing to draw.
    static func glyphPath(_ item: CatchItem, _ cx: CGFloat, _ cy: CGFloat, _ size: CGFloat) -> Path? {
        let value = item.text
        let (reference, part) = glyphReference(item.glyph)
        let font = CatchFonts.font(for: item.glyph, size: 100)
        let refInk = ToyStoreGlyphs(reference, font: font).bounds
        let glyphs = ToyStoreGlyphs(value, font: font)
        let ink = glyphs.bounds
        guard !refInk.isNull, !ink.isNull, ink.width > 0, ink.height > 0 else { return nil }
        var k = part * size / max(refInk.height, 1)
        let fit = min(0.8 * size / max(ink.width * k, 1), 0.8 * size / max(ink.height * k, 1))
        if fit < 1 { k *= fit }
        let inkTop = ink.minY * k
        let inkBottom = ink.maxY * k
        // The reference letter's body in the middle; the ink kept inside the card's inner 80%.
        var y = cy - refInk.midY * k
        let half = 0.4 * size
        if y + inkBottom > cy + half { y = cy + half - inkBottom }
        if y + inkTop < cy - half { y = cy - half - inkTop }
        let transform = CGAffineTransform(translationX: cx - ink.midX * k, y: y).scaledBy(x: k, y: k)
        return Path(glyphs.path).applying(transform)
    }

    static func drawGlyph(_ context: GraphicsContext, _ item: CatchItem, _ cx: CGFloat, _ cy: CGFloat, _ size: CGFloat, _ color: Color) {
        guard let path = glyphPath(item, cx, cy, size) else { return }
        context.fill(path, with: .color(color))
    }

    /// `value` (Fredoka) with its ink centred on (`cx`, `cy`), at most `maxHeight` tall and `maxWidth` wide.
    static func drawInkCentred(_ context: GraphicsContext, _ value: String, _ cx: CGFloat, _ cy: CGFloat, _ maxHeight: CGFloat, _ maxWidth: CGFloat, _ color: Color) {
        guard let path = ToyStoreGlyphs.centered(value, cx: cx, cy: cy, maxHeight: maxHeight, maxWidth: maxWidth) else { return }
        context.fill(path, with: .color(color))
    }

    /// The "=" between the two forms of the introduction.
    static func drawEquals(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat) {
        let color = hex(0xF06BA8)
        P.line(context, cx - 0.32 * w, cy - 0.14 * w, cx + 0.32 * w, cy - 0.14 * w, color, 0.16 * w)
        P.line(context, cx - 0.32 * w, cy + 0.14 * w, cx + 0.32 * w, cy + 0.14 * w, color, 0.16 * w)
    }

    /// The panel of objects to count: white, with the objects in rows.
    static func drawObjects(_ context: GraphicsContext, _ panel: CatchBox, _ objects: [CatchBox], _ kind: Int, _ s: CGFloat) {
        context.fill(P.roundRect(panel.rect, 18 * s), with: .color(argb(235, 255, 255, 255)))
        P.stroke(context, P.roundRect(panel.rect, 18 * s), hex(0x8C7CF0), 2.5 * s)
        for object in objects {
            drawObject(context, object, kind)
        }
    }

    /// One object to count: a star, a heart, a balloon or a flower.
    static func drawObject(_ context: GraphicsContext, _ b: CatchBox, _ kind: Int) {
        let r = b.width / 2
        let kinds = CatchRules.countKinds
        switch ((kind % kinds) + kinds) % kinds {
        case 0:
            P.drawStar(context, b.centerX, b.centerY + 0.05 * r, 0.98 * r, fill: hex(0xFFC93C), edge: hex(0xE89B0C))
        case 1:
            let heart = heartPath(b.centerX, b.centerY, 0.9 * r)
            context.fill(heart, with: .color(hex(0xFF5C8A)))
            P.stroke(context, heart, hex(0xC93366), 0.1 * r)
        case 2:
            P.line(context, b.centerX, b.centerY + 0.55 * r, b.centerX - 0.1 * r, b.bottom, hex(0x7A8AA8), 0.07 * r)
            let balloon = P.rect(b.centerX - 0.68 * r, b.top, b.centerX + 0.68 * r, b.centerY + 0.6 * r)
            let shading = GraphicsContext.Shading.radialGradient(
                Gradient(colors: [hex(0x9AD4FF), hex(0x2F8BE6)]),
                center: pt(balloon.midX - 0.25 * r, balloon.minY + 0.45 * r),
                startRadius: 0,
                endRadius: 1.2 * r
            )
            context.fill(Path(ellipseIn: balloon), with: shading)
        default:
            drawFlower(context, b.centerX, b.centerY, 0.95 * r, hex(0xFF8FC0))
        }
    }

    // MARK: Shapes

    private static func heartPath(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        var path = Path()
        path.move(to: pt(cx, cy + r))
        path.addCurve(to: pt(cx, cy - 0.45 * r), control1: pt(cx - 1.55 * r, cy - 0.05 * r), control2: pt(cx - 0.75 * r, cy - 1.25 * r))
        path.addCurve(to: pt(cx, cy + r), control1: pt(cx + 0.75 * r, cy - 1.25 * r), control2: pt(cx + 1.55 * r, cy - 0.05 * r))
        path.closeSubpath()
        return path
    }

    private static func polygon(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ sides: Int, rx: CGFloat = 1, ry: CGFloat = 1, star: Bool = false) -> Path {
        var path = Path()
        let points = star ? sides * 2 : sides
        for i in 0..<points {
            let radius = star && i % 2 == 1 ? 0.46 * r : r
            let a = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(points)
            let p = pt(cx + rx * radius * CGFloat(cos(a)), cy + ry * radius * CGFloat(sin(a)))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }

    /// The outline of `item`'s shape, about `r` half-size, at (`cx`, `cy`), stretched as `item` says (not turned).
    static func shapePath(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ item: CatchItem) -> Path {
        let st = item.stretch
        switch item.id {
        case "square":
            return P.roundRect(P.rect(cx - 0.82 * r, cy - 0.82 * r, cx + 0.82 * r, cy + 0.82 * r), 0.08 * r)
        case "rectangle":
            let hw = 1.0 * r * min(1.15, st)
            let hh = 0.56 * r / max(st, 0.85)
            return P.roundRect(P.rect(cx - hw, cy - hh, cx + hw, cy + hh), 0.07 * r)
        case "triangle":
            var path = Path()
            path.move(to: pt(cx, cy - 0.92 * r))
            path.addLine(to: pt(cx + 1.0 * r * st, cy + 0.78 * r))
            path.addLine(to: pt(cx - 1.0 * r * st, cy + 0.78 * r))
            path.closeSubpath()
            return path
        case "oval":
            let hw = 1.0 * r * min(1.1, st)
            let hh = 0.64 * r / max(st, 0.85)
            return oval(cx - hw, cy - hh, cx + hw, cy + hh)
        case "rhombus":
            return polygon(cx, cy, r, 4, rx: 0.66 * st, ry: 1)
        case "trapezoid":
            // A wide base and a shorter top, both flat, as in a school book (an isosceles trapezoid).
            let hw = 1.0 * r * min(1.1, st)
            let hh = 0.62 * r / max(st, 0.85)
            var path = Path()
            path.move(to: pt(cx - 0.52 * hw, cy - hh))
            path.addLine(to: pt(cx + 0.52 * hw, cy - hh))
            path.addLine(to: pt(cx + hw, cy + hh))
            path.addLine(to: pt(cx - hw, cy + hh))
            path.closeSubpath()
            return path
        case "pentagon":
            return polygon(cx, cy + 0.06 * r, 0.98 * r, 5)
        case "hexagon":
            // Flat top and bottom, as children draw it.
            var path = Path()
            for i in 0..<6 {
                let a = 2 * Double.pi * Double(i) / 6
                let p = pt(cx + 0.98 * r * CGFloat(cos(a)), cy + 0.98 * r * CGFloat(sin(a)))
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.closeSubpath()
            return path
        case "star":
            return polygon(cx, cy + 0.08 * r, 1.02 * r, 5, star: true)
        case "heart":
            return heartPath(cx, cy + 0.02 * r, 0.95 * r)
        default:
            return P.circle(cx, cy, 0.95 * r)
        }
    }

    /// A shape of about `r` half-size at (`cx`, `cy`), in its colour, turned and stretched as `item` says.
    static func drawShape(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ item: CatchItem) {
        let count = shapeFills.count
        let c = ((item.color % count) + count) % count
        var turned = context
        turned.translateBy(x: cx, y: cy)
        turned.rotate(by: .degrees(Double(item.rotation)))
        turned.translateBy(x: -cx, y: -cy)
        let path = shapePath(cx, cy, r, item)
        turned.fill(path, with: .color(hex(shapeFills[c])))
        P.stroke(turned, path, hex(shapeEdges[c]), 0.1 * r)
    }

    // MARK: The flyers

    /// A Minik on `vehicle`, in a square of `size` at the context's origin, facing right (or left when
    /// `facingLeft`), with `item` on its card. Drawn in units of a hundredth of the square: the vehicle's back,
    /// Minik, the vehicle's front, then the card.
    static func drawFlyer(
        _ context: GraphicsContext,
        size: CGFloat,
        vehicle: CatchVehicle,
        variant: Int,
        facingLeft: Bool,
        minik: GraphicsContext.ResolvedImage?,
        item: CatchItem?
    ) {
        var c = context
        c.scaleBy(x: size / 100, y: size / 100)
        var back = c
        if facingLeft { mirror(&back, around: 50) }
        switch vehicle {
        case .balloon: balloonBack(back, variant)
        case .plane: planeBack(back, variant)
        case .cloud, .rocket: break
        case .bird: birdBack(back, variant)
        case .dragon: dragonBack(back, variant)
        }
        let minikBox: CGRect
        switch vehicle {
        case .balloon: minikBox = P.rect(29, 27, 71, 60.6)
        case .cloud: minikBox = P.rect(25, 9, 75, 49)
        default: minikBox = P.rect(27, 13, 73, 49.8)
        }
        if let minik { drawMinikTop(c, minik, minikBox, mirror: facingLeft) }
        var front = c
        if facingLeft { mirror(&front, around: 50) }
        switch vehicle {
        case .balloon: balloonFront(front)
        case .plane: planeFront(front, variant)
        case .cloud: cloudFront(front)
        case .rocket: rocketFront(front, variant)
        case .bird: birdFront(front, variant)
        case .dragon: dragonFront(front, variant)
        }
        if let item { drawCard(c, P.rect(28, 53, 72, 97), item) }
    }

    /// Mirrors `context` around the vertical line x = `x` (Android scale(-1, 1, x, y)).
    private static func mirror(_ context: inout GraphicsContext, around x: CGFloat) {
        context.translateBy(x: 2 * x, y: 0)
        context.scaleBy(x: -1, y: 1)
    }

    /// Minik's head, arms and chest (the picture's top 60%) in `dest`: as wide as `dest`, as tall as the picture's
    /// own proportions make it, from `dest`'s top.
    private static func drawMinikTop(_ context: GraphicsContext, _ minik: GraphicsContext.ResolvedImage, _ dest: CGRect, mirror flip: Bool) {
        let size = minik.size
        guard size.width > 0, size.height > 0 else { return }
        let full = CGRect(x: dest.minX, y: dest.minY, width: dest.width, height: dest.width * size.height / size.width)
        let box = CGRect(x: dest.minX, y: dest.minY, width: dest.width, height: full.height * 0.6)
        var c = context
        if flip { mirror(&c, around: box.midX) }
        c.clip(to: Path(box))
        c.draw(minik, in: full)
    }

    private static let balloons: [(UInt32, UInt32)] = [(0xFF7EB6, 0xFFD34E), (0x7CC8FF, 0xFFFFFF), (0xB28DFF, 0xFFB86B)]

    private static func balloonBack(_ context: GraphicsContext, _ variant: Int) {
        let c = balloons[abs(variant) % balloons.count]
        var shape = Path()
        shape.move(to: pt(50, 0))
        shape.addCurve(to: pt(90, 28), control1: pt(76, 0), control2: pt(92, 14))
        shape.addCurve(to: pt(62, 54), control1: pt(88, 40), control2: pt(70, 48))
        shape.addLine(to: pt(38, 54))
        shape.addCurve(to: pt(10, 28), control1: pt(30, 48), control2: pt(12, 40))
        shape.addCurve(to: pt(50, 0), control1: pt(8, 14), control2: pt(24, 0))
        shape.closeSubpath()
        var inside = context
        inside.clip(to: shape)
        inside.fill(Path(P.rect(0, 0, 100, 60)), with: .color(hex(c.0)))
        inside.fill(oval(35, -4, 65, 62), with: .color(hex(c.1)))
        inside.fill(oval(-2, -4, 16, 62), with: .color(hex(c.1)))
        inside.fill(oval(84, -4, 102, 62), with: .color(hex(c.1)))
        inside.fill(oval(20, 6, 40, 24), with: .color(argb(70, 255, 255, 255)))
        inside.fill(oval(60, 10, 104, 66), with: .color(argb(40, 60, 30, 90)))
        P.stroke(context, shape, argb(90, 90, 50, 120), 1.2)
        // The ropes down to the basket.
        P.line(context, 39, 53, 30, 66, hex(0x9A6A3A), 1.4)
        P.line(context, 61, 53, 70, 66, hex(0x9A6A3A), 1.4)
    }

    private static func balloonFront(_ context: GraphicsContext) {
        // The wicker basket under the card (its rim and sides show).
        context.fill(P.roundRect(P.rect(26, 62, 74, 99), 6), with: P.vertical(hex(0xE9A55A), hex(0xB8732A), 62, 99))
        context.fill(P.roundRect(P.rect(23, 59, 77, 66), 3.5), with: .color(hex(0x9C5E22)))
    }

    private static let planes: [UInt32] = [0xF0524F, 0x3B8BEB, 0x36B36B]

    private static func planeBack(_ context: GraphicsContext, _ variant: Int) {
        let c = planes[abs(variant) % planes.count]
        // The tail fin and the far wing.
        var fin = Path()
        fin.move(to: pt(8, 54))
        fin.addLine(to: pt(4, 30))
        fin.addQuadCurve(to: pt(13, 30), control: pt(8, 26))
        fin.addLine(to: pt(24, 54))
        fin.closeSubpath()
        context.fill(fin, with: .color(hex(c)))
        context.fill(P.roundRect(P.rect(40, 40, 72, 54), 7), with: .color(darker(c)))
    }

    private static func planeFront(_ context: GraphicsContext, _ variant: Int) {
        let c = planes[abs(variant) % planes.count]
        // The body, with a white stripe, the windshield and the propeller.
        context.fill(P.roundRect(P.rect(3, 47, 92, 89), 21), with: P.vertical(hex(c), darker(c, 0.82), 47, 89))
        context.fill(Path(P.rect(5, 58, 90, 63)), with: .color(argb(235, 255, 255, 255)))
        var shield = Path()
        shield.move(to: pt(64, 50))
        shield.addQuadCurve(to: pt(78, 38), control: pt(70, 34))
        shield.addLine(to: pt(80, 50))
        shield.closeSubpath()
        context.fill(shield, with: .color(argb(200, 190, 235, 255)))
        // The near wing peeks under the card.
        context.fill(P.roundRect(P.rect(18, 80, 82, 95), 7.5), with: .color(darker(c, 0.7)))
        context.fill(oval(92, 46, 99.5, 90), with: .color(hex(0xFFC93C)))
        context.fill(P.circle(92, 68, 4.5), with: .color(hex(0xE89B0C)))
    }

    private static func cloudPuffs(grow: CGFloat, dy: CGFloat) -> Path {
        var shape = P.roundRect(P.rect(4 - grow, 62 - grow + dy, 96 + grow, 98 + grow + dy), 17 + grow)
        shape = shape.union(P.circle(20, 64 + dy, 15 + grow))
        shape = shape.union(P.circle(38, 52 + dy, 17 + grow))
        shape = shape.union(P.circle(62, 52 + dy, 17 + grow))
        shape = shape.union(P.circle(81, 63 + dy, 15 + grow))
        return shape
    }

    private static func cloudFront(_ context: GraphicsContext) {
        context.fill(cloudPuffs(grow: 1.4, dy: 0.8), with: .color(argb(70, 90, 140, 200)))
        context.fill(cloudPuffs(grow: 0, dy: 0), with: P.vertical(.white, hex(cloudShade), 36, 98))
    }

    private static let rockets: [UInt32] = [0x8C5CF0, 0xF263A6, 0x13AFC0]

    private static func rocketFront(_ context: GraphicsContext, _ variant: Int) {
        let c = rockets[abs(variant) % rockets.count]
        // The flame at the back, the fins, the body and the red nose.
        var flame = Path()
        flame.move(to: pt(14, 58))
        flame.addQuadCurve(to: pt(0, 70), control: pt(-2, 63))
        flame.addQuadCurve(to: pt(14, 82), control: pt(-2, 77))
        flame.closeSubpath()
        let flameShading = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [hex(0xFFE066), hex(0xFF7A1A)]),
            startPoint: pt(0, 0),
            endPoint: pt(14, 0)
        )
        context.fill(flame, with: flameShading)
        var upper = Path()
        upper.move(to: pt(14, 50))
        upper.addLine(to: pt(6, 38))
        upper.addLine(to: pt(30, 50))
        upper.closeSubpath()
        context.fill(upper, with: .color(hex(c)))
        var lower = Path()
        lower.move(to: pt(14, 90))
        lower.addLine(to: pt(6, 100))
        lower.addLine(to: pt(30, 90))
        lower.closeSubpath()
        context.fill(lower, with: .color(hex(c)))
        context.fill(P.roundRect(P.rect(10, 47, 86, 92), 16), with: P.vertical(.white, hex(0xD7DDF0), 47, 92))
        context.fill(Path(P.rect(16, 47, 22, 92)), with: .color(hex(c)))
        var nose = Path()
        nose.move(to: pt(80, 47.5))
        nose.addQuadCurve(to: pt(100, 69.5), control: pt(97, 52))
        nose.addQuadCurve(to: pt(80, 91.5), control: pt(97, 87))
        nose.closeSubpath()
        context.fill(nose, with: .color(hex(0xF0524F)))
    }

    private static let birds: [(UInt32, UInt32, UInt32)] = [(0x5CB8FF, 0x2E8BE0, 0xFFE27A), (0xFFB347, 0xF08A1C, 0xFFF0B3)]

    private static func birdBack(_ context: GraphicsContext, _ variant: Int) {
        let c = birds[abs(variant) % birds.count]
        // The raised far wing behind Minik.
        var wing = Path()
        wing.move(to: pt(40, 58))
        wing.addCurve(to: pt(2, 18), control1: pt(30, 40), control2: pt(14, 22))
        wing.addCurve(to: pt(8, 38), control1: pt(8, 30), control2: pt(10, 34))
        wing.addCurve(to: pt(14, 48), control1: pt(14, 40), control2: pt(16, 44))
        wing.addCurve(to: pt(26, 60), control1: pt(22, 50), control2: pt(24, 54))
        wing.closeSubpath()
        context.fill(wing, with: .color(hex(c.1)))
    }

    private static func birdFront(_ context: GraphicsContext, _ variant: Int) {
        let c = birds[abs(variant) % birds.count]
        // Tail feathers, the body, the head with an eye, a beak and a little crest.
        let feathers: [(CGFloat, CGFloat)] = [(-8, 15), (0, 18), (8, 15)]
        for (dy, len) in feathers {
            var turned = context
            turned.translateBy(x: 14, y: 70)
            turned.rotate(by: .degrees(Double(dy * 2.2)))
            turned.translateBy(x: -14, y: -70)
            turned.fill(oval(14 - len, 66, 18, 74), with: .color(hex(c.1)))
        }
        context.fill(oval(8, 50, 86, 97), with: P.vertical(hex(c.0), hex(c.1), 50, 97))
        context.fill(oval(26, 70, 80, 98), with: .color(hex(c.2)))
        context.fill(P.circle(84, 50, 15), with: P.vertical(hex(c.0), hex(c.1), 34, 66))
        var crest = Path()
        crest.move(to: pt(80, 37))
        crest.addQuadCurve(to: pt(84, 30), control: pt(78, 26))
        crest.addQuadCurve(to: pt(89, 33), control: pt(86, 24))
        crest.closeSubpath()
        context.fill(crest, with: .color(hex(0xFFC93C)))
        var beak = Path()
        beak.move(to: pt(96, 46))
        beak.addLine(to: pt(100, 52))
        beak.addLine(to: pt(96, 57))
        beak.closeSubpath()
        context.fill(beak, with: .color(hex(0xFF922B)))
        context.fill(P.circle(88, 46, 4.6), with: .color(.white))
        context.fill(P.circle(89.2, 46.4, 2.4), with: .color(hex(0x2B2B44)))
        context.fill(P.circle(86, 55, 3), with: .color(argb(110, 255, 140, 170)))
    }

    private static let dragons: [(UInt32, UInt32, UInt32)] = [(0x6CD67A, 0x36A852, 0xC8B6FF), (0xB28DFF, 0x7C55E0, 0xFFD8A8)]

    private static func dragonBack(_ context: GraphicsContext, _ variant: Int) {
        let c = dragons[abs(variant) % dragons.count]
        // A bat wing behind Minik, with a scalloped edge.
        var wing = Path()
        wing.move(to: pt(42, 56))
        wing.addLine(to: pt(10, 14))
        wing.addQuadCurve(to: pt(8, 36), control: pt(16, 30))
        wing.addQuadCurve(to: pt(12, 48), control: pt(18, 40))
        wing.addQuadCurve(to: pt(22, 58), control: pt(22, 50))
        wing.closeSubpath()
        context.fill(wing, with: .color(hex(c.2)))
        P.line(context, 42, 56, 10, 14, hex(c.1), 2.2)
    }

    private static func dragonFront(_ context: GraphicsContext, _ variant: Int) {
        let c = dragons[abs(variant) % dragons.count]
        // The tail with its arrow tip, spikes, the body, and the head with horns, an eye and nostrils.
        var tail = Path()
        tail.move(to: pt(18, 78))
        tail.addQuadCurve(to: pt(4, 62), control: pt(4, 76))
        P.stroke(context, tail, hex(c.1), 7)
        let orange = hex(0xFF922B)
        var tip = Path()
        tip.move(to: pt(4, 52))
        tip.addLine(to: pt(10, 62))
        tip.addLine(to: pt(-1, 62))
        tip.closeSubpath()
        context.fill(tip, with: .color(orange))
        for x: CGFloat in [16, 26] {
            var spike = Path()
            spike.move(to: pt(x - 4, 56))
            spike.addLine(to: pt(x, 46))
            spike.addLine(to: pt(x + 4, 56))
            spike.closeSubpath()
            context.fill(spike, with: .color(orange))
        }
        let skin = P.vertical(hex(c.0), hex(c.1), 50, 97)
        context.fill(oval(10, 50, 84, 97), with: skin)
        // Neck and head.
        var neck = Path()
        neck.move(to: pt(64, 60))
        neck.addQuadCurve(to: pt(76, 40), control: pt(74, 50))
        neck.addLine(to: pt(88, 46))
        neck.addQuadCurve(to: pt(78, 70), control: pt(84, 60))
        neck.closeSubpath()
        context.fill(neck, with: skin)
        context.fill(oval(70, 28, 100, 52), with: skin)
        for x: CGFloat in [76, 84] {
            var horn = Path()
            horn.move(to: pt(x - 3, 31))
            horn.addLine(to: pt(x - 5, 21))
            horn.addLine(to: pt(x + 3, 30))
            horn.closeSubpath()
            context.fill(horn, with: .color(hex(0xFFD43B)))
        }
        context.fill(P.circle(84, 37, 4.4), with: .color(.white))
        context.fill(P.circle(85.2, 37.4, 2.3), with: .color(hex(0x2B2B44)))
        context.fill(P.circle(96, 41, 1.4), with: .color(hex(c.1)))
        context.fill(P.circle(93, 42, 1.4), with: .color(hex(c.1)))
        context.fill(P.circle(88, 46, 3), with: .color(argb(110, 255, 140, 170)))
    }

    // MARK: Pictures

    /// Minik waving and cheering (Android minik_plus_success, 2 and 3).
    static let minikPictures: [String] = [MinikVisualAsset.success, "language_success_two", "language_success_streak"]

    // MARK: Panels

    /// Android PillButtonView: a coloured face with a darker lip and a white word, the word centred on its letters'
    /// body (UI rule 1: a strong face with white letters is centred on the face alone).
    static func drawPill(_ context: GraphicsContext, size: CGSize, label: String, face: UInt32, lip: UInt32, pressed: Bool) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let r = 0.45 * h
        context.fill(P.roundRect(P.rect(0, 0.1 * h, w, h), r), with: .color(hex(lip)))
        let lift = pressed ? 0.05 * h : 0
        let faceBox = P.rect(0, lift, w, 0.9 * h + lift)
        context.fill(P.roundRect(faceBox, r), with: P.vertical(lighter(face), hex(face), faceBox.minY, faceBox.maxY))
        var fontSize = 0.4 * h
        let maxW = w - 0.6 * h
        let measured = ToyStoreGlyphs(label, font: ToyStoreFonts.bold(fontSize)).advance
        if measured > maxW, measured > 0 { fontSize *= maxW / measured }
        let font = ToyStoreFonts.bold(fontSize)
        let glyphs = ToyStoreGlyphs(label, font: font)
        let x = (w - glyphs.advance) / 2
        let bodyTop = ToyStoreGlyphs.bodyTop(label, font: font)
        context.fill(glyphs.placed(at: pt(x, faceBox.midY - bodyTop / 2)), with: .color(.white))
    }

    private static func lighter(_ value: UInt32) -> Color {
        let r = Int((value >> 16) & 0xFF)
        let g = Int((value >> 8) & 0xFF)
        let b = Int(value & 0xFF)
        return argb(255, r + (255 - r) / 4, g + (255 - g) / 4, b + (255 - b) / 4)
    }

    /// Android LevelBubbleView: a circle with its number; a star when finished, an orange ring for the current one.
    static func drawLevelBubble(_ context: GraphicsContext, size: CGSize, level: Int, finished: Bool, current: Bool, open: Bool) {
        let d = min(size.width, size.height)
        let cx = size.width / 2
        let cy = size.height / 2
        let r = 0.4 * d
        let fill: UInt32 = finished ? 0x8C5CF0 : (open ? 0xB7A2FA : 0xC9C4DA)
        context.fill(P.circle(cx, cy, r), with: .color(hex(fill)))
        if current {
            context.stroke(P.circle(cx, cy, r + 0.05 * d), with: .color(hex(0xFF922B)), lineWidth: 0.07 * d)
        }
        drawInkCentred(context, String(level), cx, cy, 0.36 * d, 0.5 * d, .white)
        if finished {
            P.drawStar(context, cx + 0.33 * d, cy - 0.33 * d, 0.15 * d, fill: hex(0xFFD43B), edge: hex(0xE89B0C))
        }
    }
}
