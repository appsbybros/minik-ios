import CoreText
import SwiftUI
import UIKit

/// The small views of the Clap the Syllables screen (Android syllables/SyllableViews.kt and BseStarPillView), drawn
/// in code with the same sizes and colours.
enum SyllablesPieces {
    /// SyllableWordView's colours.
    static let ink = MinikPretty.color(0x4A2FBF)
    static let litInk = MinikPretty.color(0xB4380C)

    /// The word under the picture, in its parts. Joined (`split` 0), it reads as one word; split (1), the parts move
    /// apart on soft pills, and part `lit` lights up yellow. Hebrew parts run right to left (`rtl`). The size: the
    /// word's ink fills about 60% of the height (Hebrew vowel marks below need room), and the split word, with its
    /// gaps and pills, fits the width.
    static func drawWord(_ context: GraphicsContext, size: CGSize, parts: [String], rtl: Bool, split: CGFloat, lit: Int) {
        let w = size.width
        let h = size.height
        guard !parts.isEmpty, w > 0, h > 0 else { return }
        let lines = parts.map { SyllablesGlyphs.line($0) }
        guard let whole = SyllablesGlyphs.line(parts.joined()) else { return }
        let padX = 0.16 * h
        let gap = 0.18 * h
        let inkHeight100 = max(whole.ink.height, 1)
        let bySize = SyllablesGlyphs.referenceSize * 0.6 * h / inkHeight100
        let widths100 = lines.map { $0?.advance ?? 0 }
        let splitWidth100 = widths100.reduce(0, +)
        let room = w - CGFloat(parts.count - 1) * gap - CGFloat(parts.count) * 2 * padX
        let byWidth = splitWidth100 > 0 ? SyllablesGlyphs.referenceSize * room / splitWidth100 : bySize
        let textSize = max(min(bySize, byWidth), 1)
        let factor = textSize / SyllablesGlyphs.referenceSize
        let partWidths = widths100.map { $0 * factor }
        // Joined: the parts touch; split: padding on each side and a gap between.
        let splitValue = min(max(split, 0), 1)
        let pad = padX * splitValue
        let space = gap * splitValue
        let total = partWidths.reduce(0, +) + CGFloat(parts.count) * 2 * pad + CGFloat(parts.count - 1) * space
        var x = (w - total) / 2
        // The ink of the whole word centred vertically.
        let baseline = h / 2 - whole.ink.midY * factor
        let pillTop = baseline + whole.ink.minY * factor - 0.14 * h
        let pillBottom = baseline + whole.ink.maxY * factor + 0.12 * h
        let order: [Int] = rtl ? Array(parts.indices.reversed()) : Array(parts.indices)
        for i in order {
            let pw = partWidths[i] + 2 * pad
            if splitValue > 0 {
                let rect = CGRect(x: x, y: max(pillTop, 1), width: pw, height: min(pillBottom, h - 1) - max(pillTop, 1))
                let shape = Path(roundedRect: rect, cornerRadius: 0.22 * rect.height, style: .circular)
                let isLit = i == lit
                context.fill(shape, with: .color(MinikPretty.color(isLit ? 0xFFD94A : 0xF3EFFF, opacity: Double(splitValue))))
                context.stroke(
                    shape,
                    with: .color(MinikPretty.color(isLit ? 0xF0A202 : 0xB9A8F7, opacity: Double(splitValue))),
                    lineWidth: 0.03 * h
                )
            }
            if let line = lines[i] {
                SyllablesGlyphs.fill(context, line, size: textSize, x: x + pad, baseline: baseline, color: i == lit ? litInk : ink)
            }
            x += pw + space
        }
    }

    /// An answer button's look (ClapAnswerView.State).
    enum AnswerState: Hashable, Sendable {
        case normal
        case right
        case wrong
        case tried

        /// shadow, face, frame, ink.
        var colors: (shadow: Color, face: Color, frame: Color, ink: Color) {
            switch self {
            case .right:
                return (MinikPretty.color(0x9BD8A9), MinikPretty.color(0xE6F8EA), MinikPretty.color(0x2FA552), MinikPretty.color(0x1E7A3A))
            case .wrong:
                return (MinikPretty.color(0xF1B0B0), MinikPretty.color(0xFDEAEA), MinikPretty.color(0xE04848), MinikPretty.color(0xB02A2A))
            case .tried:
                return (MinikPretty.color(0xE4E0F2), MinikPretty.color(0xF6F4FB), MinikPretty.color(0xC9C1E6), MinikPretty.color(0xA99FD0))
            case .normal:
                return (MinikPretty.color(0xD8CDFB), Color.white, MinikPretty.color(0x8C74F0), MinikPretty.color(0x4A2FBF))
            }
        }
    }

