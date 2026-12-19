import UIKit

/// UI rule 1 (text vertically centred on its ink) for any label, of one line or more, measured on the label's own
/// pixels rather than on font metrics.
///
/// Why pixels: the Minik fonts (Fredoka and friends) have no Hebrew letters, so Hebrew is drawn in the system's
/// Hebrew font, whose line box is not the Fredoka line box the label was centred by. Centring by Fredoka's ascender
/// left Hebrew titles and instructions about 2 pt low on an iPhone (catch games, screenshot run 50443910604), and a
/// text of two lines was not moved at all. TextInk draws the label as UIKit will show it, with only its letters'
/// body inked, and says how far to move it so that ink sits in the middle of its box.
///
/// Where it draws: in the app's window, as the screen's labels are drawn, at the screen's scale. UIKit typesets a
/// label's text by the traits of its window (the interface's typesetting language among them: since iOS 17 lines of
/// Arabic, Thai or Hindi can get taller line boxes), and a label in no window does not have them. Measured outside
/// the window, the Arabic title of Big · Small · Equal sat 4 px low on its sign (screenshot run 50476851372) while
/// the Hebrew and English titles were centred.
///
/// The body: in Hebrew the letters without the ascender (ל) and the descenders (ק ך ן ף ץ); in Latin, Cyrillic and
/// Greek the letters and digits without descenders, dots or accents (from the capitals' or ascenders' top down to
/// the base line, as the Toy Store's and Android's centreBody); in other scripts (Arabic) every visible character.
///
/// Use:
/// - A UILabel (or a UIViewRepresentable around one) of `width` x `height`, its text centred in it as UILabel draws
///   it: `TextInk.bodyOffset(attributed, width:height:)`, then move the label down by the result (a transform, or
///   `.offset(y:)`).
/// - A one-line text centred in its own line box (a label sized to fit, or a SwiftUI `Text` with `Font(uiFont)`
///   inside a button): `TextInk.bodyOffset(string, font:)`. SwiftUI lays a line out as UIKit does for the same
///   font, but check it on a screenshot.
/// Measure once per text and size (it draws a small bitmap), not in every frame.
enum TextInk {
    /// How far down (negative: up) to move a label `width` x `height` showing `text` (centred in it, as UILabel
    /// draws) so the body of its letters is in the middle, in whole pixels of the screen. Zero when there is
    /// nothing to measure. `host`: a view whose window the label is shown in (its traits typeset the text); the
    /// app's window by default.
    static func bodyOffset(_ text: NSAttributedString, width: CGFloat, height: CGFloat, in host: UIView? = TextInk.screenHost()) -> CGFloat {
        guard width >= 1, height >= 1, text.length > 0 else { return 0 }
        let scale = pixelScale(host)
        guard let ink = inkRows(of: bodyOnly(text), width: width, height: height, in: host, scale: scale) else { return 0 }
        let middle = (ink.top + ink.bottom) / 2
        return ((height / 2 - middle) * scale).rounded() / scale
    }

    /// One line of `string` in `font`, centred in its own line box: how far down (negative: up) to move it so the
    /// body of its letters sits where the line box's middle was.
    static func bodyOffset(_ string: String, font: UIFont) -> CGFloat {
        let text = NSAttributedString(string: string, attributes: [.font: font])
        let size = text.boundingRect(
            with: CGSize(width: 100_000, height: 100_000),
            options: [.usesLineFragmentOrigin],
            context: nil
        ).size
        return bodyOffset(text, width: ceil(size.width) + 2, height: ceil(size.height))
    }

    /// `text` with every character that is not part of its letters' body drawn clear (the same layout, no ink).
    static func bodyOnly(_ text: NSAttributedString) -> NSAttributedString {
        let string = text.string
        let kind = bodyKind(of: string)
        let result = NSMutableAttributedString(attributedString: text)
        var location = 0
        for character in string {
            let length = String(character).utf16.count
            if !isBody(character, kind) {
                result.addAttribute(.foregroundColor, value: UIColor.clear, range: NSRange(location: location, length: length))
            }
            location += length
        }
        return result
    }

    enum BodyKind: Equatable { case hebrew, latin, all }

    /// Which letters a text is centred on: Hebrew when it has a Hebrew body letter, else Latin (with Cyrillic and
    /// Greek) when it has one of those, else every visible character.
    static func bodyKind(of string: String) -> BodyKind {
        if string.contains(where: { isHebrewBody($0) }) { return .hebrew }
        if string.contains(where: { isLatinBody($0) }) { return .latin }
        return .all
    }

