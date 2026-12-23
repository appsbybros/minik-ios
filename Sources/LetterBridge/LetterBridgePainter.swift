import CoreText
import SwiftUI
import UIKit

/// The Letter Bridge scenery, drawn in code so it fits every phone and tablet: grassy cliffs, a stone arch
/// bridge with the empty slots, the river with rocks, the yellow star flag, the arrows from the pictures and
/// Minik on the left cliff. Android letterbridge/BridgeScene.kt (BridgePainter), the same shapes, sizes
/// (in slot units) and colours, drawn into a SwiftUI Canvas. Android strokes with round caps and joins.
enum LetterBridgePainter {
    static let purple = MinikPretty.color(0x7B61E8)
    static let letterInk = MinikPretty.color(0x4A2FBF)
    private static let stone = MinikPretty.color(0xF2D3A4)
    private static let stoneWall = MinikPretty.color(0xE8C28D)
    private static let stoneLine = MinikPretty.color(0xC4945D)
    private static let stoneDark = MinikPretty.color(0xA87A48)
    private static let grass = MinikPretty.color(0x74C043)
    private static let grassLight = MinikPretty.color(0xA4DE5E)
    private static let grassDark = MinikPretty.color(0x4E9E2C)
    private static let rock = MinikPretty.color(0xDD9A5C)
    private static let rockDark = MinikPretty.color(0xB46F37)
    private static let rockLine = MinikPretty.color(0x9A5A2A)
    private static let waterTop = MinikPretty.color(0x8EDCFA)
    private static let waterBottom = MinikPretty.color(0x3AA4E4)
    static let flagYellow = MinikPretty.color(0xFFD43B)
    static let flagEdge = MinikPretty.color(0xE5A812)
    private static let pole = MinikPretty.color(0xE9AA28)
    private static let arrowPurple = MinikPretty.color(0x8A6CF0)

    /// How much higher the middle of the bridge is than its ends, in slots (LetterBridgeGeometry's lift).
    static let arc: CGFloat = 0.14

    /// Everything the scene needs, in points (Android BridgePainter.Scene).
    struct Scene {
        let width: CGFloat
        let bottom: CGFloat
        let slots: [CGRect]
        let bridgeLeft: CGFloat
        let bridgeRight: CGFloat
        let grassY: CGFloat
        let waterY: CGFloat
        let flag: CGRect
        let minik: CGRect
        let arrows: [(from: CGPoint, to: CGPoint)]
        /// Where the scene stops being seen (the top of the tray).
        let footY: CGFloat

        init(
            width: CGFloat, bottom: CGFloat, slots: [CGRect], bridgeLeft: CGFloat, bridgeRight: CGFloat,
            grassY: CGFloat, waterY: CGFloat, flag: CGRect, minik: CGRect,
            arrows: [(from: CGPoint, to: CGPoint)], footY: CGFloat? = nil
        ) {
            self.width = width
            self.bottom = bottom
            self.slots = slots
            self.bridgeLeft = bridgeLeft
            self.bridgeRight = bridgeRight
            self.grassY = grassY
            self.waterY = waterY
            self.flag = flag
            self.minik = minik
            self.arrows = arrows
            self.footY = footY ?? bottom
        }

        init(layout: LetterBridgeLayout) {
            self.init(
                width: layout.width,
                bottom: layout.scene.bottom,
                slots: layout.slots.map(\.rect),
                bridgeLeft: layout.bridgeLeft,
                bridgeRight: layout.bridgeRight,
                grassY: layout.grassY,
                waterY: layout.waterY,
                flag: layout.flag.rect,
                minik: layout.minik.rect,
                arrows: layout.pictures.indices.map { layout.arrow($0) },
                footY: layout.tray.top
            )
        }

        var unit: CGFloat { slots[0].width }
        var centerX: CGFloat { (slots[0].midX + slots[slots.count - 1].midX) / 2 }
        private var halfSpan: CGFloat { max(0.5 * unit, (slots[slots.count - 1].midX - slots[0].midX) / 2) }

        /// The top of the deck at `x`: the slots' arc (the middle is higher), continued to the ends of the bridge.
        func deckTop(_ x: CGFloat) -> CGFloat {
            let t = min(max((x - centerX) / halfSpan, -1.6), 1.6)
            return slots[0].minY - LetterBridgePainter.arc * unit * (1 - t * t) - 0.1 * unit
        }
    }

    static func draw(_ context: GraphicsContext, scene: Scene, hovered: Int = -1, glow: CGFloat = 0) {
        drawBackHills(context, scene)
        drawRiver(context, scene)
        drawBridge(context, scene, glow: glow)
        drawCliff(context, scene, left: true)
        drawCliff(context, scene, left: false)
        for (index, rect) in scene.slots.enumerated() {
            drawSlot(context, rect, highlighted: index == hovered)
        }
        for arrow in scene.arrows {
            drawArrow(context, from: arrow.from, to: arrow.to, unit: scene.unit)
        }
        drawFlag(context, scene.flag, unit: scene.unit)
        drawMinik(context, in: scene.minik)
    }

    // MARK: - Scenery

