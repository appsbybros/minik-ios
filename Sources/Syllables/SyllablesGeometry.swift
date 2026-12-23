import CoreGraphics
import Foundation

/// Where everything of the Clap the Syllables screen goes, in points, for a screen of any size (portrait): the top
/// bar (logo, speaker, close), the frosted panel (title and instruction), the picture card with Minik beside it, the
/// word panel, the answers and the star pill. Nothing overlaps; on small screens everything shrinks together.
/// Android SyllableGeometry / SyllableLayout (the boxes are Letter Bridge's, as Android uses letterbridge.Box).
struct SyllablesLayout: Hashable, Sendable {
    let scale: CGFloat
    let width: CGFloat
    let height: CGFloat
    let logo: LetterBridgeBox
    let speaker: LetterBridgeBox
    let close: LetterBridgeBox
    let panel: LetterBridgeBox
    /// Title and instruction, measured by the screen for the panel's inner width.
    let text: LetterBridgeBox
    let card: LetterBridgeBox
    let minik: LetterBridgeBox
    /// Where the clap's rays burst, over Minik's hands.
    let burst: LetterBridgeBox
    let wordPanel: LetterBridgeBox
    let word: LetterBridgeBox
    /// 1, 2, 3 (and 4), left to right in every language.
    let answers: [LetterBridgeBox]
    let pill: LetterBridgeBox
    let titleTextSize: CGFloat
    let instructionTextSize: CGFloat
}

enum SyllablesGeometry {
    /// Minik's picture (minik_plus_success, iOS minik_feedback_success) is 396 x 528.
    static let minikAspect: CGFloat = 396.0 / 528.0

    /// - Parameters:
    ///   - answers: how many answers (3 or 4).
    ///   - rtl: the interface runs right to left: the logo and Minik go right, the close button left.
    ///   - textHeight: the height of the title and instruction for an inner panel width and scale, in points.
    static func layout(
        width: CGFloat,
        height: CGFloat,
        answers: Int,
        rtl: Bool,
        textHeight: (CGFloat, CGFloat) -> CGFloat
    ) -> SyllablesLayout {
        let s = min(max(min(width / 400, height / 740), 0.8), 1.7)
        let m = 12 * s
        let top = 8 * s
        let icon = 50 * s

        let logoSize = 1.1 * icon
        let logoLeft = rtl ? width - m - logoSize : m
        let logo = LetterBridgeBox.of(logoLeft, top - 0.05 * icon, logoSize, logoSize)
        let close = LetterBridgeBox.of(rtl ? m : width - m - icon, top, icon, icon)
        let sp = 0.92 * icon
        let speaker = LetterBridgeBox.of(width / 2 - sp / 2, top + (icon - sp) / 2, sp, sp)

        let panelTop = max(logo.bottom, close.bottom) + 8 * s
        let padX = 16 * s
        let padY = 11 * s
        let panelWidth = width - 2 * m
        let textH = textHeight(panelWidth - 2 * padX, s)
        let panel = LetterBridgeBox(left: m, top: panelTop, right: width - m, bottom: panelTop + textH + 2 * padY)
        let text = LetterBridgeBox(left: m + padX, top: panelTop + padY, right: width - m - padX, bottom: panelTop + padY + textH)

        // The bottom: the star pill, and the answers above it.
        let pillH = 34 * s
        let pillW = min(width - 2 * m, 290 * s)
        let pillBottom = height - 14 * s
        let pill = LetterBridgeBox(left: width / 2 - pillW / 2, top: pillBottom - pillH, right: width / 2 + pillW / 2, bottom: pillBottom)
        let count = max(answers, 1)
        let gap = 14 * s
        var size = min((width - 2 * m - CGFloat(count - 1) * gap) / CGFloat(count), 92 * s)
        let g = 12 * s
        // The answers get smaller (not under 60) when the middle would be too low for the picture.
        func middle(_ answerSize: CGFloat) -> CGFloat {
            (pill.top - 14 * s - answerSize - g) - (panel.bottom + g)
        }
        while middle(size) < 260 * s && size > 60 {
            size -= 2
        }
        let answersTop = pill.top - 14 * s - size

        // The middle: the picture card with Minik beside it, and the word panel under them.
        let midTop = panel.bottom + g
        let midBottom = answersTop - g
        let avail = midBottom - midTop
        let wordH = min(max(0.2 * avail, 56 * s), 96 * s)
        let minikGap = 8 * s
        let contentW = width - 2 * m
        let byWidth = (contentW - minikGap) / (1 + 0.78 * minikAspect)
        let card = max(min(min(avail - wordH - g, byWidth), 340 * s), 40)
        let minikH = 0.78 * card
        let minikW = minikH * minikAspect
        let groupW = card + minikGap + minikW
        let stackH = card + g + wordH
        let cardTop = midTop + (avail - stackH) / 2
        let groupLeft = (width - groupW) / 2
        // Minik stands at the start of the line (left, or right in a right-to-left interface).
        let cardLeft = rtl ? groupLeft : groupLeft + minikW + minikGap
        let cardBox = LetterBridgeBox.of(cardLeft, cardTop, card, card)
        let minikLeft = rtl ? cardBox.right + minikGap : groupLeft
        let minik = LetterBridgeBox(left: minikLeft, top: cardBox.bottom - minikH, right: minikLeft + minikW, bottom: cardBox.bottom)
        let burst = LetterBridgeBox(
            left: max(minik.left - 0.15 * minikW, 0),
            top: max(minik.top - 0.3 * minikH, panel.bottom),
            right: min(minik.right + 0.15 * minikW, width),
            bottom: minik.top + 0.42 * minikH
        )
        let wordTop = cardBox.bottom + g
        let wordPanel = LetterBridgeBox(left: m, top: wordTop, right: width - m, bottom: wordTop + wordH)
        let word = LetterBridgeBox(
            left: wordPanel.left + 10 * s,
            top: wordPanel.top + 4 * s,
            right: wordPanel.right - 10 * s,
            bottom: wordPanel.bottom - 4 * s
        )

        // The answers, 1 to 4 from the left in every language (numbers read that way).
        let rowW = CGFloat(count) * size + CGFloat(count - 1) * gap
        let rowLeft = (width - rowW) / 2
        let answerBoxes = (0 ..< count).map { i in
            LetterBridgeBox.of(rowLeft + CGFloat(i) * (size + gap), answersTop, size, size)
        }

        return SyllablesLayout(
            scale: s,
            width: width,
            height: height,
            logo: logo,
            speaker: speaker,
            close: close,
            panel: panel,
            text: text,
            card: cardBox,
            minik: minik,
            burst: burst,
            wordPanel: wordPanel,
            word: word,
            answers: answerBoxes,
            pill: pill,
            titleTextSize: 21 * s,
            instructionTextSize: 16 * s
        )
    }
}
