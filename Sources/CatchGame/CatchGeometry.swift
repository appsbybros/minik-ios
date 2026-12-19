import CoreGraphics
import Foundation

// Android catchgame/CatchGeometry.kt (f322517): where everything of a flying-Minik screen goes, in points
// (Android dp), for a portrait screen of any size. Plain Swift (CatchGeometryTests).

/// Android letterbridge.Box: the Toy Store's box (left, top, right, bottom) is the same one.
typealias CatchBox = ToyStoreBox

/// What the top of the screen shows under the instruction: nothing (by ear), one card, both forms, or objects to count.
enum CatchPromptShape: Hashable, Sendable {
    case none
    case card
    case pair
    case objects

    init(_ prompt: CatchPrompt?) {
        switch prompt {
        case .shown?: self = .card
        case .meet?: self = .pair
        case .count?: self = .objects
        default: self = .none
        }
    }
}

/// The texts the screen measures for the layout (the screen's own labels, with the device's text size).
enum CatchTextKind: Hashable, Sendable {
    case title
    case instruction
}

/// Where everything of a flying-Minik screen goes: the top bar (logo at the start, the speaker in the middle,
/// close at the end, as in the Toy Store), the title sign, the progress bar with the level badge, the instruction
/// bubble with a small Minik on a cloud, the prompt (a card, both forms, or objects), the sky where the Minik fly,
/// and the hills at the bottom. Nothing overlaps; on small screens everything shrinks together.
struct CatchLayout: Hashable {
    let width: CGFloat
    let height: CGFloat
    let scale: CGFloat
    let rtl: Bool
    let logo: CatchBox
    let speaker: CatchBox
    let close: CatchBox
    let sign: CatchBox
    let title: CatchBox
    let badge: CatchBox
    let progress: CatchBox
    let bubble: CatchBox
    let instruction: CatchBox
    /// The small Minik on a cloud who "says" the instruction, at the bubble's end side (when there is room).
    let bubbleMinik: CatchBox?
    let prompt: CatchBox?
    /// card: one card; pair: two cards (the first one at the reading start).
    let promptCards: [CatchBox]
    /// objects: one box per object, in rows of five (ten for more than ten objects).
    let objects: [CatchBox]
    /// Where the Minik fly (each in its own cell, see `CatchGeometry.cells`).
    let play: CatchBox
    let groundTop: CGFloat
    /// The rainbow's arc: its centre and outer radius, at the logo's side.
    let rainbowX: CGFloat
    let rainbowY: CGFloat
    let rainbowR: CGFloat
}

/// The Minik's cells for one task: every flyer is a square of `side` that floats inside its own cell.
struct CatchFlyerCells: Hashable {
    let side: CGFloat
    let cells: [CatchBox]
    let pattern: [Int]
}

/// A flyer's gentle float: around its home (`homeX`, `homeY`, the middle of its square) by at most `ampX` and
/// `ampY`, so its square never leaves its cell (and so never covers another Minik or leaves the screen).
struct CatchFlyerPath: Hashable {
    let homeX: CGFloat
    let homeY: CGFloat
    let ampX: CGFloat
    let ampY: CGFloat
    let periodX: CGFloat
    let periodY: CGFloat
    let phaseX: CGFloat
    let phaseY: CGFloat

    /// A small tilt with the sideways float, in degrees (a couple of them: the letter stays easy to read).
    static let maxTilt: CGFloat = 2.5

    func x(_ seconds: Double) -> CGFloat {
        homeX + ampX * CGFloat(sin(2 * Double.pi * seconds / Double(periodX) + Double(phaseX)))
    }

    func y(_ seconds: Double) -> CGFloat {
        homeY + ampY * CGFloat(sin(2 * Double.pi * seconds / Double(periodY) + Double(phaseY)))
    }

    func tilt(_ seconds: Double) -> CGFloat {
        Self.maxTilt * CGFloat(sin(2 * Double.pi * seconds / Double(periodX) + Double(phaseX) + Double.pi / 2))
    }
}