    private static func drawBackHills(_ context: GraphicsContext, _ s: Scene) {
        let u = s.unit
        let top = s.waterY - 0.55 * u
        var path = Path()
        path.move(to: CGPoint(x: s.bridgeLeft - u, y: s.waterY + 0.2 * u))
        var x = s.bridgeLeft - u
        var up = true
        while x < s.bridgeRight + u {
            let next = x + 0.55 * u
            path.addQuadCurve(
                to: CGPoint(x: next, y: top + 0.18 * u),
                control: CGPoint(x: (x + next) / 2, y: up ? top : top + 0.25 * u)
            )
            x = next
            up.toggle()
        }
        path.addLine(to: CGPoint(x: s.bridgeRight + u, y: s.waterY + 0.2 * u))
        path.closeSubpath()
        context.fill(path, with: .color(MinikPretty.color(0x9AD96A)))
        for i in 0 ... 8 {
            let cx = s.bridgeLeft + (s.bridgeRight - s.bridgeLeft) * CGFloat(i) / 8
            fillCircle(context, cx, s.waterY - 0.05 * u, 0.24 * u + CGFloat(i % 3) * 0.05 * u, MinikPretty.color(0x6CBF45))
        }
    }

    private static func drawRiver(_ context: GraphicsContext, _ s: Scene) {
        let u = s.unit
        let top = s.waterY - 0.12 * u
        context.fill(
            Path(CGRect(x: 0, y: top, width: s.width, height: max(0, s.bottom - top))),
            with: .linearGradient(
                Gradient(colors: [waterTop, waterBottom]),
                startPoint: CGPoint(x: 0, y: top),
                endPoint: CGPoint(x: 0, y: s.bottom)
            )
        )
        let ripple = StrokeStyle(lineWidth: 0.035 * u, lineCap: .round, lineJoin: .round)
        var row = 0
        var y = top + 0.3 * u
        while y < s.bottom {
            var x = s.bridgeLeft + CGFloat(row % 2) * 0.5 * u
            while x < s.bridgeRight {
                var path = Path()
                path.move(to: CGPoint(x: x, y: y))
                path.addQuadCurve(to: CGPoint(x: x + 0.36 * u, y: y), control: CGPoint(x: x + 0.18 * u, y: y - 0.08 * u))
                context.stroke(path, with: .color(Color.white.opacity(150.0 / 255)), style: ripple)
                x += 1.1 * u
            }
            y += 0.32 * u
            row += 1
        }
        // Rocks by the piers.
        drawRock(context, s.bridgeLeft + 0.55 * u, s.waterY + 0.18 * u, 0.42 * u)
        drawRock(context, s.bridgeRight - 0.75 * u, s.waterY + 0.2 * u, 0.34 * u)
        drawRock(context, s.bridgeRight - 0.45 * u, s.waterY + 0.26 * u, 0.22 * u)
    }

    private static func drawRock(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        context.fill(
            Path(ellipseIn: CGRect(x: cx - r, y: cy - r * 0.55, width: 2 * r, height: r * 1.05)),
            with: .color(MinikPretty.color(0x8E99A6))
        )
        context.fill(
            Path(ellipseIn: CGRect(x: cx - r * 0.75, y: cy - r * 0.5, width: r * 1.2, height: r * 0.55)),
            with: .color(MinikPretty.color(0xB6C0CB))
        )
    }

