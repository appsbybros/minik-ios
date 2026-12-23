import CoreGraphics
import Foundation

// Android toystore/StoreGeometry.kt (and letterbridge Box), ported from Android 6052005.

/// A rectangle in points (Android dp), plain Swift so the layout is unit tested.
struct ToyStoreBox: Hashable, Sendable {
    var left: CGFloat
    var top: CGFloat
    var right: CGFloat
    var bottom: CGFloat

    init(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat) {
        self.left = left
        self.top = top
        self.right = right
        self.bottom = bottom
    }

    static func of(_ left: CGFloat, _ top: CGFloat, _ width: CGFloat, _ height: CGFloat) -> ToyStoreBox {
        ToyStoreBox(left, top, left + width, top + height)
    }

    var width: CGFloat { right - left }
    var height: CGFloat { bottom - top }
    var centerX: CGFloat { (left + right) / 2 }
    var centerY: CGFloat { (top + bottom) / 2 }
    var center: CGPoint { CGPoint(x: centerX, y: centerY) }
    var rect: CGRect { CGRect(x: left, y: top, width: width, height: height) }

    func overlaps(_ other: ToyStoreBox, gap: CGFloat = 0) -> Bool {
        left < other.right + gap && other.left < right + gap && top < other.bottom + gap && other.top < bottom + gap
    }

    func contains(_ other: ToyStoreBox) -> Bool {
        let eps: CGFloat = 0.01
        return other.left >= left - eps && other.right <= right + eps && other.top >= top - eps && other.bottom <= bottom + eps
    }

    /// This box moved by `dx`, `dy`.
    func offsetBy(_ dx: CGFloat, _ dy: CGFloat) -> ToyStoreBox {
        ToyStoreBox(left + dx, top + dy, right + dx, bottom + dy)
    }

    /// This box grown by `dx` at each side and `dy` at the top and bottom (negative shrinks).
    func outset(_ dx: CGFloat, _ dy: CGFloat) -> ToyStoreBox {
        ToyStoreBox(left - dx, top - dy, right + dx, bottom + dy)
    }
}

/// COUNT: the order into the basket; PAY: coins that add up to the price; CHANGE: the coin Minik gets back.
enum ToyStoreStage: Hashable, Sendable {
    case count
    case pay
    case change
}

/// The texts the screen measures for the layout (with the device's text size).
enum ToyStoreText: Hashable, Sendable {
    case title
    case headline
    case instruction
    case label
}

/// Where everything of the Toy Store screen goes, in points, for a portrait screen of any size
/// and one stage: the top bar, the awning and the title sign, Minik's speech bubble, and then
/// - counting: the order (a toy picture and a number per line), the shelves with the toys, the
///   counter with Minik, the basket and the register, and the Done button;
/// - paying: the counter with Minik, the gift package and the register, the coins (1 to 5, and 10
///   from level 6), the "You selected" equation (slots + slots = total) and the Pay button;
/// - change: as paying, with the equation "paid - price = slot" (always left to right, as sums are written).
/// The star pill is at the bottom. Nothing overlaps; on small screens everything shrinks together.
struct ToyStoreLayout: Hashable, Sendable {
    let stage: ToyStoreStage
    let scale: CGFloat
    let width: CGFloat
    let height: CGFloat
    let rtl: Bool
    let logo: ToyStoreBox
    let speaker: ToyStoreBox
    let close: ToyStoreBox
    let awningTop: CGFloat
    let awningBottom: CGFloat
    let sign: ToyStoreBox
    let title: ToyStoreBox
    let bubble: ToyStoreBox
    /// The tip of the bubble's tail, pointing at Minik.
    let tailX: CGFloat
    let tailY: CGFloat
    let headline: ToyStoreBox
    let instruction: ToyStoreBox
    /// Counting: the lavender pill behind `instruction`.
    let instructionPill: ToyStoreBox?
    /// Counting: the light box around the order lines, and one box per line (the first line at the start side).
    let orderBox: ToyStoreBox?
    let orderLines: [ToyStoreBox]
    /// Counting: the shelf toys' places (in ToyStoreRound.shelf order, kind after kind) and the shelf planks' tops.
    let toys: [ToyStoreBox]
    let planks: [CGFloat]
    let shelfLeft: CGFloat
    let shelfRight: CGFloat
    let counterTop: CGFloat
    let counterBottom: CGFloat
    let minik: ToyStoreBox
    let register: ToyStoreBox
    /// Counting: the basket; paying: the gift package.
    let basket: ToyStoreBox?
    let gift: ToyStoreBox?
    /// Counting: where the toys in the basket go (see `basketItems`).
    let basketArea: ToyStoreBox?
    let toySize: CGFloat
    let done: ToyStoreBox?
    /// Paying: the coins, smallest first (left to right in every language), the equation panel and its parts.
    let coins: [ToyStoreBox]
    let equation: ToyStoreBox?
    let label: ToyStoreBox?
    let slots: [ToyStoreBox]
    let pluses: [ToyStoreBox]
    let equals: ToyStoreBox?
    let total: ToyStoreBox?
    let pay: ToyStoreBox?
    let pill: ToyStoreBox
    /// Small gift boxes at the bottom corners (decoration), when there is room.
    let decorGifts: [ToyStoreBox]
    /// Change: the coin Minik paid with, the minus sign and the price, before `equals` and the one slot.
    let paid: ToyStoreBox?
    let minus: ToyStoreBox?
    let price: ToyStoreBox?

