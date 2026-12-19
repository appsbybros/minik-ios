import UIKit
import XCTest
@testable import MinikPlus

/// UI rule 1 for any label (TextInk): which letters a text is centred on, and that the offset is the same however
/// tall the label is (the body is measured where UIKit really draws it).
final class TextInkTests: XCTestCase {
    private func shown(_ string: String) -> String {
        let text = TextInk.bodyOnly(NSAttributedString(string: string, attributes: [.foregroundColor: UIColor.black]))
        var kept = ""
        text.enumerateAttribute(.foregroundColor, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            guard (value as? UIColor) != UIColor.clear else { return }
            kept += (text.string as NSString).substring(with: range)
        }
        return kept
    }

    func testHebrewKeepsOnlyTheLettersBody() {
        XCTAssertEqual(TextInk.bodyKind(of: "הקשיבו ומצאו את האות הנכונה!"), .hebrew)
        XCTAssertEqual(shown("הקשיבו ומצאו!"), "השיבוומצאו")
        XCTAssertEqual(shown("המשך ברמה 1"), "המשברמה")
        XCTAssertEqual(shown("התחלה מחדש"), "התחהמחדש")
    }

    func testLatinDropsDescendersDotsAndAccents() {
        XCTAssertEqual(TextInk.bodyKind(of: "Catch the Letters"), .latin)
        XCTAssertEqual(shown("Typing é 12!"), "Tn12")
        XCTAssertEqual(shown("Fänger"), "Fner")
    }

    func testOtherScriptsKeepEveryVisibleCharacter() {
        XCTAssertEqual(TextInk.bodyKind(of: "اصطادوا الحروف"), .all)
        XCTAssertEqual(shown("اصطادوا الحروف"), "اصطادواالحروف")
    }

    func testTheOffsetDoesNotDependOnTheLabelsHeight() {
        let font = UIFont(name: "Fredoka-Bold", size: 30) ?? UIFont.systemFont(ofSize: 30, weight: .bold)
        for string in ["תופסים אותיות", "Catch the Letters", "Fänger der Buchstaben"] {
            let text = NSAttributedString(string: string, attributes: [.font: font])
            let line = TextInk.bodyOffset(string, font: font)
            let height = ceil(text.boundingRect(with: CGSize(width: 600, height: 600), options: [.usesLineFragmentOrigin], context: nil).height)
            XCTAssertLessThan(abs(line), 0.25 * height, string)
            // The same text in a box twice as tall (UILabel centres it there): moved by the same amount.
            XCTAssertEqual(TextInk.bodyOffset(text, width: 600, height: 2 * height), line, accuracy: 0.5, string)
        }
    }
}

