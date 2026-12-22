import SwiftUI
import UIKit

/// Big · Small · Equal, drawn in code so it fits every phone and tablet (Android BsePainter, 81a1d4d): Minik's
/// bedroom (the lavender wall, the window, the shelf of books, the bed, the night table with its lamp, the
/// wooden floor and the round rug), the two white squares and the dashed middle square, the sign buttons, the
/// numbers and the ten school things as flat cartoons with a dark outline. Everything is in points, with the
/// same shapes and colours as Android's dp. The Toy Store's helpers (ToyStorePainter) are shared, as Android
/// shares StorePainter.
enum BigSmallEqualPainter {
    private typealias Colors = ToyStoreColors

    static let outline = ToyStoreColors.hex(0x2B2650)
    static let navy = ToyStoreColors.hex(0x3A2A8C)
    static let signInk = ToyStoreColors.hex(0x4A2FA8)
    static let purple = ToyStoreColors.hex(0x8C6CF0)
    static let green = ToyStoreColors.hex(0x3DBA4E)
    private static let yellow = ToyStoreColors.hex(0xFFC93C)
    private static let yellowLight = ToyStoreColors.hex(0xFFE27A)
    private static let yellowDark = ToyStoreColors.hex(0xF0A818)
    private static let woodLight = ToyStoreColors.hex(0xF6D3A0)
    private static let wood = ToyStoreColors.hex(0xE8AE6C)

    enum SlotState: Hashable, Sendable {
        case empty
        case hover
        case right
    }

    // MARK: - Helpers

    private static func hex(_ value: UInt32) -> Color { ToyStoreColors.hex(value) }

    private static func rect(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat) -> CGRect {
        CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    private static func round(_ r: CGRect, _ radius: CGFloat) -> Path {
        ToyStorePainter.roundRect(r, radius)
    }

    private static func fill(_ context: GraphicsContext, _ path: Path, _ color: Color) {
        context.fill(path, with: .color(color))
    }

    /// Android `shade(top, bottom, from, to)`: a vertical gradient.
    private static func shade(_ context: GraphicsContext, _ path: Path, _ from: Color, _ to: Color, _ top: CGFloat, _ bottom: CGFloat) {
        context.fill(path, with: ToyStorePainter.vertical(from, to, top, bottom))
    }

    /// The shared stroke paint: round caps and joins.
    private static func stroke(_ context: GraphicsContext, _ path: Path, _ width: CGFloat, _ color: Color = outline) {
        ToyStorePainter.stroke(context, path, color, width)
    }

    private static func line(
        _ context: GraphicsContext,
        _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat,
        _ width: CGFloat, _ color: Color = outline
    ) {
        ToyStorePainter.line(context, x0, y0, x1, y1, color, width)
    }

    private static func oval(_ r: CGRect) -> Path { Path(ellipseIn: r) }

    private static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        ToyStorePainter.circle(cx, cy, r)
    }

