import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test QuestionTextFitTest.kt (Android 2ba5512, app/src/test/.../model): the same cases and
// texts. The Kotlin test's raw U+2066 / U+2069 isolates are written as escapes; `b` is QuestionTextFit.BREAK (U+200B).

final class QuestionTextFitTests: XCTestCase {
    private let b = String(QuestionTextFit.BREAK)

    private func withoutBreaks(_ text: String) -> String {
        return text.replacingOccurrences(of: b, with: "")
    }

    func testShortWordsAndSentencesAreUnchanged() {
        let sentence = "Which leader, called \"the Liberator\", led Venezuela, Colombia and others to independence from Spain?"
        XCTAssertEqual(sentence, QuestionTextFit.withCodeBreaks(sentence))
        XCTAssertEqual("print('3' + '4')", QuestionTextFit.withCodeBreaks("print('3' + '4')"))
        XCTAssertEqual("מה ההחלטה ש-InheritedWidget", QuestionTextFit.withCodeBreaks("מה ההחלטה ש-InheritedWidget"))
    }

    func testLongCodeRunsBreakAfterBracketsAndBeforeMemberDots() {
        XCTAssertEqual(
            "renderer\(b).setPixelRatio(\(b)window\(b).devicePixelRatio)",
            QuestionTextFit.withCodeBreaks("renderer.setPixelRatio(window.devicePixelRatio)")
        )
        XCTAssertEqual(
            "Executors\(b).newVirtualThreadPerTaskExecutor()",
            QuestionTextFit.withCodeBreaks("Executors.newVirtualThreadPerTaskExecutor()")
        )
        XCTAssertEqual(
            "TurboModuleRegistry\(b).getEnforcing<Spec>(\(b)'Name')",
            QuestionTextFit.withCodeBreaks("TurboModuleRegistry.getEnforcing<Spec>('Name')")
        )
    }

    func testOperatorsNumbersAndEmptyPairsStayWhole() {
        XCTAssertEqual("values.map((x)=>x*2)", withoutBreaks(QuestionTextFit.withCodeBreaks("values.map((x)=>x*2)")))
        let arrow = QuestionTextFit.withCodeBreaks("valuesList.map(x=>x*2)")
        XCTAssertFalse(arrow.contains("=\(b)>"), arrow)
        XCTAssertFalse(arrow.contains("(\(b))"), arrow)
        let number = QuestionTextFit.withCodeBreaks("3.14159265358979323846")
        XCTAssertEqual("3.14159265358979323846", number)
        let comparison = QuestionTextFit.withCodeBreaks("firstValue==secondValue")
        XCTAssertEqual("firstValue==\(b)secondValue", comparison)
    }

    func testIsolatesStayAroundTheirRunAndTheResultIsStable() {
        let hebrew = QuestionBidi.forRtl("למה קוראים ל-renderer.setPixelRatio(window.devicePixelRatio)?")
        let once = QuestionTextFit.withCodeBreaks(hebrew)
        XCTAssertEqual(once, QuestionTextFit.withCodeBreaks(once))
        XCTAssertEqual(hebrew, withoutBreaks(once))
        XCTAssertTrue(once.contains("renderer\(b).setPixelRatio(\(b)"))
    }

    func testPiecesSplitAtSpacesBreaksAndLines() {
        let text = "\u{2066}renderer\(b).setPixelRatio(\(b)\u{2069} two\nlines"
        XCTAssertEqual(["renderer", ".setPixelRatio(", "two", "lines"], QuestionTextFit.unbreakablePieces(text))
    }

    func testATallCardStepsDownToItsRoomButNotBelowTheMinimumThenScrolls() {
        XCTAssertEqual(1, QuestionTextFit.heightScale(500, 600), accuracy: 0.001)
        XCTAssertEqual(0.9, QuestionTextFit.heightScale(600, 540), accuracy: 0.001)
        XCTAssertEqual(0.81, QuestionTextFit.heightScale(contentHeight: 600, roomHeight: 540, current: 0.9), accuracy: 0.001)
        XCTAssertEqual(QuestionTextFit.MIN_SCALE, QuestionTextFit.heightScale(1000, 400), accuracy: 0.001)
        XCTAssertEqual(0.8, QuestionTextFit.heightScale(contentHeight: 0, roomHeight: 400, current: 0.8), accuracy: 0.001)
    }

    func testSizeStepsDownOnlyAsFarAsNeededAndNotBelowTheMinimum() {
        XCTAssertEqual(18, QuestionTextFit.fittedTextSize(18, 13.5, 300, 350), accuracy: 0.001)
        let fitted = QuestionTextFit.fittedTextSize(18, 13.5, 400, 350)
        XCTAssertEqual(Float(18) * Float(350) * Float(0.98) / Float(400), fitted, accuracy: 0.001)
        XCTAssertTrue(Float(400) * fitted / Float(18) <= Float(350))
        XCTAssertEqual(13.5, QuestionTextFit.fittedTextSize(18, 13.5, 900, 350), accuracy: 0.001)
        XCTAssertEqual(18, QuestionTextFit.fittedTextSize(18, 13.5, 900, 0), accuracy: 0.001)
    }
}