enum CatchGeometry {
    /// Minik's picture (minik_feedback_success, Android minik_plus_success) is 396 x 528.
    static let minikAspect: CGFloat = 396.0 / 528.0

    /// A flyer's square takes this part of its cell's smaller side; the rest is room to float.
    static let fill: CGFloat = 0.8

    /// The smallest flyer square that keeps the letters easy to read (its card is half of it).
    static let minSide: CGFloat = 84

    /// The slowest float, in seconds per sway (level 1); higher levels divide it by their speed.
    private static let swaySeconds: CGFloat = 11

    /// `textHeight(kind, width, scale)`: the height of the title (one line or more) or the instruction at
    /// `width`, at the layout's `scale`.
    static func layout(
        width: CGFloat,
        height: CGFloat,
        rtl: Bool,
        prompt: CatchPromptShape,
        count: Int,
        characters: Int,
        textHeight: (CatchTextKind, CGFloat, CGFloat) -> CGFloat
    ) -> CatchLayout {
        let base = min(max(min(width / 393, height / 760), 0.72), 1.8)
        var best: CatchLayout?
        var factor: CGFloat = 1
        while factor >= 0.6 - 0.0001 {
            let l = attempt(width, height, rtl, prompt, count, base * factor, textHeight)
            best = l
            if let first = bestCells(l.play, characters, l.scale).first, first.side >= minSide {
                return l
            }
            factor -= 0.05
        }
        return best ?? attempt(width, height, rtl, prompt, count, base * 0.6, textHeight)
    }

