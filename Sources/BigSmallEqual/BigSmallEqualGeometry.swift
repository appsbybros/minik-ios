import CoreGraphics

/// The texts the screen measures for the layout (Android BseText).
enum BigSmallEqualText: Hashable, Sendable {
    case title
    case instruction
}

/// Where everything of the Big · Small · Equal screen goes, in points, for a portrait screen of any size
/// (Android BseLayout): the top bar (logo, speaker, close; mirrored in right-to-left languages, as in the other
/// games), the title sign and the instruction, the two squares with the small dashed square between them, the
/// three sign buttons, and Minik's room below them (the floor, the rug, Minik and his school things) with the
/// star pill.
///
/// The squares and the signs are never mirrored: the left square stays on the left and the buttons read
/// "<  =  >" in every language, as maths is written left to right.
struct BigSmallEqualLayout: Hashable, Sendable {
    let scale: CGFloat
    let width: CGFloat
    let height: CGFloat
    let rtl: Bool
    let logo: BigSmallEqualBox
    let speaker: BigSmallEqualBox
    let close: BigSmallEqualBox
    let sign: BigSmallEqualBox
    let title: BigSmallEqualBox
    let instructionPill: BigSmallEqualBox
    let instruction: BigSmallEqualBox
    /// The room's back wall (rounded at the top) and the line where the floor starts.
    let wall: BigSmallEqualBox
    let floorTop: CGFloat
    let left: BigSmallEqualBox
    let slot: BigSmallEqualBox
    let right: BigSmallEqualBox
    /// The sign buttons, less, equal, greater, left to right in every language.
    let buttons: [BigSmallEqualBox]
    let minik: BigSmallEqualBox
    let rug: BigSmallEqualBox
    let backpack: BigSmallEqualBox
    /// School things on the rug (decoration), drawn in front of the backpack.
    let rugThings: [BigSmallEqualRugThing]
    let window: BigSmallEqualBox
    /// A shelf of books on the right wall, under the buttons; nil when the wall has no room for it.
    let shelf: BigSmallEqualBox?
    let nightstand: BigSmallEqualBox
    let bed: BigSmallEqualBox
    let pill: BigSmallEqualBox

    /// The squares' insides, where the things or the numbers go.
    var leftInner: BigSmallEqualBox { Self.inner(left) }
    var rightInner: BigSmallEqualBox { Self.inner(right) }

    private static func inner(_ b: BigSmallEqualBox) -> BigSmallEqualBox {
        let pad = 0.09 * b.width
        return BigSmallEqualBox(b.left + pad, b.top + pad, b.right - pad, b.bottom - pad)
    }
}

struct BigSmallEqualRugThing: Hashable, Sendable {
    let thing: BigSmallEqualThing
    let box: BigSmallEqualBox
}

enum BigSmallEqualGeometry {
    /// Minik's picture (minik_school_boy) is 385 x 425.
    static let minikAspect: CGFloat = 385.0 / 425.0

    /// The middle square and the gaps beside it, as parts of a big square.
    static let slotPart: CGFloat = 0.46
    static let slotGap: CGFloat = 0.06

    /// The stars' pill: one star per right answer of a level.
    static let pillAspect: CGFloat = 6.9

    static func layout(
        width: CGFloat,
        height: CGFloat,
        rtl: Bool,
        textHeight: (BigSmallEqualText, CGFloat, CGFloat) -> CGFloat
    ) -> BigSmallEqualLayout {
        let base = min(max(min(width / 393, height / 720), 0.72), 1.8)
        var best: BigSmallEqualLayout?
        var factor: CGFloat = 1
        while factor >= 0.55 - 0.0001 {
            let result = makeAttempt(width, height, rtl, base * factor, textHeight)
            best = result.layout
            if result.fits { return result.layout }
            factor -= 0.05
        }
        return best ?? makeAttempt(width, height, rtl, base * 0.55, textHeight).layout
    }