    /// The places of `n` toys of width 1 in the basket: bottom row first, as big as the basket allows.
    func basketItems(count n: Int) -> [ToyStoreBox] {
        basketItems(Array(repeating: 1, count: max(0, n)))
    }

    /// The places of the toys in the basket, by their `widths` (see ToyStoreToy.width), in the order they went in.
    func basketItems(_ widths: [CGFloat]) -> [ToyStoreBox] {
        guard let area = basketArea else { return [] }
        return ToyStoreGeometry.basketItems(area: area, widths: widths, toySize: toySize, rtl: rtl)
    }
}

enum ToyStoreGeometry {
    /// Minik's picture (minik_plus_success, here minik_feedback_success) is 396 x 528.
    static let minikAspect: CGFloat = 396.0 / 528.0

    /// Gaps between toys on a shelf, as a part of a toy.
    private static let toyGap: CGFloat = 0.08
    private static let kindGap: CGFloat = 0.3

    /// An order line is a picture and a number chip: this many line heights wide.
    static let lineAspect: CGFloat = 1.9
    static let plank: CGFloat = 0.16
    private static let rowGap: CGFloat = 0.1
    private static let plusW: CGFloat = 0.45
    private static let equalsW: CGFloat = 0.55
    private static let totalW: CGFloat = 1.25
    private static let eqGap: CGFloat = 0.1
    private static let giftAspect: CGFloat = 1.15
    private static let basketRow: CGFloat = 0.82

    /// - Parameters:
    ///   - shelf: how many toys of each kind are on the shelf (counting), kind after kind
    ///   - orderLines: how many lines the order has (counting)
    ///   - slots: how many coin slots the equation has (paying)
    ///   - widths: each kind's width on the shelf, as a part of the toy's height (see ToyStoreToy.width)
    ///   - textHeight: the height of a text for a width and scale, in points
    static func layout(
        width: CGFloat,
        height: CGFloat,
        stage: ToyStoreStage,
        rtl: Bool,
        shelf: [Int],
        orderLines: Int,
        slots: Int,
        widths: [CGFloat]? = nil,
        coins: Int = 5,
        textHeight: (ToyStoreText, CGFloat, CGFloat) -> CGFloat
    ) -> ToyStoreLayout {
        let kindWidths = widths ?? Array(repeating: 1, count: shelf.count)
        let base = min(max(min(width / 393, height / 720), 0.72), 1.8)
        var best: ToyStoreLayout?
        var factor: CGFloat = 1
        while factor >= 0.55 {
            let tried = Self.attempt(
                width, height, stage, rtl, shelf, kindWidths, orderLines, slots, coins, base * factor, textHeight
            )
            best = tried.layout
            if tried.fits { return tried.layout }
            factor -= 0.05
        }
        // The loop runs at least once.
        return best!
    }

