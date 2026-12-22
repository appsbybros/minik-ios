import CoreGraphics
import Foundation

// Where everything of the Magic Lab goes, in points, for a screen of any size. Android magiclab/LabGeometry.kt
// (dp there, points here), unit tested.

typealias LabBox = LetterBridgeBox

/// The texts the screen measures for its layout.
enum LabText: Hashable, Sendable {
    case title, stage, instruction, target
}

/// What the screen shows: a task (with its kind of target), Minik's lesson, or a panel (entry, book, unit end).
enum LabScreen: Hashable, Sendable {
    case task, teach, panel
}

/// The big text in the bubble: a syllable or a letter (very big), a word (big, in a yellow frame), a sentence (in a
/// yellow frame, may take two lines), or none. `picture`: a picture in the bubble too (potions alone, the dagesh
/// "first sound of the picture").
enum TargetKind: Hashable, Sendable {
    case none, syllable, word, sentence, letterPicture, picture

    /// The text size (Android sp).
    var size: CGFloat {
        switch self {
        case .syllable, .letterPicture: return 54
        case .word: return 38
        case .sentence: return 27
        case .none, .picture: return 0
        }
    }

    var framed: Bool { self == .word || self == .sentence }
}

struct LabLayout: Hashable, Sendable {
    var scale: CGFloat
    var width: CGFloat
    var height: CGFloat
    var rtl: Bool
    var logo: LabBox
    var speaker: LabBox
    var close: LabBox
    var sign: LabBox
    var title: LabBox
    var stagePill: LabBox
    /// The lab's lavender back wall, behind everything under the sign.
    var wall: LabBox
    var floorTop: CGFloat
    /// The white speech bubble; its tail points down to Minik.
    var bubble: LabBox
    var instruction: LabBox
    /// The big text (and its yellow frame when the target is framed).
    var target: LabBox
    var targetFrame: LabBox
    /// A picture in the bubble (potions and dagesh alone), or an empty box.
    var targetPicture: LabBox
    /// The answer cards (three, or two for שׁ and שׂ), centred.
    var cards: [LabBox]
    /// Up to five potion bottles standing on `shelf`.
    var bottles: [LabBox]
    var shelf: LabBox
    /// Minik's lesson: the letter card, the word's picture card and the buttons under them.
    var teachLetter: LabBox
    var teachPicture: LabBox
    var teachButtons: LabBox
    /// Panels (entry, unit end): between the sign and Minik. The book reaches down to the pill.
    var panel: LabBox
    var book: LabBox
    var minik: LabBox
    var cauldron: LabBox
    var table: LabBox
    var pill: LabBox
}

enum LabGeometry {
    /// Minik the wizard (magic_lab_minik) is 322 x 370.
    static let minikAspect: CGFloat = 322 / 370
    /// A bottle is this wide for its height.
    static let bottleAspect: CGFloat = 0.6

    static func pillAspect(_ stars: Int) -> CGFloat { 0.7 + 0.78 * CGFloat(stars) }

    /// `textHeight(text, width, scale)`: the height of one of the screen's texts at that width and scale.
    static func layout(
        width: CGFloat, height: CGFloat, rtl: Bool, screen: LabScreen, target: TargetKind, bottles: Int, stars: Int,
        cards: Int = 3, textHeight: (LabText, CGFloat, CGFloat) -> CGFloat
    ) -> LabLayout {
        let base = min(max(min(width / 393, height / 720), 0.72), 1.8)
        var best: LabLayout?
        var factor: CGFloat = 1
        while factor >= 0.5 - 0.0001 {
            let (l, fits) = attempt(width, height, rtl, screen, target, bottles, stars, cards, base * factor, textHeight)
            best = l
            if fits { return l }
            factor -= 0.05
        }
        return best!
    }

