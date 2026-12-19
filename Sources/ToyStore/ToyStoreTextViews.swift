import SwiftUI
import UIKit

// The store's four texts as Android's fragment_toy_store.xml sets them (Fredoka, centred,
// includeFontPadding off, breakStrategy balanced), measured and drawn by the same UILabel so the
// layout's heights are the heights on the screen. The price in the bubble's sentence sits in a
// yellow chip (Android PriceChipSpan).

/// One text of the screen: what it says and how it looks, at the layout's scale.
struct ToyStoreStyledText: Equatable {
    let attributed: NSAttributedString

    static func == (lhs: ToyStoreStyledText, rhs: ToyStoreStyledText) -> Bool {
        lhs.attributed.isEqual(to: rhs.attributed)
    }
}

enum ToyStoreTextStyle {
    /// Android's sp sizes: title 23, headline 19, instruction 16, label 17.
    static func baseSize(_ text: ToyStoreText) -> CGFloat {
        switch text {
        case .title: return 23
        case .headline: return 19
        case .instruction: return 16
        case .label: return 17
        }
    }

    static func font(_ text: ToyStoreText, size: CGFloat) -> UIFont {
        text == .instruction ? ToyStoreFonts.medium(size) : ToyStoreFonts.bold(size)
    }

    static func color(_ text: ToyStoreText) -> UIColor {
        switch text {
        case .title: return UIColor(red: 0x4A / 255, green: 0x2C / 255, blue: 0x9A / 255, alpha: 1)
        case .instruction: return UIColor(red: 0x3D / 255, green: 0x43 / 255, blue: 0x80 / 255, alpha: 1)
        case .headline, .label: return UIColor(red: 0x2B / 255, green: 0x34 / 255, blue: 0x67 / 255, alpha: 1)
        }
    }

    /// `string` as `text` at `scale` (the layout's) and `fontScale` (the device's text size, as Android's sp),
    /// with each of `chips` (digits in the sentence, in order) in a yellow price chip.
    static func styled(
        _ string: String,
        as text: ToyStoreText,
        scale: CGFloat,
        fontScale: CGFloat,
        rtl: Bool,
        chips: [String] = []
    ) -> ToyStoreStyledText {
        let size = baseSize(text) * scale * fontScale
        let font = font(text, size: size)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.baseWritingDirection = rtl ? .rightToLeft : .leftToRight
        paragraph.lineBreakMode = .byWordWrapping
        if text == .instruction {
            // android:lineSpacingExtra="2dp"
            paragraph.lineSpacing = 2
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color(text),
            .paragraphStyle: paragraph
        ]
        let result = NSMutableAttributedString(string: string, attributes: attributes)
        // Android withChips: each number at its own place, in order.
        var taken: [Range<String.Index>] = []
        var replacements: [(NSRange, NSAttributedString)] = []
        for digits in chips where !digits.isEmpty {
            var searchStart = string.startIndex
            var found: Range<String.Index>?
            while let range = string.range(of: digits, range: searchStart..<string.endIndex) {
                if taken.contains(where: { $0.overlaps(range) }) {
                    searchStart = string.index(after: range.lowerBound)
                    continue
                }
                found = range
                break
            }
            guard let range = found else { continue }
            taken.append(range)
            let chip = ToyStorePriceChip.attachment(digits, font: font, scale: scale)
            let chipString = NSMutableAttributedString(attachment: chip)
            chipString.addAttributes(attributes, range: NSRange(location: 0, length: chipString.length))
            replacements.append((NSRange(range, in: string), chipString))
        }
        for (range, chip) in replacements.sorted(by: { $0.0.location > $1.0.location }) {
            result.replaceCharacters(in: range, with: chip)
        }
        return ToyStoreStyledText(attributed: result)
    }
}

/// Android PriceChipSpan: the digits in a #FFF0B8 chip with a #F2C94C edge, 1.45 times the digits'
/// ink tall and centred on it; the line holding a chip is 0.22 of the text size taller above and
/// 0.11 below.
enum ToyStorePriceChip {
    static func attachment(_ digits: String, font: UIFont, scale: CGFloat) -> NSTextAttachment {
        let ts = font.pointSize
        let glyphs = ToyStoreGlyphs(digits, font: font)
        let ink = glyphs.bounds
        let width = glyphs.advance + 0.9 * ts
        let above = font.ascender + 0.22 * ts
        let below = -font.descender + 0.11 * ts
        let size = CGSize(width: max(1, width), height: max(1, above + below))
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            let baseline = above
            guard !ink.isNull, ink.height > 0 else { return }
            let inkMid = baseline + ink.midY
            let h = 1.45 * ink.height
            let chip = CGRect(x: 0.1 * ts, y: inkMid - h / 2, width: width - 0.2 * ts, height: h)
            let radius = min(0.3 * h, chip.width / 2, chip.height / 2)
            let path = UIBezierPath(roundedRect: chip, cornerRadius: radius)
            UIColor(red: 1, green: 0xF0 / 255, blue: 0xB8 / 255, alpha: 1).setFill()
            path.fill()
            path.lineWidth = 1.5
            UIColor(red: 0xF2 / 255, green: 0xC9 / 255, blue: 0x4C / 255, alpha: 1).setStroke()
            path.stroke()
            // The digits on the line's base line, centred on their ink.
            let x = chip.midX - ink.midX
            context.translateBy(x: x, y: baseline)
            context.addPath(glyphs.path)
            context.setFillColor(UIColor(red: 0x3A / 255, green: 0x2A / 255, blue: 0x8C / 255, alpha: 1).cgColor)
            context.fillPath()
        }
        let attachment = NSTextAttachment()
        attachment.image = image
        attachment.bounds = CGRect(x: 0, y: -below, width: size.width, height: size.height)
        attachment.accessibilityLabel = digits
        return attachment
    }
}