    // swiftlint:disable:next function_body_length
    private static func drawBridge(_ context: GraphicsContext, _ s: Scene, glow: CGFloat) {
        let u = s.unit
        let left = s.bridgeLeft
        let right = s.bridgeRight
        let steps = 24
        func deckBottom(_ x: CGFloat) -> CGFloat { s.deckTop(x) + 1.3 * u }
        func stepX(_ from: CGFloat, _ to: CGFloat, _ i: Int) -> CGFloat { from + (to - from) * CGFloat(i) / CGFloat(steps) }

        // The wall under the deck, with the arch opening.
        let wallLeft = left + 0.12 * u
        let wallRight = right - 0.12 * u
        var wall = Path()
        wall.move(to: CGPoint(x: wallLeft, y: deckBottom(wallLeft) - 0.3 * u))
        for i in 0 ... steps {
            let x = stepX(wallLeft, wallRight, i)
            wall.addLine(to: CGPoint(x: x, y: deckBottom(x) - 0.3 * u))
        }
        wall.addLine(to: CGPoint(x: wallRight, y: s.waterY + 0.1 * u))
        wall.addLine(to: CGPoint(x: wallLeft, y: s.waterY + 0.1 * u))
        wall.closeSubpath()
        let archCx = (wallLeft + wallRight) / 2
        let archRx = (wallRight - wallLeft) / 2 - 0.5 * u
        let archTop = deckBottom(archCx) + 0.12 * u
        let archRy = s.waterY + 0.1 * u - archTop
        let arch = Path(ellipseIn: CGRect(x: archCx - archRx, y: archTop, width: 2 * archRx, height: 2 * archRy))
        let body = wall.subtracting(arch)
        context.fill(body, with: .color(stoneWall))
        // Stone courses.
        var courses = context
        courses.clip(to: body)
        let thin = StrokeStyle(lineWidth: 0.03 * u, lineCap: .round, lineJoin: .round)
        let course = 0.3 * u
        var y = archTop - 0.6 * u
        var row = 0
        while y < s.waterY + 0.2 * u {
            courses.stroke(line(wallLeft, y, wallRight, y), with: .color(stoneLine), style: thin)
            var x = wallLeft + (row % 2 == 0 ? 0 : 0.28 * u)
            while x < wallRight {
                courses.stroke(line(x, y, x, y + course), with: .color(stoneLine), style: thin)
                x += 0.56 * u
            }
            y += course
            row += 1
        }
        // The ring of arch stones.
        let ring = 0.32 * u
        let outer = Path(ellipseIn: CGRect(
            x: archCx - archRx - ring, y: archTop - ring,
            width: 2 * (archRx + ring), height: 2 * archRy + 2 * ring
        ))
        let ringPath = outer.subtracting(arch).intersection(wall)
        context.fill(ringPath, with: .color(stone))
        var ringStones = context
        ringStones.clip(to: ringPath)
        let stonesStyle = StrokeStyle(lineWidth: 0.035 * u, lineCap: .round, lineJoin: .round)
        let stones = 13
        for i in 0 ... stones {
            let a = Double.pi + Double.pi * Double(i) / Double(stones)
            let ix = archCx + archRx * CGFloat(cos(a))
            let iy = archTop + archRy + archRy * CGFloat(sin(a))
            let ox = archCx + (archRx + ring * 1.4) * CGFloat(cos(a))
            let oy = archTop + archRy + (archRy + ring * 1.4) * CGFloat(sin(a))
            ringStones.stroke(line(ix, iy, ox, oy), with: .color(stoneLine), style: stonesStyle)
        }
        let edge = StrokeStyle(lineWidth: 0.04 * u, lineCap: .round, lineJoin: .round)
        context.stroke(body, with: .color(stoneDark), style: edge)

        // The deck that holds the slots, following their arc.
        var deck = Path()
        deck.move(to: CGPoint(x: left, y: s.deckTop(left)))
        for i in 0 ... steps {
            let x = stepX(left, right, i)
            deck.addLine(to: CGPoint(x: x, y: s.deckTop(x)))
        }
        for i in stride(from: steps, through: 0, by: -1) {
            let x = stepX(left, right, i)
            deck.addLine(to: CGPoint(x: x, y: deckBottom(x)))
        }
        deck.closeSubpath()
        if glow > 0 {
            // The finished bridge's glow: a see-through yellow rim drawn under the deck.
            context.stroke(
                deck,
                with: .color(Color(red: 1, green: 214.0 / 255, blue: 64.0 / 255, opacity: Double(160 * glow) / 255)),
                style: StrokeStyle(lineWidth: 0.35 * u * glow, lineCap: .round, lineJoin: .round)
            )
        }
        context.fill(deck, with: .linearGradient(
            Gradient(colors: [stone, stoneWall]),
            startPoint: CGPoint(x: 0, y: s.deckTop(s.centerX)),
            endPoint: CGPoint(x: 0, y: deckBottom(left))
        ))
        // Deck stones between and around the slots.
        var deckStones = context
        deckStones.clip(to: deck)
        var lower = Path()
        for i in 0 ... steps {
            let x = stepX(left, right, i)
            let point = CGPoint(x: x, y: deckBottom(x) - 0.3 * u)
            if i == 0 { lower.move(to: point) } else { lower.addLine(to: point) }
        }
        deckStones.stroke(lower, with: .color(stoneLine), style: thin)
        var x = left + 0.35 * u
        while x < right {
            deckStones.stroke(line(x, deckBottom(x) - 0.3 * u, x, deckBottom(x)), with: .color(stoneLine), style: thin)
            x += 0.5 * u
        }
        context.stroke(deck, with: .color(stoneDark), style: edge)
    }