    private static func attempt(
        _ w: CGFloat, _ h: CGFloat, _ rtl: Bool, _ screen: LabScreen, _ kind: TargetKind, _ bottleCount: Int, _ stars: Int,
        _ cardCount: Int, _ s: CGFloat, _ textHeight: (LabText, CGFloat, CGFloat) -> CGFloat
    ) -> (LabLayout, Bool) {
        let margin = min(14 * s, 26)
        let contentW = min(w - 2 * margin, 420 * s)
        let left = (w - contentW) / 2

        // Top bar (as in the other Plus games): logo at the start, the speaker in the middle, close at the end.
        let barTop = 6 * s
        let logoH = 54 * s
        let logoW = logoH * 1.08
        let closeSize = 40 * s
        let speakerSize = 52 * s
        let barH = max(logoH, speakerSize)
        let logo = rtl ? LabBox.of(w - margin - logoW, barTop, logoW, logoH) : LabBox.of(margin, barTop, logoW, logoH)
        let closeY = barTop + (barH - closeSize) / 2
        let close = rtl ? LabBox.of(margin, closeY, closeSize, closeSize) : LabBox.of(w - margin - closeSize, closeY, closeSize, closeSize)
        let speaker = LabBox.of((w - speakerSize) / 2, barTop + (barH - speakerSize) / 2, speakerSize, speakerSize)

        // The title on its sign, and the stage in a small pill under it.
        let signW = min(contentW - 16 * s, 320 * s)
        let signPadX = 34 * s
        let signPadY = 8 * s
        let titleW = signW - 2 * signPadX
        let titleH = textHeight(.title, titleW, s)
        let sign = LabBox.of((w - signW) / 2, barTop + barH + 2 * s, signW, titleH + 2 * signPadY)
        let title = LabBox.of(sign.left + signPadX, sign.top + signPadY, titleW, titleH)
        let stagePadX = 14 * s
        let stageW = min(contentW - 60 * s, 260 * s)
        let stageH = textHeight(.stage, stageW - 2 * stagePadX, s) + 8 * s
        let stagePill = LabBox.of((w - stageW) / 2, sign.bottom + 6 * s, stageW, stageH)

        // The bottom: the star pill, and Minik with the cauldron and the potion table on the floor above it.
        let pillH = 28 * s
        let pillW = pillH * pillAspect(stars)
        let pill = LabBox.of((w - pillW) / 2, h - 8 * s - pillH, pillW, pillH)
        let sceneBottom = pill.top - 4 * s

        // The bubble: the instruction, then the big target.
        let bubblePad = 12 * s
        let bubbleW = contentW
        let instructionW = bubbleW - 2 * 16 * s
        let instructionH = screen == .panel ? 0 : textHeight(.instruction, instructionW, s)
        let framePad = kind.framed ? 8 * s : 0
        let pictureSide: CGFloat
        switch kind {
        case .picture: pictureSide = 92 * s
        case .letterPicture: pictureSide = 80 * s
        default: pictureSide = 0
        }
        let targetTextW = kind == .letterPicture ? (instructionW - pictureSide - 24 * s) / 2 : instructionW - 2 * framePad - 12 * s
        let targetTextH = kind.size > 0 && screen == .task ? textHeight(.target, targetTextW, s) : 0
        let targetH = screen == .task ? max(targetTextH + 2 * framePad, pictureSide) : 0
        let gapIn: CGFloat = targetH > 0 ? 6 * s : 0
        let bubbleH = 2 * bubblePad + instructionH + gapIn + targetH
        let tail = 14 * s

        // The answers: three cards or a shelf of bottles.
        let cardGap = 10 * s
        let cardW = (contentW - 2 * cardGap) / 3
        let cardH = cardW * 1.1
        let teachH = min(cardW * 1.25, 150 * s)
        let teachButtonsH = 46 * s
        let middleH: CGFloat
        switch screen {
        case .task: middleH = cardH
        case .teach: middleH = teachH + 10 * s + teachButtonsH
        case .panel: middleH = 0
        }

        let bubbleTop0 = stagePill.bottom + 8 * s
        let minikMinH = 110 * s
        let minikMaxH = 230 * s
        let needed = bubbleH + tail + 10 * s + middleH + 12 * s
        let room = sceneBottom - bubbleTop0 - needed
        // Spare height: a little more air around the task, the rest to Minik and his cauldron.
        let spare = max(0, room - minikMaxH)
        let airTop = min(0.25 * spare, 24 * s)
        let airMid = min(0.25 * spare, 26 * s)
        let bubble = LabBox.of(left, bubbleTop0 + airTop, bubbleW, bubbleH)
        let instruction = LabBox.of(left + 16 * s, bubble.top + bubblePad, instructionW, instructionH)
        let targetTop = instruction.bottom + gapIn
        let targetFrameW: CGFloat
        switch kind {
        case .sentence: targetFrameW = instructionW
        case .word: targetFrameW = min(instructionW, max(0.62 * instructionW, 190 * s))
        default: targetFrameW = instructionW
        }
        let targetFrame = LabBox.of((w - targetFrameW) / 2, targetTop, targetFrameW, targetH)
        let target: LabBox
        let targetPicture: LabBox
        switch kind {
        case .picture:
            target = LabBox.of(w / 2, targetTop, 0, 0)
            targetPicture = LabBox.of((w - pictureSide) / 2, targetTop, pictureSide, pictureSide)
        case .letterPicture:
            // The bare letter and the picture side by side (the letter at the start of the line).
            let total = targetTextW + 24 * s + pictureSide
            let x0 = (w - total) / 2
            target = LabBox.of(rtl ? x0 + pictureSide + 24 * s : x0, targetTop + (targetH - targetTextH) / 2, targetTextW, targetTextH)
            targetPicture = LabBox.of(rtl ? x0 : x0 + targetTextW + 24 * s, targetTop, pictureSide, pictureSide)
        default:
            target = LabBox(left: targetFrame.left + framePad, top: targetTop + framePad,
                            right: targetFrame.right - framePad, bottom: targetTop + framePad + targetTextH)
            targetPicture = LabBox.of(w / 2, targetTop, 0, 0)
        }

        let middleTop = bubble.bottom + tail + 10 * s + airMid
        // Fewer cards keep their size and sit in the middle (the answer's place is random anyway).
        let nCards = min(max(cardCount, 1), 3)
        let cardsLeft = (w - (CGFloat(nCards) * cardW + CGFloat(nCards - 1) * cardGap)) / 2
        let cards = (0 ..< nCards).map { i in LabBox.of(cardsLeft + CGFloat(i) * (cardW + cardGap), middleTop, cardW, cardH) }
        // Bottles: as tall as a card when they fit, on a shelf.
        let n = min(max(bottleCount, 1), 5)
        let bottleGap = 8 * s
        let bottleH = min(cardH * 0.92, (contentW - CGFloat(n - 1) * bottleGap) / CGFloat(n) / bottleAspect)
        let bottleW = bottleH * bottleAspect
        let bottlesLeft = (w - (CGFloat(n) * bottleW + CGFloat(n - 1) * bottleGap)) / 2
        let bottleTop = middleTop + (cardH - bottleH) - 8 * s
        let bottles = (0 ..< n).map { i in LabBox.of(bottlesLeft + CGFloat(i) * (bottleW + bottleGap), bottleTop, bottleW, bottleH) }
        let shelf = LabBox(left: left + 4 * s, top: bottleTop + bottleH - 2 * s, right: left + contentW - 4 * s, bottom: bottleTop + bottleH + 10 * s)

        let teachW = (contentW - cardGap) / 2
        let teachTop = middleTop
        let teachLetter = LabBox.of(rtl ? left + teachW + cardGap : left, teachTop, teachW, teachH)
        let teachPicture = LabBox.of(rtl ? left : left + teachW + cardGap, teachTop, teachW, teachH)
        let teachButtons = LabBox.of(left, teachTop + teachH + 10 * s, contentW, teachButtonsH)

        // Minik and the cauldron stand on the floor below the answers.
        let sceneTop = screen == .panel ? sign.bottom + 0.55 * (sceneBottom - sign.bottom) : middleTop + middleH + 12 * s
        let minikH = max(min(minikMaxH, sceneBottom - sceneTop), 0)
        let minikW = minikH * minikAspect
        let minik = LabBox(left: left - 4 * s, top: sceneBottom - minikH, right: left - 4 * s + minikW, bottom: sceneBottom)
        let cauldronW = min(0.36 * contentW, 1.05 * minikH)
        let cauldronH = 0.82 * cauldronW
        let cauldronLeft = max(minik.right - 0.18 * minikW, w / 2 - 0.42 * cauldronW)
        let cauldron = LabBox(left: cauldronLeft, top: sceneBottom - cauldronH, right: cauldronLeft + cauldronW, bottom: sceneBottom)
        let tableW = max(min(0.3 * contentW, left + contentW - cauldron.right - 4 * s), 0)
        let tableH = 0.42 * cauldronH
        let table = LabBox(left: left + contentW - tableW, top: sceneBottom - tableH, right: left + contentW, bottom: sceneBottom)
        let floorTop = sceneBottom - 0.42 * max(minikH, cauldronH)
        let wallTop = sign.top + 0.5 * sign.height
        let wallInset = min(8 * s, 16)
        let wall = LabBox(left: wallInset, top: wallTop, right: w - wallInset, bottom: floorTop)

        let panel = LabBox(left: left, top: stagePill.top, right: left + contentW, bottom: max(stagePill.top + 40 * s, minik.top - 6 * s))
        let book = LabBox(left: left, top: sign.bottom + 8 * s, right: left + contentW, bottom: pill.top - 8 * s)

        let layout = LabLayout(
            scale: s, width: w, height: h, rtl: rtl, logo: logo, speaker: speaker, close: close, sign: sign, title: title,
            stagePill: stagePill, wall: wall, floorTop: floorTop, bubble: bubble, instruction: instruction, target: target,
            targetFrame: targetFrame, targetPicture: targetPicture, cards: cards, bottles: bottles, shelf: shelf,
            teachLetter: teachLetter, teachPicture: teachPicture, teachButtons: teachButtons, panel: panel, book: book,
            minik: minik, cauldron: cauldron, table: table, pill: pill
        )
        let fits = minikH >= minikMinH && cardW >= 72 && (screen != .task || middleTop + cardH <= sceneBottom - minikMinH)
        return (layout, fits)
    }
}
