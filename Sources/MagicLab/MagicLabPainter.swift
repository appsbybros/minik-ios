import SwiftUI
import UIKit

// The Magic Lab's drawing: the lab, the cauldron, the potion bottles and their labels, the bubble, the answer cards,
// Minik's lesson card, the book's badges and the stars. Android magiclab/LabPainter.kt, PotionLabel.kt and the
// views of LabViews.kt, drawn with SwiftUI's GraphicsContext in points (Android dp).

/// A colour as Android's ints (0 to 255 each), so colours blend as LabPainter.blend does.
struct LabRGBA: Hashable, Sendable {
    var a: Double
    var r: Double
    var g: Double
    var b: Double

    static func hex(_ value: UInt32) -> LabRGBA {
        LabRGBA(a: 255, r: Double((value >> 16) & 0xFF), g: Double((value >> 8) & 0xFF), b: Double(value & 0xFF))
    }

    static func argb(_ a: Double, _ r: Double, _ g: Double, _ b: Double) -> LabRGBA { LabRGBA(a: a, r: r, g: g, b: b) }

    static let white = LabRGBA(a: 255, r: 255, g: 255, b: 255)
    static let clear = LabRGBA(a: 0, r: 0, g: 0, b: 0)

    var color: Color {
        Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: max(0, min(1, a / 255)))
    }

    var uiColor: UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: max(0, min(1, a / 255))) }

    func alpha(_ value: Double) -> LabRGBA { LabRGBA(a: value, r: r, g: g, b: b) }

    /// Android LabPainter.blend: `t` of the way from this colour to `other`, alpha too.
    func blend(_ other: LabRGBA, _ t: Double) -> LabRGBA {
        let u = max(0, min(1, t))
        func mix(_ x: Double, _ y: Double) -> Double { (x + (y - x) * u).rounded(.towardZero) }
        return LabRGBA(a: mix(a, other.a), r: mix(r, other.r), g: mix(g, other.g), b: mix(b, other.b))
    }
}

/// How an answer looks: as it is, chosen wrongly (a moment), right, shown as the hint, or out of play.
enum LabCardState: Hashable, Sendable {
    case normal, wrong, right, hint, dim
}

enum LabFonts {
    static func bold(_ size: CGFloat) -> UIFont { ToyStoreFonts.bold(size) }
    static func medium(_ size: CGFloat) -> UIFont { ToyStoreFonts.medium(size) }
}

/// A text's glyph outlines at 100 points (cached): its ink and its advance, for sizing and centring on the ink.
enum LabInkText {
    private static var cache: [String: ToyStoreGlyphs] = [:]

    static func glyphs(_ text: String, medium: Bool = false) -> ToyStoreGlyphs {
        let key = (medium ? "m|" : "b|") + text
        if let hit = cache[key] { return hit }
        let made = ToyStoreGlyphs(text, font: medium ? LabFonts.medium(100) : LabFonts.bold(100))
        if cache.count > 400 { cache.removeAll() }
        cache[key] = made
        return made
    }

    /// LabArt.fitSize: the size that makes `text` at most `maxW` wide (advance) and its ink at most `maxH` tall.
    static func fitSize(_ text: String, maxW: CGFloat, maxH: CGFloat, start: CGFloat, medium: Bool = false) -> CGFloat {
        let g = glyphs(text, medium: medium)
        let ink = g.bounds
        let byW = g.advance > 0 ? 100 * maxW / g.advance : start
        let byH = !ink.isNull && ink.height > 0 ? 100 * maxH / ink.height : start
        return min(start, byW, byH)
    }

    /// `text` at `size` with its ink centred on `center`.
    static func centered(_ text: String, size: CGFloat, center: CGPoint, medium: Bool = false) -> Path {
        let g = glyphs(text, medium: medium)
        let ink = g.bounds
        guard !ink.isNull else { return Path() }
        let k = size / 100
        return Path(g.path).applying(
            CGAffineTransform(translationX: center.x - ink.midX * k, y: center.y - ink.midY * k).scaledBy(x: k, y: k)
        )
    }

    /// `text` at `size`, its base line starting at `origin`.
    static func placed(_ text: String, size: CGFloat, origin: CGPoint, medium: Bool = false) -> Path {
        let k = size / 100
        return Path(glyphs(text, medium: medium).path).applying(
            CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: k, y: k)
        )
    }

    static func advance(_ text: String, size: CGFloat, medium: Bool = false) -> CGFloat {
        glyphs(text, medium: medium).advance * size / 100
    }

    static func ink(_ text: String, size: CGFloat, medium: Bool = false) -> CGRect {
        let b = glyphs(text, medium: medium).bounds
        guard !b.isNull else { return .zero }
        let k = size / 100
        return CGRect(x: b.minX * k, y: b.minY * k, width: b.width * k, height: b.height * k)
    }
}

enum LabPainter {
    static let purpleText = LabRGBA.hex(0x4A2C9A)
    static let navy = LabRGBA.hex(0x3D3A80)
    static let cardEdge = LabRGBA.hex(0xB79CF4)
    static let cardEdgeDark = LabRGBA.hex(0x8E6EE8)
    static let right = LabRGBA.hex(0x4CC36A)
    static let wrong = LabRGBA.hex(0xF08A8A)
    static let hint = LabRGBA.hex(0xFFC83D)
    private static let wallTop = LabRGBA.hex(0xF1E8FF)
    private static let wallBottom = LabRGBA.hex(0xDCCBFA)
    private static let wood = LabRGBA.hex(0xE9B67E)
    private static let woodDark = LabRGBA.hex(0xC98E55)
    private static let woodLight = LabRGBA.hex(0xF6CE9C)
    private static let pot = LabRGBA.hex(0x6B3FCB)
    private static let potDark = LabRGBA.hex(0x4A2896)
    private static let potLight = LabRGBA.hex(0x8D63E6)
    private static let gold = LabRGBA.hex(0xF7B733)
    private static let goldDark = LabRGBA.hex(0xD98E12)
    private static let brew = LabRGBA.hex(0xD65BEE)
    private static let brewLight = LabRGBA.hex(0xF29CFF)
    static let ink = LabRGBA.hex(0x3A2466)
    static let dimInk = LabRGBA.hex(0xA9A3C2)

    /// The colour of each vowel's potion.
    static func potionColor(_ v: LabVowel) -> LabRGBA {
        switch v {
        case .a: return .hex(0xFF6FA8)
        case .i: return .hex(0x4FB3FF)
        case .o: return .hex(0x55CF7A)
        case .e: return .hex(0xFFA53D)
        case .u: return .hex(0xB07CFF)
        }
    }