    // swiftlint:disable:next function_body_length
    private static func drawCliff(_ context: GraphicsContext, _ s: Scene, left: Bool) {
        let u = s.unit
        let edge = left ? s.bridgeLeft + 0.38 * u : s.bridgeRight - 0.38 * u
        let outer: CGFloat = left ? -2 : s.width + 2
        let dir: CGFloat = left ? 1 : -1
        let top = s.grassY
        var face = Path()
        face.move(to: CGPoint(x: outer, y: top))
        face.addLine(to: CGPoint(x: edge, y: top))
        face.addCurve(
            to: CGPoint(x: edge - dir * 0.25 * u, y: s.waterY + 0.25 * u),
            control1: CGPoint(x: edge + dir * 0.05 * u, y: top + 0.8 * u),
            control2: CGPoint(x: edge - dir * 0.35 * u, y: s.waterY - 0.2 * u)
        )
        face.addLine(to: CGPoint(x: edge - dir * 0.05 * u, y: s.bottom))
        face.addLine(to: CGPoint(x: outer, y: s.bottom))
        face.closeSubpath()
        context.fill(face, with: .linearGradient(
            Gradient(colors: [rock, rockDark]),
            startPoint: CGPoint(x: 0, y: top),
            endPoint: CGPoint(x: 0, y: s.bottom)
        ))
        // Rock layers.
        var layers = context
        layers.clip(to: face)
        let layerStyle = StrokeStyle(lineWidth: 0.035 * u, lineCap: .round, lineJoin: .round)
        var y = top + 0.45 * u
        var i = 0
        while y < s.bottom {
            var path = Path()
            path.move(to: CGPoint(x: outer, y: y))
            path.addQuadCurve(
                to: CGPoint(x: edge, y: y + 0.06 * u),
                control: CGPoint(x: (outer + edge) / 2, y: y + (i % 2 == 0 ? 0.12 : -0.1) * u)
            )
            layers.stroke(path, with: .color(rockLine), style: layerStyle)
            y += 0.42 * u
            i += 1
        }
        context.stroke(face, with: .color(rockLine), style: StrokeStyle(lineWidth: 0.04 * u, lineCap: .round, lineJoin: .round))

        // The grass cap with a scalloped edge.
        var grassCap = Path()
        let capTop = top - 0.14 * u
        let tip = edge + dir * 0.14 * u
        grassCap.move(to: CGPoint(x: outer, y: capTop))
        grassCap.addLine(to: CGPoint(x: tip - dir * 0.2 * u, y: capTop))
        grassCap.addQuadCurve(to: CGPoint(x: tip, y: top + 0.05 * u), control: CGPoint(x: tip + dir * 0.05 * u, y: capTop))
        var x = tip
        let step = 0.3 * u
        var count = 0
        while (left ? x > outer : x < outer) && count < 200 {
            let next = x - dir * step
            grassCap.addQuadCurve(to: CGPoint(x: next, y: top + 0.12 * u), control: CGPoint(x: (x + next) / 2, y: top + 0.3 * u))
            x = next
            count += 1
        }
        grassCap.addLine(to: CGPoint(x: outer, y: top + 0.12 * u))
        grassCap.closeSubpath()
        context.fill(grassCap, with: .color(grass))
        var shine = context
        shine.clip(to: grassCap)
        shine.fill(
            Path(CGRect(x: min(outer, tip), y: capTop, width: abs(outer - tip), height: 0.09 * u)),
            with: .color(grassLight)
        )
        context.stroke(grassCap, with: .color(grassDark), style: StrokeStyle(lineWidth: 0.035 * u, lineCap: .round, lineJoin: .round))

        // Bushes at the foot of the cliff, just above the tray, and on the river bank.
        let outerX = left ? 0.1 * u : s.width - 0.1 * u
        drawBush(context, outerX, s.footY - 0.02 * u, 0.62 * u)
        drawBush(context, outerX + dir * 0.75 * u, s.footY + 0.08 * u, 0.45 * u)
        drawBush(context, edge - dir * 0.15 * u, s.footY + 0.05 * u, 0.4 * u)
    }

    private static func drawBush(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        fillCircle(context, cx - r * 0.55, cy, r * 0.7, grassDark)
        fillCircle(context, cx + r * 0.55, cy, r * 0.65, grassDark)
        fillCircle(context, cx, cy - r * 0.35, r * 0.75, grass)
        fillCircle(context, cx - r * 0.2, cy - r * 0.6, r * 0.3, grassLight)
    }

    // MARK: - Slots, arrows, flag, Minik

    static func drawSlot(_ context: GraphicsContext, _ r: CGRect, highlighted: Bool) {
        let u = r.width
        let radius = 0.17 * u
        let shape = Path(roundedRect: r, cornerRadius: radius, style: .circular)
        context.fill(shape, with: .color(highlighted ? MinikPretty.color(0xEDE6FF) : MinikPretty.color(0xFFF8EC)))
        context.stroke(shape, with: .color(MinikPretty.color(0xD9BA8A)),
                       style: StrokeStyle(lineWidth: 0.035 * u, lineCap: .round, lineJoin: .round))
        let inner = r.insetBy(dx: 0.1 * u, dy: 0.1 * u)
        let innerShape = Path(roundedRect: inner, cornerRadius: radius * 0.7, style: .circular)
        let style = highlighted
            ? StrokeStyle(lineWidth: 0.07 * u, lineCap: .round, lineJoin: .round)
            : StrokeStyle(lineWidth: 0.045 * u, lineCap: .round, lineJoin: .round, dash: [0.13 * u, 0.09 * u])
        context.stroke(innerShape, with: .color(purple), style: style)
    }

    static func drawArrow(_ context: GraphicsContext, from start: CGPoint, to end: CGPoint, unit u: CGFloat) {
        let head = 0.22 * u
        let angle = atan2(Double(end.y - start.y), Double(end.x - start.x))
        let shaftEnd = CGPoint(x: end.x - head * 0.6 * CGFloat(cos(angle)), y: end.y - head * 0.6 * CGFloat(sin(angle)))
        var shaft = Path()
        shaft.move(to: start)
        shaft.addQuadCurve(
            to: shaftEnd,
            control: CGPoint(x: (start.x + end.x) / 2 + (end.x - start.x) * 0.15, y: (start.y + end.y) / 2)
        )
        context.stroke(shaft, with: .color(arrowPurple), style: StrokeStyle(lineWidth: 0.065 * u, lineCap: .round, lineJoin: .round))
        var tip = Path()
        tip.move(to: end)
        tip.addLine(to: CGPoint(x: end.x - head * CGFloat(cos(angle - 0.5)), y: end.y - head * CGFloat(sin(angle - 0.5))))
        tip.addLine(to: CGPoint(x: end.x - head * CGFloat(cos(angle + 0.5)), y: end.y - head * CGFloat(sin(angle + 0.5))))
        tip.closeSubpath()
        context.fill(tip, with: .color(arrowPurple))
    }

