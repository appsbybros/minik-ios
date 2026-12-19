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
