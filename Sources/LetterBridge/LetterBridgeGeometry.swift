import CoreGraphics
import Foundation

/// A rectangle in points (Android: dp), plain Swift so the layout is unit tested. Android BridgeGeometry.kt's Box.
struct LetterBridgeBox: Hashable, Sendable {
    let left: CGFloat
    let top: CGFloat
    let right: CGFloat
    let bottom: CGFloat

    var width: CGFloat { right - left }
    var height: CGFloat { bottom - top }
    var centerX: CGFloat { (left + right) / 2 }
    var centerY: CGFloat { (top + bottom) / 2 }
    var center: CGPoint { CGPoint(x: centerX, y: centerY) }
    var rect: CGRect { CGRect(x: left, y: top, width: width, height: height) }

    static func of(_ left: CGFloat, _ top: CGFloat, _ width: CGFloat, _ height: CGFloat) -> LetterBridgeBox {
        LetterBridgeBox(left: left, top: top, right: left + width, bottom: top + height)
    }

    func overlaps(_ other: LetterBridgeBox, gap: CGFloat = 0) -> Bool {
        left < other.right + gap && other.left < right + gap && top < other.bottom + gap && other.top < bottom + gap
    }

    func contains(_ other: LetterBridgeBox) -> Bool {
        let eps: CGFloat = 0.01
        return other.left >= left - eps && other.right <= right + eps && other.top >= top - eps && other.bottom <= bottom + eps
    }
}

/// Where everything of the Letter Bridge screen goes, in points, for a screen of any size (portrait): the
/// top bar, the frosted panel (title, instruction, pictures), the scene (Minik, the bridge with its slots,
/// the flag, the river) and the tray (bricks and the star pill). Nothing overlaps; on small screens
/// everything shrinks together. Android BridgeLayout.
struct LetterBridgeLayout: Hashable, Sendable {
    let scale: CGFloat
    let width: CGFloat
    let height: CGFloat
    let logo: LetterBridgeBox
    let speaker: LetterBridgeBox
    let close: LetterBridgeBox
    let panel: LetterBridgeBox
    /// Title and instruction, measured by the screen for the panel's inner width.
    let text: LetterBridgeBox
    let pictures: [LetterBridgeBox]
    /// The drawn scene: from under the panel to the middle of the tray (the tray covers its bottom).
    let scene: LetterBridgeBox
    let slots: [LetterBridgeBox]
    let bridgeLeft: CGFloat
    let bridgeRight: CGFloat
    /// The top of both cliffs (the grass Minik and the flag stand on).
    let grassY: CGFloat
    /// Where the arch meets the river.
    let waterY: CGFloat
    let minik: LetterBridgeBox
    let flag: LetterBridgeBox
    let tray: LetterBridgeBox
    let bricks: [LetterBridgeBox]
    let pill: LetterBridgeBox
    let titleTextSize: CGFloat
    let instructionTextSize: CGFloat

    var slotSize: CGFloat { slots[0].width }
    var brickSize: CGFloat { bricks[0].width }

    /// The arrow from picture `i` to its slot: start (under the picture) and end (above the slot).
    func arrow(_ i: Int) -> (from: CGPoint, to: CGPoint) {
        LetterBridgeGeometry.arrowEnds(picture: pictures[i], panel: panel, slot: slots[i], scale: scale)
    }
}

enum LetterBridgeGeometry {
    /// Minik's picture (minik_plus_success, iOS minik_feedback_success) is 396 x 528.
    static let minikAspect: CGFloat = 396.0 / 528.0

    /// - Parameters:
    ///   - pictures: the number of slots on the bridge.
    ///   - showPictures: false for the Number Bridge and the Shape Bridge (Android ff0c637): no picture row and
    ///     no arrows, and the tray may hold fewer bricks than the bridge has slots.
    ///   - textHeight: the height of the title and instruction for an inner panel width and scale, in points
    ///     (the screen measures its real fonts; the text size setting is included).
    static func layout(
        width: CGFloat,
        height: CGFloat,
        pictures: Int,
        bricks: Int,
        rtl: Bool,
        showPictures: Bool = true,
        textHeight: (_ innerWidth: CGFloat, _ scale: CGFloat) -> CGFloat
    ) -> LetterBridgeLayout {
        precondition((1 ... 6).contains(pictures) && bricks >= 1 && (!showPictures || bricks >= pictures))
        let base = min(max(min(width / 393, height / 700), 0.72), 1.8)
        var best: LetterBridgeLayout?
        // Android's float loop tries 1.0, 0.95 ... 0.6 (its last step falls just under 0.55).
        for step in 0 ... 8 {
            let factor = 1 - 0.05 * CGFloat(step)
            let candidate = attempt(width, height, pictures, bricks, rtl, showPictures, base * factor, textHeight)
            best = candidate.layout
            if candidate.fits { return candidate.layout }
        }
        return best!
    }