    static func drawFlag(_ context: GraphicsContext, _ box: CGRect, unit u: CGFloat) {
        let poleX = box.minX + 0.1 * u
        let top = box.minY + 0.08 * u
        let base = box.maxY - 0.05 * u
        context.fill(
            Path(roundedRect: CGRect(x: poleX - 0.04 * u, y: top, width: 0.08 * u, height: max(0, base - top)),
                 cornerRadius: 0.04 * u, style: .circular),
            with: .linearGradient(
                Gradient(colors: [MinikPretty.color(0xF7C948), pole]),
                startPoint: CGPoint(x: poleX - 0.04 * u, y: 0),
                endPoint: CGPoint(x: poleX + 0.04 * u, y: 0)
            )
        )
        let knob = Path(ellipseIn: CGRect(x: poleX - 0.075 * u, y: top - 0.075 * u, width: 0.15 * u, height: 0.15 * u))
        context.fill(knob, with: .color(MinikPretty.color(0xFFD95A)))
        context.stroke(knob, with: .color(flagEdge), style: StrokeStyle(lineWidth: 0.025 * u, lineCap: .round, lineJoin: .round))
        // The waving cloth.
        let clothTop = top + 0.08 * u
        let w = box.maxX - poleX - 0.02 * u
        let h = 0.62 * u
        var cloth = Path()
        cloth.move(to: CGPoint(x: poleX + 0.03 * u, y: clothTop))
        cloth.addCurve(
            to: CGPoint(x: poleX + w, y: clothTop + 0.02 * u),
            control1: CGPoint(x: poleX + w * 0.35, y: clothTop - 0.12 * u),
            control2: CGPoint(x: poleX + w * 0.65, y: clothTop + 0.12 * u)
        )
        cloth.addLine(to: CGPoint(x: poleX + w * 0.86, y: clothTop + h * 0.5))
        cloth.addLine(to: CGPoint(x: poleX + w, y: clothTop + h - 0.02 * u))
        cloth.addCurve(
            to: CGPoint(x: poleX + 0.03 * u, y: clothTop + h),
            control1: CGPoint(x: poleX + w * 0.65, y: clothTop + h + 0.1 * u),
            control2: CGPoint(x: poleX + w * 0.35, y: clothTop + h - 0.12 * u)
        )
        cloth.closeSubpath()
        context.fill(cloth, with: .color(flagYellow))
        context.stroke(cloth, with: .color(flagEdge), style: StrokeStyle(lineWidth: 0.035 * u, lineCap: .round, lineJoin: .round))
        drawStar(context, center: CGPoint(x: poleX + w * 0.42, y: clothTop + h * 0.5), radius: 0.17 * u, fill: .white, edge: flagEdge)
        drawBush(context, poleX + 0.12 * u, box.maxY - 0.02 * u, 0.22 * u)
    }