    private static func attempt(
        _ w: CGFloat,
        _ h: CGFloat,
        _ stage: ToyStoreStage,
        _ rtl: Bool,
        _ shelf: [Int],
        _ widths: [CGFloat],
        _ lines: Int,
        _ slotCount: Int,
        _ coinCount: Int,
        _ s: CGFloat,
        _ textHeight: (ToyStoreText, CGFloat, CGFloat) -> CGFloat
    ) -> (layout: ToyStoreLayout, fits: Bool) {
        let margin: CGFloat = min(14 * s, 26)
        let contentW: CGFloat = w - 2 * margin

        // Top bar (as in Letter Bridge): logo at the start, the speaker in the middle, close at the end.
        let barTop: CGFloat = 6 * s
        let logoH: CGFloat = 54 * s
        let logoW: CGFloat = logoH * 1.08
        let closeSize: CGFloat = 40 * s
        let speakerSize: CGFloat = 52 * s
        let barH: CGFloat = max(logoH, speakerSize)
        let logo = rtl
            ? ToyStoreBox.of(w - margin - logoW, barTop, logoW, logoH)
            : ToyStoreBox.of(margin, barTop, logoW, logoH)
        let closeY: CGFloat = barTop + (barH - closeSize) / 2
        let close = rtl
            ? ToyStoreBox.of(margin, closeY, closeSize, closeSize)
            : ToyStoreBox.of(w - margin - closeSize, closeY, closeSize, closeSize)
        let speaker = ToyStoreBox.of((w - speakerSize) / 2, barTop + (barH - speakerSize) / 2, speakerSize, speakerSize)

        // The title sign hangs on the awning, under the top bar.
        // The stars sit inside the gold frame with a clear gap (Android 2026-12-19, Minik-plus-fixes.pdf 3.2): the
        // sign is 16 wider and its text 8 further in on each side, so the title keeps the width it had.
        let signW: CGFloat = min(contentW - 4 * s, 346 * s)
        let signPadX: CGFloat = ToyStorePainter.signTextInset * s
        let signPadY: CGFloat = 9 * s
        let titleW: CGFloat = signW - 2 * signPadX
        let titleH: CGFloat = textHeight(.title, titleW, s)
        let sign = ToyStoreBox.of((w - signW) / 2, barTop + barH + 2 * s, signW, titleH + 2 * signPadY)
        let title = ToyStoreBox.of(sign.left + signPadX, sign.top + signPadY, titleW, titleH)
        let awningTop: CGFloat = barTop + 0.55 * barH
        let awningBottom: CGFloat = sign.top + 0.78 * sign.height

        // Minik's speech bubble.
        let pad: CGFloat = 12 * s
        let bubbleTop: CGFloat = sign.bottom + 8 * s
        let innerW: CGFloat = contentW - 2 * pad
        let headlineH: CGFloat = textHeight(.headline, innerW, s)
        let headline = ToyStoreBox.of(margin + pad, bubbleTop + pad, innerW, headlineH)

        // The bottom: the star pill, and the decoration gifts beside it.
        let pillH: CGFloat = 32 * s
        let pillW: CGFloat = pillH * 3.9
        let pill = ToyStoreBox.of((w - pillW) / 2, h - 8 * s - pillH, pillW, pillH)
        let buttonH: CGFloat = 54 * s
        let buttonW: CGFloat = min(contentW * 0.62, 250 * s)
        let button = ToyStoreBox.of((w - buttonW) / 2, pill.top - max(8 * s, 6) - buttonH, buttonW, buttonH)
        let giftSize: CGFloat = min(54 * s, (w - buttonW) / 2 - margin - 8 * s)
        let giftTop: CGFloat = h - 6 * s - giftSize
        let decorGifts: [ToyStoreBox] = giftSize >= 30
            ? [ToyStoreBox.of(margin, giftTop, giftSize, giftSize), ToyStoreBox.of(w - margin - giftSize, giftTop, giftSize, giftSize)]
            : []

        if stage == .count {
            // The order: one line per toy kind (picture + number), between dividers.
            let lineCount = CGFloat(lines)
            let lineGap: CGFloat = 18 * s
            let lineRoom: CGFloat = innerW - 16 * s - (lineCount - 1) * lineGap
            let lineH: CGFloat = min(58 * s, lineRoom / (lineCount * lineAspect))
            let lineW: CGFloat = lineH * lineAspect
            let linesW: CGFloat = lineCount * lineW + (lineCount - 1) * lineGap
            let orderBox = ToyStoreBox.of(margin + pad, headline.bottom + 8 * s, innerW, lineH + 12 * s)
            let firstLeft: CGFloat = (w - linesW) / 2
            var orderLines: [ToyStoreBox] = []
            for i in 0..<max(0, lines) {
                let k = rtl ? lines - 1 - i : i
                orderLines.append(ToyStoreBox.of(firstLeft + CGFloat(k) * (lineW + lineGap), orderBox.top + 6 * s, lineW, lineH))
            }
            let pillPadX: CGFloat = 14 * s
            let pillPadY: CGFloat = 6 * s
            let instructionH: CGFloat = textHeight(.instruction, innerW - 2 * pillPadX, s)
            let instructionPill = ToyStoreBox.of(margin + pad, orderBox.bottom + 8 * s, innerW, instructionH + 2 * pillPadY)
            let instruction = ToyStoreBox.of(
                instructionPill.left + pillPadX, instructionPill.top + pillPadY, innerW - 2 * pillPadX, instructionH
            )
            let bubble = ToyStoreBox(margin, bubbleTop, w - margin, instructionPill.bottom + pad)
            let tailH: CGFloat = 16 * s

            // The counter from the bottom up: its front above the Done button, the basket on it.
            let frontH: CGFloat = 30 * s
            let counterBottom: CGFloat = button.top - 10 * s
            let counterTop: CGFloat = counterBottom - frontH
            let registerW: CGFloat = 86 * s
            let registerH: CGFloat = 0.84 * registerW
            let registerBottom: CGFloat = counterTop + 0.3 * frontH
            let register = ToyStoreBox(w - margin - registerW, registerBottom - registerH, w - margin, registerBottom)
            let minikH: CGFloat = 128 * s
            let minikW: CGFloat = minikH * minikAspect
            let minikBottom: CGFloat = counterTop + 0.45 * frontH
            let minikLeft: CGFloat = margin - 4 * s
            let minik = ToyStoreBox(minikLeft, minikBottom - minikH, minikLeft + minikW, minikBottom)
            let freeLeft: CGFloat = minik.right + 4 * s
            let freeRight: CGFloat = register.left - 4 * s
            let basketW: CGFloat = min(176 * s, freeRight - freeLeft)
            let basketH: CGFloat = 0.56 * basketW
            let basketCx: CGFloat = (freeLeft + freeRight) / 2
            let basketBottom: CGFloat = counterTop + 0.4 * frontH
            let basket = ToyStoreBox(basketCx - basketW / 2, basketBottom - basketH, basketCx + basketW / 2, basketBottom)
            // Toys in the basket stand in its opening, in front of its far rim (the near rim hides only their feet).
            let basketArea = ToyStoreBox(
                basket.left + 0.1 * basketW, basket.top - 0.56 * basketH, basket.right - 0.1 * basketW, basket.top + 0.03 * basketH
            )
            let bandTop: CGFloat = min(basketArea.top, minik.top)

            // The shelves fill the room between the bubble's tail and the counter.
            let shelfTop: CGFloat = bubble.bottom + tailH + 6 * s
            let shelfBottom: CGFloat = bandTop - 6 * s
            let shelfLeft: CGFloat = margin + 4 * s
            let shelfRight: CGFloat = w - margin - 4 * s
            let shelfFit = fitShelf(shelf, widths: widths, width: shelfRight - shelfLeft - 16 * s, height: shelfBottom - shelfTop, scale: s)
            let toySize: CGFloat = shelfFit.size
            let plankH: CGFloat = plank * toySize
            let rowH: CGFloat = toySize + plankH + rowGap * toySize
            let rowsH: CGFloat = CGFloat(shelfFit.rows.count) * rowH
            let firstRowTop: CGFloat = shelfTop + max(0, (shelfBottom - shelfTop - rowsH) / 2)
            // Boxes kind by kind, in the shelf's order (the rows may hold the kinds in another order).
            var byKind: [[ToyStoreBox]] = Array(repeating: [], count: shelf.count)
            var planks: [CGFloat] = []
            for (r, row) in shelfFit.rows.enumerated() {
                let top: CGFloat = firstRowTop + CGFloat(r) * rowH + rowGap * toySize
                planks.append(top + toySize)
                let rowW = rowWidth(row, shelf: shelf, widths: widths, size: toySize)
                var x: CGFloat = (shelfLeft + shelfRight) / 2 - rowW / 2
                for (k, kind) in row.enumerated() {
                    if k > 0 { x += kindGap * toySize }
                    for j in 0..<max(0, shelf[kind]) {
                        if j > 0 { x += toyGap * toySize }
                        byKind[kind].append(ToyStoreBox.of(x, top, widths[kind] * toySize, toySize))
                        x += widths[kind] * toySize
                    }
                }
            }
            let toys = byKind.flatMap { $0 }
            let mirrored = rtl ? toys.map { ToyStoreBox(w - $0.right, $0.top, w - $0.left, $0.bottom) } : toys
            // The tail points down at Minik.
            let tailX: CGFloat = minik.left + 0.62 * minik.width
            let tailY: CGFloat = bubble.bottom + tailH

            let layout = ToyStoreLayout(
                stage: stage, scale: s, width: w, height: h, rtl: rtl, logo: logo, speaker: speaker, close: close,
                awningTop: awningTop, awningBottom: awningBottom, sign: sign, title: title,
                bubble: bubble, tailX: tailX, tailY: tailY, headline: headline, instruction: instruction,
                instructionPill: instructionPill, orderBox: orderBox, orderLines: orderLines,
                toys: mirrored, planks: planks, shelfLeft: shelfLeft, shelfRight: shelfRight,
                counterTop: counterTop, counterBottom: counterBottom, minik: minik, register: register,
                basket: basket, gift: nil, basketArea: basketArea, toySize: toySize, done: button,
                coins: [], equation: nil, label: nil, slots: [], pluses: [], equals: nil, total: nil, pay: nil,
                pill: pill, decorGifts: decorGifts, paid: nil, minus: nil, price: nil
            )
            let linesFit = lineH >= 40
            let toysFit = toySize >= minToyHeight(widths, square: 36) && !shelfFit.rows.isEmpty
                && rowsH <= shelfBottom - shelfTop + 0.5
            let counterFits = basketW >= 110 && minik.top >= tailY - 4
            return (layout, linesFit && toysFit && counterFits)
        }

        // Paying: the bubble holds the price sentence and the instruction.
        let instructionH: CGFloat = textHeight(.instruction, innerW, s)
        let instruction = ToyStoreBox.of(margin + pad, headline.bottom + 6 * s, innerW, instructionH)
        let bubble = ToyStoreBox(margin, bubbleTop, w - margin, instruction.bottom + pad)
        let tailH: CGFloat = 16 * s

        // From the bottom up: Pay, the equation, the coins, the counter.
        let eqPad: CGFloat = 10 * s
        let change = stage == .change
        // Change has no label over the equation ("Change:" over the 9 read as if Minik got 9 back; Android
        // 2026-12-19, Minik-plus-fixes.pdf 3.1): the panel closes around the row.
        let labelH: CGFloat = change ? 0 : textHeight(.label, contentW - 2 * eqPad, s)
        let labelGap: CGFloat = change ? 0 : 6 * s
        let n = change ? 1 : slotCount
        let slotsN = CGFloat(n)
        let eqInner: CGFloat = contentW - 2 * eqPad
        // The row in slot widths: slots and pluses, = and the total; or for change: paid - price = slot.
        let units: CGFloat = change
            ? 1 + plusW + totalW + equalsW + 1 + 4 * eqGap
            : slotsN + (slotsN - 1) * plusW + equalsW + totalW + 2 * slotsN * eqGap
        let slot: CGFloat = min(60 * s, eqInner / units)
        let equationH: CGFloat = eqPad + labelH + labelGap + slot + eqPad
        let equation = ToyStoreBox.of(margin, button.top - 10 * s - equationH, contentW, equationH)
        let label = ToyStoreBox.of(margin + eqPad, equation.top + eqPad, eqInner, labelH)
        var x: CGFloat = (w - slot * units) / 2
        let rowTop: CGFloat = label.bottom + labelGap
        var slotBoxes: [ToyStoreBox] = []
        var pluses: [ToyStoreBox] = []
        var paid: ToyStoreBox?
        var minus: ToyStoreBox?
        var price: ToyStoreBox?
        var total: ToyStoreBox?
        if change {
            paid = ToyStoreBox.of(x, rowTop, slot, slot)
            x += (1 + eqGap) * slot
            minus = ToyStoreBox.of(x, rowTop, plusW * slot, slot)
            x += (plusW + eqGap) * slot
            price = ToyStoreBox.of(x, rowTop - 0.04 * slot, totalW * slot, 1.08 * slot)
            x += (totalW + eqGap) * slot
        } else {
            for i in 0..<max(0, n) {
                if i > 0 {
                    pluses.append(ToyStoreBox.of(x, rowTop, plusW * slot, slot))
                    x += (plusW + eqGap) * slot
                }
                slotBoxes.append(ToyStoreBox.of(x, rowTop, slot, slot))
                x += (1 + eqGap) * slot
            }
        }
        let equals = ToyStoreBox.of(x, rowTop, equalsW * slot, slot)
        x += (equalsW + eqGap) * slot
        if change {
            slotBoxes.append(ToyStoreBox.of(x, rowTop, slot, slot))
        } else {
            total = ToyStoreBox.of(x, rowTop - 0.04 * slot, totalW * slot, 1.08 * slot)
        }

        let m = max(coinCount, 1)
        let coinsN = CGFloat(m)
        // Six coins (with the 10) stand a little closer, so each stays as big on the smallest phones.
        let coinGap: CGFloat = (m > 5 ? 5 : 8) * s
        let coin: CGFloat = min(66 * s, (contentW - (coinsN - 1) * coinGap) / coinsN)
        let coinsTop: CGFloat = equation.top - 10 * s - coin
        let coinsLeft: CGFloat = (w - (coinsN * coin + (coinsN - 1) * coinGap)) / 2
        var coins: [ToyStoreBox] = []
        for i in 0..<m {
            coins.append(ToyStoreBox.of(coinsLeft + CGFloat(i) * (coin + coinGap), coinsTop, coin, coin))
        }

        let frontH: CGFloat = 26 * s
        let counterBottom: CGFloat = coinsTop - 10 * s
        let counterTop: CGFloat = counterBottom - frontH
        let bandTop: CGFloat = bubble.bottom + tailH + 4 * s
        let band: CGFloat = counterTop - bandTop
        let minikH: CGFloat = min(170 * s, band + 0.45 * frontH)
        let minikW: CGFloat = minikH * minikAspect
        let minikBottom: CGFloat = counterTop + 0.45 * frontH
        let minikLeft: CGFloat = margin - 4 * s
        let minik = ToyStoreBox(minikLeft, minikBottom - minikH, minikLeft + minikW, minikBottom)
        let registerW: CGFloat = min(96 * s, 0.95 * band)
        let registerH: CGFloat = 0.84 * registerW
        let registerBottom: CGFloat = counterTop + 0.3 * frontH
        let register = ToyStoreBox(w - margin - registerW, registerBottom - registerH, w - margin, registerBottom)
        let freeLeft: CGFloat = minik.right + 6 * s
        let freeRight: CGFloat = register.left - 6 * s
        let giftH: CGFloat = min(band * 0.92, 150 * s, (freeRight - freeLeft) / giftAspect)
        let giftW: CGFloat = giftH * giftAspect
        let giftCx: CGFloat = (freeLeft + freeRight) / 2
        let giftBottom: CGFloat = counterTop + 0.25 * frontH
        let gift = ToyStoreBox(giftCx - giftW / 2, giftBottom - giftH, giftCx + giftW / 2, giftBottom)
        let tailX: CGFloat = minik.left + 0.62 * minik.width
        let tailY: CGFloat = bubble.bottom + tailH

        let layout = ToyStoreLayout(
            stage: stage, scale: s, width: w, height: h, rtl: rtl, logo: logo, speaker: speaker, close: close,
            awningTop: awningTop, awningBottom: awningBottom, sign: sign, title: title,
            bubble: bubble, tailX: tailX, tailY: tailY, headline: headline, instruction: instruction,
            instructionPill: nil, orderBox: nil, orderLines: [],
            toys: [], planks: [], shelfLeft: margin, shelfRight: w - margin,
            counterTop: counterTop, counterBottom: counterBottom, minik: minik, register: register,
            basket: nil, gift: gift, basketArea: nil, toySize: 0, done: nil,
            coins: coins, equation: equation, label: change ? nil : label, slots: slotBoxes, pluses: pluses,
            equals: equals, total: total, pay: button,
            pill: pill, decorGifts: decorGifts, paid: paid, minus: minus, price: price
        )
        let fits = band >= 80 * s && giftH >= 70 && slot >= 40 && coin >= 46 && minik.height >= 90
        return (layout, fits)
    }