    /// An arc of the ellipse in `r` (Android drawArc / arcTo angles: degrees clockwise from 3 o'clock on a
    /// screen whose y goes down), as short lines.
    private static func ellipseArc(_ r: CGRect, start: CGFloat, sweep: CGFloat, into path: inout Path, moveFirst: Bool) {
        let steps = 32
        for i in 0...steps {
            let degrees = start + sweep * CGFloat(i) / CGFloat(steps)
            let radians = Double(degrees) * Double.pi / 180
            let point = CGPoint(x: r.midX + r.width / 2 * CGFloat(cos(radians)), y: r.midY + r.height / 2 * CGFloat(sin(radians)))
            if i == 0 && moveFirst {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
    }

    private static func star(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ fill: Color, _ edge: Color?) {
        ToyStorePainter.drawStar(context, cx, cy, r, fill: fill, edge: edge)
    }

    // MARK: - The room

    /// The bedroom behind the game, for `l` (the sky above it is the screen's background). `extraBottom`
    /// continues the floor under the screen's bottom edge (the home indicator's area).
    static func drawRoom(_ context: GraphicsContext, _ l: BigSmallEqualLayout, extraBottom: CGFloat) {
        let s = l.scale
        drawWall(context, l)
        drawWindow(context, l.window, s)
        drawPlant(context, l.wall.left + 6 * s, l.wall.top + 22 * s, s)
        if let shelf = l.shelf {
            drawShelf(context, shelf, s)
        }
        drawFloor(context, l, extraBottom: extraBottom)
        drawBed(context, l.bed, s)
        drawNightstand(context, l.nightstand, s)
    }

    private static func drawWall(_ context: GraphicsContext, _ l: BigSmallEqualLayout) {
        let s = l.scale
        let w = l.wall
        let r = 30 * s
        var path = Path()
        path.move(to: CGPoint(x: w.left, y: w.bottom + 2))
        path.addLine(to: CGPoint(x: w.left, y: w.top + r))
        path.addQuadCurve(to: CGPoint(x: w.left + r, y: w.top), control: CGPoint(x: w.left, y: w.top))
        path.addLine(to: CGPoint(x: w.right - r, y: w.top))
        path.addQuadCurve(to: CGPoint(x: w.right, y: w.top + r), control: CGPoint(x: w.right, y: w.top))
        path.addLine(to: CGPoint(x: w.right, y: w.bottom + 2))
        path.closeSubpath()
        shade(context, path, hex(0xF3ECFF), hex(0xE1D2FF), w.top, w.bottom)
        // Small soft stars on the wallpaper.
        let stars: [(CGFloat, CGFloat)] = [(0.08, 0.12), (0.9, 0.08), (0.94, 0.55), (0.05, 0.62), (0.52, 0.9), (0.27, 0.94), (0.76, 0.93)]
        for (fx, fy) in stars {
            star(context, w.left + fx * w.width, w.top + fy * (w.bottom - w.top), 5 * s, Colors.argb(150, 255, 255, 255), nil)
        }
        // The white skirting board where the wall meets the floor.
        fill(context, Path(rect(0, l.floorTop - 7 * s, l.width, l.floorTop)), hex(0xFBF8FF))
        fill(context, Path(rect(0, l.floorTop - 1.5 * s, l.width, l.floorTop)), hex(0xD8C7F7))
    }

    /// An arched window with sky, clouds and a green hill, in a light wooden frame.
    private static func drawWindow(_ context: GraphicsContext, _ b: BigSmallEqualBox, _ s: CGFloat) {
        guard b.height >= 40 * s else { return }
        let frame = 7 * s
        let outer = windowPath(b, inset: 0)
        fill(context, outer, woodLight)
        stroke(context, outer, 1.6 * s, hex(0xD9A66A))
        var inside = context
        inside.clip(to: windowPath(b, inset: frame))
        shade(inside, Path(b.rect), hex(0x9FD8FF), hex(0xE6F6FF), b.top, b.bottom)
        fill(inside, circle(b.left + 0.35 * b.width, b.top + 0.3 * b.height, 0.12 * b.width), .white)
        fill(inside, circle(b.left + 0.52 * b.width, b.top + 0.27 * b.height, 0.15 * b.width), .white)
        fill(inside, circle(b.left + 0.7 * b.width, b.top + 0.31 * b.height, 0.1 * b.width), .white)
        fill(inside, oval(rect(b.left - 0.4 * b.width, b.bottom - 0.24 * b.height, b.right + 0.5 * b.width, b.bottom + 0.3 * b.height)), hex(0xA8DC78))
        fill(inside, oval(rect(b.left + 0.3 * b.width, b.bottom - 0.16 * b.height, b.right + 0.9 * b.width, b.bottom + 0.3 * b.height)), hex(0x8CCB5E))
        // The cross bars and the sill.
        let cx = b.centerX
        fill(context, Path(rect(cx - frame / 2, b.top + 0.1 * b.height, cx + frame / 2, b.bottom - frame)), woodLight)
        let my = b.top + 0.55 * b.height
        fill(context, Path(rect(b.left + frame, my - frame / 2, b.right - frame, my + frame / 2)), woodLight)
        let sill = rect(b.left - 6 * s, b.bottom - 3 * s, b.right + 6 * s, b.bottom + 6 * s)
        shade(context, round(sill, 3 * s), hex(0xFFE2B8), wood, sill.minY, sill.maxY)
    }

    private static func windowPath(_ b: BigSmallEqualBox, inset: CGFloat) -> Path {
        let left = b.left + inset
        let right = b.right - inset
        let top = b.top + inset
        let bottom = b.bottom - inset
        let r = (right - left) / 2
        var path = Path()
        path.move(to: CGPoint(x: left, y: bottom))
        path.addLine(to: CGPoint(x: left, y: top + r))
        // The half circle over the top (Android arcTo(180, 180)).
        path.addArc(tangent1End: CGPoint(x: left, y: top), tangent2End: CGPoint(x: left + r, y: top), radius: r)
        path.addArc(tangent1End: CGPoint(x: right, y: top), tangent2End: CGPoint(x: right, y: top + r), radius: r)
        path.addLine(to: CGPoint(x: right, y: bottom))
        path.closeSubpath()
        return path
    }

    /// A vine that hangs from the wall's top corner.
    private static func drawPlant(_ context: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
        var vine = Path()
        vine.move(to: CGPoint(x: x, y: y - 10 * s))
        vine.addCurve(
            to: CGPoint(x: x + 6 * s, y: y + 66 * s),
            control1: CGPoint(x: x + 10 * s, y: y + 20 * s),
            control2: CGPoint(x: x - 4 * s, y: y + 40 * s)
        )
        stroke(context, vine, 2 * s, hex(0x4E9A4F))
        let leaves: [(CGFloat, CGFloat)] = [(0, 2), (8, 16), (-2, 30), (9, 44), (1, 58), (8, 70)]
        for (i, leaf) in leaves.enumerated() {
            let px = x + leaf.0 * s
            let py = y + leaf.1 * s
            var turned = context
            turned.translateBy(x: px, y: py)
            turned.rotate(by: .degrees(i % 2 == 0 ? -35 : 35))
            let shape = oval(rect(-6 * s, -3.5 * s, 6 * s, 3.5 * s))
            fill(turned, shape, i % 2 == 0 ? hex(0x6CC46A) : hex(0x58B65A))
            stroke(turned, shape, 1 * s, hex(0x3F8A44))
        }
    }

    /// A wooden shelf with books, on the right wall.
    private static func drawShelf(_ context: GraphicsContext, _ b: BigSmallEqualBox, _ s: CGFloat) {
        let plank = 0.16 * b.height
        let colors = [hex(0xFF8FB1), hex(0x7FB8FF), hex(0xFFD25E), hex(0x9BE07A), hex(0xB79CFF)]
        var x = b.left + 0.12 * b.width
        var i = 0
        while x < b.right - 0.05 * b.width {
            let bw = (0.11 + 0.03 * CGFloat(i % 3)) * b.width
            let bh = (0.62 + 0.1 * CGFloat((i + 1) % 3)) * b.height
            let book = rect(x, b.bottom - plank - bh, x + bw, b.bottom - plank)
            fill(context, round(book, 2 * s), colors[i % colors.count])
            stroke(context, round(book, 2 * s), 1.1 * s)
            fill(context, Path(rect(x + 0.2 * bw, book.minY + 0.2 * bh, x + 0.8 * bw, book.minY + 0.28 * bh)), Colors.argb(140, 255, 255, 255))
            x += bw + 0.02 * b.width
            i += 1
        }
        let board = rect(b.left, b.bottom - plank, b.right, b.bottom)
        shade(context, round(board, plank / 3), hex(0xFFE2B8), wood, board.minY, board.maxY)
        fill(context, Path(rect(b.left + plank, b.bottom, b.right - plank, b.bottom + 0.5 * plank)), Colors.argb(50, 120, 60, 20))
    }

    private static func drawFloor(_ context: GraphicsContext, _ l: BigSmallEqualLayout, extraBottom: CGFloat) {
        let s = l.scale
        let top = l.floorTop
        let bottom = l.height + extraBottom
        shade(context, Path(rect(0, top, l.width, bottom)), hex(0xF8DDB6), hex(0xF2CC97), top, l.height)
        // Boards: long lines and short joints, each row's joints shifted.
        let boardColor = hex(0xE6BC85)
        var y = top + 14 * s
        var row = 0
        while y < bottom {
            line(context, 0, y, l.width, y, 1.2 * s, boardColor)
            var x = (row % 2 == 0 ? 0.18 : 0.55) * l.width
            while x < l.width {
                line(context, x, y, x, y + 14 * s, 1.2 * s, boardColor)
                x += 0.62 * l.width
            }
            y += 14 * s + CGFloat(row) * 2 * s
            row += 1
        }
        // The round rug.
        let r = l.rug
        var ring = r.rect
        fill(context, oval(ring), hex(0xC5AEF8))
        ring = ring.insetBy(dx: 0.035 * r.width, dy: 0.09 * r.height)
        fill(context, oval(ring), hex(0xD6C6FB))
        ring = ring.insetBy(dx: 0.03 * r.width, dy: 0.08 * r.height)
        context.stroke(
            oval(ring),
            with: .color(hex(0xBFA5F7)),
            style: StrokeStyle(lineWidth: 2 * s, lineCap: .round, lineJoin: .round, dash: [7 * s, 5 * s])
        )
    }

    /// The end of Minik's bed: a lavender blanket with stars on a wooden frame (Minik sits in front of it).
    private static func drawBed(_ context: GraphicsContext, _ b: BigSmallEqualBox, _ s: CGFloat) {
        guard b.width >= 20 * s else { return }
        let o = 1.6 * s
        // The wooden foot board.
        let foot = rect(b.right - 0.16 * b.width, b.top - 0.12 * b.height, b.right, b.bottom)
        fill(context, round(foot, 0.08 * b.width), woodLight)
        stroke(context, round(foot, 0.08 * b.width), o, hex(0xC98A4B))
        // The blanket.
        let blanket = rect(b.left, b.top, b.right - 0.1 * b.width, b.top + 0.72 * b.height)
        shade(context, round(blanket, 0.1 * b.height), hex(0xBFA6FF), hex(0x9F84F2), blanket.minY, blanket.maxY)
        stroke(context, round(blanket, 0.1 * b.height), o, hex(0x7D63D8))
        let starR = 0.09 * b.height
        let stars: [(CGFloat, CGFloat)] = [(0.2, 0.3), (0.55, 0.22), (0.4, 0.58), (0.78, 0.5)]
        for (fx, fy) in stars {
            star(context, b.left + fx * b.width, b.top + fy * b.height, starR, hex(0xD9CCFF), nil)
        }
        // The frame's side rail under the blanket.
        fill(context, Path(rect(b.left, b.top + 0.72 * b.height, b.right - 0.1 * b.width, b.top + 0.86 * b.height)), wood)
    }

    /// A small pink night table with a drawer and a yellow lamp.
    private static func drawNightstand(_ context: GraphicsContext, _ b: BigSmallEqualBox, _ s: CGFloat) {
        let o = 1.5 * s
        let topH = 0.12 * b.height
        // The lamp on it: a base, a stem and a shade, with a soft glow.
        let lampH = 0.95 * b.height
        let cx = b.left + 0.42 * b.width
        let lampBottom = b.top
        fill(context, circle(cx, lampBottom - 0.62 * lampH, 0.55 * lampH), Colors.argb(70, 255, 236, 150))
        fill(context, round(rect(cx - 0.2 * lampH, lampBottom - 0.1 * lampH, cx + 0.2 * lampH, lampBottom), 0.05 * lampH), yellowDark)
        fill(context, Path(rect(cx - 0.035 * lampH, lampBottom - 0.5 * lampH, cx + 0.035 * lampH, lampBottom - 0.08 * lampH)), yellow)
        var shadePath = Path()
        shadePath.move(to: CGPoint(x: cx - 0.18 * lampH, y: lampBottom - 0.86 * lampH))
        shadePath.addLine(to: CGPoint(x: cx + 0.18 * lampH, y: lampBottom - 0.86 * lampH))
        shadePath.addLine(to: CGPoint(x: cx + 0.34 * lampH, y: lampBottom - 0.48 * lampH))
        shadePath.addLine(to: CGPoint(x: cx - 0.34 * lampH, y: lampBottom - 0.48 * lampH))
        shadePath.closeSubpath()
        shade(context, shadePath, yellowLight, yellow, lampBottom - 0.86 * lampH, lampBottom - 0.48 * lampH)
        stroke(context, shadePath, o, hex(0xD9931A))
        // The table.
        shade(context, Path(b.rect), hex(0xFBE3F1), hex(0xF3C9E1), b.top, b.bottom)
        let tableTop = rect(b.left - 0.05 * b.width, b.top, b.right, b.top + topH)
        fill(context, round(tableTop, topH / 2), hex(0xFFEFF7))
        stroke(context, round(tableTop, topH / 2), o, hex(0xD59ABE))
        let drawer = rect(b.left + 0.12 * b.width, b.top + 0.24 * b.height, b.right - 0.05 * b.width, b.top + 0.56 * b.height)
        stroke(context, round(drawer, 3 * s), o, hex(0xD59ABE))
        fill(context, circle(drawer.midX, drawer.midY, 0.06 * b.width), hex(0xD59ABE))
    }

    // MARK: - The exercise

    /// A big white square with a purple frame and a soft shadow.
    static func drawSquare(_ context: GraphicsContext, _ b: BigSmallEqualBox, _ s: CGFloat) {
        let r = 0.16 * b.width
        fill(context, round(rect(b.left, b.top + 4 * s, b.right, b.bottom + 4 * s), r), Colors.argb(45, 90, 60, 170))
        fill(context, round(b.rect, r), .white)
        context.stroke(round(b.rect.insetBy(dx: 1.5 * s, dy: 1.5 * s), r), with: .color(hex(0x9A85F4)), lineWidth: 3 * s)
    }

    /// The small square between the big ones: dashed and empty, brighter while a sign is over it, or glowing green.
    static func drawSlot(_ context: GraphicsContext, _ b: BigSmallEqualBox, _ s: CGFloat, state: SlotState, glow: CGFloat) {
        let r = 0.22 * b.width
        if state == .right {
            // A soft green glow around a solid green frame.
            for i in stride(from: 4, through: 1, by: -1) {
                let grow = CGFloat(i) * 2.6 * s
                let alpha = min(max(Int(glow * CGFloat(70 - 14 * i)), 0), 255)
                fill(context, round(b.rect.insetBy(dx: -grow, dy: -grow), r + grow), Colors.argb(alpha, 61, 186, 78))
            }
            fill(context, round(b.rect, r), hex(0xEFFFF0))
            context.stroke(round(b.rect.insetBy(dx: 2 * s, dy: 2 * s), r), with: .color(green), lineWidth: 4 * s)
            return
        }
        fill(context, round(b.rect, r), state == .hover ? hex(0xE6DBFF) : hex(0xF7F3FF))
        let width = (state == .hover ? 3.6 : 3) * s
        context.stroke(
            round(b.rect.insetBy(dx: width / 2, dy: width / 2), r),
            with: .color(purple),
            style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: [0.13 * b.width, 0.08 * b.width])
        )
    }

    /// The height of a "0" of Fredoka Bold at 100 points: the numbers' ink is sized from it.
    private static let zeroInk: CGFloat = {
        let ink = ToyStoreGlyphs("0", font: ToyStoreFonts.bold(100)).bounds
        return ink.isNull || ink.height <= 0 ? 70 : ink.height
    }()

    /// A number centred on its ink in `b`, `inkHeight` tall (the same size in both squares).
    static func drawNumber(_ context: GraphicsContext, _ value: Int, _ b: BigSmallEqualBox, inkHeight: CGFloat) {
        let glyphs = ToyStoreGlyphs(String(value), font: ToyStoreFonts.bold(100))
        let ink = glyphs.bounds
        guard !ink.isNull, ink.width > 0, ink.height > 0, inkHeight > 0 else { return }
        let k = inkHeight / zeroInk
        let transform = CGAffineTransform(translationX: b.centerX - ink.midX * k, y: b.centerY - ink.midY * k)
            .scaledBy(x: k, y: k)
        fill(context, Path(glyphs.path).applying(transform), navy)
    }

    /// The digit height that fits both numbers in squares of `inner` size.
    static func numberInkHeight(_ left: Int, _ right: Int, inner: BigSmallEqualBox) -> CGFloat {
        var widest: CGFloat = 1
        for value in [left, right] {
            let ink = ToyStoreGlyphs(String(value), font: ToyStoreFonts.bold(100)).bounds
            if !ink.isNull { widest = max(widest, ink.width) }
        }
        // Wide numbers (20) fit the width; one digit takes 60% of the height.
        let byWidth = 0.86 * inner.width * zeroInk / widest
        return min(0.62 * inner.height, byWidth)
    }

    // MARK: - The sign buttons

    /// A sign button: an ivory face in a golden frame with a lip below, and the sign in purple.
    static func drawSignButton(_ context: GraphicsContext, _ b: CGRect, sign: BigSmallEqualSign, pressed: Bool) {
        let w = b.width
        let lip = 0.07 * w
        let r = 0.24 * w
        let lift = pressed ? 0.6 * lip : 0
        fill(context, round(rect(b.minX, b.minY + lip, b.maxX, b.maxY), r), hex(0xE39A12))
        let face = rect(b.minX, b.minY + lift, b.maxX, b.maxY - lip + lift)
        shade(context, round(face, r), hex(0xFFD54F), hex(0xF5B126), face.minY, face.maxY)
        let frame = 0.085 * w
        let inner = face.insetBy(dx: frame, dy: frame)
        shade(context, round(inner, r - frame), hex(0xFFFDF5), hex(0xFFF3D6), inner.minY, inner.maxY)
        drawSignGlyph(context, sign: sign, in: inner, color: signInk)
    }

    /// The sign itself, drawn as strokes (never as text, so a right-to-left language cannot mirror "<" into ">"):
    /// `b` is the face it sits on.
    static func drawSignGlyph(_ context: GraphicsContext, sign: BigSmallEqualSign, in b: CGRect, color: Color) {
        let u = min(b.width, b.height)
        let cx = b.midX
        let cy = b.midY
        let width = 0.15 * u
        switch sign {
        case .less:
            var path = Path()
            path.move(to: CGPoint(x: cx + 0.2 * u, y: cy - 0.25 * u))
            path.addLine(to: CGPoint(x: cx - 0.2 * u, y: cy))
            path.addLine(to: CGPoint(x: cx + 0.2 * u, y: cy + 0.25 * u))
            stroke(context, path, width, color)
        case .greater:
            var path = Path()
            path.move(to: CGPoint(x: cx - 0.2 * u, y: cy - 0.25 * u))
            path.addLine(to: CGPoint(x: cx + 0.2 * u, y: cy))
            path.addLine(to: CGPoint(x: cx - 0.2 * u, y: cy + 0.25 * u))
            stroke(context, path, width, color)
        case .equal:
            line(context, cx - 0.22 * u, cy - 0.12 * u, cx + 0.22 * u, cy - 0.12 * u, width, color)
            line(context, cx - 0.22 * u, cy + 0.12 * u, cx + 0.22 * u, cy + 0.12 * u, width, color)
        }
    }

    // MARK: - The school things

    /// `thing` drawn to fill `b` (whose shape is the thing's aspect).
    static func drawThing(_ context: GraphicsContext, _ thing: BigSmallEqualThing, in b: CGRect) {
        let o = min(max(0.075 * min(b.width, b.height), 0.9), 2.6)
        switch thing {
        case .pencil: drawPencil(context, b, o)
        case .eraser: drawEraser(context, b, o)
        case .sharpener: drawSharpener(context, b, o)
        case .notebook: drawNotebook(context, b, o)
        case .book: drawBook(context, b, o)
        case .ruler: drawRuler(context, b, o)
        case .marker: drawMarker(context, b, o)
        case .pencilCase: drawPencilCase(context, b, o)
        case .lunchBox: drawLunchBox(context, b, o)
        case .waterBottle: drawBottle(context, b, o)
        }
    }

    private static func drawPencil(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let x0 = b.minX + o / 2
        let x1 = b.maxX - o / 2
        let w = x1 - x0
        let y0 = b.minY + o / 2
        let h = b.maxY - o / 2 - y0
        let cx = (x0 + x1) / 2
        let ferruleTop = y0 + 0.14 * h
        let bodyTop = y0 + 0.23 * h
        let bodyBottom = y0 + 0.75 * h
        let tip = y0 + h
        // The pink eraser, rounded on top.
        var eraser = Path()
        eraser.move(to: CGPoint(x: x0, y: ferruleTop + 0.02 * h))
        eraser.addLine(to: CGPoint(x: x0, y: y0 + 0.4 * w))
        eraser.addQuadCurve(to: CGPoint(x: cx, y: y0), control: CGPoint(x: x0, y: y0))
        eraser.addQuadCurve(to: CGPoint(x: x1, y: y0 + 0.4 * w), control: CGPoint(x: x1, y: y0))
        eraser.addLine(to: CGPoint(x: x1, y: ferruleTop + 0.02 * h))
        eraser.closeSubpath()
        fill(context, eraser, hex(0xFF8FB1))
        // The metal band.
        fill(context, Path(rect(x0, ferruleTop, x1, bodyTop)), hex(0xCDD3DF))
        line(context, x0, ferruleTop + 0.03 * h, x1, ferruleTop + 0.03 * h, 0.6 * o, hex(0x97A0B4))
        line(context, x0, bodyTop - 0.03 * h, x1, bodyTop - 0.03 * h, 0.6 * o, hex(0x97A0B4))
        // The yellow body with a light and a dark side.
        fill(context, Path(rect(x0, bodyTop, x1, bodyBottom)), yellow)
        fill(context, Path(rect(x0 + 0.1 * w, bodyTop, x0 + 0.36 * w, bodyBottom)), yellowLight)
        fill(context, Path(rect(x0 + 0.68 * w, bodyTop, x1, bodyBottom)), hex(0xF2AE1F))
        // The sharpened wood and the lead.
        var woodPath = Path()
        woodPath.move(to: CGPoint(x: x0, y: bodyBottom))
        woodPath.addLine(to: CGPoint(x: x1, y: bodyBottom))
        woodPath.addLine(to: CGPoint(x: cx, y: tip))
        woodPath.closeSubpath()
        fill(context, woodPath, hex(0xF7D9AA))
        let leadTop = bodyBottom + 0.62 * (tip - bodyBottom)
        let half = 0.5 * w * (1 - 0.62)
        var lead = Path()
        lead.move(to: CGPoint(x: cx - half, y: leadTop))
        lead.addLine(to: CGPoint(x: cx + half, y: leadTop))
        lead.addLine(to: CGPoint(x: cx, y: tip))
        lead.closeSubpath()
        fill(context, lead, hex(0x4A4458))
        // Outline: the whole pencil, and the lines between its parts.
        var shape = Path()
        shape.move(to: CGPoint(x: x0, y: y0 + 0.4 * w))
        shape.addQuadCurve(to: CGPoint(x: cx, y: y0), control: CGPoint(x: x0, y: y0))
        shape.addQuadCurve(to: CGPoint(x: x1, y: y0 + 0.4 * w), control: CGPoint(x: x1, y: y0))
        shape.addLine(to: CGPoint(x: x1, y: bodyBottom))
        shape.addLine(to: CGPoint(x: cx, y: tip))
        shape.addLine(to: CGPoint(x: x0, y: bodyBottom))
        shape.closeSubpath()
        stroke(context, shape, o)
        line(context, x0, ferruleTop, x1, ferruleTop, o)
        line(context, x0, bodyTop, x1, bodyTop, o)
        line(context, x0, bodyBottom, x1, bodyBottom, o)
    }

    private static func drawMarker(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let x0 = b.minX + o / 2
        let x1 = b.maxX - o / 2
        let w = x1 - x0
        let y0 = b.minY + o / 2
        let y1 = b.maxY - o / 2
        let h = y1 - y0
        let capBottom = y0 + 0.36 * h
        let cap = hex(0x4C8DF5)
        let capDark = hex(0x2F6FD9)
        // The body: white with a blue band, rounded at the bottom.
        fill(context, round(rect(x0, capBottom - 0.04 * h, x1, y1), 0.3 * w), hex(0xF7F8FD))
        fill(context, Path(rect(x0 + 0.68 * w, capBottom, x1 - 0.06 * w, y1 - 0.18 * w)), hex(0xE2E6F2))
        fill(context, Path(rect(x0, y0 + 0.56 * h, x1, y0 + 0.7 * h)), cap)
        fill(context, round(rect(x0, y1 - 0.1 * h, x1, y1), 0.3 * w), cap)
        // The cap, with its clip on the side.
        fill(context, round(rect(x0, y0, x1, capBottom), 0.42 * w), cap)
        fill(context, Path(rect(x0, capBottom - 0.06 * h, x1, capBottom)), capDark)
        fill(context, Path(rect(x0 + 0.16 * w, y0 + 0.08 * h, x0 + 0.32 * w, capBottom - 0.1 * h)), hex(0x8DB8FF))
        // Outline.
        stroke(context, round(rect(x0, y0, x1, capBottom), 0.42 * w), o)
        var body = Path()
        body.move(to: CGPoint(x: x0, y: capBottom))
        body.addLine(to: CGPoint(x: x0, y: y1 - 0.3 * w))
        body.addQuadCurve(to: CGPoint(x: x0 + 0.3 * w, y: y1), control: CGPoint(x: x0, y: y1))
        body.addLine(to: CGPoint(x: x1 - 0.3 * w, y: y1))
        body.addQuadCurve(to: CGPoint(x: x1, y: y1 - 0.3 * w), control: CGPoint(x: x1, y: y1))
        body.addLine(to: CGPoint(x: x1, y: capBottom))
        stroke(context, body, o)
    }

    private static func drawRuler(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let r0 = b.insetBy(dx: o / 2, dy: o / 2)
        let w = r0.width
        let h = r0.height
        let r = 0.16 * w
        fill(context, round(r0, r), hex(0xFFE38C))
        fill(context, Path(rect(r0.maxX - 0.26 * w, r0.minY + r, r0.maxX - 0.06 * w, r0.maxY - r)), hex(0xF6C85A))
        // The marks along the left edge, long and short in turns.
        let marks = 11
        for i in 1..<marks {
            let y = r0.minY + CGFloat(i) * h / CGFloat(marks)
            let length = i % 2 == 0 ? 0.46 * w : 0.26 * w
            line(context, r0.minX, y, r0.minX + length, y, 0.55 * o)
        }
        stroke(context, round(r0, r), o)
    }

    private static func drawEraser(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let r0 = b.insetBy(dx: o / 2, dy: o / 2)
        let w = r0.width
        let h = r0.height
        let r = 0.22 * h
        fill(context, round(r0, r), hex(0xFF9DB9))
        fill(context, Path(rect(r0.minX + 0.08 * w, r0.minY + 0.14 * h, r0.minX + 0.38 * w, r0.minY + 0.3 * h)), hex(0xFFC2D4))
        // The blue paper sleeve with a white stripe.
        let sleeve = r0.minX + 0.42 * w
        var sleeveContext = context
        sleeveContext.clip(to: Path(rect(sleeve, r0.minY - o, r0.maxX + o, r0.maxY + o)))
        fill(sleeveContext, round(r0, r), hex(0x58A6F2))
        fill(sleeveContext, Path(rect(sleeve + 0.18 * w, r0.minY, sleeve + 0.3 * w, r0.maxY)), .white)
        stroke(context, round(r0, r), o)
        line(context, sleeve, r0.minY, sleeve, r0.maxY, o)
    }

    private static func drawSharpener(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let x0 = b.minX + o / 2
        let x1 = b.maxX - o / 2
        let y0 = b.minY + o / 2
        let y1 = b.maxY - o / 2
        let w = x1 - x0
        let h = y1 - y0
        // The purple body, a little narrower at the top (a sharpener's wedge), with a light edge.
        let r = 0.12 * w
        var body = Path()
        body.move(to: CGPoint(x: x0 + 0.1 * w + r, y: y0))
        body.addLine(to: CGPoint(x: x1 - 0.1 * w - r, y: y0))
        body.addQuadCurve(to: CGPoint(x: x1 - 0.08 * w, y: y0 + r), control: CGPoint(x: x1 - 0.1 * w, y: y0))
        body.addLine(to: CGPoint(x: x1, y: y1 - r))
        body.addQuadCurve(to: CGPoint(x: x1 - r, y: y1), control: CGPoint(x: x1, y: y1))
        body.addLine(to: CGPoint(x: x0 + r, y: y1))
        body.addQuadCurve(to: CGPoint(x: x0, y: y1 - r), control: CGPoint(x: x0, y: y1))
        body.addLine(to: CGPoint(x: x0 + 0.08 * w, y: y0 + r))
        body.addQuadCurve(to: CGPoint(x: x0 + 0.1 * w + r, y: y0), control: CGPoint(x: x0 + 0.1 * w, y: y0))
        body.closeSubpath()
        shade(context, body, hex(0xA08EFA), hex(0x7E6AEE), y0, y1)
        fill(context, Path(rect(x0 + 0.14 * w, y0 + 0.14 * h, x0 + 0.22 * w, y1 - 0.12 * h)), hex(0xB9ABFF))
        stroke(context, body, o)
        // The hole for the pencil: a dark cone seen from the front.
        let hx = x0 + 0.52 * w
        let hy = y0 + 0.6 * h
        let hr = 0.25 * min(w, h)
        fill(context, circle(hx, hy, hr), hex(0x4A3BB0))
        fill(context, circle(hx, hy, 0.45 * hr), outline)
        stroke(context, circle(hx, hy, hr), o)
        // The silver blade across the top of the hole, held by a screw at its end.
        let blade = rect(x0 + 0.16 * w, hy - 1.35 * hr, x1 - 0.12 * w, hy - 0.45 * hr)
        shade(context, round(blade, 0.05 * w), hex(0xF1F4FA), hex(0xB8C0D2), blade.minY, blade.maxY)
        stroke(context, round(blade, 0.05 * w), 0.9 * o)
        let edgeY = blade.maxY - 0.25 * blade.height
        line(context, blade.minX + 0.06 * w, edgeY, blade.maxX - 0.22 * w, edgeY, 0.6 * o, hex(0x8E97AC))
        let sx = blade.maxX - 0.11 * w
        let sy = blade.midY
        fill(context, circle(sx, sy, 0.075 * w), hex(0x9BA4B8))
        stroke(context, circle(sx, sy, 0.075 * w), 0.6 * o)
        line(context, sx - 0.045 * w, sy, sx + 0.045 * w, sy, 0.6 * o)
    }

    private static func drawNotebook(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let x0 = b.minX + o / 2
        let x1 = b.maxX - o / 2
        let y0 = b.minY + o / 2
        let y1 = b.maxY - o / 2
        let w = x1 - x0
        let h = y1 - y0
        let cover = rect(x0 + 0.1 * w, y0, x1, y1)
        fill(context, round(cover, 0.08 * w), hex(0x4CC38A))
        fill(context, Path(rect(x1 - 0.18 * w, y0 + 0.06 * h, x1 - 0.1 * w, y1 - 0.06 * h)), hex(0x7FDCAE))
        stroke(context, round(cover, 0.08 * w), o)
        // The white label.
        let label = rect(x0 + 0.34 * w, y0 + 0.18 * h, x1 - 0.14 * w, y0 + 0.4 * h)
        fill(context, round(label, 0.05 * w), .white)
        stroke(context, round(label, 0.05 * w), 0.7 * o)
        line(context, label.minX + 0.15 * label.width, label.midY, label.maxX - 0.15 * label.width, label.midY, 0.6 * o, hex(0x9AA3B5))
        // The spiral down the left edge.
        let rings = 6
        for i in 0..<rings {
            let cy = y0 + (CGFloat(i) + 0.5) * h / CGFloat(rings)
            stroke(context, round(rect(x0, cy - 0.035 * h, x0 + 0.24 * w, cy + 0.035 * h), 0.035 * h), 0.9 * o)
        }
    }

    private static func drawBook(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let x0 = b.minX + o / 2
        let x1 = b.maxX - o / 2
        let y0 = b.minY + o / 2
        let y1 = b.maxY - o / 2
        let w = x1 - x0
        let h = y1 - y0
        // The pages, seen at the right and the bottom.
        let pages = rect(x0 + 0.12 * w, y0 + 0.05 * h, x1, y1)
        fill(context, round(pages, 0.05 * w), hex(0xFFF4DC))
        stroke(context, round(pages, 0.05 * w), o)
        // The cover and its spine.
        let cover = rect(x0, y0, x1 - 0.08 * w, y1 - 0.06 * h)
        fill(context, round(cover, 0.06 * w), hex(0xF0627C))
        fill(context, Path(rect(x0 + 0.04 * w, y0 + 0.02 * h, x0 + 0.2 * w, y1 - 0.08 * h)), hex(0xD4475F))
        stroke(context, round(cover, 0.06 * w), o)
        line(context, x0 + 0.2 * w, y0, x0 + 0.2 * w, y1 - 0.06 * h, o)
        star(context, x0 + 0.56 * w, y0 + 0.42 * h, 0.2 * w, hex(0xFFD54F), hex(0xE39A12))
    }

    private static func drawPencilCase(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let r0 = rect(b.minX + o / 2, b.minY + o / 2 + 0.06 * b.height, b.maxX - o / 2, b.maxY - o / 2)
        let w = r0.width
        let h = r0.height
        let r = 0.4 * h
        shade(context, round(r0, r), hex(0xFFA6C9), hex(0xF57AAA), r0.minY, r0.maxY)
        stroke(context, round(r0, r), o)
        // The zip along the top, with its yellow pull.
        let zy = r0.minY + 0.3 * h
        line(context, r0.minX + 0.14 * w, zy, r0.maxX - 0.14 * w, zy, 0.8 * o)
        var x = r0.minX + 0.16 * w
        while x < r0.maxX - 0.15 * w {
            line(context, x, zy - 0.06 * h, x, zy + 0.06 * h, 0.5 * o)
            x += 0.045 * w
        }
        let px = r0.maxX - 0.2 * w
        let pull = rect(px - 0.035 * w, zy, px + 0.035 * w, zy + 0.34 * h)
        fill(context, round(pull, 0.03 * w), yellow)
        stroke(context, round(pull, 0.03 * w), 0.7 * o)
        star(context, b.minX + 0.36 * b.width, b.minY + 0.66 * b.height, 0.2 * b.height, hex(0xFFE066), hex(0xE39A12))
    }

    private static func drawLunchBox(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let x0 = b.minX + o / 2
        let x1 = b.maxX - o / 2
        let y0 = b.minY + o / 2
        let y1 = b.maxY - o / 2
        let w = x1 - x0
        let h = y1 - y0
        // The handle: a yellow arch with an outline.
        var handle = Path()
        handle.move(to: CGPoint(x: x0 + 0.28 * w, y: y0 + 0.3 * h))
        handle.addLine(to: CGPoint(x: x0 + 0.28 * w, y: y0 + 0.12 * h))
        handle.addQuadCurve(to: CGPoint(x: x0 + 0.4 * w, y: y0 + 0.02 * h), control: CGPoint(x: x0 + 0.28 * w, y: y0 + 0.02 * h))
        handle.addLine(to: CGPoint(x: x0 + 0.6 * w, y: y0 + 0.02 * h))
        handle.addQuadCurve(to: CGPoint(x: x0 + 0.72 * w, y: y0 + 0.12 * h), control: CGPoint(x: x0 + 0.72 * w, y: y0 + 0.02 * h))
        handle.addLine(to: CGPoint(x: x0 + 0.72 * w, y: y0 + 0.3 * h))
        stroke(context, handle, 0.12 * h + 2 * o)
        stroke(context, handle, 0.12 * h, yellow)
        // The box and its lid.
        let box = rect(x0, y0 + 0.24 * h, x1, y1)
        shade(context, round(box, 0.12 * w), hex(0x5CC8F7), hex(0x2FA2E6), box.minY, box.maxY)
        stroke(context, round(box, 0.12 * w), o)
        line(context, x0, y0 + 0.47 * h, x1, y0 + 0.47 * h, o)
        let latch = rect(x0 + 0.42 * w, y0 + 0.4 * h, x0 + 0.58 * w, y0 + 0.55 * h)
        fill(context, round(latch, 0.03 * w), yellow)
        stroke(context, round(latch, 0.03 * w), 0.8 * o)
        star(context, x0 + 0.5 * w, y0 + 0.75 * h, 0.15 * h, hex(0xFFE066), hex(0xE39A12))
    }

    private static func drawBottle(_ context: GraphicsContext, _ b: CGRect, _ o: CGFloat) {
        let x0 = b.minX + o / 2
        let x1 = b.maxX - o / 2
        let y0 = b.minY + o / 2
        let y1 = b.maxY - o / 2
        let w = x1 - x0
        let h = y1 - y0
        // Neck and cap.
        let neck = rect(x0 + 0.26 * w, y0 + 0.12 * h, x1 - 0.26 * w, y0 + 0.25 * h)
        fill(context, Path(neck), hex(0xC9B8F5))
        stroke(context, Path(neck), o)
        let cap = rect(x0 + 0.16 * w, y0, x1 - 0.16 * w, y0 + 0.16 * h)
        fill(context, round(cap, 0.12 * w), hex(0x7E57C2))
        stroke(context, round(cap, 0.12 * w), o)
        // The body, with water in it.
        let body = rect(x0, y0 + 0.22 * h, x1, y1)
        let r = 0.32 * w
        fill(context, round(body, r), hex(0xD9CCFA))
        var water = context
        water.clip(to: round(body, r))
        fill(water, Path(rect(x0, y0 + 0.48 * h, x1, y1)), hex(0xA98DEB))
        fill(water, round(rect(x0 + 0.14 * w, y0 + 0.3 * h, x0 + 0.26 * w, y1 - 0.1 * h), 0.06 * w), Colors.argb(170, 255, 255, 255))
        stroke(context, round(body, r), o)
        star(context, x0 + 0.56 * w, y0 + 0.66 * h, 0.24 * w, hex(0xFFE066), hex(0xE39A12))
    }

    /// Two books lying on the rug, a blue one under a purple spiral notebook (decoration).
    static func drawBookStack(_ context: GraphicsContext, in b: CGRect) {
        let o = min(max(0.06 * b.height, 0.9), 2)
        let h = b.height
        let w = b.width
        // The blue book at the bottom: its cover and the cream edge of its pages.
        let book = rect(b.minX, b.minY + 0.52 * h, b.maxX, b.maxY)
        fill(context, round(book, 0.08 * h), hex(0x58A6F2))
        fill(context, Path(rect(b.minX + 0.06 * w, b.minY + 0.64 * h, b.maxX - 0.04 * w, b.minY + 0.86 * h)), hex(0xFFF4DC))
        stroke(context, round(book, 0.08 * h), o)
        // The notebook on it, a little shorter and shifted, with its spiral along the front.
        let notebook = rect(b.minX + 0.08 * w, b.minY, b.maxX - 0.06 * w, b.minY + 0.52 * h)
        fill(context, round(notebook, 0.08 * h), hex(0xA68CF4))
        fill(context, Path(rect(notebook.minX + 0.06 * w, notebook.minY + 0.1 * h, notebook.maxX - 0.06 * w, notebook.minY + 0.2 * h)), hex(0xC7B6FB))
        stroke(context, round(notebook, 0.08 * h), o)
        let rings = 7
        for i in 0..<rings {
            let x = notebook.minX + (CGFloat(i) + 0.5) * notebook.width / CGFloat(rings)
            stroke(context, circle(x, notebook.maxY - 0.02 * h, 0.07 * h), 0.8 * o)
        }
    }

    /// Minik's school bag: blue, with a yellow pocket and a star, and its straps.
    static func drawBackpack(_ context: GraphicsContext, _ b: BigSmallEqualBox, _ s: CGFloat) {
        let o = 1.8 * s
        let w = b.width
        let h = b.height
        // The top handle and the side straps, behind the bag.
        var handle = Path()
        ellipseArc(rect(b.left + 0.36 * w, b.top, b.right - 0.36 * w, b.top + 0.22 * h), start: 180, sweep: 180, into: &handle, moveFirst: true)
        stroke(context, handle, 0.06 * w + 2 * o)
        stroke(context, handle, 0.06 * w, hex(0x2C5FB8))
        for x in [b.left + 0.03 * w, b.right - 0.13 * w] {
            let strap = rect(x, b.top + 0.3 * h, x + 0.1 * w, b.bottom - 0.1 * h)
            fill(context, round(strap, 0.05 * w), hex(0x2C5FB8))
            stroke(context, round(strap, 0.05 * w), o)
        }
        // The body, rounded at the top.
        let left = b.left + 0.09 * w
        let right = b.right - 0.09 * w
        let top = b.top + 0.1 * h
        let r = 0.36 * (right - left)
        var body = Path()
        body.move(to: CGPoint(x: left, y: b.bottom - 0.08 * h))
        body.addLine(to: CGPoint(x: left, y: top + r))
        body.addQuadCurve(to: CGPoint(x: left + r, y: top), control: CGPoint(x: left, y: top))
        body.addLine(to: CGPoint(x: right - r, y: top))
        body.addQuadCurve(to: CGPoint(x: right, y: top + r), control: CGPoint(x: right, y: top))
        body.addLine(to: CGPoint(x: right, y: b.bottom - 0.08 * h))
        body.addQuadCurve(to: CGPoint(x: right - 0.08 * h, y: b.bottom), control: CGPoint(x: right, y: b.bottom))
        body.addLine(to: CGPoint(x: left + 0.08 * h, y: b.bottom))
        body.addQuadCurve(to: CGPoint(x: left, y: b.bottom - 0.08 * h), control: CGPoint(x: left, y: b.bottom))
        body.closeSubpath()
        shade(context, body, hex(0x4E8BEE), hex(0x2F68D0), top, b.bottom)
        stroke(context, body, o)
        // The flap's seam and the yellow pocket with its zip and a star.
        var seam = Path()
        ellipseArc(rect(left + 0.06 * w, top + 0.06 * h, right - 0.06 * w, top + 0.5 * h), start: 200, sweep: 140, into: &seam, moveFirst: true)
        stroke(context, seam, 0.7 * o, hex(0x2253AE))
        let pocket = rect(left + 0.08 * w, b.top + 0.5 * h, right - 0.08 * w, b.bottom - 0.08 * h)
        shade(context, round(pocket, 0.1 * w), yellowLight, yellow, pocket.minY, pocket.maxY)
        stroke(context, round(pocket, 0.1 * w), o)
        let zipY = pocket.minY + 0.14 * pocket.height
        line(context, pocket.minX + 0.08 * w, zipY, pocket.maxX - 0.08 * w, zipY, 0.7 * o, hex(0xD9931A))
        star(context, pocket.midX, pocket.minY + 0.6 * pocket.height, 0.3 * pocket.height, hex(0xFFF3B0), hex(0x2F68D0))
    }

    // MARK: - The sparkles and the star pill

    /// Stars that burst around the middle square for 0.7 s (BseSceneView.sparkle): 8 stars, 25 ms apart.
    static let sparkleSeconds: Double = 0.7

    static func drawSparkles(_ context: GraphicsContext, slot: BigSmallEqualBox, elapsed: Double) {
        let radius = 0.85 * slot.width
        for i in 0..<8 {
            let start = Double(i) * 0.025
            let local = elapsed - start
            guard local >= 0, local <= sparkleSeconds else { continue }
            let t = CGFloat(local / sparkleSeconds)
            let angle = 2 * Double.pi * Double(i) / 8
            let x = slot.centerX + radius * CGFloat(cos(angle))
            let y = slot.centerY + radius * CGFloat(sin(angle))
            let alpha = Int(255 * (1 - t))
            star(
                context, x, y - 8 * t, 0.16 * slot.width * (0.6 + t),
                Colors.argb(alpha, 255, 214, 64), alpha > 0 ? Colors.argb(alpha, 240, 168, 24) : nil
            )
        }
    }

    /// BseStarPillView: one star per right answer of the level, out of 8; `popIndex`'s star at `popScale`.
    /// In Hebrew and Arabic the stars fill from the right (Android draws them from the left in every language).
    static func drawStarPill(_ context: GraphicsContext, size: CGSize, stars: Int, popIndex: Int?, popScale: CGFloat, rtl: Bool = false) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let lineWidth = 0.07 * h
        let frame = CGRect(x: lineWidth / 2, y: lineWidth / 2, width: w - lineWidth, height: h - lineWidth)
        context.fill(round(frame, h / 2), with: .color(hex(0xF3EFFF)))
        context.stroke(round(frame, h / 2), with: .color(hex(0xA592F5)), lineWidth: lineWidth)
        let count = BigSmallEqualRules.correctPerLevel
        let starSize = 0.66 * h
        let gap = (w - 0.35 * h * 2 - CGFloat(count) * starSize) / CGFloat(max(count - 1, 1))
        for i in 0..<count {
            let scale = i == popIndex ? popScale : 1
            let side = starSize * scale
            guard side > 0 else { continue }
            let place = rtl ? count - 1 - i : i
            let cx = 0.35 * h + starSize / 2 + CGFloat(place) * (starSize + gap)
            let box = CGRect(x: cx - side / 2, y: h / 2 - side / 2, width: side, height: side)
            let shape = ToyStorePainter.softStar(in: box)
            let strokeWidth = 1.2 * side / 24
            if i < stars {
                context.fill(shape.star, with: .color(hex(0xFFC83A)))
                context.stroke(shape.star, with: .color(hex(0xF2A516)), style: StrokeStyle(lineWidth: strokeWidth, lineJoin: .round))
                context.fill(shape.highlight, with: .color(hex(0xFFE680)))
            } else {
                // The empty star: the same drawable tinted #D6D1EA (SRC_IN), outline and highlight alike.
                let empty = hex(0xD6D1EA)
                context.fill(shape.star, with: .color(empty))
                context.stroke(shape.star, with: .color(empty), style: StrokeStyle(lineWidth: strokeWidth, lineJoin: .round))
            }
        }
    }