    static func drawStar(_ context: GraphicsContext, center: CGPoint, radius r: CGFloat, fill: Color, edge: Color) {
        var path = Path()
        for i in 0 ..< 10 {
            let radius = i % 2 == 0 ? r : r * 0.45
            let a = -Double.pi / 2 + Double(i) * Double.pi / 5
            let point = CGPoint(x: center.x + radius * CGFloat(cos(a)), y: center.y + radius * CGFloat(sin(a)))
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        context.fill(path, with: .color(fill))
        context.stroke(path, with: .color(edge), style: StrokeStyle(lineWidth: r * 0.12, lineCap: .round, lineJoin: .round))
    }

    /// Minik (minik_plus_success, iOS minik_feedback_success), fitted into `box` and standing on its bottom.
    static func drawMinik(_ context: GraphicsContext, in box: CGRect) {
        guard box.width > 0, box.height > 0 else { return }
        let imageWidth: CGFloat = 396
        let imageHeight: CGFloat = 528
        let scale = min(box.width / imageWidth, box.height / imageHeight)
        let w = imageWidth * scale
        let h = imageHeight * scale
        context.draw(Image(MinikVisualAsset.success), in: CGRect(x: box.midX - w / 2, y: box.maxY - h, width: w, height: h))
    }

    // MARK: - Bricks and letters

    /// A brick: lilac-white (in the tray) or stone (on the bridge), purple frame, the letter centred on its body.
    /// A label "#shape:colour" (the Shape Bridge, SequenceBridgeRules.shapeToken) shows that shape instead.
    static func drawBrick(_ context: GraphicsContext, _ r: CGRect, letter: String, placed: Bool) {
        let u = r.width
        let radius = 0.2 * u
        context.fill(
            Path(roundedRect: CGRect(x: r.minX, y: r.minY + 0.05 * u, width: r.width, height: r.height - 0.05 * u),
                 cornerRadius: radius, style: .circular),
            with: .color(placed ? MinikPretty.color(0xD9C1A0) : MinikPretty.color(0xD8CDFB))
        )
        let face = CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height - 0.05 * u)
        context.fill(Path(roundedRect: face, cornerRadius: radius, style: .circular),
                     with: .color(placed ? MinikPretty.color(0xFBEBD2) : .white))
        let line = 0.045 * u
        context.stroke(
            Path(roundedRect: face.insetBy(dx: line / 2, dy: line / 2), cornerRadius: radius, style: .circular),
            with: .color(MinikPretty.color(0x8C74F0)),
            style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round)
        )
        if letter.hasPrefix("#") {
            drawShape(context, in: face, token: letter)
        } else {
            drawLetter(context, in: face, letter: letter, size: 0.6 * u)
        }
    }

    /// The shapes' colours (Android BridgePainter.SHAPE_COLOURS).
    static let shapeColors: [String: Color] = [
        "red": MinikPretty.color(0xF0524F),
        "blue": MinikPretty.color(0x3D8BFD),
        "yellow": MinikPretty.color(0xFFC233),
        "green": MinikPretty.color(0x3DBE6B),
        "purple": MinikPretty.color(0x9B5DE5)
    ]

    /// A Shape Bridge brick's shape: `token` is "#shape:colour" (circle, square, triangle, star or heart; red,
    /// blue, yellow, green or purple). Android BridgePainter.drawShape (ff0c637), the same proportions.
    static func drawShape(_ context: GraphicsContext, in r: CGRect, token: String) {
        let parts = token.dropFirst().split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        let shape = parts.first ?? ""
        let color = shapeColors[parts.count > 1 ? parts[1] : "purple"] ?? MinikPretty.color(0x9B5DE5)
        let path = shapePath(shape, in: r)
        context.fill(path, with: .color(color))
        context.stroke(path, with: .color(Color.black.opacity(90.0 / 255)), lineWidth: 0.03 * r.width)
    }

    static func shapePath(_ shape: String, in r: CGRect) -> Path {
        let u = r.width
        let cx = r.midX
        let cy = r.midY
        let half = 0.3 * u
        var path = Path()
        switch shape {
        case "circle":
            path.addEllipse(in: CGRect(x: cx - half, y: cy - half, width: 2 * half, height: 2 * half))
        case "square":
            path.addRoundedRect(
                in: CGRect(x: cx - 0.9 * half, y: cy - 0.9 * half, width: 1.8 * half, height: 1.8 * half),
                cornerSize: CGSize(width: 0.14 * half, height: 0.14 * half),
                style: .circular
            )
        case "triangle":
            // Its ink centred: the middle of the height, not the middle of the box.
            path.move(to: CGPoint(x: cx, y: cy - 1.02 * half))
            path.addLine(to: CGPoint(x: cx + 1.12 * half, y: cy + 0.9 * half))
            path.addLine(to: CGPoint(x: cx - 1.12 * half, y: cy + 0.9 * half))
            path.closeSubpath()
        case "star":
            for i in 0 ..< 10 {
                let radius = i % 2 == 0 ? 1.12 * half : 0.48 * half
                let angle = -Double.pi / 2 + Double(i) * Double.pi / 5
                let point = CGPoint(
                    x: cx + radius * CGFloat(cos(angle)),
                    y: cy + 0.08 * half + radius * CGFloat(sin(angle))
                )
                if i == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            path.closeSubpath()
        default: // heart
            let top = cy - 0.62 * half
            path.move(to: CGPoint(x: cx, y: cy + 0.98 * half))
            path.addCurve(
                to: CGPoint(x: cx, y: top),
                control1: CGPoint(x: cx - 1.5 * half, y: cy - 0.05 * half),
                control2: CGPoint(x: cx - 0.95 * half, y: cy - 1.25 * half)
            )
            path.addCurve(
                to: CGPoint(x: cx, y: cy + 0.98 * half),
                control1: CGPoint(x: cx + 0.95 * half, y: cy - 1.25 * half),
                control2: CGPoint(x: cx + 1.5 * half, y: cy - 0.05 * half)
            )
            path.closeSubpath()
        }
        return path
    }

    /// Draws `letter` in the middle of `r`: its ink horizontally, and its letter body vertically (the body of
    /// an ordinary letter, ה / x / H, sits in the middle). So every brick has the same base line, and the
    /// letters that hang below it (ן ק ץ ף ך, g) or rise above it (ל, t) keep that shape: ן never looks like ו.
    /// Hebrew letters are in the system's bold font (Android 08512ed): in Fredoka the final ן is hardly
    /// longer than ו, and telling final letters apart is what this game teaches.
    static func drawLetter(_ context: GraphicsContext, in r: CGRect, letter: String, size: CGFloat) {
        guard size > 0, let glyph = LetterBridgeGlyphs.outline(letter) else { return }
        var factor = size / LetterBridgeGlyphs.referenceSize
        // Numbers of two or three digits (the Number Bridge) shrink to fit the brick (Android ff0c637).
        let room = 0.76 * r.width
        if glyph.ink.width * factor > room {
            factor = room / glyph.ink.width
        }
        let x = r.midX - glyph.ink.midX * factor
        let baseline: CGFloat
        if let body = glyph.bodyHeight {
            baseline = r.midY + body * factor / 2
        } else {
            baseline = r.midY - glyph.ink.midY * factor
        }
        let transform = CGAffineTransform(a: factor, b: 0, c: 0, d: factor, tx: x, ty: baseline)
        context.fill(Path(glyph.path).applying(transform), with: .color(letterInk))
    }

    // MARK: - Sparkles

    /// Stars burst from a slot when a brick lands in it (BridgeSceneView.sparkle): 12 stars, 650 ms.
    static func drawSparkles(_ context: GraphicsContext, slot r: CGRect, progress p: CGFloat) {
        guard p >= 0, p < 1 else { return }
        let colors: [(Double, Double, Double)] = [(1, 212.0 / 255, 59.0 / 255), (1, 1, 1), (185.0 / 255, 166.0 / 255, 1)]
        let alpha = Double(min(max(1 - p, 0), 1))
        for i in 0 ..< 12 {
            let angle = Double(i * 30 + 15) * Double.pi / 180
            let distance = r.width * (0.75 + CGFloat(i % 3) * 0.12) * p
            let size = r.width * (0.1 + CGFloat(i % 2) * 0.05) * (1 - 0.4 * p)
            let rgb = colors[i % colors.count]
            drawStar(
                context,
                center: CGPoint(x: r.midX + distance * CGFloat(cos(angle)), y: r.midY + distance * CGFloat(sin(angle))),
                radius: size,
                fill: Color(red: rgb.0, green: rgb.1, blue: rgb.2, opacity: alpha),
                edge: Color(red: 229.0 / 255, green: 168.0 / 255, blue: 18.0 / 255, opacity: alpha / 2)
            )
        }
    }

    // MARK: - The menu card

    /// The menu card's picture: Minik next to a small bridge of letter bricks, the river and the flag
    /// (BridgePainter.drawCard).
    static func drawCard(_ context: GraphicsContext, size: CGSize, letters: [String]) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let u = w / 6.1
        let rowTop = h * 0.36
        let slots = (0 ..< 3).map { i -> CGRect in
            let left = w * 0.33 + CGFloat(i) * (u + 0.08 * u)
            let lift = i == 1 ? 0 : arc * u
            return CGRect(x: left, y: rowTop + lift, width: u, height: u)
        }
        let grassY = (slots.map(\.maxY).max() ?? rowTop) + 0.06 * u
        let scene = Scene(
            width: w, bottom: h, slots: slots,
            bridgeLeft: slots[0].minX - 0.15 * u, bridgeRight: slots[2].maxX + 0.15 * u,
            grassY: grassY, waterY: min(h - 0.35 * u, grassY + 1.0 * u),
            flag: CGRect(x: slots[2].maxX + 0.28 * u, y: grassY - 1.5 * u,
                         width: w - 0.02 * u - (slots[2].maxX + 0.28 * u), height: 1.55 * u),
            minik: CGRect(x: 0.02 * u, y: max(0, grassY - 2.25 * u),
                          width: slots[0].minX - 0.05 * u - 0.02 * u,
                          height: grassY + 0.05 * u - max(0, grassY - 2.25 * u)),
            arrows: []
        )
        drawBackHills(context, scene)
        drawRiver(context, scene)
        drawBridge(context, scene, glow: 0)
        drawCliff(context, scene, left: true)
        drawCliff(context, scene, left: false)
        for (index, rect) in slots.enumerated() {
            drawBrick(context, rect, letter: index < letters.count ? letters[index] : "", placed: true)
        }
        drawFlag(context, scene.flag, unit: u)
        drawMinik(context, in: scene.minik)
    }

    // MARK: - Helpers

    private static func fillCircle(_ context: GraphicsContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ color: Color) {
        context.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)), with: .color(color))
    }

    private static func line(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: x0, y: y0))
        path.addLine(to: CGPoint(x: x1, y: y1))
        return path
    }
}