    /// The least height a toy may have, for toys of `widths`: `square` for square toys; less when a
    /// wide toy is on the shelf, as a wide toy is as big to the eye (as much picture) at a smaller height.
    static func minToyHeight(_ widths: [CGFloat], square: CGFloat) -> CGFloat {
        square / max(1, widths.max() ?? 1).squareRoot()
    }

    /// `size` is the toys' height; `rows` lists the kinds (indexes into the shelf) on each shelf row.
    struct ShelfFit: Hashable, Sendable {
        let size: CGFloat
        let rows: [[Int]]
    }

    /// The biggest toy size for which `shelf` (toys per kind, each kind `widths` wide) fits
    /// `width` x `height`: kinds keep together on one shelf row, and a row holds kinds side by
    /// side while they fit, in the order of kinds that needs the fewest rows.
    static func fitShelf(_ shelf: [Int], widths: [CGFloat], width: CGFloat, height: CGFloat, scale s: CGFloat) -> ShelfFit {
        var size: CGFloat = min(76 * s, height)
        let orders = permutations(Array(shelf.indices))
        while size >= 24 {
            if let rows = pack(shelf, widths: widths, width: width, size: size, orders: orders),
               CGFloat(rows.count) * size * (1 + plank + rowGap) <= height {
                return ShelfFit(size: size, rows: rows)
            }
            size -= 1
        }
        let rows = pack(shelf, widths: widths, width: width, size: size, orders: orders) ?? [Array(shelf.indices)]
        return ShelfFit(size: size, rows: rows)
    }

