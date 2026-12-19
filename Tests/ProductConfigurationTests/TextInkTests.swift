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

/// Ink drawn outside the label counts. The game's layouts make a label exactly as tall as UILabel says its text is,
/// and the dots and tails of Arabic letters reach above and below that; measured within the label's bounds only, the
/// Arabic title of Big · Small · Equal seemed to fill its label and was left 4.5 px low on its sign (screenshot runs
/// 50476851372 and 50484185695).
final class TextInkOverflowTests: XCTestCase {
    private func fitHeight(_ text: NSAttributedString, width: CGFloat) -> CGFloat {
        let label = UILabel()
        label.numberOfLines = 0
        label.attributedText = text
        return ceil(label.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height)
    }

    /// A label shorter than its text: UILabel puts the text at the label's top and draws the rest below the label
    /// (screenshot-free check, run 50486582397: in a 31 pt label the Arabic title's ink went down to 34.3 pt).
    func testInkBelowTheLabelIsMeasured() throws {
        let font = UIFont(name: "Fredoka-Bold", size: 30) ?? UIFont.systemFont(ofSize: 30, weight: .bold)
        let text = NSAttributedString(string: "Fänger", attributes: [.font: font])
        let height = (0.6 * fitHeight(text, width: 600)).rounded()
        let ink = try XCTUnwrap(TextInk.inkRows(of: text, width: 600, height: height, scale: 3))
        XCTAssertGreaterThan(ink.bottom, height + 4)
    }

    /// A label as tall as its text, and the same label with room above and below (UILabel centres the text there):
    /// the same offset, in every script, so the ink that leaves the tight label is counted.
    func testTheOffsetIsTheSameInALabelAsTallAsItsText() {
        let samples: [(String, ToyStoreText, Bool)] = [
            ("كبير • صغير • يساوي", .title, true),
            ("اسحبوا الإشارة الصحيحة إلى المربع الأوسط.", .instruction, true),
            ("اصطادوا الحروف", .title, true),
            ("גדול • קטן • שווה", .title, true),
            ("Big · Small · Equal", .title, false),
            ("Fänger der Buchstaben", .title, false),
        ]
        for (string, style, rtl) in samples {
            let text = ToyStoreTextStyle.styled(string, as: style, scale: 1.1, fontScale: 1, rtl: rtl).attributed
            let width: CGFloat = 300
            let tight = fitHeight(text, width: width)
            let ink = TextInk.inkRows(of: text, width: width, height: tight, scale: 3)
            print("TEXTINK-DIAG '\(string)' label \(tight) ink \(String(describing: ink))")
            XCTAssertEqual(
                TextInk.bodyOffset(text, width: width, height: tight),
                TextInk.bodyOffset(text, width: width, height: tight + 60),
                accuracy: 0.4,
                string
            )
        }
    }
}