/// The soft star of the star pill (Android ic_star_soft.xml, a 24 x 24 vector): a rounded yellow star with
/// a darker rim and a small highlight. An empty place shows the same star in one flat lilac (#D6D1EA, the
/// drawable tinted SRC_IN).
enum LetterBridgeSoftStar {
    static func draw(_ context: GraphicsContext, in rect: CGRect, filled: Bool) {
        let scale = rect.width / 24
        let transform = CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: rect.minX, ty: rect.minY)
        let star = outline.applying(transform)
        let rim = StrokeStyle(lineWidth: 1.2 * scale, lineCap: .round, lineJoin: .round)
        if filled {
            context.fill(star, with: .color(MinikPretty.color(0xFFC83A)))
            context.stroke(star, with: .color(MinikPretty.color(0xF2A516)), style: rim)
            context.fill(highlight.applying(transform), with: .color(MinikPretty.color(0xFFE680)))
        } else {
            let empty = MinikPretty.color(0xD6D1EA)
            context.fill(star, with: .color(empty))
            context.stroke(star, with: .color(empty), style: rim)
        }
    }

    private static func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private static let outline: Path = {
        var path = Path()
        path.move(to: p(12, 2.4))
        path.addCurve(to: p(12.92, 3), control1: p(12.4, 2.4), control2: p(12.75, 2.63))
        path.addLine(to: p(15.12, 7.66))
        path.addLine(to: p(20.17, 8.34))
        path.addCurve(to: p(21.02, 9.05), control1: p(20.57, 8.4), control2: p(20.9, 8.67))
        path.addCurve(to: p(20.74, 10.12), control1: p(21.14, 9.43), control2: p(21.03, 9.85))
        path.addLine(to: p(17.04, 13.64))
        path.addLine(to: p(17.98, 18.67))
        path.addCurve(to: p(17.57, 19.69), control1: p(18.05, 19.06), control2: p(17.89, 19.46))
        path.addCurve(to: p(16.47, 19.76), control1: p(17.25, 19.92), control2: p(16.82, 19.95))
        path.addLine(to: p(12, 17.33))
        path.addLine(to: p(7.53, 19.76))
        path.addCurve(to: p(6.43, 19.69), control1: p(7.18, 19.95), control2: p(6.75, 19.92))
        path.addCurve(to: p(6.02, 18.67), control1: p(6.11, 19.46), control2: p(5.95, 19.06))
        path.addLine(to: p(6.96, 13.64))
        path.addLine(to: p(3.26, 10.12))
        path.addCurve(to: p(2.98, 9.05), control1: p(2.97, 9.85), control2: p(2.86, 9.43))
        path.addCurve(to: p(3.83, 8.34), control1: p(3.1, 8.67), control2: p(3.43, 8.4))
        path.addLine(to: p(8.88, 7.66))
        path.addLine(to: p(11.08, 3))
        path.addCurve(to: p(12, 2.4), control1: p(11.25, 2.63), control2: p(11.6, 2.4))
        path.closeSubpath()
        return path
    }()

    private static let highlight: Path = {
        var path = Path()
        path.move(to: p(10.2, 7.6))
        path.addCurve(to: p(11.7, 8.3), control1: p(10.8, 7.4), control2: p(11.5, 7.7))
        path.addCurve(to: p(11, 9.7), control1: p(11.9, 8.9), control2: p(11.6, 9.5))
        path.addCurve(to: p(9.6, 9), control1: p(10.4, 9.9), control2: p(9.8, 9.6))
        path.addCurve(to: p(10.2, 7.6), control1: p(9.4, 8.4), control2: p(9.7, 7.8))
        path.closeSubpath()
        return path
    }()
}