    private static func pack(_ shelf: [Int], widths: [CGFloat], width: CGFloat, size: CGFloat, orders: [[Int]]) -> [[Int]]? {
        for kind in shelf.indices where rowWidth([kind], shelf: shelf, widths: widths, size: size) > width {
            return nil
        }
        var best: [[Int]]?
        for order in orders {
            var rows: [[Int]] = []
            for kind in order {
                if let last = rows.last, rowWidth(last + [kind], shelf: shelf, widths: widths, size: size) <= width {
                    rows[rows.count - 1].append(kind)
                } else {
                    rows.append([kind])
                }
            }
            if best == nil || rows.count < (best?.count ?? 0) {
                best = rows
            }
        }
        return best
    }

    /// Every order of `items` (a shelf has at most 5 kinds), the given order first.
    private static func permutations(_ items: [Int]) -> [[Int]] {
        guard items.count > 1 else { return [items] }
        var result: [[Int]] = []
        for (index, first) in items.enumerated() {
            var rest = items
            rest.remove(at: index)
            for tail in permutations(rest) {
                result.append([first] + tail)
            }
        }
        return result
    }

    private static func rowWidth(_ row: [Int], shelf: [Int], widths: [CGFloat], size: CGFloat) -> CGFloat {
        var w: CGFloat = CGFloat(max(row.count - 1, 0)) * kindGap * size
        for kind in row {
            let count = CGFloat(shelf[kind])
            w += count * widths[kind] * size + CGFloat(max(shelf[kind] - 1, 0)) * toyGap * size
        }
        return w
    }