    static func isBody(_ character: Character, _ kind: BodyKind) -> Bool {
        switch kind {
        case .hebrew: return isHebrewBody(character)
        case .latin: return isLatinBody(character) || ("0"..."9").contains(character)
        case .all: return !character.isWhitespace
        }
    }

    private static let hebrewTall: Set<Character> = ["ל", "ק", "ך", "ן", "ף", "ץ"]
    private static let latinTall: Set<Character> = [
        "g", "i", "j", "p", "q", "y", "J", "Q",
        "д", "р", "у", "ф", "ц", "щ", "Д", "Ц", "Щ",
    ]

    private static func isHebrewBody(_ character: Character) -> Bool {
        guard character.unicodeScalars.count == 1, let value = character.unicodeScalars.first?.value else { return false }
        return (0x05D0...0x05EA).contains(value) && !hebrewTall.contains(character)
    }

    private static func isLatinBody(_ character: Character) -> Bool {
        guard character.isLetter, !latinTall.contains(character),
              String(character).decomposedStringWithCanonicalMapping.unicodeScalars.count == 1,
              let value = character.unicodeScalars.first?.value else { return false }
        return (0x0041...0x024F).contains(value) || (0x0370...0x03FF).contains(value) || (0x0400...0x04FF).contains(value)
    }

    /// The window the app shows its screens in (a key window, of the active scene first), if there is one yet and
    /// this is the main thread; nil otherwise.
    static func screenHost() -> UIView? {
        guard Thread.isMainThread else { return nil }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let states: [UIScene.ActivationState] = [.foregroundActive, .foregroundInactive, .background, .unattached]
        for state in states {
            for scene in scenes where scene.activationState == state {
                if let window = scene.keyWindow ?? scene.windows.first(where: { !$0.isHidden }) ?? scene.windows.first {
                    return window
                }
            }
        }
        return nil
    }

    /// Pixels a point where `host` is shown (3 when there is no host).
    static func pixelScale(_ host: UIView?) -> CGFloat {
        let scale = host?.traitCollection.displayScale ?? 0
        return scale >= 1 ? scale : 3
    }

    /// The first and last rows (in points from the label's top) where `text` has ink when a label `width` x
    /// `height` in `host` draws it (all of it, not only the body), at `scale` pixels a point. The label is added to
    /// `host` (hidden, off the screen) for the time it is drawn, so it has the traits of the screen's labels.
    static func inkRows(
        of text: NSAttributedString,
        width: CGFloat,
        height: CGFloat,
        in host: UIView?,
        scale: CGFloat
    ) -> (top: CGFloat, bottom: CGFloat)? {
        guard width >= 1, height >= 1 else { return nil }
        let label = UILabel(frame: CGRect(x: -width - 64, y: -height - 64, width: width, height: height))
        label.numberOfLines = 0
        label.backgroundColor = .clear
        label.isHidden = true
        label.isUserInteractionEnabled = false
        label.attributedText = text
        if let host {
            host.addSubview(label)
            label.setNeedsLayout()
            label.layoutIfNeeded()
        }
        defer { label.removeFromSuperview() }
        return inkRows(of: label, scale: scale)
    }

    /// The first and last rows (in points from the label's top) where the label draws ink.
    private static func inkRows(of label: UILabel, scale: CGFloat) -> (top: CGFloat, bottom: CGFloat)? {
        let size = label.bounds.size
        let pixelWidth = Int((size.width * scale).rounded(.up))
        let pixelHeight = Int((size.height * scale).rounded(.up))
        guard pixelWidth > 0, pixelHeight > 0, pixelWidth * pixelHeight <= 8_000_000 else { return nil }
        let rowBytes = pixelWidth * 4
        var pixels = [UInt8](repeating: 0, count: rowBytes * pixelHeight)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: pixelWidth,
                height: pixelHeight,
                bitsPerComponent: 8,
                bytesPerRow: rowBytes,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            // UIKit's coordinates: y grows downward from the buffer's first row.
            context.translateBy(x: 0, y: CGFloat(pixelHeight))
            context.scaleBy(x: scale, y: -scale)
            UIGraphicsPushContext(context)
            // As in the label's draw(_:): its own traits are the current ones.
            label.traitCollection.performAsCurrent {
                label.drawText(in: label.bounds)
            }
            UIGraphicsPopContext()
            return true
        }
        guard drawn else { return nil }
        var first: Int?
        var last: Int?
        for row in 0..<pixelHeight {
            let start = row * rowBytes
            var alpha = start + 3
            while alpha < start + rowBytes {
                if pixels[alpha] > 127 {
                    if first == nil { first = row }
                    last = row
                    break
                }
                alpha += 4
            }
        }
        guard let first, let last else { return nil }
        return (CGFloat(first) / scale, CGFloat(last + 1) / scale)
    }
}
