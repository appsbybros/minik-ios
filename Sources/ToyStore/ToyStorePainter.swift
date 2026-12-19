import CoreText
import SwiftUI
import UIKit

// Android toystore/StorePainter.kt and the drawing parts of StoreViews.kt (GreenButtonView,
// OrderLineView, EquationView, StorePainterText), ported from Android 6052005. Everything is
// drawn in points (Android dp) with the same shapes and colours.

/// Fredoka, as the Android store uses (fredoka_bold, fredoka_medium), or the rounded system font.
enum ToyStoreFonts {
    static func bold(_ size: CGFloat) -> UIFont {
        UIFont(name: "Fredoka-Bold", size: size) ?? UIFont.systemFont(ofSize: size, weight: .bold)
    }

    static func medium(_ size: CGFloat) -> UIFont {
        UIFont(name: "Fredoka-Medium", size: size) ?? UIFont.systemFont(ofSize: size, weight: .semibold)
    }
}

/// A text as glyph outlines (y down, the base line at y = 0, starting at x = 0), so numbers and
/// the buttons' words are centred on their ink exactly, as Android centres them.
struct ToyStoreGlyphs {
    let path: CGPath
    /// The text's advance (Android Paint.measureText).
    let advance: CGFloat

    init(_ text: String, font: UIFont) {
        let attributed = NSAttributedString(string: text, attributes: [.font: font])
        let line = CTLineCreateWithAttributedString(attributed)
        let result = CGMutablePath()
        let baseFont = CTFontCreateWithName(font.fontName as CFString, font.pointSize, nil)
        let runs = CTLineGetGlyphRuns(line) as! [CTRun]
        for run in runs {
            let count = CTRunGetGlyphCount(run)
            guard count > 0 else { continue }
            let attributes = CTRunGetAttributes(run) as NSDictionary
            var runFont = baseFont
            if let value = attributes[kCTFontAttributeName as String] {
                runFont = value as! CTFont
            }
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: 0), &positions)
            for index in 0..<count {
                guard let glyph = CTFontCreatePathForGlyph(runFont, glyphs[index], nil) else { continue }
                let place = CGAffineTransform(translationX: positions[index].x, y: -positions[index].y)
                    .scaledBy(x: 1, y: -1)
                result.addPath(glyph, transform: place)
            }
        }
        path = result
        advance = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    }

    var bounds: CGRect { path.boundingBoxOfPath }

    /// The outline moved so its base line starts at `origin`.
    func placed(at origin: CGPoint) -> Path {
        Path(path).applying(CGAffineTransform(translationX: origin.x, y: origin.y))
    }

    /// `text` with its ink centred on (`cx`, `cy`), at most `maxHeight` tall and `maxWidth` wide
    /// (StorePainter.drawCentered and StorePainterText.digits).
    static func centered(_ text: String, cx: CGFloat, cy: CGFloat, maxHeight: CGFloat, maxWidth: CGFloat) -> Path? {
        let glyphs = ToyStoreGlyphs(text, font: ToyStoreFonts.bold(100))
        let ink = glyphs.bounds
        guard !ink.isNull, ink.width > 0, ink.height > 0, maxHeight > 0, maxWidth > 0 else { return nil }
        let k = min(maxHeight / ink.height, maxWidth / ink.width)
        let transform = CGAffineTransform(translationX: cx - ink.midX * k, y: cy - ink.midY * k).scaledBy(x: k, y: k)
        return Path(glyphs.path).applying(transform)
    }

    /// StorePainterText.bodyTop: how far above the base line the body of `label`'s letters reaches
    /// (negative): a Hebrew letter's height (ה), the capitals' height for Latin, Cyrillic and
    /// Greek; otherwise the sum of the label's own ink top and bottom, so its ink is centred.
    static func bodyTop(_ label: String, font: UIFont) -> CGFloat {
        guard let first = label.first(where: { $0.isLetter }) else { return -font.pointSize * 0.7 }
        let reference: String?
        switch script(of: first) {
        case .hebrew: reference = "ה"
        case .latinLike: reference = "H"
        case .other: reference = nil
        }
        if let reference {
            return ToyStoreGlyphs(reference, font: font).bounds.minY
        }
        let ink = ToyStoreGlyphs(label, font: font).bounds
        guard !ink.isNull else { return -font.pointSize * 0.7 }
        return ink.minY + ink.maxY
    }

    private enum Script { case hebrew, latinLike, other }

    private static func script(of character: Character) -> Script {
        guard let value = character.unicodeScalars.first?.value else { return .other }
        switch value {
        case 0x0590...0x05FF, 0xFB1D...0xFB4F:
            return .hebrew
        case 0x0041...0x024F, 0x1E00...0x1EFF, 0x0370...0x03FF, 0x0400...0x04FF:
            return .latinLike
        default:
            return .other
        }
    }
}

enum ToyStoreColors {
    static func hex(_ value: UInt32, alpha: Double = 1) -> Color {
        Color(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255,
            opacity: alpha
        )
    }

    /// Android Color.argb(a, r, g, b).
    static func argb(_ a: Int, _ r: Int, _ g: Int, _ b: Int) -> Color {
        Color(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }

    static let awningPink = hex(0xF270A8)
    static let awningWhite = hex(0xFFF1F7)
    static let wallA = hex(0xFFEDE6)
    static let wallB = hex(0xFFF6F1)
    static let woodLight = hex(0xF4C98F)
    static let wood = hex(0xE8AE6C)
    static let woodDark = hex(0xC98A4B)
    static let cream = hex(0xFFF5DE)
    static let purple = hex(0x8C6CF0)
    static let purpleLight = hex(0xB7A2FA)
    static let purpleDark = hex(0x6C4FD6)
    static let navy = hex(0x3A2A8C)
    static let yellow = hex(0xFFCB3D)
    static let yellowDark = hex(0xF0A818)
    static let bubbleEdge = hex(0x6F7BF2)
    static let lavender = hex(0xECE5FF)
    /// Android's pretty_navy (#2B3467): the headline and the panel's label.
    static let prettyNavy = hex(0x2B3467)
    /// The title on the sign (#4A2C9A) and the instruction (#3D4380).
    static let titleInk = hex(0x4A2C9A)
    static let instructionInk = hex(0x3D4380)
}

enum ToyStorePainter {
    /// The title sign's stars (points at scale 1): their radius, their largest gap to the gold frame, and where the
    /// title starts: the 6 frame + the gap + the star's width (1.9 radius) + 4 before the text.
    static let signStarR: CGFloat = 11.5
    static let signStarGap: CGFloat = 6
    static let signTextInset: CGFloat = 6 + signStarGap + 1.9 * signStarR + 4