    /// `n` places in the basket's `area`: bottom row first, filled from the start side.
    static func basketItems(area: ToyStoreBox, widths: [CGFloat], toySize: CGFloat, rtl: Bool) -> [ToyStoreBox] {
        let n = widths.count
        guard n > 0 else { return [] }
        var bestSize: CGFloat = 0
        var bestRows: [[Int]] = [Array(widths.indices)]
        for rows in 1...min(4, n) {
            let chunks = splitEvenly(widths, rows: rows)
            let units = chunks.map { row in row.reduce(CGFloat(0)) { $0 + widths[$1] } }.max() ?? 1
            // Rows overlap: each row stands 0.82 of a toy above the one in front of it.
            let byHeight = area.height / (1 + basketRow * CGFloat(chunks.count - 1))
            let size = min(area.width / units, byHeight, 0.8 * toySize)
            if size > bestSize + 0.5 {
                bestSize = size
                bestRows = chunks
            }
        }
        var boxes = Array(repeating: ToyStoreBox(0, 0, 0, 0), count: n)
        for (row, items) in bestRows.enumerated() {
            let rowW = items.reduce(CGFloat(0)) { $0 + widths[$1] } * bestSize
            let bottom = area.bottom - CGFloat(row) * bestSize * basketRow
            var x = rtl ? area.centerX + rowW / 2 : area.centerX - rowW / 2
            for i in items {
                let w = widths[i] * bestSize
                boxes[i] = rtl
                    ? ToyStoreBox(x - w, bottom - bestSize, x, bottom)
                    : ToyStoreBox(x, bottom - bestSize, x + w, bottom)
                x += rtl ? -w : w
            }
        }
        return boxes
    }