/// TextInk measures where the screen draws: a label in a window, typeset by the window's traits. The Arabic title of
/// Big · Small · Equal, measured by a label in no window, sat 4 px low on its sign (screenshot run 50476851372) while
/// the Hebrew and English titles were centred.
final class TextInkScreenTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows.removeAll()
        super.tearDown()
    }

    /// A view in a window of the test app, its text typeset as in an interface in `language` (nil: the app's own).
    private func host(language: String?) throws -> UIView {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 700, height: 400)
        let parent = UIViewController()
        let child = UIViewController()
        parent.addChild(child)
        parent.view.addSubview(child.view)
        child.view.frame = parent.view.bounds
        child.didMove(toParent: parent)
        if let language {
            parent.setOverrideTraitCollection(UITraitCollection(typesettingLanguage: Locale.Language(identifier: language)), forChild: child)
        }
        window.rootViewController = parent
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        return child.view
    }

    /// The rows where Core Animation draws a label `width` x `height` with `text` in `host` (the screen's own path:
    /// the layer's backing store at the window's scale).
    private func screenInkRows(_ text: NSAttributedString, width: CGFloat, height: CGFloat, in host: UIView)
        -> (top: CGFloat, bottom: CGFloat, scale: CGFloat)? {
        let label = UILabel(frame: CGRect(x: 0, y: 0, width: width, height: height))
        label.numberOfLines = 0
        label.backgroundColor = .clear
        label.attributedText = text
        host.addSubview(label)
        defer { label.removeFromSuperview() }
        label.setNeedsLayout()
        label.layoutIfNeeded()
        label.layer.setNeedsDisplay()
        label.layer.displayIfNeeded()
        let scale = label.layer.contentsScale
        let pixelWidth = Int((width * scale).rounded(.up))
        let pixelHeight = Int((height * scale).rounded(.up))
        var pixels = [UInt8](repeating: 0, count: pixelWidth * pixelHeight * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: pixelWidth, height: pixelHeight, bitsPerComponent: 8,
                bytesPerRow: pixelWidth * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.translateBy(x: 0, y: CGFloat(pixelHeight))
            context.scaleBy(x: scale, y: -scale)
            label.layer.render(in: context)
            return true
        }
        guard drawn else { return nil }
        var first: Int?
        var last: Int?
        for row in 0..<pixelHeight {
            for column in 0..<pixelWidth where pixels[(row * pixelWidth + column) * 4 + 3] > 127 {
                if first == nil { first = row }
                last = row
                break
            }
        }
        guard let first, let last else { return nil }
        return (CGFloat(first) / scale, CGFloat(last + 1) / scale, scale)
    }

    private func fonts(_ text: NSAttributedString) -> String {
        let line = CTLineCreateWithAttributedString(text)
        let runs = CTLineGetGlyphRuns(line) as? [CTRun] ?? []
        return runs.map { run -> String in
            let attributes = CTRunGetAttributes(run) as NSDictionary
            guard let value = attributes[kCTFontAttributeName as String] else { return "?" }
            let font = value as! CTFont
            return "\(CTFontCopyPostScriptName(font)) \(CTFontGetSize(font))"
        }.joined(separator: " | ")
    }

    private let samples: [(String, Bool)] = [
        ("كبير • صغير • يساوي", true),
        ("اسحبوا الإشارة الصحيحة إلى المربع الأوسط.", true),
        ("اصطادوا الحروف", true),
        ("גדול • קטן • שווה", true),
        ("Big · Small · Equal", false),
    ]

    func testTextInkDrawsTheInkWhereTheScreenDoes() throws {
        for language in [nil, "ar", "he"] as [String?] {
            let view = try host(language: language)
            for (string, rtl) in samples {
                for style in [ToyStoreText.title, .instruction] {
                    let text = ToyStoreTextStyle.styled(string, as: style, scale: 1.1, fontScale: 1, rtl: rtl).attributed
                    let width: CGFloat = 330
                    let height = ceil(text.boundingRect(
                        with: CGSize(width: width, height: 1000), options: [.usesLineFragmentOrigin], context: nil
                    ).height) + 12
                    let screen = try XCTUnwrap(screenInkRows(text, width: width, height: height, in: view), string)
                    let hosted = try XCTUnwrap(
                        TextInk.inkRows(of: text, width: width, height: height, in: view, scale: screen.scale), string
                    )
                    // For the record: the same label in no window (how TextInk measured before).
                    let alone = TextInk.inkRows(of: text, width: width, height: height, in: nil, scale: screen.scale)
                    print("TEXTINK-DIAG lang \(language ?? "app") \(style) '\(string)' h \(height) screen \(screen.top)...\(screen.bottom) "
                        + "hosted \(hosted.top)...\(hosted.bottom) alone \(String(describing: alone)) "
                        + "trait \(String(describing: view.traitCollection.typesettingLanguage)) fonts \(fonts(text))")
                    let pixel = 1 / screen.scale
                    XCTAssertEqual(hosted.top, screen.top, accuracy: pixel + 0.01, "\(language ?? "app") \(style) \(string)")
                    XCTAssertEqual(hosted.bottom, screen.bottom, accuracy: pixel + 0.01, "\(language ?? "app") \(style) \(string)")
                }
            }
        }
    }

    /// The end of it: an Arabic title (every visible character is its body), moved by TextInk's offset, has as much
    /// room above its ink as below it where the screen draws it, in an Arabic interface and in the app's own.
    func testAnArabicTitleIsCentredOnTheScreen() throws {
        for language in [nil, "ar"] as [String?] {
            let view = try host(language: language)
            for string in ["كبير • صغير • يساوي", "اصطادوا الحروف"] {
                let text = ToyStoreTextStyle.styled(string, as: .title, scale: 1.1, fontScale: 1, rtl: true).attributed
                let width: CGFloat = 330
                let height: CGFloat = 52
                let offset = TextInk.bodyOffset(text, width: width, height: height, in: view)
                let screen = try XCTUnwrap(screenInkRows(text, width: width, height: height, in: view), string)
                let above = screen.top + offset
                let below = height - (screen.bottom + offset)
                XCTAssertEqual(above, below, accuracy: 2 / screen.scale + 0.01, "\(language ?? "app") \(string): \(above) above, \(below) below")
            }
        }
    }
}