/// The letters of the bricks as outlines, measured with CoreText so the letter body, not the font's line
/// box, is centred (Android drawLetter: getTextBounds of the letter and of ה / x / H).
enum LetterBridgeGlyphs {
    /// Outlines are made at this size and scaled when drawn.
    static let referenceSize: CGFloat = 100

    final class Glyph {
        /// The letter's outline with its base line at y = 0, y growing downward.
        let path: CGPath
        /// The outline's ink bounds, in the same coordinates.
        let ink: CGRect
        /// Height above the base line of an ordinary letter of the same kind (ה, x or H); nil for other text.
        let bodyHeight: CGFloat?

        init(path: CGPath, ink: CGRect, bodyHeight: CGFloat?) {
            self.path = path
            self.ink = ink
            self.bodyHeight = bodyHeight
        }
    }

    private static let cache = NSCache<NSString, Glyph>()

    static func outline(_ letter: String) -> Glyph? {
        guard !letter.isEmpty else { return nil }
        if let cached = cache.object(forKey: letter as NSString) {
            return cached
        }
        let font = font(for: letter)
        let path = outlinePath(letter, font: font)
        let ink = path.boundingBoxOfPath
        guard !ink.isNull, !ink.isEmpty else { return nil }
        var bodyHeight: CGFloat?
        if let reference = bodyReference(for: letter) {
            let referenceInk = outlinePath(reference, font: font).boundingBoxOfPath
            if !referenceInk.isNull, referenceInk.minY < 0 {
                bodyHeight = -referenceInk.minY
            }
        }
        let glyph = Glyph(path: path, ink: ink, bodyHeight: bodyHeight)
        cache.setObject(glyph, forKey: letter as NSString)
        return glyph
    }

    static func isHebrew(_ letter: String) -> Bool {
        guard let scalar = letter.unicodeScalars.first else { return false }
        return (0x0590 ... 0x05FF).contains(scalar.value) || (0xFB1D ... 0xFB4F).contains(scalar.value)
    }

    /// Hebrew: the system's bold font; other letters: Fredoka Bold (the rounded system font without it).
    private static func font(for letter: String) -> UIFont {
        if isHebrew(letter) {
            return UIFont.systemFont(ofSize: referenceSize, weight: .bold)
        }
        if let fredoka = UIFont(name: "Fredoka-Bold", size: referenceSize) {
            return fredoka
        }
        let system = UIFont.systemFont(ofSize: referenceSize, weight: .bold)
        guard let rounded = system.fontDescriptor.withDesign(.rounded) else { return system }
        return UIFont(descriptor: rounded, size: referenceSize)
    }

    private static func bodyReference(for letter: String) -> String? {
        guard let first = letter.unicodeScalars.first else { return nil }
        if isHebrew(letter) { return "ה" }
        if (0x61 ... 0x7A).contains(first.value) { return "x" }
        if (0x41 ... 0x5A).contains(first.value) { return "H" }
        return nil
    }

    /// The glyph outlines of `text` laid out by CoreText (with its font fallback), flipped so y grows downward.
    private static func outlinePath(_ text: String, font: UIFont) -> CGPath {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        let path = CGMutablePath()
        let runs = (CTLineGetGlyphRuns(line) as? [CTRun]) ?? []
        for run in runs {
            let count = CTRunGetGlyphCount(run)
            guard count > 0 else { continue }
            let attributes = CTRunGetAttributes(run) as NSDictionary
            let runFont: CTFont
            if let value = attributes[kCTFontAttributeName as String] {
                runFont = value as! CTFont // swiftlint:disable:this force_cast
            } else {
                runFont = font as CTFont
            }
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: count), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: count), &positions)
            for index in 0 ..< count {
                guard let glyphPath = CTFontCreatePathForGlyph(runFont, glyphs[index], nil) else { continue }
                // CoreText's y grows upward: flip it about the base line.
                let transform = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: positions[index].x, ty: -positions[index].y)
                path.addPath(glyphPath, transform: transform)
            }
        }
        return path
    }
}