    /// `widths` in `rows` rows, in their order, with the widest row as narrow as it can be.
    private static func splitEvenly(_ widths: [CGFloat], rows: Int) -> [[Int]] {
        let n = widths.count
        var prefix = Array(repeating: CGFloat(0), count: n + 1)
        for i in 0..<n {
            prefix[i + 1] = prefix[i] + widths[i]
        }
        // best[k][i]: the widest row when the first i toys are in k rows; cut[k][i]: where the last row starts.
        let none = CGFloat.greatestFiniteMagnitude
        var best = Array(repeating: Array(repeating: none, count: n + 1), count: rows + 1)
        var cut = Array(repeating: Array(repeating: 0, count: n + 1), count: rows + 1)
        best[0][0] = 0
        if rows >= 1 {
            for k in 1...rows where k <= n {
                for i in k...n {
                    for j in (k - 1)..<i where best[k - 1][j] != none {
                        let widest = max(best[k - 1][j], prefix[i] - prefix[j])
                        if widest < best[k][i] {
                            best[k][i] = widest
                            cut[k][i] = j
                        }
                    }
                }
            }
        }
        var result: [[Int]] = []
        var i = n
        var k = rows
        while k >= 1 {
            let j = cut[k][i]
            result.insert(Array(j..<i), at: 0)
            i = j
            k -= 1
        }
        return result
    }
}