    typealias Colors = ToyStoreColors

    // MARK: Helpers

    /// A rounded rectangle whose corners never pass half its size (Android clamps them the same way).
    static func roundRect(_ rect: CGRect, _ radius: CGFloat) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }
        let r = max(0, min(radius, rect.width / 2, rect.height / 2))
        return Path(roundedRect: rect, cornerRadius: r, style: .circular)
    }

    static func rect(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat) -> CGRect {
        CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// A vertical gradient from `top` at `y0` to `bottom` at `y1` (Android LinearGradient(0, y0, 0, y1), CLAMP).
    static func vertical(_ top: Color, _ bottom: Color, _ y0: CGFloat, _ y1: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: [top, bottom]),
            startPoint: CGPoint(x: 0, y: y0),
            endPoint: CGPoint(x: 0, y: y1)
        )
    }

    /// The shared Android stroke paint: round caps and joins.
    static func stroke(_ context: GraphicsContext, _ path: Path, _ color: Color, _ width: CGFloat) {
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    static func line(_ context: GraphicsContext, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ color: Color, _ width: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x0, y: y0))
        path.addLine(to: CGPoint(x: x1, y: y1))
        stroke(context, path, color, width)
    }

    static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
    }

    // MARK: The shop

    /// Everything behind the screen's views, for `l`. Paying: `price` on the register, `tag` on
    /// the gift's tag. `extraBottom` continues the floor under the screen's bottom edge (the home
    /// indicator's area).
    static func drawShop(
        _ context: GraphicsContext,
        _ l: ToyStoreLayout,
        minik: GraphicsContext.ResolvedImage?,
        price: String?,
        tag: String?,
        minikLift: CGFloat,
        extraBottom: CGFloat
    ) {
        drawWall(context, l, extraBottom: extraBottom)
        drawWindow(context, l)
        if l.stage == .count {
            for plankTop in l.planks {
                drawPlank(context, left: l.shelfLeft, right: l.shelfRight, top: plankTop, h: ToyStoreGeometry.plank * l.toySize)
            }
        }
        drawAwning(context, width: l.width, top: l.awningTop, bottom: l.awningBottom, s: l.scale)
        drawSign(context, l.sign, s: l.scale)
        drawBubble(context, l)
        if let minik {
            let box = ToyStoreBox(l.minik.left, l.minik.top - minikLift, l.minik.right, l.minik.bottom - minikLift)
            drawImageFit(context, minik, box)
        }
        drawCounter(context, l)
        // The basket's front is a view over the toys in it (ToyStoreBasketFront).
        if let basket = l.basket { drawBasketBack(context, basket) }
        if let gift = l.gift { drawGift(context, gift, price: tag, big: true) }
        drawRegister(context, l.register, price: l.stage != .count ? price : nil)
        for (index, gift) in l.decorGifts.enumerated() {
            drawGift(context, gift, price: nil, big: false, blue: index == 1)
        }
    }

    private static func drawWall(_ context: GraphicsContext, _ l: ToyStoreLayout, extraBottom: CGFloat) {
        let s = l.scale
        let top = l.awningBottom - 6 * s
        let stripe = 22 * s
        var x: CGFloat = 0
        var i = 0
        while x < l.width {
            context.fill(Path(rect(x, top, x + stripe, l.counterBottom)), with: .color(i % 2 == 0 ? Colors.wallA : Colors.wallB))
            x += stripe
            i += 1
        }
        // The floor: light boards and a lavender rug under the star pill.
        let floorBottom = l.height + extraBottom
        context.fill(Path(rect(0, l.counterBottom, l.width, floorBottom)), with: .color(Colors.hex(0xF7DDB4)))
        var y = l.counterBottom + 16 * s
        while y < floorBottom {
            line(context, 0, y, l.width, y, Colors.hex(0xEBC896), 1.2 * s)
            y += 18 * s
        }
        let rug = rect(l.width * 0.14, l.pill.top - 4 * s, l.width * 0.86, l.height + 30 * s)
        context.fill(Path(ellipseIn: rug), with: .color(Colors.hex(0xDCCBFB)))
        context.fill(Path(ellipseIn: rug.insetBy(dx: 14 * s, dy: 10 * s)), with: .color(Colors.hex(0xCDB7FA)))
    }

    /// A window at the left (behind Minik), with sky, a hill and bunting.
    private static func drawWindow(_ context: GraphicsContext, _ l: ToyStoreLayout) {
        let s = l.scale
        let top = l.bubble.bottom - 10 * s
        let bottom = l.counterTop
        guard bottom - top >= 40 * s else { return }
        let right = l.minik.right + 8 * s
        let frame = rect(-6 * s, top, right, bottom)
        var inside = context
        inside.clip(to: roundRect(frame, 10 * s))
        inside.fill(Path(frame), with: vertical(Colors.hex(0xBFE6FF), Colors.hex(0xE9F7FF), top, bottom))
        let hill = rect(-0.3 * right, bottom - 0.22 * (bottom - top), 1.3 * right, bottom + 0.3 * (bottom - top))
        inside.fill(Path(ellipseIn: hill), with: .color(Colors.hex(0xA8DC78)))
        stroke(context, roundRect(frame, 10 * s), .white, 5 * s)
        line(context, frame.midX, top, frame.midX, bottom, .white, 5 * s)
        line(context, frame.minX, (top + bottom) / 2, frame.maxX, (top + bottom) / 2, .white, 5 * s)
        // Bunting under the window's top.
        let colors = [Colors.hex(0xFF8FB8), Colors.hex(0xFFD25E), Colors.hex(0x7FC8FF), Colors.hex(0xB79CFF)]
        let flag = 14 * s
        var x = 2 * s
        var i = 0
        line(context, 0, top + 6 * s, right, top + 6 * s, Colors.hex(0xC99A6B), 1.5 * s)
        while x + flag < right {
            var path = Path()
            path.move(to: CGPoint(x: x, y: top + 6 * s))
            path.addLine(to: CGPoint(x: x + flag, y: top + 6 * s))
            path.addLine(to: CGPoint(x: x + flag / 2, y: top + 6 * s + flag * 1.1))
            path.closeSubpath()
            context.fill(path, with: .color(colors[i % colors.count]))
            x += flag + 4 * s
            i += 1
        }
    }

    static func drawAwning(_ context: GraphicsContext, width: CGFloat, top: CGFloat, bottom: CGFloat, s: CGFloat) {
        let stripes = max(7, Int(width / (46 * s)) | 1)
        let sw = width / CGFloat(stripes)
        let scallop = sw / 2
        let body = bottom - scallop
        for i in 0..<stripes {
            let left = CGFloat(i) * sw
            var path = Path()
            path.move(to: CGPoint(x: left, y: top))
            path.addLine(to: CGPoint(x: left + sw, y: top))
            path.addLine(to: CGPoint(x: left + sw, y: body))
            path.addRelativeArc(center: CGPoint(x: left + sw / 2, y: body), radius: sw / 2, startAngle: .degrees(0), delta: .degrees(180))
            path.closeSubpath()
            context.fill(path, with: .color(i % 2 == 0 ? Colors.awningPink : Colors.awningWhite))
        }
        // A soft shadow under the scallops and a rod at the top.
        for i in 0..<stripes {
            var arc = Path()
            arc.addRelativeArc(
                center: CGPoint(x: (CGFloat(i) + 0.5) * sw, y: body), radius: sw / 2,
                startAngle: .degrees(0), delta: .degrees(180)
            )
            stroke(context, arc, Colors.argb(40, 180, 60, 110), 2 * s)
        }
        context.fill(Path(rect(0, top - 4 * s, width, top + 3 * s)), with: .color(Colors.hex(0xD9578F)))
    }

    static func drawSign(_ context: GraphicsContext, _ b: ToyStoreBox, s: CGFloat) {
        let r = 20 * s
        context.fill(roundRect(rect(b.left, b.top + 3 * s, b.right, b.bottom + 3 * s), r), with: .color(Colors.argb(50, 150, 80, 20)))
        context.fill(roundRect(b.rect, r), with: vertical(Colors.hex(0xF8BE6A), Colors.hex(0xE8963A), b.top, b.bottom))
        let edge = 6 * s
        let inner = rect(b.left + edge, b.top + edge, b.right - edge, b.bottom - edge)
        context.fill(roundRect(inner, r - edge), with: .color(Colors.cream))
        stroke(context, roundRect(inner, r - edge), Colors.hex(0xFBD9A0), 2 * s)
        // Each star keeps the same gap to the gold frame beside it as it has above it (at most signStarGap), and the
        // title starts after it (signTextInset). Its points reach 0.95 of its radius sideways.
        let starR = min(signStarR * s, b.height * 0.26)
        let gap = min(max((b.height / 2 - edge) - starR, 3 * s), signStarGap * s)
        let starX = edge + gap + starR * 0.95
        drawStar(context, b.left + starX, b.centerY, starR, fill: Colors.yellow, edge: Colors.yellowDark)
        drawStar(context, b.right - starX, b.centerY, starR, fill: Colors.yellow, edge: Colors.yellowDark)
    }

    private static func drawBubble(_ context: GraphicsContext, _ l: ToyStoreLayout) {
        let s = l.scale
        let b = l.bubble
        let r = 22 * s
        // The tail: from the bubble's bottom edge down to Minik.
        let baseX = min(max(l.tailX + 18 * s, b.left + r + 12 * s), b.right - r - 30 * s)
        var tail = Path()
        tail.move(to: CGPoint(x: baseX - 4 * s, y: b.bottom - 2 * s))
        tail.addQuadCurve(to: CGPoint(x: l.tailX, y: l.tailY), control: CGPoint(x: baseX - 6 * s, y: b.bottom + 8 * s))
        tail.addQuadCurve(to: CGPoint(x: baseX + 22 * s, y: b.bottom - 2 * s), control: CGPoint(x: baseX + 10 * s, y: b.bottom + 8 * s))
        tail.closeSubpath()
        context.fill(roundRect(b.rect, r), with: .color(.white))
        stroke(context, roundRect(b.rect, r), Colors.bubbleEdge, 3 * s)
        context.fill(tail, with: .color(.white))
        stroke(context, tail, Colors.bubbleEdge, 3 * s)
        // Cover the bubble's edge where the tail joins it.
        line(context, baseX - 1 * s, b.bottom - 1.5 * s, baseX + 19 * s, b.bottom - 1.5 * s, .white, 3.5 * s)

        if let o = l.orderBox {
            context.fill(roundRect(o.rect, 14 * s), with: .color(Colors.hex(0xFAF8FF)))
            stroke(context, roundRect(o.rect, 14 * s), Colors.hex(0xE6E0FA), 1.5 * s)
            // Dividers between the order lines.
            let sorted = l.orderLines.sorted { $0.left < $1.left }
            if sorted.count > 1 {
                for i in 1..<sorted.count {
                    let x = (sorted[i - 1].right + sorted[i].left) / 2
                    line(context, x, o.top + 10 * s, x, o.bottom - 10 * s, Colors.purpleLight, 2 * s)
                }
            }
        }
        if let p = l.instructionPill {
            context.fill(roundRect(p.rect, p.height / 2), with: .color(Colors.lavender))
        }
    }

    static func drawPlank(_ context: GraphicsContext, left: CGFloat, right: CGFloat, top: CGFloat, h: CGFloat) {
        // Brackets under both ends, then the board with a light top edge.
        for x in [left + 2.2 * h, right - 2.2 * h] {
            var bracket = Path()
            bracket.move(to: CGPoint(x: x - 0.5 * h, y: top + h))
            bracket.addLine(to: CGPoint(x: x + 0.5 * h, y: top + h))
            bracket.addLine(to: CGPoint(x: x, y: top + 2.6 * h))
            bracket.closeSubpath()
            context.fill(bracket, with: .color(Colors.woodDark))
        }
        context.fill(roundRect(rect(left, top, right, top + h), h * 0.3), with: vertical(Colors.woodLight, Colors.woodDark, top, top + h))
        context.fill(Path(rect(left + h * 0.3, top + h, right - h * 0.3, top + h * 1.35)), with: .color(Colors.argb(60, 140, 80, 30)))
    }

    private static func drawCounter(_ context: GraphicsContext, _ l: ToyStoreLayout) {
        let s = l.scale
        let top = l.counterTop
        let bottom = l.counterBottom
        let lip = 7 * s
        context.fill(Path(rect(0, bottom, l.width, bottom + 6 * s)), with: .color(Colors.argb(45, 120, 60, 20)))
        context.fill(Path(rect(0, top, l.width, bottom)), with: vertical(Colors.wood, Colors.woodDark, top, bottom))
        var x = 30 * s
        while x < l.width {
            line(context, x, top + lip, x, bottom - 2 * s, Colors.argb(70, 120, 60, 20), 1.5 * s)
            x += 60 * s
        }
        let edge = rect(-4 * s, top - lip, l.width + 4 * s, top + lip * 0.5)
        context.fill(roundRect(edge, lip / 2), with: vertical(Colors.hex(0xFFDDAA), Colors.woodLight, edge.minY, edge.maxY))
    }

    /// The basket's back: the far rim and the inside, behind the toys in the basket.
    static func drawBasketBack(_ context: GraphicsContext, _ b: ToyStoreBox) {
        let w = b.width
        let h = b.height
        let rimH = 0.17 * h
        let rim = rect(b.left + 0.03 * w, b.top - 0.12 * h, b.right - 0.03 * w, b.top + rimH)
        context.fill(roundRect(rim, rimH), with: vertical(Colors.hex(0xF5B428), Colors.hex(0xD98B0C), rim.minY, rim.maxY))
        line(context, rim.minX + rimH * 0.6, rim.minY + 0.3 * rimH, rim.maxX - rimH * 0.6, rim.minY + 0.3 * rimH, Colors.purple, 0.6 * rimH)
    }

    /// The basket's front: the body with its weave and star, and the near rim, over the toys in the basket.
    static func drawBasketFront(_ context: GraphicsContext, _ b: ToyStoreBox) {
        let w = b.width
        let h = b.height
        let rimH = 0.17 * h
        // The body narrows towards the bottom.
        var body = Path()
        body.move(to: CGPoint(x: b.left + 0.03 * w, y: b.top + rimH * 0.5))
        body.addLine(to: CGPoint(x: b.right - 0.03 * w, y: b.top + rimH * 0.5))
        body.addLine(to: CGPoint(x: b.right - 0.1 * w, y: b.bottom - 0.08 * h))
        body.addQuadCurve(to: CGPoint(x: b.right - 0.18 * w, y: b.bottom), control: CGPoint(x: b.right - 0.11 * w, y: b.bottom))
        body.addLine(to: CGPoint(x: b.left + 0.18 * w, y: b.bottom))
        body.addQuadCurve(to: CGPoint(x: b.left + 0.1 * w, y: b.bottom - 0.08 * h), control: CGPoint(x: b.left + 0.11 * w, y: b.bottom))
        body.closeSubpath()
        context.fill(body, with: vertical(Colors.hex(0xFFD857), Colors.yellowDark, b.top, b.bottom))
        // Holes of the weave.
        let holeW = 0.07 * w
        let holeH = 0.16 * h
        for row in 0..<2 {
            let shift = CGFloat(row) * 0.03 * w
            let y = b.top + rimH + 0.12 * h + CGFloat(row) * (holeH + 0.1 * h)
            var x = b.left + 0.16 * w + shift
            while x + holeW < b.right - 0.16 * w + shift {
                context.fill(roundRect(rect(x, y, x + holeW, y + holeH), holeW / 3), with: .color(Colors.hex(0xE39A12)))
                x += holeW * 1.9
            }
        }
        drawStar(context, b.centerX, b.top + 0.66 * h, 0.17 * h, fill: Colors.yellow, edge: Colors.yellowDark)
        // The near rim.
        let rim = rect(b.left, b.top, b.right, b.top + rimH)
        context.fill(roundRect(rim, rimH / 2), with: vertical(Colors.purpleLight, Colors.purple, rim.minY, rim.maxY))
        context.stroke(roundRect(rim, rimH / 2), with: .color(Colors.purpleDark), lineWidth: 0.025 * h)
    }

    static func drawBasket(_ context: GraphicsContext, _ b: ToyStoreBox) {
        drawBasketBack(context, b)
        drawBasketFront(context, b)
    }

    static func drawRegister(_ context: GraphicsContext, _ b: ToyStoreBox, price: String?) {
        let w = b.width
        let h = b.height
        // The screen on a stand at the back, the sloped body in front.
        let screen = rect(b.left + 0.18 * w, b.top, b.right - 0.1 * w, b.top + 0.42 * h)
        context.fill(roundRect(screen, 0.08 * w), with: vertical(Colors.purpleLight, Colors.purple, screen.minY, screen.maxY))
        let display = rect(screen.minX + 0.07 * w, screen.minY + 0.07 * h, screen.maxX - 0.07 * w, screen.maxY - 0.07 * h)
        context.fill(roundRect(display, 0.05 * w), with: .color(Colors.hex(0x33357E)))
        if let price {
            if let digits = ToyStoreGlyphs.centered(price, cx: display.midX, cy: display.midY, maxHeight: display.height * 0.68, maxWidth: display.width * 0.88) {
                context.fill(digits, with: .color(.white))
            }
        } else {
            let bar = rect(display.minX + 0.08 * w, display.midY - 0.03 * h, display.minX + 0.3 * w, display.midY + 0.03 * h)
            context.fill(roundRect(bar, 0.03 * h), with: .color(Colors.hex(0x7FD6FF)))
        }
        var body = Path()
        body.move(to: CGPoint(x: b.left + 0.12 * w, y: screen.maxY - 0.02 * h))
        body.addLine(to: CGPoint(x: b.right - 0.04 * w, y: screen.maxY - 0.02 * h))
        body.addLine(to: CGPoint(x: b.right, y: b.bottom))
        body.addLine(to: CGPoint(x: b.left, y: b.bottom))
        body.closeSubpath()
        context.fill(body, with: vertical(Colors.hex(0xA68CF8), Colors.purpleDark, screen.maxY, b.bottom))
        let keyColors = [Colors.hex(0x7FD3FF), Colors.hex(0xFF9CC7), Colors.hex(0x9BE07A)]
        let keyW = 0.17 * w
        for i in 0..<3 {
            let x = b.left + 0.22 * w + CGFloat(i) * (keyW + 0.05 * w)
            let key = rect(x, screen.maxY + 0.07 * h, x + keyW, screen.maxY + 0.15 * h)
            context.fill(roundRect(key, 0.04 * h), with: .color(keyColors[i]))
        }
        drawStar(context, b.centerX + 0.02 * w, b.bottom - 0.2 * h, 0.13 * h, fill: Colors.yellow, edge: Colors.yellowDark)
    }

    /// A gift box with a ribbon and a bow; `price` on a hanging tag (the big package).
    static func drawGift(_ context: GraphicsContext, _ b: ToyStoreBox, price: String?, big: Bool, blue: Bool = false) {
        let w = b.width
        let h = b.height
        let bowH = 0.28 * h
        let lidH = 0.18 * h
        let boxTop = b.top + bowH
        let body = blue ? [Colors.hex(0x7CC3FF), Colors.hex(0x3D8FE8)] : [Colors.hex(0xB79BFF), Colors.hex(0x8761EA)]
        let box = rect(b.left + 0.05 * w, boxTop + lidH * 0.6, b.right - 0.05 * w, b.bottom)
        context.fill(roundRect(box, 0.06 * w), with: vertical(body[0], body[1], box.minY, box.maxY))
        context.fill(roundRect(rect(b.left, boxTop, b.right, boxTop + lidH), 0.05 * w), with: .color(body[0]))
        if big {
            // Small stars on the paper.
            let places: [(CGFloat, CGFloat)] = [(0.18, 0.55), (0.82, 0.62), (0.3, 0.85), (0.75, 0.88)]
            for (fx, fy) in places {
                drawStar(context, b.left + fx * w, b.top + fy * h, 0.045 * h, fill: Colors.argb(120, 255, 255, 255), edge: nil)
            }
        }
        context.fill(Path(rect(b.centerX - 0.07 * w, boxTop, b.centerX + 0.07 * w, b.bottom)), with: .color(Colors.yellow))
        context.fill(Path(rect(b.left, boxTop + 0.25 * lidH, b.right, boxTop + 0.75 * lidH)), with: .color(Colors.yellow))
        // The bow: two loops and a knot.
        for side in [CGFloat(-1), CGFloat(1)] {
            var loop = Path()
            let knot = CGPoint(x: b.centerX, y: boxTop + 0.02 * h)
            loop.move(to: knot)
            loop.addCurve(
                to: knot,
                control1: CGPoint(x: b.centerX + side * 0.45 * w, y: b.top - 0.05 * h),
                control2: CGPoint(x: b.centerX + side * 0.42 * w, y: boxTop + 0.12 * h)
            )
            context.fill(loop, with: .color(Colors.yellow))
            stroke(context, loop, Colors.yellowDark, 0.018 * h)
        }
        context.fill(circle(b.centerX, boxTop + 0.01 * h, 0.06 * w), with: .color(Colors.yellowDark))
        if blue {
            drawStar(context, b.centerX - 0.22 * w, b.top + 0.72 * h, 0.12 * h, fill: Colors.yellow, edge: Colors.yellowDark)
        }
        if let price {
            // The tag hangs from the knot by a string.
            let tagW = 0.42 * w
            let tagH = 0.3 * h
            let tag = CGRect(x: b.centerX + 0.02 * w, y: boxTop + lidH + 0.1 * h, width: tagW, height: tagH)
            line(context, b.centerX, boxTop + 0.04 * h, tag.minX + 0.25 * tagW, tag.minY + 0.12 * tagH, Colors.yellowDark, 0.015 * h)
            var turned = context
            turned.translateBy(x: tag.midX, y: tag.midY)
            turned.rotate(by: .degrees(-8))
            turned.translateBy(x: -tag.midX, y: -tag.midY)
            turned.fill(roundRect(tag, 0.12 * tagW), with: .color(Colors.hex(0xFFF3D6)))
            stroke(turned, roundRect(tag, 0.12 * tagW), Colors.hex(0xE7B866), 0.02 * h)
            if let digits = ToyStoreGlyphs.centered(price, cx: tag.midX, cy: tag.midY, maxHeight: tagH * 0.62, maxWidth: tagW * 0.82) {
                turned.fill(digits, with: .color(Colors.navy))
            }
        }
    }

    // MARK: Small parts

    /// A gold coin with its value, the number centred on its ink.
    static func drawCoin(_ context: GraphicsContext, _ b: CGRect, value: String, pressed: Bool = false) {
        let r = min(b.width, b.height) / 2
        let cx = b.midX
        let cy = b.midY
        context.fill(circle(cx, cy + 0.07 * r, r * 0.98), with: .color(Colors.argb(55, 150, 90, 0)))
        context.fill(circle(cx, cy, r * 0.96), with: .color(Colors.hex(0xE8960E)))
        let face = vertical(Colors.hex(pressed ? 0xFFD34D : 0xFFE477), Colors.hex(0xF7B51F), cy - r, cy + r)
        context.fill(circle(cx, cy - 0.04 * r, r * 0.86), with: face)
        context.stroke(circle(cx, cy - 0.04 * r, r * 0.7), with: .color(Colors.hex(0xF0A516)), lineWidth: 0.06 * r)
        if let digits = ToyStoreGlyphs.centered(value, cx: cx, cy: cy - 0.04 * r, maxHeight: r * 0.95, maxWidth: r * 1.2) {
            context.fill(digits, with: .color(Colors.hex(0x5A3A12)))
        }
    }

    /// StorePainterText.digits: digits (or "?") centred on their ink in `box`, `fraction` of its height tall.
    static func drawDigits(_ context: GraphicsContext, _ value: String, in box: CGRect, color: Color, fraction: CGFloat) {
        if let digits = ToyStoreGlyphs.centered(value, cx: box.midX, cy: box.midY, maxHeight: fraction * box.height, maxWidth: 0.8 * box.width) {
            context.fill(digits, with: .color(color))
        }
    }

    static func starPath(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        var star = Path()
        for i in 0..<10 {
            let radius = i % 2 == 0 ? r : r * 0.47
            let a = -Double.pi / 2 + Double(i) * Double.pi / 5
            let point = CGPoint(x: cx + radius * CGFloat(cos(a)), y: cy + radius * CGFloat(sin(a)))
            if i == 0 { star.move(to: point) } else { star.addLine(to: point) }
        }
        star.closeSubpath()
        return star
    }

    static func drawStar(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, fill: Color, edge: Color?) {
        let star = starPath(cx, cy, r)
        context.fill(star, with: .color(fill))
        if let edge {
            stroke(context, star, edge, r * 0.12)
        }
    }

    /// Draws `image` fitted into `box`, standing on its bottom.
    static func drawImageFit(_ context: GraphicsContext, _ image: GraphicsContext.ResolvedImage, _ box: ToyStoreBox) {
        let size = image.size
        guard size.width > 0, size.height > 0, box.width > 0, box.height > 0 else { return }
        let scale = min(box.width / size.width, box.height / size.height)
        let w = size.width * scale
        let h = size.height * scale
        context.draw(image, in: CGRect(x: box.centerX - w / 2, y: box.bottom - h, width: w, height: h))
    }

    /// A dashed slot, empty or with a coin in it.
    static func drawSlot(_ context: GraphicsContext, _ b: CGRect, highlighted: Bool) {
        let r = 0.22 * b.width
        context.fill(roundRect(b, r), with: .color(Colors.hex(highlighted ? 0xF1EBFF : 0xFFFDF7)))
        let width = 0.05 * b.width
        let inset = b.insetBy(dx: width / 2, dy: width / 2)
        context.stroke(
            roundRect(inset, r),
            with: .color(Colors.purple),
            style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: [0.14 * b.width, 0.09 * b.width])
        )
    }

    /// A doll (the app has no picture of one): hair in pigtails, a dress with a heart. `variant` picks the colours.
    static func drawDoll(_ context: GraphicsContext, _ b: CGRect, variant: Int) {
        let dresses = [Colors.hex(0xFF8FC0), Colors.hex(0xB596FF), Colors.hex(0x78BEFF)]
        let hairs = [Colors.hex(0x8A5530), Colors.hex(0xF2C14E), Colors.hex(0xE07A3A)]
        let bows = [Colors.hex(0xFF6FA8), Colors.hex(0x9B6CFF), Colors.hex(0x3E9BFF)]
        let v = ((variant % 3) + 3) % 3
        let size = min(b.width, b.height)
        let cx = b.midX
        let top = b.maxY - size
        let u = size / 100
        let skin = Colors.hex(0xFFDCC2)
        func box(_ l: CGFloat, _ t: CGFloat, _ r: CGFloat, _ bt: CGFloat) -> CGRect {
            rect(cx + l * u, top + t * u, cx + r * u, top + bt * u)
        }
        // Legs and arms.
        context.fill(roundRect(box(-22, 82, -6, 98), 7 * u), with: .color(skin))
        context.fill(roundRect(box(6, 82, 22, 98), 7 * u), with: .color(skin))
        context.fill(roundRect(box(-34, 56, -20, 78), 7 * u), with: .color(skin))
        context.fill(roundRect(box(20, 56, 34, 78), 7 * u), with: .color(skin))
        // The dress.
        var dress = Path()
        dress.move(to: CGPoint(x: cx - 14 * u, y: top + 52 * u))
        dress.addLine(to: CGPoint(x: cx + 14 * u, y: top + 52 * u))
        dress.addLine(to: CGPoint(x: cx + 28 * u, y: top + 88 * u))
        dress.addQuadCurve(to: CGPoint(x: cx - 28 * u, y: top + 88 * u), control: CGPoint(x: cx, y: top + 94 * u))
        dress.closeSubpath()
        context.fill(dress, with: .color(dresses[v]))
        drawHeart(context, cx, top + 72 * u, 7 * u, color: .white)
        // Hair behind, the face, hair in front, pigtails.
        context.fill(circle(cx - 27 * u, top + 34 * u, 10 * u), with: .color(hairs[v]))
        context.fill(circle(cx + 27 * u, top + 34 * u, 10 * u), with: .color(hairs[v]))
        context.fill(circle(cx, top + 30 * u, 25 * u), with: .color(hairs[v]))
        context.fill(circle(cx, top + 34 * u, 20 * u), with: .color(skin))
        var fringe = Path()
        fringe.move(to: CGPoint(x: cx - 22 * u, y: top + 30 * u))
        fringe.addQuadCurve(to: CGPoint(x: cx + 4 * u, y: top + 22 * u), control: CGPoint(x: cx - 10 * u, y: top + 12 * u))
        fringe.addQuadCurve(to: CGPoint(x: cx + 22 * u, y: top + 30 * u), control: CGPoint(x: cx + 16 * u, y: top + 12 * u))
        fringe.addQuadCurve(to: CGPoint(x: cx, y: top + 6 * u), control: CGPoint(x: cx + 20 * u, y: top + 6 * u))
        fringe.addQuadCurve(to: CGPoint(x: cx - 22 * u, y: top + 30 * u), control: CGPoint(x: cx - 20 * u, y: top + 6 * u))
        context.fill(fringe, with: .color(hairs[v]))
        context.fill(circle(cx - 30 * u, top + 24 * u, 5 * u), with: .color(bows[v]))
        context.fill(circle(cx + 30 * u, top + 24 * u, 5 * u), with: .color(bows[v]))
        // Eyes, cheeks, smile.
        context.fill(circle(cx - 7 * u, top + 36 * u, 2.6 * u), with: .color(Colors.hex(0x4A3428)))
        context.fill(circle(cx + 7 * u, top + 36 * u, 2.6 * u), with: .color(Colors.hex(0x4A3428)))
        context.fill(circle(cx - 12 * u, top + 42 * u, 3.4 * u), with: .color(Colors.hex(0xFFB0B8)))
        context.fill(circle(cx + 12 * u, top + 42 * u, 3.4 * u), with: .color(Colors.hex(0xFFB0B8)))
        // The smile: an arc of the oval (cx - 5, 39) to (cx + 5, 46), from 20 to 160 degrees.
        var smile = Path()
        smile.addRelativeArc(center: .zero, radius: 1, startAngle: .degrees(20), delta: .degrees(140))
        let oval = CGAffineTransform(translationX: cx, y: top + 42.5 * u).scaledBy(x: 5 * u, y: 3.5 * u)
        stroke(context, smile.applying(oval), Colors.hex(0xC0566A), 1.8 * u)
    }

    private static func drawHeart(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, color: Color) {
        var heart = Path()
        heart.move(to: CGPoint(x: cx, y: cy + r))
        heart.addCurve(
            to: CGPoint(x: cx, y: cy - 0.45 * r),
            control1: CGPoint(x: cx - 1.6 * r, y: cy - 0.1 * r),
            control2: CGPoint(x: cx - 0.7 * r, y: cy - 1.3 * r)
        )
        heart.addCurve(
            to: CGPoint(x: cx, y: cy + r),
            control1: CGPoint(x: cx + 0.7 * r, y: cy - 1.3 * r),
            control2: CGPoint(x: cx + 1.6 * r, y: cy - 0.1 * r)
        )
        context.fill(heart, with: .color(color))
    }

    /// ToyArt.draw: `toy` fitted into `b` (standing on its bottom); `variant` colours the drawn doll.
    static func drawToy(_ context: GraphicsContext, _ toy: ToyStoreToy, in b: CGRect, variant: Int) {
        guard let picture = toy.picture else {
            drawDoll(context, b, variant: variant)
            return
        }
        let image = context.resolve(Image(picture))
        drawImageFit(context, image, ToyStoreBox(b.minX, b.minY, b.maxX, b.maxY))
    }

    // MARK: The views' faces (StoreViews.kt)

    /// OrderLineView: the toy's picture and its number in a lavender chip (the number first in reading order).
    static func drawOrderLine(_ context: GraphicsContext, size: CGSize, toy: ToyStoreToy, count: Int, rtl: Bool) {
        let h = size.height
        let chip = 0.82 * h
        let chipLeft = rtl ? size.width - chip : 0
        let chipRect = CGRect(x: chipLeft, y: (h - chip) / 2, width: chip, height: chip)
        context.fill(roundRect(chipRect, 0.24 * chip), with: .color(Colors.hex(0xE4DAFF)))
        drawDigits(context, String(count), in: chipRect, color: Colors.navy, fraction: 0.62)
        let picLeft = rtl ? 0 : chip + 0.06 * h
        let picRight = rtl ? size.width - chip - 0.06 * h : size.width
        drawToy(context, toy, in: rect(picLeft, 0.04 * h, picRight, 0.96 * h), variant: 0)
    }

    /// GreenButtonView: the green Done / Pay button, a check mark and the word, centred on the letters' body.
    static func drawGreenButton(_ context: GraphicsContext, size: CGSize, label: String, pressed: Bool) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let lift = pressed ? 0.04 * h : 0
        let darkGreen = Colors.hex(0x2F8F2C)
        context.fill(roundRect(rect(0, 0.08 * h, w, h), h / 2), with: .color(darkGreen))
        let face = rect(0, lift, w, 0.92 * h + lift)
        context.fill(roundRect(face, h / 2), with: .color(.white))
        let inner = face.insetBy(dx: 0.05 * h, dy: 0.05 * h)
        context.fill(roundRect(inner, inner.height / 2), with: vertical(Colors.hex(0x8EE06A), Colors.hex(0x3FB23A), inner.minY, inner.maxY))

        // The word: as big as the button allows, centred with the check mark before it.
        var textSize = 0.42 * h
        var glyphs = ToyStoreGlyphs(label, font: ToyStoreFonts.bold(textSize))
        let iconW = 0.36 * h
        let gap = 0.16 * h
        let maxW = inner.width - 2 * 0.3 * h
        if iconW + gap + glyphs.advance > maxW, maxW > 0 {
            // Android: textSize *= maxW / (iconW + gap + textW).
            textSize *= maxW / (iconW + gap + glyphs.advance)
            glyphs = ToyStoreGlyphs(label, font: ToyStoreFonts.bold(textSize))
        }
        let total = iconW + gap + glyphs.advance
        let bodyTop = ToyStoreGlyphs.bodyTop(label, font: ToyStoreFonts.bold(textSize))
        let baseline = inner.midY - bodyTop / 2
        // The check mark is at the left in every language (as in the reference's Hebrew Pay button).
        let startX = inner.midX - total / 2
        let iconLeft = startX
        let textLeft = startX + iconW + gap
        let iconCy = inner.midY
        var check = Path()
        check.move(to: CGPoint(x: iconLeft + 0.05 * iconW, y: iconCy + 0.02 * iconW))
        check.addLine(to: CGPoint(x: iconLeft + 0.38 * iconW, y: iconCy + 0.34 * iconW))
        check.addLine(to: CGPoint(x: iconLeft + 0.98 * iconW, y: iconCy - 0.36 * iconW))
        stroke(context, check, darkGreen, 0.17 * h)
        stroke(context, check, .white, 0.11 * h)
        let word = glyphs.placed(at: CGPoint(x: textLeft, y: baseline))
        // Android strokes the text with its default joins (miter, limit 4).
        context.stroke(word, with: .color(darkGreen), style: StrokeStyle(lineWidth: 0.06 * h, lineJoin: .miter, miterLimit: 4))
        context.fill(word, with: .color(.white))
    }

    /// EquationView: the "You selected:" panel with the dashed coin slots joined by +, = and the
    /// total (always left to right, as sums are written); in a change round the coin Minik paid
    /// with, minus the price, = and one slot. `origin` is the panel's top left in the layout.
    static func drawEquation(
        _ context: GraphicsContext,
        size: CGSize,
        layout l: ToyStoreLayout,
        values: [Int],
        paidWith: Int?,
        price: Int
    ) {
        guard let panel = l.equation else { return }
        func local(_ b: ToyStoreBox) -> CGRect {
            CGRect(x: b.left - panel.left, y: b.top - panel.top, width: b.width, height: b.height)
        }
        let s = l.scale
        let frame = CGRect(x: 1.5, y: 1.5, width: size.width - 3, height: size.height - 3)
        context.fill(roundRect(frame, 20 * s), with: .color(.white))
        context.stroke(roundRect(frame, 20 * s), with: .color(Colors.purple), lineWidth: 2.5 * s)
        for (i, b) in l.slots.enumerated() {
            let box = local(b)
            if i < values.count {
                drawCoin(context, box, value: String(values[i]))
            } else {
                drawSlot(context, box, highlighted: i == values.count)
            }
        }
        for b in l.pluses {
            let box = local(b)
            let arm = 0.36 * box.width
            line(context, box.midX - arm, box.midY, box.midX + arm, box.midY, Colors.navy, 0.2 * box.width)
            line(context, box.midX, box.midY - arm, box.midX, box.midY + arm, Colors.navy, 0.2 * box.width)
        }
        if let b = l.paid, let paidWith {
            drawCoin(context, local(b), value: String(paidWith))
        }
        if let b = l.minus {
            let box = local(b)
            let arm = 0.36 * box.width
            line(context, box.midX - arm, box.midY, box.midX + arm, box.midY, Colors.navy, 0.2 * box.width)
        }
        if let b = l.price {
            // The price as in the bubble's sentence: a yellow chip.
            let box = local(b).insetBy(dx: 0.04 * b.width, dy: 0.1 * b.height)
            let corner = 0.26 * box.height
            context.fill(roundRect(box, corner), with: .color(Colors.hex(0xFFF0B8)))
            context.stroke(roundRect(box, corner), with: .color(Colors.hex(0xF2C94C)), lineWidth: 2.5 * s)
            drawDigits(context, String(price), in: box, color: Colors.navy, fraction: 0.62)
        }
        if let b = l.equals {
            let box = local(b)
            let arm = 0.4 * box.width
            let pink = Colors.hex(0xF06BA8)
            line(context, box.midX - arm, box.midY - 0.12 * box.height, box.midX + arm, box.midY - 0.12 * box.height, pink, 0.18 * box.width)
            line(context, box.midX - arm, box.midY + 0.12 * box.height, box.midX + arm, box.midY + 0.12 * box.height, pink, 0.18 * box.width)
        }
        if let b = l.total {
            let box = local(b)
            drawSlot(context, box, highlighted: true)
            let label = values.isEmpty ? "?" : String(values.reduce(0, +))
            drawDigits(context, label, in: box, color: Colors.navy, fraction: 0.58)
        }
    }

    /// The star pill's star (Android ic_star_soft, a 24 x 24 vector): the rounded star and its highlight.
    static func softStar(in r: CGRect) -> (star: Path, highlight: Path) {
        let k = r.width / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * k, y: r.minY + y * k) }
        var star = Path()
        star.move(to: p(12, 2.4))
        star.addCurve(to: p(12.92, 3), control1: p(12.4, 2.4), control2: p(12.75, 2.63))
        star.addLine(to: p(15.12, 7.66))
        star.addLine(to: p(20.17, 8.34))
        star.addCurve(to: p(21.02, 9.05), control1: p(20.57, 8.4), control2: p(20.9, 8.67))
        star.addCurve(to: p(20.74, 10.12), control1: p(21.14, 9.43), control2: p(21.03, 9.85))
        star.addLine(to: p(17.04, 13.64))
        star.addLine(to: p(17.98, 18.67))
        star.addCurve(to: p(17.57, 19.69), control1: p(18.05, 19.06), control2: p(17.89, 19.46))
        star.addCurve(to: p(16.47, 19.76), control1: p(17.25, 19.92), control2: p(16.82, 19.95))
        star.addLine(to: p(12, 17.33))
        star.addLine(to: p(7.53, 19.76))
        star.addCurve(to: p(6.43, 19.69), control1: p(7.18, 19.95), control2: p(6.75, 19.92))
        star.addCurve(to: p(6.02, 18.67), control1: p(6.11, 19.46), control2: p(5.95, 19.06))
        star.addLine(to: p(6.96, 13.64))
        star.addLine(to: p(3.26, 10.12))
        star.addCurve(to: p(2.98, 9.05), control1: p(2.97, 9.85), control2: p(2.86, 9.43))
        star.addCurve(to: p(3.83, 8.34), control1: p(3.1, 8.67), control2: p(3.43, 8.4))
        star.addLine(to: p(8.88, 7.66))
        star.addLine(to: p(11.08, 3))
        star.addCurve(to: p(12, 2.4), control1: p(11.25, 2.63), control2: p(11.6, 2.4))
        star.closeSubpath()
        var highlight = Path()
        highlight.move(to: p(10.2, 7.6))
        highlight.addCurve(to: p(11.7, 8.3), control1: p(10.8, 7.4), control2: p(11.5, 7.7))
        highlight.addCurve(to: p(11, 9.7), control1: p(11.9, 8.9), control2: p(11.6, 9.5))
        highlight.addCurve(to: p(9.6, 9), control1: p(10.4, 9.9), control2: p(9.8, 9.6))
        highlight.addCurve(to: p(10.2, 7.6), control1: p(9.4, 8.4), control2: p(9.7, 7.8))
        highlight.closeSubpath()
        return (star, highlight)
    }

    /// StarPillView: good rounds at this level, out of 3. `popIndex`'s star is drawn at `popScale`. `rtl`: the first
    /// star is the right one (Hebrew, Arabic), as Big · Small · Equal's and the bridges' pills.
    static func drawStarPill(_ context: GraphicsContext, size: CGSize, stars: Int, popIndex: Int?, popScale: CGFloat, rtl: Bool = false) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let lineWidth = 0.07 * h
        let frame = CGRect(x: lineWidth / 2, y: lineWidth / 2, width: w - lineWidth, height: h - lineWidth)
        context.fill(roundRect(frame, h / 2), with: .color(Colors.hex(0xF3EFFF)))
        context.stroke(roundRect(frame, h / 2), with: .color(Colors.hex(0xA592F5)), lineWidth: lineWidth)
        let starSize = 0.72 * h
        let count = ToyStoreRules.starsToLevelUp
        let gap = (w - CGFloat(count) * starSize) / CGFloat(count + 1)
        for i in 0..<count {
            let scale = i == popIndex ? popScale : 1
            let side = starSize * scale
            guard side > 0 else { continue }
            let place = rtl ? count - 1 - i : i
            let cx = gap + starSize / 2 + CGFloat(place) * (starSize + gap)
            let box = CGRect(x: cx - side / 2, y: h / 2 - side / 2, width: side, height: side)
            let shape = softStar(in: box)
            let strokeWidth = 1.2 * side / 24
            if i < stars {
                context.fill(shape.star, with: .color(Colors.hex(0xFFC83A)))
                context.stroke(shape.star, with: .color(Colors.hex(0xF2A516)), style: StrokeStyle(lineWidth: strokeWidth, lineJoin: .round))
                context.fill(shape.highlight, with: .color(Colors.hex(0xFFE680)))
            } else {
                // The empty star: the same drawable tinted #D6D1EA (SRC_IN), outline and highlight alike.
                let empty = Colors.hex(0xD6D1EA)
                context.fill(shape.star, with: .color(empty))
                context.stroke(shape.star, with: .color(empty), style: StrokeStyle(lineWidth: strokeWidth, lineJoin: .round))
            }
        }
    }
}