    /// An answer: the number of claps, with that many dots under it; the digit and the dots as one block, its ink
    /// centred in the face. Green when right, red for a moment when wrong, faded once tried.
    static func drawAnswer(_ context: GraphicsContext, size: CGSize, count: Int, state: AnswerState) {
        let u = size.width
        let h = size.height
        guard u > 0, h > 0 else { return }
        let colors = state.colors
        let radius = 0.2 * u
        context.fill(
            Path(roundedRect: CGRect(x: 0, y: 0.05 * u, width: u, height: h - 0.05 * u), cornerRadius: radius, style: .circular),
            with: .color(colors.shadow)
        )
        let bottom = h - 0.05 * u
        context.fill(
            Path(roundedRect: CGRect(x: 0, y: 0, width: u, height: bottom), cornerRadius: radius, style: .circular),
            with: .color(colors.face)
        )
        let line = (state == .right ? 0.07 : 0.045) * u
        context.stroke(
            Path(roundedRect: CGRect(x: line / 2, y: line / 2, width: u - line, height: bottom - line), cornerRadius: radius, style: .circular),
            with: .color(colors.frame),
            lineWidth: line
        )
        guard let digit = SyllablesGlyphs.line(String(count)) else { return }
        let textSize = 0.5 * u
        let factor = textSize / SyllablesGlyphs.referenceSize
        let inkHeight = digit.ink.height * factor
        let dot = 0.085 * u
        let dotGap = 0.05 * u
        let between = 0.08 * u
        let blockHeight = inkHeight + between + dot
        let blockTop = (bottom - blockHeight) / 2
        let baseline = blockTop - digit.ink.minY * factor
        SyllablesGlyphs.fill(context, digit, size: textSize, x: u / 2 - digit.ink.midX * factor, baseline: baseline, color: colors.ink)
        let dotsWidth = CGFloat(count) * dot + CGFloat(max(count - 1, 0)) * dotGap
        let cy = blockTop + inkHeight + between + dot / 2
        let dotColor = state == .normal ? MinikPretty.color(0xFFB81C) : colors.ink
        for i in 0 ..< max(count, 0) {
            let cx = u / 2 - dotsWidth / 2 + dot / 2 + CGFloat(i) * (dot + dotGap)
            context.fill(Path(ellipseIn: CGRect(x: cx - dot / 2, y: cy - dot / 2, width: dot, height: dot)), with: .color(dotColor))
        }
    }

    /// A clap: yellow rays bursting from a point and fading (ClapBurstView), `t` from 0 to 1.
    static func drawBurst(_ context: GraphicsContext, size: CGSize, t: CGFloat) {
        guard t >= 0, t < 1, size.width > 0, size.height > 0 else { return }
        let cx = size.width / 2
        let cy = 0.42 * size.height
        let r = min(size.width, size.height) / 2
        let alpha = Double(1 - t)
        let ray = MinikPretty.color(0xFFB81C, opacity: alpha)
        let style = StrokeStyle(lineWidth: 0.06 * r, lineCap: .round)
        for i in 0 ..< 10 {
            let a = -Double.pi / 2 + Double(i) * Double.pi / 5
            let inner = r * (0.25 + 0.45 * t)
            let outer = r * (0.45 + 0.5 * t)
            var path = Path()
            path.move(to: CGPoint(x: cx + inner * CGFloat(cos(a)), y: cy + inner * CGFloat(sin(a))))
            path.addLine(to: CGPoint(x: cx + outer * CGFloat(cos(a)), y: cy + outer * CGFloat(sin(a))))
            context.stroke(path, with: .color(ray), style: style)
        }
        let starRadius = r * 0.12 * (1 - t)
        context.fill(
            Path(ellipseIn: CGRect(x: cx - starRadius, y: cy - starRadius, width: 2 * starRadius, height: 2 * starRadius)),
            with: .color(MinikPretty.color(0xFFD94A, opacity: alpha))
        )
    }