    // MARK: Helpers

    static func rect(_ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ b: CGFloat) -> CGRect {
        CGRect(x: l, y: t, width: r - l, height: b - t)
    }

    static func round(_ rect: CGRect, _ radius: CGFloat) -> Path { ToyStorePainter.roundRect(rect, radius) }

    static func vertical(_ top: LabRGBA, _ bottom: LabRGBA, _ y0: CGFloat, _ y1: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(Gradient(colors: [top.color, bottom.color]), startPoint: CGPoint(x: 0, y: y0), endPoint: CGPoint(x: 0, y: y1))
    }

    static func radial(_ center: CGPoint, _ radius: CGFloat, _ inner: LabRGBA, _ outer: LabRGBA) -> GraphicsContext.Shading {
        .radialGradient(Gradient(colors: [inner.color, outer.color]), center: center, startRadius: 0, endRadius: max(radius, 0.01))
    }

    static func stroke(_ context: GraphicsContext, _ path: Path, _ color: LabRGBA, _ width: CGFloat) {
        context.stroke(path, with: .color(color.color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
    }

    /// Android Canvas.drawArc on an oval: from `start` degrees, `sweep` degrees clockwise (y down).
    static func arc(_ oval: CGRect, start: Double, sweep: Double) -> Path {
        var path = Path()
        let steps = 32
        for i in 0 ... steps {
            let a = (start + sweep * Double(i) / Double(steps)) * Double.pi / 180
            let p = CGPoint(x: oval.midX + oval.width / 2 * CGFloat(cos(a)), y: oval.midY + oval.height / 2 * CGFloat(sin(a)))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        return path
    }

    static func star(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ fill: LabRGBA, _ edge: LabRGBA) {
        ToyStorePainter.drawStar(context, cx, cy, r, fill: fill.color, edge: edge.color)
    }

    // MARK: The room

    static func drawWall(_ context: GraphicsContext, _ wall: LabBox, _ s: CGFloat) {
        let r = 26 * s
        let shape = round(rect(wall.left, wall.top, wall.right, wall.bottom + r), r)
        context.fill(shape, with: vertical(wallTop, wallBottom, wall.top, wall.bottom))
        context.stroke(shape, with: .color(LabRGBA.argb(150, 255, 255, 255).color), lineWidth: 3 * s)
        // Two small shelves with bottles at the sides.
        let shelfW = min(0.16 * wall.width, 70 * s)
        let shelfY = wall.top + 0.62 * (wall.bottom - wall.top)
        drawSideShelf(context, wall.left + 2 * s, shelfY, shelfW, s, [.a, .i])
        drawSideShelf(context, wall.right - 2 * s - shelfW, shelfY, shelfW, s, [.o, .u])
    }

    private static func drawSideShelf(_ context: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ s: CGFloat, _ potions: [LabVowel]) {
        context.fill(round(rect(x, y, x + w, y + 7 * s), 3 * s), with: .color(woodDark.color))
        context.fill(round(rect(x, y, x + w, y + 5 * s), 3 * s), with: .color(wood.color))
        let bw = 0.3 * w
        for (i, v) in potions.enumerated() {
            let bx = x + 0.12 * w + CGFloat(i) * (bw + 0.14 * w)
            drawBottle(context, rect(bx, y - bw * 1.55, bx + bw, y), v, s * 0.5, alpha: 170)
        }
    }

    static func drawFloor(_ context: GraphicsContext, top: CGFloat, width w: CGFloat, height h: CGFloat, _ s: CGFloat) {
        context.fill(Path(rect(0, top, w, h)), with: vertical(woodLight, wood, top, h))
        let line = LabRGBA.argb(70, 160, 100, 50)
        var y = top + 18 * s
        var row = 0
        var lines = Path()
        while y < h {
            lines.move(to: CGPoint(x: 0, y: y))
            lines.addLine(to: CGPoint(x: w, y: y))
            var x = row % 2 == 0 ? 40 * s : 95 * s
            while x < w {
                lines.move(to: CGPoint(x: x, y: y - 18 * s))
                lines.addLine(to: CGPoint(x: x, y: y))
                x += 130 * s
            }
            y += 18 * s + CGFloat(row) * 3 * s
            row += 1
        }
        stroke(context, lines, line, 1.5 * s)
        // A soft shade where the wall meets the floor.
        context.fill(Path(rect(0, top, w, top + 10 * s)), with: vertical(.argb(60, 120, 70, 40), .clear, top, top + 10 * s))
    }

    static func drawSign(_ context: GraphicsContext, _ sign: LabBox, _ s: CGFloat) {
        ToyStorePainter.drawSign(context, ToyStoreBox(sign.left, sign.top, sign.right, sign.bottom), s: s)
    }

    /// The stage's small pill under the sign.
    static func drawPill(_ context: GraphicsContext, _ b: LabBox, _ s: CGFloat) {
        let shape = round(b.rect, b.height / 2)
        context.fill(shape, with: .color(LabRGBA.hex(0xEFE7FF).color))
        context.stroke(shape, with: .color(LabRGBA.hex(0xB9A2F5).color), lineWidth: 2 * s)
    }

    /// The white speech bubble with its tail pointing down to `tailX` (Minik's head).
    static func drawBubble(_ context: GraphicsContext, _ b: LabBox, tailX: CGFloat, tail: CGFloat, _ s: CGFloat) {
        let r = 22 * s
        let tx = min(max(tailX, b.left + r + 14 * s), max(b.left + r + 14 * s, b.right - r - 14 * s))
        var tailPath = Path()
        tailPath.move(to: CGPoint(x: tx - 13 * s, y: b.bottom - 2 * s))
        tailPath.addLine(to: CGPoint(x: tx - 22 * s, y: b.bottom + tail))
        tailPath.addLine(to: CGPoint(x: tx + 12 * s, y: b.bottom - 2 * s))
        tailPath.closeSubpath()
        let shape = round(b.rect, r).union(tailPath)
        context.fill(shape.offsetBy(dx: 0, dy: 3 * s), with: .color(LabRGBA.argb(45, 90, 60, 160).color))
        context.fill(shape, with: .color(.white))
        stroke(context, shape, cardEdge, 3 * s)
    }

    /// The cream frame with a yellow edge around a word or a sentence.
    static func drawTargetFrame(_ context: GraphicsContext, _ b: LabBox, _ s: CGFloat) {
        let shape = round(b.rect, 18 * s)
        context.fill(shape, with: .color(LabRGBA.hex(0xFFF9E6).color))
        context.stroke(shape, with: .color(LabRGBA.hex(0xFFC83D).color), lineWidth: 3.5 * s)
    }

    static func drawShelf(_ context: GraphicsContext, _ b: LabBox, _ s: CGFloat) {
        context.fill(round(rect(b.left, b.top + 3 * s, b.right, b.bottom + 3 * s), 5 * s), with: .color(LabRGBA.argb(50, 120, 70, 30).color))
        context.fill(round(b.rect, 5 * s), with: vertical(woodLight, woodDark, b.top, b.bottom))
    }

    /// The little table at the right with two bottles.
    static func drawTable(_ context: GraphicsContext, _ b: LabBox, _ s: CGFloat) {
        guard b.width >= 20 * s else { return }
        let topH = 0.16 * b.height
        let legW = 0.1 * b.width
        context.fill(Path(rect(b.left + 0.12 * b.width, b.top + topH, b.left + 0.12 * b.width + legW, b.bottom)), with: .color(woodDark.color))
        context.fill(Path(rect(b.right - 0.12 * b.width - legW, b.top + topH, b.right - 0.12 * b.width, b.bottom)), with: .color(woodDark.color))
        context.fill(round(rect(b.left, b.top, b.right, b.top + topH), 4 * s), with: .color(wood.color))
        let bw = 0.3 * b.width
        drawBottle(context, rect(b.left + 0.1 * b.width, b.top - bw * 1.6, b.left + 0.1 * b.width + bw, b.top), .a, s * 0.7)
        drawBottle(context, rect(b.right - 0.1 * b.width - bw * 1.1, b.top - bw * 1.9, b.right - 0.1 * b.width, b.top), .u, s * 0.7)
    }

    /// The cauldron. `brew` (0 to 1) lifts the brew and its glow when something goes in; `glow` tints it for a right
    /// answer.
    static func drawCauldron(_ context: GraphicsContext, _ b: LabBox, _ s: CGFloat, brew level: CGFloat = 0, glow: CGFloat = 0) {
        let w = b.width
        let h = b.height
        let cx = b.centerX
        let rimH = 0.2 * h
        let bodyTop = b.top + 0.12 * h
        // Legs.
        for dx: CGFloat in [-0.28, 0.28] {
            context.fill(round(rect(cx + dx * w - 0.08 * w, b.bottom - 0.12 * h, cx + dx * w + 0.08 * w, b.bottom), 0.05 * w), with: .color(potDark.color))
        }
        // Handles.
        let leftHandle = rect(b.left - 0.02 * w, bodyTop + 0.18 * h, b.left + 0.2 * w, bodyTop + 0.48 * h)
        let rightHandle = rect(b.right - 0.2 * w, bodyTop + 0.18 * h, b.right + 0.02 * w, bodyTop + 0.48 * h)
        for (color, width) in [(goldDark, 0.055 * w), (gold, 0.035 * w)] {
            stroke(context, arc(leftHandle, start: 100, sweep: 160), color, width)
            stroke(context, arc(rightHandle, start: -80, sweep: 160), color, width)
        }
        // Body.
        let body = Path(ellipseIn: rect(b.left + 0.07 * w, bodyTop, b.right - 0.07 * w, b.bottom - 0.08 * h))
        context.fill(body, with: radial(CGPoint(x: cx - 0.18 * w, y: bodyTop + 0.3 * h), 0.75 * w, potLight, potDark))
        context.stroke(body, with: .color(ink.color), lineWidth: 2.2 * s)
        star(context, cx, bodyTop + 0.45 * (b.bottom - bodyTop), 0.17 * w, gold, goldDark)
        // Rim and brew.
        let rimTop = b.top + 0.02 * h
        let rim = Path(ellipseIn: rect(b.left + 0.03 * w, rimTop, b.right - 0.03 * w, rimTop + rimH))
        context.fill(rim, with: .color(potLight.color))
        context.stroke(rim, with: .color(ink.color), lineWidth: 2.2 * s)
        let lift = 0.04 * h * level
        let brewRect = rect(b.left + 0.1 * w, rimTop + 0.04 * h - lift, b.right - 0.1 * w, rimTop + rimH - 0.03 * h - lift)
        let brewColor = glow > 0 ? brew.blend(right, 0.55 * Double(glow)) : brew
        context.fill(Path(ellipseIn: brewRect), with: radial(CGPoint(x: brewRect.midX, y: brewRect.midY), brewRect.width / 2, brewLight, brewColor))
        if glow > 0 || level > 0 {
            let g = Double(max(glow, level))
            context.fill(circle(cx, rimTop, 0.8 * w), with: radial(CGPoint(x: cx, y: rimTop), 0.8 * w, .argb(110 * g, 255, 230, 120), .clear))
        }
    }

    /// Small bubbles in a potion (x across the bottle, y down the liquid, radius: parts of the bottle's width).
    private static let bubbles: [(CGFloat, CGFloat, CGFloat)] = [
        (0.3, 0.3, 0.035), (0.68, 0.22, 0.05), (0.55, 0.55, 0.03), (0.22, 0.62, 0.045), (0.75, 0.6, 0.03),
    ]
    private static let cork = LabRGBA.hex(0xD9A066)
    private static let corkDark = LabRGBA.hex(0xA86F3A)

    /// A potion bottle: a round glass flask with a neck, a rim and a cork, `v`'s colour inside (deeper at the bottom,
    /// with a light surface and bubbles) and a shine on the glass.
    static func drawBottle(_ context: GraphicsContext, _ b: CGRect, _ v: LabVowel, _ s: CGFloat, alpha: Double = 255, liquid: LabRGBA? = nil) {
        let liquid = liquid ?? potionColor(v)
        let w = b.width
        let h = b.height
        let cx = b.midX
        let neckW = 0.36 * w
        let corkH = 0.12 * h
        let neckH = 0.2 * h
        let bodyTop = b.minY + corkH + neckH * 0.8
        let bodyH = b.maxY - bodyTop
        let flask = Path(rect(cx - neckW / 2, b.minY + corkH, cx + neckW / 2, bodyTop + 0.1 * h))
            .union(Path(ellipseIn: rect(b.minX, bodyTop, b.maxX, b.maxY)))
        // The glass, faintly tinted with the potion.
        let glass = LabRGBA.white.blend(liquid, 0.16)
        context.fill(flask, with: radial(CGPoint(x: cx - 0.18 * w, y: bodyTop + 0.3 * bodyH), 0.8 * w,
                                          .argb(alpha * 0.92, 255, 255, 255), glass.alpha(alpha * 0.85)))
        var inside = context
        inside.clip(to: flask)
        // The potion: lighter at its surface, deeper at the bottom.
        let level = bodyTop + 0.26 * bodyH
        let top = liquid.blend(.white, 0.28)
        let deep = liquid.blend(ink, 0.22)
        inside.fill(Path(rect(b.minX, level, b.maxX, b.maxY)), with: vertical(top.alpha(alpha), deep.alpha(alpha), level, b.maxY))
        inside.fill(Path(ellipseIn: rect(b.minX + 0.1 * w, level - 0.03 * h, b.maxX - 0.1 * w, level + 0.03 * h)),
                    with: .color(LabRGBA.argb(alpha * 0.5, 255, 255, 255).color))
        for (fx, fy, fr) in bubbles {
            inside.fill(circle(b.minX + fx * w, level + fy * (b.maxY - level), fr * w), with: .color(LabRGBA.argb(alpha * 0.55, 255, 255, 255).color))
        }
        let inkColor = ink.alpha(alpha)
        stroke(context, flask, inkColor, max(1.2, 2 * s))
        // A shine along the left of the flask, and a spark.
        stroke(context, arc(rect(b.minX + 0.13 * w, bodyTop + 0.12 * bodyH, b.maxX - 0.13 * w, b.maxY - 0.12 * bodyH), start: 160, sweep: 55),
               .argb(alpha * 0.75, 255, 255, 255), max(1.2, 0.06 * w))
        context.fill(circle(b.minX + 0.27 * w, bodyTop + 0.13 * bodyH, 0.035 * w), with: .color(LabRGBA.argb(alpha * 0.8, 255, 255, 255).color))
        // The rim of the neck.
        let rimRect = rect(cx - neckW * 0.66, b.minY + corkH - 0.01 * h, cx + neckW * 0.66, b.minY + corkH + 0.05 * h)
        context.fill(round(rimRect, 0.03 * h), with: .color(glass.alpha(alpha * 0.95).color))
        context.stroke(round(rimRect, 0.03 * h), with: .color(inkColor.color), lineWidth: max(1, 1.6 * s))
        // The cork, round at the top, with a band.
        let corkRect = rect(cx - neckW * 0.48, b.minY, cx + neckW * 0.48, b.minY + corkH)
        context.fill(round(corkRect, 0.35 * neckW), with: .linearGradient(
            Gradient(colors: [cork.alpha(alpha).color, corkDark.alpha(alpha).color]),
            startPoint: CGPoint(x: corkRect.minX, y: 0), endPoint: CGPoint(x: corkRect.maxX, y: 0)
        ))
        var band = Path()
        band.move(to: CGPoint(x: corkRect.minX + 0.15 * corkRect.width, y: corkRect.minY + 0.55 * corkRect.height))
        band.addLine(to: CGPoint(x: corkRect.maxX - 0.15 * corkRect.width, y: corkRect.minY + 0.55 * corkRect.height))
        stroke(context, band, corkDark.alpha(alpha * 0.55), max(1, 0.025 * h))
    }

    // MARK: Marks on their own

    /// Draws only what `syllable` adds to `bare` (its marks, and a ו of holam male or shuruk), the syllable's advance
    /// ending at `right` on `baseline`, as a bare letter drawn at the same size and place would sit under it.
    static func drawMarksOnly(_ context: GraphicsContext, syllable: String, bare: String, right: CGFloat, baseline: CGFloat,
                              size: CGFloat, color: LabRGBA) {
        let full = LabInkText.placed(syllable, size: size, origin: CGPoint(x: right - LabInkText.advance(syllable, size: size), y: baseline))
        let letter = LabInkText.placed(bare, size: size, origin: CGPoint(x: right - LabInkText.advance(bare, size: size), y: baseline))
        context.drawLayer { layer in
            layer.fill(full, with: .color(color.color))
            layer.blendMode = .destinationOut
            layer.fill(letter, with: .color(.black))
            layer.stroke(letter, with: .color(.black), lineWidth: size * 0.02)
        }
    }

    /// A bottle's label (PotionLabel): a small dotted circle where the letter goes, the mark in big dots and thick
    /// lines at its place (with the ו of holam male and shuruk), and a dagesh dot in the circle for the dagesh
    /// potions. `b` is the round label; everything is centred in it.
    static func drawMarkLabel(_ context: GraphicsContext, _ b: CGRect, mark: LabMark, dagesh: Bool, ink: LabRGBA) {
        let art = PotionLabel.art(mark, dagesh: dagesh)
        let size = min(b.width, b.height)
        let cx = b.midX
        let cy = b.midY
        func x(_ u: CGFloat) -> CGFloat { cx + u * size }
        func y(_ u: CGFloat) -> CGFloat { cy + u * size }
        // The letter's place: ten dashes around a small circle.
        let l = art.letter
        let r = l.r * size
        let step = 2 * CGFloat.pi * r / 10
        context.stroke(circle(x(l.x), y(l.y), r), with: .color(ink.alpha(ink.a * 150 / 255).color),
                       style: StrokeStyle(lineWidth: max(1.5, 0.024 * size), dash: [0.55 * step, 0.45 * step]))
        for d in art.dots + [art.dagesh].compactMap({ $0 }) {
            context.fill(circle(x(d.x), y(d.y), d.r * size), with: .color(ink.color))
        }
        for bar in art.bars {
            var line = Path()
            line.move(to: CGPoint(x: x(bar.x0), y: y(bar.y0)))
            line.addLine(to: CGPoint(x: x(bar.x1), y: y(bar.y1)))
            stroke(context, line, ink, bar.width * size)
        }
        // The ו in the font, its ink fitted to its box (as tall, centred across).
        if let v = art.vav {
            let glyph = LabInkText.glyphs("ו")
            let inkBox = glyph.bounds
            if !inkBox.isNull, inkBox.height > 0 {
                let k = (v.bottom - v.top) * size / inkBox.height
                let tx = x((v.left + v.right) / 2) - inkBox.midX * k
                let ty = y(v.bottom) - inkBox.maxY * k
                context.fill(Path(glyph.path).applying(CGAffineTransform(translationX: tx, y: ty).scaledBy(x: k, y: k)), with: .color(ink.color))
            }
        }
    }

    // MARK: The book and the stars

    /// A small round badge in the book: the topic's number, a tick when done, or a lock.
    static func drawBookBadge(_ context: GraphicsContext, size: CGSize, number: Int, done: Bool, locked: Bool, current: Bool) {
        let r = min(size.width, size.height) / 2 - 1
        let cx = size.width / 2
        let cy = size.height / 2
        let fill: LabRGBA = done ? .hex(0x4CC36A) : locked ? .hex(0xD8D2E8) : current ? .hex(0xFFC83D) : .hex(0x8C6CF0)
        context.fill(circle(cx, cy, r), with: .color(fill.color))
        if done {
            var tick = Path()
            tick.move(to: CGPoint(x: cx - 0.45 * r, y: cy + 0.02 * r))
            tick.addLine(to: CGPoint(x: cx - 0.12 * r, y: cy + 0.36 * r))
            tick.addLine(to: CGPoint(x: cx + 0.5 * r, y: cy - 0.34 * r))
            stroke(context, tick, .white, 0.16 * r)
        } else if locked {
            let lockInk = LabRGBA.hex(0x8E87A8)
            let bodyTop = cy - 0.05 * r
            stroke(context, arc(rect(cx - 0.28 * r, cy - 0.55 * r, cx + 0.28 * r, bodyTop + 0.2 * r), start: 180, sweep: 180), lockInk, 0.12 * r)
            context.fill(round(rect(cx - 0.42 * r, bodyTop, cx + 0.42 * r, cy + 0.5 * r), 0.1 * r), with: .color(lockInk.color))
        } else {
            // Android: textSize 1.05 r, centred across and on the digits' ink.
            let label = String(number)
            let g = LabInkText.glyphs(label)
            let k = 1.05 * r / 100
            let ink = g.bounds
            if !ink.isNull {
                let tx = cx - g.advance * k / 2
                let ty = cy - ink.midY * k
                context.fill(Path(g.path).applying(CGAffineTransform(translationX: tx, y: ty).scaledBy(x: k, y: k)),
                             with: .color((current ? purpleText : .white).color))
            }
        }
    }

    /// The unit's star pill under Minik (Android BseStarPillView with the unit's size: six, or eight in the
    /// challenge): a lavender pill with one soft star per task right, the newest popping in.
    /// `rtl`: the first star is the right one (Hebrew, Arabic), as Big · Small · Equal's and the bridges' pills.
    static func drawStarPill(_ context: GraphicsContext, size: CGSize, count: Int, stars: Int, popIndex: Int?, popScale: CGFloat, rtl: Bool = false) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0, count > 0 else { return }
        let line = 0.07 * h
        let frame = CGRect(x: line / 2, y: line / 2, width: w - line, height: h - line)
        context.fill(round(frame, h / 2), with: .color(LabRGBA.hex(0xF3EFFF).color))
        context.stroke(round(frame, h / 2), with: .color(LabRGBA.hex(0xA592F5).color), lineWidth: line)
        let starSize = 0.66 * h
        let gap = (w - 0.35 * h * 2 - CGFloat(count) * starSize) / CGFloat(max(count - 1, 1))
        for i in 0 ..< count {
            let side = starSize * (i == popIndex ? popScale : 1)
            guard side > 0 else { continue }
            let place = rtl ? count - 1 - i : i
            let cx = 0.35 * h + starSize / 2 + CGFloat(place) * (starSize + gap)
            let shape = ToyStorePainter.softStar(in: CGRect(x: cx - side / 2, y: h / 2 - side / 2, width: side, height: side))
            let strokeWidth = 1.2 * side / 24
            if i < stars {
                context.fill(shape.star, with: .color(LabRGBA.hex(0xFFC83A).color))
                context.stroke(shape.star, with: .color(LabRGBA.hex(0xF2A516).color), style: StrokeStyle(lineWidth: strokeWidth, lineJoin: .round))
                context.fill(shape.highlight, with: .color(LabRGBA.hex(0xFFE680).color))
            } else {
                let empty = LabRGBA.hex(0xD6D1EA).color
                context.fill(shape.star, with: .color(empty))
                context.stroke(shape.star, with: .color(empty), style: StrokeStyle(lineWidth: strokeWidth, lineJoin: .round))
            }
        }
    }

    /// Up to `count` stars (grey when not earned).
    /// The unit's result stars. `rtl`: the earned stars start on the right (Hebrew, Arabic).
    static func drawStars(_ context: GraphicsContext, size: CGSize, stars: Int, count: Int = 3, rtl: Bool = false) {
        let h = size.height
        let r = min(h * 0.45, size.width / (CGFloat(count) * 2.2))
        let gap = (size.width - CGFloat(count) * 2 * r) / CGFloat(count + 1)
        for i in 0 ..< count {
            let place = rtl ? count - 1 - i : i
            let cx = gap + r + CGFloat(place) * (2 * r + gap)
            let on = i < stars
            star(context, cx, h / 2, r, on ? .hex(0xFFCB3D) : .hex(0xE2DCF0), on ? .hex(0xF0A818) : .hex(0xCFC6E6))
        }
    }
}

// MARK: The potion's label

/// A round dot of a potion's label (centre and radius), in the label's units.
struct LabelDot: Hashable, Sendable {
    var x: CGFloat
    var y: CGFloat
    var r: CGFloat
}

/// A stroke with round ends (a patach's line, a kamatz's line and leg), `width` thick.
struct LabelBar: Hashable, Sendable {
    var x0: CGFloat
    var y0: CGFloat
    var x1: CGFloat
    var y1: CGFloat
    var width: CGFloat
}

/// A box (the ו of holam male and shuruk).
struct LabelBox: Hashable, Sendable {
    var left: CGFloat
    var top: CGFloat
    var right: CGFloat
    var bottom: CGFloat

    func shift(_ dx: CGFloat, _ dy: CGFloat) -> LabelBox { LabelBox(left: left + dx, top: top + dy, right: right + dx, bottom: bottom + dy) }
}

/// What a potion's label shows, in the label's units: the round label is 1 across, centred on 0,0, y down.
struct LabelArt: Hashable, Sendable {
    var letter: LabelDot
    var dots: [LabelDot]
    var bars: [LabelBar]
    var vav: LabelBox?
    var dagesh: LabelDot?

    /// Every part's extreme, for tests and centring.
    func bounds() -> LabelBox {
        var l = letter.x - letter.r
        var t = letter.y - letter.r
        var r = letter.x + letter.r
        var b = letter.y + letter.r
        func add(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) {
            l = min(l, x0)
            t = min(t, y0)
            r = max(r, x1)
            b = max(b, y1)
        }
        for d in dots + [dagesh].compactMap({ $0 }) { add(d.x - d.r, d.y - d.r, d.x + d.r, d.y + d.r) }
        for bar in bars {
            let half = bar.width / 2
            add(min(bar.x0, bar.x1) - half, min(bar.y0, bar.y1) - half, max(bar.x0, bar.x1) + half, max(bar.y0, bar.y1) + half)
        }
        if let v = vav { add(v.left, v.top, v.right, v.bottom) }
        return LabelBox(left: l, top: t, right: r, bottom: b)
    }

    func shift(_ dx: CGFloat, _ dy: CGFloat) -> LabelArt {
        LabelArt(
            letter: LabelDot(x: letter.x + dx, y: letter.y + dy, r: letter.r),
            dots: dots.map { LabelDot(x: $0.x + dx, y: $0.y + dy, r: $0.r) },
            bars: bars.map { LabelBar(x0: $0.x0 + dx, y0: $0.y0 + dy, x1: $0.x1 + dx, y1: $0.y1 + dy, width: $0.width) },
            vav: vav?.shift(dx, dy),
            dagesh: dagesh.map { LabelDot(x: $0.x + dx, y: $0.y + dy, r: $0.r) }
        )
    }
}

/// A potion's label. The owner (2026-12-14): the mark on the bottles was too small to see; now the circle for the
/// letter is small and the mark is drawn in big round dots and thick lines, placed as the font places it.
enum PotionLabel {
    static let letterR: CGFloat = 0.15
    static let dotR: CGFloat = 0.08
    static let bar: CGFloat = 0.11
    static let dageshR: CGFloat = 0.055
    private static let row: CGFloat = letterR + 0.05 + dotR

    static func art(_ mark: LabMark, dagesh: Bool) -> LabelArt {
        var dots: [LabelDot] = []
        var bars: [LabelBar] = []
        var vav: LabelBox?
        func dot(_ x: CGFloat, _ y: CGFloat) { dots.append(LabelDot(x: x, y: y, r: dotR)) }
        // The ו of holam male and shuruk: to the letter's left, as tall as the letter's circle and a bit more.
        func withVav() -> LabelBox {
            let box = LabelBox(left: -letterR - 0.17, top: -0.17, right: -letterR - 0.06, bottom: 0.17)
            vav = box
            return box
        }
        switch mark {
        case .patach:
            bars.append(LabelBar(x0: -0.13, y0: row - 0.015, x1: 0.13, y1: row - 0.015, width: bar))
        case .kamatz:
            bars.append(LabelBar(x0: -0.13, y0: row - 0.015, x1: 0.13, y1: row - 0.015, width: bar))
            bars.append(LabelBar(x0: 0, y0: row - 0.015, x1: 0, y1: row + 0.15, width: bar))
        case .hirik:
            dot(0, row)
        case .tsere:
            dot(-0.115, row)
            dot(0.115, row)
        case .segol:
            dot(-0.115, row)
            dot(0.115, row)
            dot(0, row + 0.185)
        case .kubutz:
            dot(-0.15, row)
            dot(0, row + 0.13)
            dot(0.15, row + 0.26)
        case .holam:
            dot(-0.19, -0.21)
        case .holamMale:
            let v = withVav()
            dot((v.left + v.right) / 2, v.top - 0.03 - dotR)
        case .shuruk:
            let v = withVav()
            dot(v.left - 0.03 - dotR, 0)
        }
        let raw = LabelArt(
            letter: LabelDot(x: 0, y: 0, r: letterR), dots: dots, bars: bars, vav: vav,
            dagesh: dagesh ? LabelDot(x: 0, y: 0, r: dageshR) : nil
        )
        // The whole picture (letter, mark and ו) in the middle of the label.
        let b = raw.bounds()
        return raw.shift(-(b.left + b.right) / 2, -(b.top + b.bottom) / 2)
    }
}

// MARK: The answers and Minik's lesson card

enum LabPieces {
    /// A picture from the asset catalogue, as large as fits in `box`, centred (LabArt.drawFit).
    static func drawPicture(_ context: GraphicsContext, _ name: String, in box: CGRect, opacity: Double = 1) {
        let image = context.resolve(Image(name))
        let size = image.size
        guard size.width > 0, size.height > 0, box.width > 0, box.height > 0 else { return }
        let scale = min(box.width / size.width, box.height / size.height)
        let w = size.width * scale
        let h = size.height * scale
        var inner = context
        inner.opacity = opacity
        inner.draw(image, in: CGRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h))
    }

    /// An answer card (OptionCardView): a picture (with its name under it when names are on), a pointed syllable or
    /// a word, or a sentence's drawing. A picture with a name has a small speaker badge at its start.
    static func drawCard(
        _ context: GraphicsContext, size: CGSize, option: LabOption, showName: Bool, badge: Bool, state: LabCardState,
        pulse: CGFloat, scale: CGFloat, rtl: Bool
    ) {
        let s = scale
        let w = size.width
        let h = size.height
        let r = 16 * s
        let edge = 3 * s
        let dim = state == .dim
        context.fill(LabPainter.round(LabPainter.rect(edge / 2, edge / 2 + 3 * s, w - edge / 2, h - edge / 2), r),
                     with: .color(LabRGBA.argb(dim ? 20 : 40, 90, 60, 160).color))
        let face = LabPainter.rect(edge / 2, edge / 2, w - edge / 2, h - edge / 2 - 3 * s)
        context.fill(LabPainter.round(face, r), with: .color((dim ? LabRGBA.hex(0xF4F1FA) : .white).color))
        let edgeColor: LabRGBA
        switch state {
        case .right: edgeColor = LabPainter.right
        case .wrong: edgeColor = LabPainter.wrong
        case .hint: edgeColor = LabPainter.cardEdge.blend(LabPainter.hint, Double(pulse))
        case .dim: edgeColor = .hex(0xDCD3F0)
        case .normal: edgeColor = LabPainter.cardEdge
        }
        let edgeWidth = state == .hint || state == .right ? edge * (1.6 + 0.6 * pulse) : edge
        context.stroke(LabPainter.round(face, r), with: .color(edgeColor.color), lineWidth: edgeWidth)
        let inner = face.insetBy(dx: 8 * s, dy: 8 * s)
        let hasPicture = option.picture != nil
        let named = showName && !option.text.isEmpty && hasPicture
        let withBadge = badge && hasPicture && option.say != nil
        if let picture = option.picture {
            let nameH = named ? 0.26 * inner.height : 0
            let pic = LabPainter.rect(inner.minX, inner.minY + (withBadge ? 4 * s : 0), inner.maxX, inner.maxY - nameH)
            drawPicture(context, picture, in: pic, opacity: dim ? 110.0 / 255 : 1)
            if named {
                drawName(context, option.text, in: LabPainter.rect(inner.minX, inner.maxY - nameH, inner.maxX, inner.maxY + 2 * s),
                         dim: dim, scale: s)
            }
        } else if !option.text.isEmpty {
            drawSyllable(context, option.text, in: inner, dim: dim)
        }
        if withBadge, let b = badgeRect(size: size, scale: s, rtl: rtl) {
            context.fill(Path(ellipseIn: b), with: .color(LabRGBA.hex(0xEEF0FF).color))
            context.stroke(Path(ellipseIn: b), with: .color(LabRGBA.hex(0xAEB6F2).color), lineWidth: 1.5)
            var icon = context.resolve(Image(systemName: "speaker.wave.2.fill"))
            icon.shading = .color(LabRGBA.hex(0x3F4FAD).color)
            let ir = 0.62 * b.width / 2
            context.draw(icon, in: CGRect(x: b.midX - ir, y: b.midY - ir, width: 2 * ir, height: 2 * ir))
        }
    }

    /// The speaker badge's circle on a picture card (OptionCardView.badgeRect), in the card's points.
    static func badgeRect(size: CGSize, scale: CGFloat, rtl: Bool) -> CGRect? {
        let r = min(15 * scale, 0.15 * size.width)
        let inset = 6 * scale
        let cx = rtl ? size.width - inset - r : inset + r
        return CGRect(x: cx - r, y: inset, width: 2 * r, height: 2 * r)
    }

    /// The plain name, centred on the body of its letters (UI rule 1), shrunk to fit.
    private static func drawName(_ context: GraphicsContext, _ name: String, in box: CGRect, dim: Bool, scale: CGFloat) {
        let size = LabInkText.fitSize(name, maxW: box.width, maxH: 0.62 * box.height, start: 26 * scale)
        let font = LabFonts.bold(size)
        let bodyTop = ToyStoreGlyphs.bodyTop(name, font: font)
        let advance = LabInkText.advance(name, size: size)
        let path = LabInkText.placed(name, size: size, origin: CGPoint(x: box.midX - advance / 2, y: box.midY - bodyTop / 2))
        context.fill(path, with: .color((dim ? LabPainter.dimInk : LabPainter.navy).color))
    }

    /// A pointed syllable (marks and all), centred on its whole ink; an English word card sized by its tall and deep
    /// letters (so "we" is not bigger than "the"), smaller only when it is too wide.
    static func drawSyllable(_ context: GraphicsContext, _ value: String, in box: CGRect, dim: Bool) {
        let hebrew = value.unicodeScalars.contains { (0x0590 ... 0x05FF).contains($0.value) }
        let size: CGFloat
        if hebrew {
            size = LabInkText.fitSize(value, maxW: 0.8 * box.width, maxH: 0.62 * box.height, start: 200)
        } else {
            let tall = max(1, LabInkText.glyphs("Hdy").bounds.height)
            let bySize = 100 * 0.5 * box.height / tall
            let wide = LabInkText.advance(value, size: bySize)
            size = wide > 0.82 * box.width ? bySize * 0.82 * box.width / wide : bySize
        }
        let path = LabInkText.centered(value, size: size, center: CGPoint(x: box.midX, y: box.midY))
        context.fill(path, with: .color((dim ? LabPainter.dimInk : LabPainter.purpleText).color))
    }

    /// A potion bottle (BottleView): its liquid has the colour of the mark's vowel; the label shows the mark on a
    /// dotted circle. The English lab's bottles carry letters, each text with a potion colour of its own.
    static func drawBottleCard(_ context: GraphicsContext, size: CGSize, option: LabOption, state: LabCardState, pulse: CGFloat, scale: CGFloat) {
        let mark = option.mark
        guard mark != nil || !option.text.isEmpty else { return }
        let vowels = LabVowel.allCases
        let vowel = mark?.vowel ?? vowels[LabJavaHash.floorMod(LabJavaHash.of(option.text), vowels.count)]
        let w = size.width
        let h = size.height
        if state == .hint || state == .right {
            context.fill(LabPainter.circle(w / 2, h * 0.62, 0.75 * w),
                         with: LabPainter.radial(CGPoint(x: w / 2, y: h * 0.62), 0.75 * w, .argb(90 + 120 * Double(pulse), 255, 220, 90), .clear))
        }
        let alpha: Double = state == .dim ? 120 : 255
        LabPainter.drawBottle(context, LabPainter.rect(0.04 * w, 0.02 * h, 0.96 * w, 0.98 * h), vowel, scale, alpha: alpha)
        // The label: a big white round sticker in the middle of the flask's round part, ringed in the potion's colour.
        let bottleTop = 0.02 * h
        let bottleH = 0.96 * h
        let cx = w / 2
        let cy = bottleTop + 0.64 * bottleH
        let r = min(0.38 * w, 0.33 * bottleH)
        context.fill(LabPainter.circle(cx, cy, r), with: .color(LabRGBA.argb(alpha, 255, 255, 255).color))
        let potion = LabPainter.potionColor(vowel).blend(LabPainter.navy, 0.15)
        let ring: LabRGBA
        switch state {
        case .wrong: ring = LabPainter.wrong
        case .right: ring = LabPainter.right
        default: ring = potion.alpha(alpha)
        }
        let ringWidth = max(2 * scale, 0.05 * r)
        context.stroke(LabPainter.circle(cx, cy, r - ringWidth / 2), with: .color(ring.color), lineWidth: ringWidth)
        let label = r - ringWidth
        let ink = state == .dim ? LabPainter.dimInk : LabPainter.purpleText
        if let mark {
            LabPainter.drawMarkLabel(context, CGRect(x: cx - label, y: cy - label, width: 2 * label, height: 2 * label),
                                     mark: mark, dagesh: option.dagesh, ink: ink)
        } else {
            // One size for every letter (measured on tall ones), so a small a is not blown up to the size of a b.
            let tall = max(1, LabInkText.glyphs("bdpqM").bounds.height)
            let wide = max(1, LabInkText.glyphs(option.text).advance)
            let box = 1.3 * label
            let textSize = 100 * min(box / tall, box / wide)
            context.fill(LabInkText.centered(option.text, size: textSize, center: CGPoint(x: cx, y: cy)), with: .color(ink.color))
        }
    }

    /// Minik's lesson's big letter (TeachLetterView): the letter alone, then (with the wand) the new mark drops onto
    /// it and stays; English letters drop in beside the old ones (cap to cape, at to cat, B to Bb). `glow` lights the
    /// card while its sound is said.
    static func drawTeachLetter(_ context: GraphicsContext, size: CGSize, bare: String, full: String, drop: CGFloat, glow: Bool, scale: CGFloat) {
        let s = scale
        let w = size.width
        let h = size.height
        let r = 18 * s
        let card = LabPainter.round(LabPainter.rect(2 * s, 2 * s, w - 2 * s, h - 2 * s), r)
        context.fill(card, with: .color(.white))
        context.stroke(card, with: .color((glow ? LabPainter.hint : LabPainter.cardEdge).color), lineWidth: (glow ? 5 : 3) * s)
        guard !bare.isEmpty else { return }
        // One size for the letter with and without its mark, so the letter does not jump.
        let textSize = LabInkText.fitSize(full, maxW: 0.7 * w, maxH: 0.62 * h, start: 400)
        let ink = LabInkText.ink(full, size: textSize)
        let fullW = LabInkText.advance(full, size: textSize)
        let left = w / 2 - ink.midX
        let baseline = h / 2 - ink.midY
        let right = left + fullW
        let color = LabPainter.purpleText
        if drop >= 1 {
            context.fill(LabInkText.placed(full, size: textSize, origin: CGPoint(x: left, y: baseline)), with: .color(color.color))
            return
        }
        let fallen = -(1 - drop) * 0.45 * h
        let alpha = max(40, min(255, 255 * Double(drop)))
        if !full.unicodeScalars.contains(where: { (0x0590 ... 0x05FF).contains($0.value) }) {
            let prefix = full.hasSuffix(bare) && !full.hasPrefix(bare)
            let added = prefix ? String(full.dropLast(bare.count)) : String(full.dropFirst(bare.count))
            let keptX = prefix ? left + LabInkText.advance(added, size: textSize) : left
            let addedX = prefix ? left : left + LabInkText.advance(bare, size: textSize)
            context.fill(LabInkText.placed(bare, size: textSize, origin: CGPoint(x: keptX, y: baseline)), with: .color(color.color))
            let tint = LabPainter.hint.blend(LabPainter.purpleText, Double(drop)).alpha(alpha)
            context.fill(LabInkText.placed(added, size: textSize, origin: CGPoint(x: addedX, y: baseline + fallen)), with: .color(tint.color))
            return
        }
        // The bare letter where it will be, and the mark falling onto it.
        let bareW = LabInkText.advance(bare, size: textSize)
        context.fill(LabInkText.placed(bare, size: textSize, origin: CGPoint(x: right - bareW, y: baseline)), with: .color(color.color))
        LabPainter.drawMarksOnly(context, syllable: full, bare: bare, right: right, baseline: baseline + fallen, size: textSize,
                                 color: color.alpha(alpha))
    }
}

/// The menu card's picture (Android MagicLabCardArt, 640 x 560): the lab's wall, the bubbling cauldron with "מָ" (or
/// "Bb" in the English lab) rising from it, and Minik the wizard. For the hub's Magic Lab card.
struct MagicLabCardArt: View {
    var made: String = "מָ"