    private static func attempt(
        _ w: CGFloat,
        _ h: CGFloat,
        _ rtl: Bool,
        _ prompt: CatchPromptShape,
        _ count: Int,
        _ s: CGFloat,
        _ textHeight: (CatchTextKind, CGFloat, CGFloat) -> CGFloat
    ) -> CatchLayout {
        let margin = min(14 * s, 26)
        let contentW = w - 2 * margin
        // Top bar, as in the Toy Store: the logo at the start, the speaker in the middle, close at the end.
        let barTop = 6 * s
        let logoH = 54 * s
        let logoW = logoH * 1.08
        let closeSize = 40 * s
        let speakerSize = 52 * s
        let barH = max(logoH, speakerSize)
        let logo = rtl ? CatchBox.of(w - margin - logoW, barTop, logoW, logoH) : CatchBox.of(margin, barTop, logoW, logoH)
        let closeY = barTop + (barH - closeSize) / 2
        let close = rtl
            ? CatchBox.of(margin, closeY, closeSize, closeSize)
            : CatchBox.of(w - margin - closeSize, closeY, closeSize, closeSize)
        let speaker = CatchBox.of((w - speakerSize) / 2, barTop + (barH - speakerSize) / 2, speakerSize, speakerSize)
        // The title sign.
        let signW = min(contentW - 20 * s, 330 * s)
        // Android has 30 dp, but the sign's stars reach 6 + 1.9 x 13 = 30.7 dp in, so a long title touched them
        // ("Druck- und Schreibschrift", screenshot run 50443966791). 35 keeps the letters clear of the stars.
        let signPadX = 35 * s
        let signPadY = 8 * s
        let titleW = signW - 2 * signPadX
        let titleH = textHeight(.title, titleW, s)
        let sign = CatchBox.of((w - signW) / 2, barTop + barH + 4 * s, signW, titleH + 2 * signPadY)
        let title = CatchBox.of(sign.left + signPadX, sign.top + signPadY, titleW, titleH)
        // The progress bar, with the level badge before it (in reading order).
        let badgeSize = 30 * s
        let trackH = 20 * s
        let trackW = min(contentW * 0.66, 280 * s)
        let rowW = badgeSize + 8 * s + trackW
        let rowLeft = (w - rowW) / 2
        let rowTop = sign.bottom + 8 * s
        let badge = rtl
            ? CatchBox.of(rowLeft + rowW - badgeSize, rowTop, badgeSize, badgeSize)
            : CatchBox.of(rowLeft, rowTop, badgeSize, badgeSize)
        let progress = rtl
            ? CatchBox.of(rowLeft, rowTop + (badgeSize - trackH) / 2, trackW, trackH)
            : CatchBox.of(rowLeft + badgeSize + 8 * s, rowTop + (badgeSize - trackH) / 2, trackW, trackH)
        // The instruction bubble, and the small Minik who says it at its end side.
        let bubbleTop = rowTop + badgeSize + 10 * s
        let minikW = 62 * s
        let withMinik = contentW >= 300 * s
        let bubbleW = withMinik ? contentW - minikW - 4 * s : contentW
        let pad = 12 * s
        let instructionW = bubbleW - 2 * pad - 8 * s
        let instructionH = textHeight(.instruction, instructionW, s)
        let minikH = minikW / minikAspect * 0.86
        let bubbleH = max(instructionH + 2 * pad, withMinik ? 0.72 * minikH : 0)
        let bubbleLeft = rtl ? w - margin - bubbleW : margin
        let bubble = CatchBox.of(bubbleLeft, bubbleTop, bubbleW, bubbleH)
        let instruction = CatchBox.of(
            bubble.left + (bubbleW - instructionW) / 2,
            bubble.top + (bubbleH - instructionH) / 2,
            instructionW,
            instructionH
        )
        var bubbleMinik: CatchBox?
        if withMinik {
            let left = rtl ? margin - 4 * s : w - margin - minikW + 4 * s
            bubbleMinik = CatchBox.of(left, bubble.top - 2 * s, minikW, minikH)
        }
        var top = max(bubble.bottom, bubbleMinik?.bottom ?? 0) + 8 * s
        // The prompt under the bubble.
        var promptBox: CatchBox?
        var cards: [CatchBox] = []
        var objects: [CatchBox] = []
        switch prompt {
        case .none:
            break
        case .card:
            let size = 84 * s
            let card = CatchBox.of((w - size) / 2, top, size, size)
            cards.append(card)
            promptBox = card
        case .pair:
            let size = 78 * s
            let gap = 44 * s
            let left = (w - 2 * size - gap) / 2
            let first = CatchBox.of(left, top, size, size)
            let second = CatchBox.of(left + size + gap, top, size, size)
            // The first form (print, UPPER) at the reading start.
            cards = rtl ? [second, first] : [first, second]
            promptBox = CatchBox(first.left, top, second.right, top + size)
        case .objects:
            let n = max(count, 1)
            let perRow = n <= 10 ? min(n, 5) : 10
            let rows = Int(ceil(Double(n) / Double(perRow)))
            let groups = (perRow - 1) / 5
            let panelW = min(contentW, 360 * s)
            let objectSize = min(40 * s, (panelW - 24 * s) / (CGFloat(perRow) * 1.18 + CGFloat(groups) * 0.5))
            let step = objectSize * 1.18
            let panelH = CGFloat(rows) * step + 14 * s
            let panel = CatchBox.of((w - panelW) / 2, top, panelW, panelH)
            for i in 0..<n {
                let r = i / perRow
                let c = i % perRow
                let inRow = r == rows - 1 ? n - r * perRow : perRow
                let rowGroups = (inRow - 1) / 5
                let rowWidth = CGFloat(inRow) * step + CGFloat(rowGroups) * 0.5 * objectSize
                let k = rtl ? inRow - 1 - c : c
                let x = (w - rowWidth) / 2 + CGFloat(k) * step + CGFloat(k / 5) * 0.5 * objectSize + (step - objectSize) / 2
                let y = panel.top + 7 * s + CGFloat(r) * step + (step - objectSize) / 2
                objects.append(CatchBox.of(x, y, objectSize, objectSize))
            }
            promptBox = panel
        }
        if let promptBox { top = promptBox.bottom + 8 * s }
        // The hills, and the sky over them where the Minik fly (they may float over the hills' tops).
        let groundH = max(54 * s, 0.085 * h)
        let groundTop = h - groundH
        let play = CatchBox(4 * s, top, w - 4 * s, h - 0.5 * groundH)
        let rainbowR = 0.42 * w
        let rainbowX = rtl ? w + 0.06 * w : -0.06 * w
        let rainbowY = barTop + 0.5 * rainbowR
        return CatchLayout(
            width: w, height: h, scale: s, rtl: rtl, logo: logo, speaker: speaker, close: close, sign: sign, title: title,
            badge: badge, progress: progress, bubble: bubble, instruction: instruction, bubbleMinik: bubbleMinik,
            prompt: promptBox, promptCards: cards, objects: objects, play: play, groundTop: groundTop,
            rainbowX: rainbowX, rainbowY: rainbowY, rainbowR: rainbowR
        )
    }