    /// The star pill under the answers: the right answers at this level, out of 6 (Android BseStarPillView(6), the
    /// pill of Big Small Equal): lilac with a purple rim, the soft stars spread from end to end.
    /// `rtl`: the first star is the right one (Hebrew, Arabic), as Big · Small · Equal's and the bridges' pills.
    static func drawStarPill(_ context: GraphicsContext, size: CGSize, stars: Int, count: Int, popIndex: Int, pop: CGFloat, rtl: Bool = false) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0, count > 0 else { return }
        let line = 0.07 * h
        let shape = Path(
            roundedRect: CGRect(x: line / 2, y: line / 2, width: w - line, height: h - line),
            cornerRadius: (h - line) / 2,
            style: .circular
        )
        context.fill(shape, with: .color(MinikPretty.color(0xF3EFFF)))
        context.stroke(shape, with: .color(MinikPretty.color(0xA592F5)), lineWidth: line)
        let starSize = 0.66 * h
        let edge = 0.35 * h
        let gap = count > 1 ? (w - 2 * edge - CGFloat(count) * starSize) / CGFloat(count - 1) : 0
        for i in 0 ..< count {
            let scale = i == popIndex ? pop : 1
            let s = starSize * max(scale, 0)
            let place = rtl ? count - 1 - i : i
            let cx = count > 1 ? edge + starSize / 2 + CGFloat(place) * (starSize + gap) : w / 2
            let cy = h / 2
            LetterBridgeSoftStar.draw(context, in: CGRect(x: cx - s / 2, y: cy - s / 2, width: s, height: s), filled: i < stars)
        }
    }
}

/// Texts as outlines, measured with CoreText so their ink (not the font's line box) is centred, as Android's
/// getTextBounds: the word's parts, the answers' digits and the menu card's parts. Hebrew is in the system's bold
/// font (Android Typeface.DEFAULT_BOLD, with the vowel marks), other text in Fredoka Bold (Android's BridgePainter
/// typeface; the rounded system font without it).
enum SyllablesGlyphs {
    /// Outlines are made at this size and scaled when drawn.
    static let referenceSize: CGFloat = 100

    final class Line {
        /// The text's outline with its base line at y = 0, y growing downward, starting at x = 0.
        let path: CGPath
        /// The outline's ink bounds, in the same coordinates.
        let ink: CGRect
        /// How far the text advances (Android measureText).
        let advance: CGFloat

        init(path: CGPath, ink: CGRect, advance: CGFloat) {
            self.path = path
            self.ink = ink
            self.advance = advance
        }
    }

    private static let cache = NSCache<NSString, Line>()

    static func line(_ text: String) -> Line? {
        guard !text.isEmpty else { return nil }
        if let cached = cache.object(forKey: text as NSString) {
            return cached
        }
        let font = font(hebrew: isHebrew(text))
        let ctLine = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        let path = outlinePath(ctLine, font: font)
        let ink = path.boundingBoxOfPath
        guard !ink.isNull, !ink.isEmpty else { return nil }
        let advance = CGFloat(CTLineGetTypographicBounds(ctLine, nil, nil, nil))
        let line = Line(path: path, ink: ink, advance: advance)
        cache.setObject(line, forKey: text as NSString)
        return line
    }

    static func isHebrew(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x0590 ... 0x05FF).contains($0.value) || (0xFB1D ... 0xFB4F).contains($0.value) }
    }

    /// Fills `line` at `size` points with its origin at (`x`, `baseline`).
    static func fill(_ context: GraphicsContext, _ line: Line, size: CGFloat, x: CGFloat, baseline: CGFloat, color: Color) {
        let factor = size / referenceSize
        let transform = CGAffineTransform(a: factor, b: 0, c: 0, d: factor, tx: x, ty: baseline)
        context.fill(Path(line.path).applying(transform), with: .color(color))
    }

    private static func font(hebrew: Bool) -> UIFont {
        if hebrew {
            return UIFont.systemFont(ofSize: referenceSize, weight: .bold)
        }
        if let fredoka = UIFont(name: "Fredoka-Bold", size: referenceSize) {
            return fredoka
        }
        let system = UIFont.systemFont(ofSize: referenceSize, weight: .bold)
        guard let rounded = system.fontDescriptor.withDesign(.rounded) else { return system }
        return UIFont(descriptor: rounded, size: referenceSize)
    }

    /// The glyph outlines of a CoreText line (with its font fallback and its own right-to-left order), flipped so y
    /// grows downward.
    private static func outlinePath(_ line: CTLine, font: UIFont) -> CGPath {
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
                let transform = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: positions[index].x, ty: -positions[index].y)
                path.addPath(glyphPath, transform: transform)
            }
        }
        return path
    }
}