/// Measures the store's texts with a UILabel, as the screen draws them.
@MainActor
enum ToyStoreTextMeasure {
    private static let label: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        return label
    }()

    static func height(_ text: ToyStoreStyledText, width: CGFloat) -> CGFloat {
        guard width > 0, text.attributed.length > 0 else { return 0 }
        label.attributedText = text.attributed
        return ceil(label.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height)
    }

    /// Android's balanced line breaks: the narrowest width that keeps the text's number of lines,
    /// so two lines come out about as long as each other.
    static func balancedWidth(_ text: ToyStoreStyledText, width: CGFloat) -> CGFloat {
        guard width > 1, text.attributed.length > 0 else { return width }
        let full = height(text, width: width)
        let oneLine = height(text, width: 100_000)
        guard full > oneLine + 0.5 else { return width }
        var low: CGFloat = 1
        var high = width
        while high - low > 1 {
            let middle = ((low + high) / 2).rounded(.down)
            if height(text, width: middle) <= full {
                high = middle
            } else {
                low = middle
            }
        }
        return min(width, high + 1)
    }

    /// True when `text` takes one line at `width`.
    static func isOneLine(_ text: ToyStoreStyledText, width: CGFloat) -> Bool {
        height(text, width: width) <= height(text, width: 100_000) + 0.5
    }

    /// Android ToyStoreFragment.centreBody (UI rule 1): how far to move a text in a box `width` x
    /// `height` so its letters' body (not the font's line box) sits in the middle. Measured on the
    /// pixels of the same UILabel (TextInk, Sources/Shared/TextInk.swift): Fredoka has no Hebrew, so
    /// Hebrew is drawn in the system's Hebrew font, and placing the line by Fredoka's ascender left
    /// Hebrew titles and instructions about 2 pt low (the catch games' screenshots, run 50443910604).
    /// A text of two lines is centred the same way (it was not moved before, and sat 1.7 pt low).
    static func bodyOffset(_ text: ToyStoreStyledText, width: CGFloat, height: CGFloat) -> CGFloat {
        TextInk.bodyOffset(text.attributed, width: width, height: height)
    }
}

/// A store text drawn by a UILabel at its layout box, moved down by `offsetY` (see ToyStoreTextMeasure.bodyOffset).
struct ToyStoreTextLabel: UIViewRepresentable {
    let text: ToyStoreStyledText
    let width: CGFloat
    let height: CGFloat
    var offsetY: CGFloat = 0

    func makeUIView(context: Context) -> ToyStoreTextHost {
        ToyStoreTextHost()
    }

    func updateUIView(_ host: ToyStoreTextHost, context: Context) {
        if host.label.attributedText.map({ !$0.isEqual(to: text.attributed) }) ?? true {
            host.label.attributedText = text.attributed
        }
        host.offsetY = offsetY
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: ToyStoreTextHost, context: Context) -> CGSize? {
        CGSize(width: width, height: height)
    }
}

/// The view SwiftUI places for a ToyStoreTextLabel. The label inside it is moved by `offsetY`.
/// The move used to be the label's own transform, but SwiftUI sets the hosted view's frame after
/// updateUIView, and setting a frame cancels a translation: the Hebrew texts stayed on the Latin
/// line, 5.5 px low (catch screenshot run 50458998818). A frame inside a plain container is SwiftUI's
/// to keep.
final class ToyStoreTextHost: UIView {
    let label = UILabel()

    var offsetY: CGFloat = 0 {
        didSet { if offsetY != oldValue { setNeedsLayout() } }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        label.numberOfLines = 0
        label.backgroundColor = .clear
        addSubview(label)
        for view in [self as UIView, label] {
            view.setContentHuggingPriority(.defaultLow, for: .horizontal)
            view.setContentHuggingPriority(.defaultLow, for: .vertical)
            view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.offsetBy(dx: 0, dy: offsetY)
    }
}