    static let aspect: CGFloat = 640.0 / 560.0

    var body: some View {
        Canvas { context, size in
            Self.draw(context, size: size, made: made)
        }
        .aspectRatio(Self.aspect, contentMode: .fit)
        .accessibilityHidden(true)
    }

    static func draw(_ context: GraphicsContext, size: CGSize, made: String) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        var c = context
        c.clip(to: LabPainter.round(CGRect(origin: .zero, size: size), 0.09 * min(w, h)))
        let s = w / 320
        c.fill(Path(CGRect(origin: .zero, size: size)), with: LabPainter.vertical(.hex(0xF3ECFF), .hex(0xDCCBFA), 0, h))
        LabPainter.drawFloor(c, top: 0.8 * h, width: w, height: h, s)
        // Bottles on a shelf at the top right.
        let shelfY = 0.28 * h
        c.fill(LabPainter.round(LabPainter.rect(0.6 * w, shelfY, 0.97 * w, shelfY + 6 * s), 3 * s), with: .color(LabRGBA.hex(0xC98E55).color))
        for (i, v) in [LabVowel.a, .i, .o].enumerated() {
            let bw = 0.09 * w
            let x = 0.63 * w + CGFloat(i) * 0.11 * w
            LabPainter.drawBottle(c, LabPainter.rect(x, shelfY - bw * 1.6, x + bw, shelfY), v, s * 0.8)
        }
        let cauldron = LabBox(left: 0.42 * w, top: 0.5 * h, right: 0.92 * w, bottom: 0.5 * h + 0.41 * w)
        LabPainter.drawCauldron(c, cauldron, s, brew: 0.6, glow: 0)
        // The text made rising from the brew, in a glow.
        let cx = cauldron.centerX
        let cy = 0.3 * h
        c.fill(LabPainter.circle(cx, cy, 0.2 * w), with: LabPainter.radial(CGPoint(x: cx, y: cy), 0.2 * w, .argb(200, 255, 240, 160), .clear))
        let textSize = 0.26 * h
        let ink = LabInkText.ink(made, size: textSize)
        c.fill(LabInkText.placed(made, size: textSize, origin: CGPoint(x: cx - ink.midX, y: cy - ink.midY)), with: .color(LabRGBA.hex(0x6B3FCB).color))
        LabPainter.star(c, cx - 0.17 * w, cy - 0.12 * h, 7 * s, .hex(0xFFE27A), .hex(0xF0A818))
        LabPainter.star(c, cx + 0.15 * w, cy + 0.1 * h, 5 * s, .hex(0xFFE27A), .hex(0xF0A818))
        let minik = c.resolve(Image("magic_lab_minik"))
        if minik.size.height > 0 {
            let mh = 0.86 * h
            let mw = mh * minik.size.width / minik.size.height
            c.draw(minik, in: CGRect(x: 0.01 * w, y: h - mh - 0.02 * h, width: mw, height: mh))
        }
    }
}