    // MARK: - The menu card

    /// The menu card's picture (Android BigSmallEqualCardArt, 640 x 560): Minik's lavender wall with "3 < 5"
    /// in pencils, and the three signs.
    static func drawCard(_ context: GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        var c = context
        c.clip(to: round(CGRect(origin: .zero, size: size), 0.09 * min(w, h)))
        let s = w / 320
        shade(c, Path(CGRect(origin: .zero, size: size)), hex(0xF3ECFF), hex(0xE1D2FF), 0, h)
        shade(c, Path(rect(0, 0.86 * h, w, h)), hex(0xF8DDB6), hex(0xF2CC97), 0.86 * h, h)
        // Two squares with pencils (3 and 5) and "<" between them.
        let sq = 0.36 * w
        let top = 0.1 * h
        let left = BigSmallEqualBox(0.05 * w, top, 0.05 * w + sq, top + sq)
        let right = BigSmallEqualBox(w - 0.05 * w - sq, top, w - 0.05 * w, top + sq)
        drawSquare(c, left, s)
        drawSquare(c, right, s)
        let pad = 0.1 * sq
        let things = BigSmallEqualGrid.layout(
            left: 3,
            right: 5,
            aspect: BigSmallEqualThing.pencil.aspect,
            leftInner: BigSmallEqualBox(left.left + pad, left.top + pad, left.right - pad, left.bottom - pad),
            rightInner: BigSmallEqualBox(right.left + pad, right.top + pad, right.right - pad, right.bottom - pad)
        )
        for box in things.left + things.right {
            drawThing(c, .pencil, in: box.rect)
        }
        let slot = 0.2 * w
        let slotBox = BigSmallEqualBox((w - slot) / 2, left.centerY - slot / 2, (w + slot) / 2, left.centerY + slot / 2)
        drawSlot(c, slotBox, s, state: .right, glow: 1)
        drawSignGlyph(c, sign: .less, in: slotBox.rect, color: signInk)
        // The three sign buttons below.
        let bw = 0.2 * w
        let gap = 0.07 * w
        let bx = (w - 3 * bw - 2 * gap) / 2
        let by = top + sq + 0.07 * h
        for (i, sign) in BigSmallEqualSign.allCases.enumerated() {
            let x = bx + CGFloat(i) * (bw + gap)
            drawSignButton(c, CGRect(x: x, y: by, width: bw, height: bw), sign: sign, pressed: false)
        }
    }
}

/// The menu card's picture as a view (Android BigSmallEqualCardArt): 640 x 560.
struct BigSmallEqualCardArt: View {
    static let aspectRatio: CGFloat = 640.0 / 560.0

    var body: some View {
        Canvas { context, size in
            BigSmallEqualPainter.drawCard(context, size: size)
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