    // swiftlint:disable:next function_body_length
    private static func attempt(
        _ w: CGFloat,
        _ h: CGFloat,
        _ n: Int,
        _ m: Int,
        _ rtl: Bool,
        _ showPictures: Bool,
        _ s: CGFloat,
        _ textHeight: (CGFloat, CGFloat) -> CGFloat
    ) -> (layout: LetterBridgeLayout, fits: Bool) {
        let margin = min(14 * s, 26)
        let pad = 12 * s

        // Top bar: logo at the start, the speaker in the middle, close at the end (start = right in RTL).
        let barTop = 6 * s
        let logoH = 54 * s
        let logoW = logoH * 1.08
        let closeSize = 40 * s
        let speakerSize = 52 * s
        let barH = max(logoH, speakerSize)
        let startX = margin
        let endX = w - margin
        let logo = rtl ? LetterBridgeBox.of(endX - logoW, barTop, logoW, logoH) : LetterBridgeBox.of(startX, barTop, logoW, logoH)
        let closeY = barTop + (barH - closeSize) / 2
        let close = rtl
            ? LetterBridgeBox.of(startX, closeY, closeSize, closeSize)
            : LetterBridgeBox.of(endX - closeSize, closeY, closeSize, closeSize)
        let speaker = LetterBridgeBox.of((w - speakerSize) / 2, barTop + (barH - speakerSize) / 2, speakerSize, speakerSize)

        // Panel: title + instruction + the pictures in one row.
        let panelTop = barTop + barH + 6 * s
        let innerW = w - 2 * margin - 2 * pad
        let picGap = 10 * s
        let pic = min(104 * s, (innerW - CGFloat(n - 1) * picGap) / CGFloat(n))
        let textH = textHeight(innerW, s)
        let textBox = LetterBridgeBox.of(margin + pad, panelTop + pad, innerW, textH)
        let picTop = textBox.bottom + 10 * s
        let picsW = CGFloat(n) * pic + CGFloat(n - 1) * picGap
        let picLeft = (w - picsW) / 2
        let pictureBoxes = showPictures
            ? (0 ..< n).map { LetterBridgeBox.of(picLeft + CGFloat($0) * (pic + picGap), picTop, pic, pic) }
            : []
        let panel = LetterBridgeBox(
            left: margin, top: panelTop, right: w - margin, bottom: showPictures ? picTop + pic + pad : textBox.bottom + pad
        )

        // Tray: bricks in one row, or two rows when one row would make them too small.
        let brickGap = 10 * s
        let oneRow = (innerW - CGFloat(m - 1) * brickGap) / CGFloat(m)
        let cols = (m <= 4 || oneRow >= 58 * s) ? m : Int((CGFloat(m) / 2).rounded(.up))
        let rows = Int((CGFloat(m) / CGFloat(cols)).rounded(.up))
        let brick = min(76 * s, (innerW - CGFloat(cols - 1) * brickGap) / CGFloat(cols))
        let pillH = 32 * s
        let pillW = pillH * 3.9
        let trayH = pad + CGFloat(rows) * brick + CGFloat(rows - 1) * brickGap + 10 * s + pillH + pad
        let trayBottom = h - 8 * s
        let tray = LetterBridgeBox(left: margin, top: trayBottom - trayH, right: w - margin, bottom: trayBottom)
        var brickBoxes: [LetterBridgeBox] = []
        for row in 0 ..< rows {
            let inRow = min(cols, m - row * cols)
            let rowW = CGFloat(inRow) * brick + CGFloat(inRow - 1) * brickGap
            let left = (w - rowW) / 2
            let top = tray.top + pad + CGFloat(row) * (brick + brickGap)
            for column in 0 ..< inRow {
                brickBoxes.append(LetterBridgeBox.of(left + CGFloat(column) * (brick + brickGap), top, brick, brick))
            }
        }
        let pill = LetterBridgeBox.of((w - pillW) / 2, brickBoxes[brickBoxes.count - 1].bottom + 10 * s, pillW, pillH)

        // Scene: between the panel and the tray.
        let sceneTop = panel.bottom + 4 * s
        let sceneBottom = tray.top - 4 * s
        let avail = sceneBottom - sceneTop
        let slotGap = 6 * s
        let bridgeEnd = 10 * s
        let edge = 8 * s
        // Width: Minik's zone at the left, the slots, the flag's zone at the right.
        let byWidth = (w - 2 * edge - CGFloat(n - 1) * slotGap - 2 * bridgeEnd) / (CGFloat(n) + minikZone + flagZone)
        // Height: arrows, the slot row and its arc, the arch, some river.
        let byHeight = avail / sceneSlots
        let slot = min(byWidth, byHeight, 70 * s)
        let lift = 0.14 * slot
        let extra = max(0, avail - sceneSlots * slot)
        // Without pictures there are no arrows, and the panel is short: the bridge moves down to the middle of
        // the scene (sky above it, the river below), instead of hanging over a deep canyon (Android 48c6891).
        let arrowsH = showPictures ? 0.75 * slot + min(extra * 0.6, 0.9 * slot) : 0.75 * slot + extra * 0.45
        let slotsW = CGFloat(n) * slot + CGFloat(n - 1) * slotGap
        let minikZoneRight = edge + minikZone * slot
        let flagZoneLeft = w - edge - flagZone * slot
        let centerX = (minikZoneRight + flagZoneLeft) / 2
        let bridgeLeft = centerX - slotsW / 2 - bridgeEnd
        let bridgeRight = centerX + slotsW / 2 + bridgeEnd
        let rowTop = sceneTop + arrowsH
        let slotBoxes = (0 ..< n).map { i -> LetterBridgeBox in
            let t: CGFloat = n == 1 ? 0 : CGFloat(i) / CGFloat(n - 1) * 2 - 1
            return LetterBridgeBox.of(centerX - slotsW / 2 + CGFloat(i) * (slot + slotGap), rowTop + lift * t * t, slot, slot)
        }
        let outerBottom = slotBoxes.map(\.bottom).max() ?? rowTop
        let grassY = outerBottom + 0.06 * slot
        let waterY = outerBottom + 1.1 * slot

        // Minik stands on the left cliff next to the bridge, below the arrows, inside the screen.
        let minikBottom = grassY + 0.04 * slot
        let minikRight = bridgeLeft + 0.5 * bridgeEnd
        var minikTop = max(sceneTop + 0.4 * arrowsH, grassY - minikHeight * slot)
        minikTop = max(minikTop, minikBottom - (minikRight - edge) / minikAspect)
        // Where the first arrow is left of Minik's right side, it must be above Minik's head.
        let firstArrow = showPictures
            ? arrowEnds(picture: pictureBoxes[0], panel: panel, slot: slotBoxes[0], scale: s)
            : (from: CGPoint.zero, to: CGPoint.zero)
        let from = firstArrow.from
        let to = firstArrow.to
        let clearX = minikRight + 4 * s
        if showPictures && from.x < clearX {
            let yClear: CGFloat
            if to.x > from.x {
                let fraction = min(max((clearX - from.x) / (to.x - from.x), 0), 1)
                yClear = from.y + fraction * (to.y - from.y)
            } else {
                yClear = to.y
            }
            minikTop = max(minikTop, yClear + 4 * s)
        }
        let minikH = minikBottom - minikTop
        let minik = LetterBridgeBox(left: minikRight - minikH * minikAspect, top: minikTop, right: minikRight, bottom: minikBottom)

        // The flag stands on the right cliff.
        let poleX = bridgeRight + 0.32 * slot
        let flag = LetterBridgeBox(left: poleX - 0.1 * slot, top: grassY - 1.55 * slot, right: poleX + 0.95 * slot, bottom: grassY + 0.05 * slot)

        let scene = LetterBridgeBox(left: 0, top: sceneTop, right: w, bottom: tray.top + trayH / 2)
        let layout = LetterBridgeLayout(
            scale: s, width: w, height: h,
            logo: logo, speaker: speaker, close: close,
            panel: panel, text: textBox, pictures: pictureBoxes,
            scene: scene, slots: slotBoxes, bridgeLeft: bridgeLeft, bridgeRight: bridgeRight,
            grassY: grassY, waterY: waterY, minik: minik, flag: flag,
            tray: tray, bricks: brickBoxes, pill: pill,
            titleTextSize: 21 * s, instructionTextSize: 16 * s
        )
        // Without pictures the bricks on the bridge may be a little smaller (they shrink in from the tray's 46).
        let fits = (!showPictures || pic >= 50) && brick >= 46 && slot >= (showPictures ? 38 : 33)
            && minik.height >= 1.2 * slot
            && minik.left >= 0 && flag.right <= w - 2 && waterY <= sceneBottom + 0.5 * slot
            && avail >= sceneSlots * slot - 0.5
        return (layout, fits)
    }

    static func arrowEnds(
        picture: LetterBridgeBox,
        panel: LetterBridgeBox,
        slot: LetterBridgeBox,
        scale: CGFloat
    ) -> (from: CGPoint, to: CGPoint) {
        (CGPoint(x: picture.centerX, y: panel.bottom + 4 * scale), CGPoint(x: slot.centerX, y: slot.top - 5 * scale))
    }

    /// Minik is this many slots tall at most.
    private static let minikHeight: CGFloat = 1.75

    /// Room for Minik left of the bridge and for the flag right of it, in slots.
    private static let minikZone: CGFloat = (minikHeight + 0.05) * minikAspect
    private static let flagZone: CGFloat = 1.3

    /// The scene needs this many slot heights: arrows, the arc, a slot, the arch, some river.
    private static let sceneSlots: CGFloat = 0.75 + 0.14 + 1 + 1.1 + 0.45
}