    // swiftlint:disable:next function_body_length
    private static func makeAttempt(
        _ w: CGFloat,
        _ h: CGFloat,
        _ rtl: Bool,
        _ s: CGFloat,
        _ textHeight: (BigSmallEqualText, CGFloat, CGFloat) -> CGFloat
    ) -> (layout: BigSmallEqualLayout, fits: Bool) {
        typealias Box = BigSmallEqualBox
        let margin = min(14 * s, 26)
        let contentW = w - 2 * margin

        // Top bar (as in the Toy Store): logo at the start, the speaker in the middle, close at the end.
        let barTop = 6 * s
        let logoH = 54 * s
        let logoW = logoH * 1.08
        let closeSize = 40 * s
        let speakerSize = 52 * s
        let barH = max(logoH, speakerSize)
        let logo = rtl ? Box.of(w - margin - logoW, barTop, logoW, logoH) : Box.of(margin, barTop, logoW, logoH)
        let closeY = barTop + (barH - closeSize) / 2
        let close = rtl
            ? Box.of(margin, closeY, closeSize, closeSize)
            : Box.of(w - margin - closeSize, closeY, closeSize, closeSize)
        let speaker = Box.of((w - speakerSize) / 2, barTop + (barH - speakerSize) / 2, speakerSize, speakerSize)

        // The title sign, and the instruction in a light pill under it.
        let signW = min(contentW - 20 * s, 330 * s)
        let signPadX = 30 * s
        let signPadY = 9 * s
        let titleW = signW - 2 * signPadX
        let titleH = textHeight(.title, titleW, s)
        let sign = Box.of((w - signW) / 2, barTop + barH + 4 * s, signW, titleH + 2 * signPadY)
        let title = Box.of(sign.left + signPadX, sign.top + signPadY, titleW, titleH)
        let pillPadX = 14 * s
        let pillPadY = 6 * s
        let instructionW = min(contentW - 16 * s, 360 * s)
        let instructionH = textHeight(.instruction, instructionW - 2 * pillPadX, s)
        let instructionPill = Box.of((w - instructionW) / 2, sign.bottom + 10 * s, instructionW, instructionH + 2 * pillPadY)
        let instruction = Box.of(
            instructionPill.left + pillPadX,
            instructionPill.top + pillPadY,
            instructionW - 2 * pillPadX,
            instructionH
        )
        let wallInset = min(10 * s, 18)
        let wallTop = sign.top + 0.5 * sign.height

        // The exercise: two big squares and the small one between them, always in this order.
        let units = 2 + slotPart + 2 * slotGap
        let square = min(contentW / units, 190 * s)
        let slotSize = slotPart * square
        let gap = slotGap * square
        let rowLeft = (w - square * units) / 2
        let button = min(0.58 * square, 104 * s)
        let pillH = 30 * s
        let pillTop = h - 8 * s - pillH
        let minikBottom = pillTop - 2 * s
        // Room Minik does not need (he is at most 210 points tall) widens the gaps above the squares and the
        // buttons a little, so the exercise does not crowd the top while the wall below stays empty.
        let baseGaps = 16 * s + 20 * s + 8 * s
        let slack = max(0, minikBottom - (instructionPill.bottom + square + button + baseGaps) - 210 * s)
        let extraTop = min(0.25 * slack, 18 * s)
        let extraMid = min(0.2 * slack, 14 * s)
        let exerciseTop = instructionPill.bottom + 16 * s + extraTop
        let left = Box.of(rowLeft, exerciseTop, square, square)
        let slot = Box.of(left.right + gap, exerciseTop + (square - slotSize) / 2, slotSize, slotSize)
        let right = Box.of(slot.right + gap, exerciseTop, square, square)

        // The sign buttons under them.
        let buttonGap = 0.3 * button
        let buttonsLeft = (w - (3 * button + 2 * buttonGap)) / 2
        let buttonsTop = left.bottom + 20 * s + extraMid
        let buttons = (0..<3).map { Box.of(buttonsLeft + CGFloat($0) * (button + buttonGap), buttonsTop, button, button) }

        // The bottom: the star pill on the rug; Minik sits on the rug at the left, his school bag at the right.
        let pillW = pillH * pillAspect
        let pill = Box.of((w - pillW) / 2, pillTop, pillW, pillH)
        let roomTop = buttons[0].bottom + 8 * s
        let minikH = min(210 * s, minikBottom - roomTop)
        let minikW = minikH * minikAspect
        let minik = Box(margin - 2 * s, minikBottom - minikH, margin - 2 * s + minikW, minikBottom)
        // The floor starts behind Minik's middle (he sits on it, in front of the wall).
        let floorTop = minik.top + 0.5 * minik.height
        let wall = Box(wallInset, wallTop, w - wallInset, floorTop)
        let rugH = max(h - floorTop, 1) * 0.9
        let rugTop = floorTop + 0.14 * (h - floorTop)
        let rug = Box(-0.04 * w, rugTop, 1.04 * w, rugTop + rugH * 1.1)

        let bagH = 0.54 * minikH
        let bagW = 0.86 * bagH
        let backpack = Box(w - margin - bagW, minikBottom - bagH, w - margin, minikBottom)
        // The lunch box, the bottle, the notebooks and an eraser between Minik and the bag.
        let freeLeft = minik.right - 0.04 * minikW
        let freeRight = backpack.left - 2 * s
        let thingH = min(0.34 * minikH, (freeRight - freeLeft) / 2.2)
        var rugThings: [BigSmallEqualRugThing] = []
        if freeRight - freeLeft > 1.6 * thingH {
            let lunchW = thingH * BigSmallEqualThing.lunchBox.aspect
            let bottleH = thingH * 1.2
            let bottleW = bottleH * BigSmallEqualThing.waterBottle.aspect
            let lunchLeft = freeLeft + 0.05 * thingH
            rugThings.append(BigSmallEqualRugThing(
                thing: .lunchBox,
                box: Box(lunchLeft, minikBottom - 0.55 * thingH - thingH, lunchLeft + lunchW, minikBottom - 0.55 * thingH)
            ))
            let bottleLeft = min(lunchLeft + lunchW + 0.1 * thingH, freeRight - bottleW)
            rugThings.append(BigSmallEqualRugThing(
                thing: .waterBottle,
                box: Box(bottleLeft, minikBottom - 0.6 * thingH - bottleH, bottleLeft + bottleW, minikBottom - 0.6 * thingH)
            ))
            let bookW = thingH * 1.05
            let bookLeft = lunchLeft + 0.35 * thingH
            rugThings.append(BigSmallEqualRugThing(
                thing: .notebook,
                box: Box(bookLeft, minikBottom - 0.62 * thingH, bookLeft + bookW, minikBottom - 0.05 * thingH)
            ))
            let eraserW = 0.62 * thingH
            let eraserLeft = min(bookLeft + bookW + 0.15 * thingH, freeRight - eraserW)
            rugThings.append(BigSmallEqualRugThing(
                thing: .eraser,
                box: Box(
                    eraserLeft,
                    minikBottom - 0.5 * thingH,
                    eraserLeft + eraserW,
                    minikBottom - 0.5 * thingH + eraserW / BigSmallEqualThing.eraser.aspect
                )
            ))
        }

        // The room's furniture, partly behind the squares as in the owner's picture.
        let window = Box(
            wall.left - 4 * s,
            wallTop + 0.18 * (floorTop - wallTop),
            wall.left + 0.2 * w,
            floorTop - 0.1 * (floorTop - wallTop)
        )
        let standH = min(0.36 * minikH, 0.2 * w)
        let nightstand = Box(w - wallInset - 0.9 * standH, floorTop - 0.55 * standH, w + 2 * s, floorTop + 0.45 * standH)
        // The shelf hangs on the right wall between the buttons and the lamp (whose top is 0.82 of the table's
        // height above the table), when it fits there whole.
        let shelfH = min(0.065 * w, 30 * s)
        let shelfW = min(0.22 * w, 4.2 * shelfH)
        let lampTop = nightstand.top - 0.82 * standH
        let shelfRoomTop = buttons[2].bottom + 8 * s
        var shelf: Box?
        if lampTop - 8 * s - shelfRoomTop >= shelfH {
            let top = (shelfRoomTop + lampTop - 8 * s - shelfH) / 2
            shelf = Box(w - wallInset - shelfW, top, w - wallInset + 4 * s, top + shelfH)
        }
        let bedH = 0.5 * minikH
        let bed = Box(-2 * s, floorTop - 0.5 * bedH, minik.left + 0.55 * minikW, floorTop + 0.5 * bedH)

        let layout = BigSmallEqualLayout(
            scale: s, width: w, height: h, rtl: rtl, logo: logo, speaker: speaker, close: close, sign: sign,
            title: title, instructionPill: instructionPill, instruction: instruction, wall: wall, floorTop: floorTop,
            left: left, slot: slot, right: right, buttons: buttons, minik: minik, rug: rug, backpack: backpack,
            rugThings: rugThings, window: window, shelf: shelf, nightstand: nightstand, bed: bed, pill: pill
        )
        let fits = minikH >= 110 * s && left.top >= instructionPill.bottom && square >= 96
        return (layout, fits)
    }
}