    /// The ways `n` Minik can stand in rows (top row first).
    static func patterns(_ n: Int) -> [[Int]] {
        switch n {
        case ...1: return [[1]]
        case 2: return [[2], [1, 1]]
        case 3: return [[2, 1], [1, 2], [3], [1, 1, 1]]
        case 4: return [[2, 2], [1, 2, 1], [3, 1], [1, 3], [4]]
        default: return [[2, 1, 2], [3, 2], [2, 3], [1, 3, 1], [2, 2, 1], [1, 2, 2]]
        }
    }

    /// The cells of `pattern` in `play`: each row as tall as the others, each cell as wide as its row allows.
    static func cells(_ play: CatchBox, _ pattern: [Int], _ scale: CGFloat) -> CatchFlyerCells {
        let cellH = play.height / CGFloat(max(pattern.count, 1))
        var boxes: [CatchBox] = []
        for (r, c) in pattern.enumerated() {
            let cellW = play.width / CGFloat(max(c, 1))
            for i in 0..<c {
                boxes.append(CatchBox.of(play.left + CGFloat(i) * cellW, play.top + CGFloat(r) * cellH, cellW, cellH))
            }
        }
        let narrowest = boxes.map(\.width).min() ?? 0
        let side = min(min(narrowest, cellH) * fill, 150 * scale)
        return CatchFlyerCells(side: side, cells: boxes, pattern: pattern)
    }

    /// The patterns whose Minik are (nearly) as big as they can be, biggest first.
    static func bestCells(_ play: CatchBox, _ n: Int, _ scale: CGFloat) -> [CatchFlyerCells] {
        // A stable sort, as Kotlin's sortedByDescending: equal sides keep the patterns' order.
        let all = patterns(n).map { cells(play, $0, scale) }.enumerated()
            .sorted { $0.element.side != $1.element.side ? $0.element.side > $1.element.side : $0.offset < $1.offset }
            .map(\.element)
        guard let top = all.first?.side else { return [] }
        return all.filter { $0.side >= 0.93 * top }
    }

    /// A float for a flyer of `side` in `cell`: a home a little off the cell's middle (so the Minik do not stand
    /// in a grid) and a sway that keeps the square in the cell. `speed` is the level's (1 = slowest, level 1).
    static func path(_ cell: CatchBox, _ side: CGFloat, _ speed: CGFloat, _ random: CatchRandom) -> CatchFlyerPath {
        let slackX = max(0, (cell.width - side) / 2)
        let slackY = max(0, (cell.height - side) / 2)
        let jitterX = (CGFloat(random.nextDouble()) * 0.6 - 0.3) * slackX
        let jitterY = (CGFloat(random.nextDouble()) * 0.6 - 0.3) * slackY
        let periodX = swaySeconds / speed * (0.9 + 0.3 * CGFloat(random.nextDouble()))
        let periodY = swaySeconds * 0.72 / speed * (0.9 + 0.3 * CGFloat(random.nextDouble()))
        let phaseX = CGFloat(random.nextDouble() * 2 * Double.pi)
        let phaseY = CGFloat(random.nextDouble() * 2 * Double.pi)
        return CatchFlyerPath(
            homeX: cell.centerX + jitterX,
            homeY: cell.centerY + jitterY,
            ampX: (slackX - abs(jitterX)) * 0.9,
            ampY: (slackY - abs(jitterY)) * 0.9,
            periodX: periodX,
            periodY: periodY,
            phaseX: phaseX,
            phaseY: phaseY
        )
    }
}
