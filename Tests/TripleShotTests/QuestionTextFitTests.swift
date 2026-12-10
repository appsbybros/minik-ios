import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test QuestionTextFitTest.kt (Android 8720cf8, app/src/test/.../model): the same cases and
// texts. The Kotlin test's raw U+2066 / U+2069 isolates are written as escapes; `b` is QuestionTextFit.BREAK (U+200B).
// Kotlin's `withCodeBreaks(text) { ... }` lambdas are Swift trailing closures; `wide` is Kotlin's `{ _: String -> true }`.

final class QuestionTextFitTests: XCTestCase {
    private let b = String(QuestionTextFit.BREAK)

    private func withoutBreaks(_ text: String) -> String {
        return text.replacingOccurrences(of: b, with: "")
    }

    private let wide: (String) -> Bool = { _ in true }

    func testShortWordsAndSentencesAreUnchanged() {
        let sentence = "Which leader, called \"the Liberator\", led Venezuela, Colombia and others to independence from Spain?"
        XCTAssertEqual(sentence, QuestionTextFit.withCodeBreaks(sentence))
        XCTAssertEqual("print('3' + '4')", QuestionTextFit.withCodeBreaks("print('3' + '4')"))
        XCTAssertEqual("מה ההחלטה ש-InheritedWidget", QuestionTextFit.withCodeBreaks("מה ההחלטה ש-InheritedWidget"))
    }

    func testCodeThatFitsOnALineGetsNoBreakChance() {
        for code in ["renderer.setPixelRatio(window.devicePixelRatio)", "TurboModuleRegistry.getEnforcing<Spec>('Name')"] {
            XCTAssertEqual(code, QuestionTextFit.withCodeBreaks(code))
            XCTAssertEqual(code, QuestionTextFit.withCodeBreaks(code) { _ in false })
        }
    }

    func testCodeWiderThanALineBreaksAfterBracketsNeverBeforeADot() {
        XCTAssertEqual(
            "renderer.setPixelRatio(\(b)window.devicePixelRatio)",
            QuestionTextFit.withCodeBreaks("renderer.setPixelRatio(window.devicePixelRatio)", wide)
        )
        // No place that leaves both pieces readable: it stays whole and steps down instead.
        XCTAssertEqual(
            "Executors.newVirtualThreadPerTaskExecutor()",
            QuestionTextFit.withCodeBreaks("Executors.newVirtualThreadPerTaskExecutor()", wide)
        )
        XCTAssertEqual(
            "TurboModuleRegistry.getEnforcing<Spec>(\(b)'Name')",
            QuestionTextFit.withCodeBreaks("TurboModuleRegistry.getEnforcing<Spec>('Name')", wide)
        )
        // At least four characters of code on each side: no "append(" / "1)." and no "f(" / "x)".
        XCTAssertEqual("d[\"a\"].append(1).", QuestionTextFit.withCodeBreaks("d[\"a\"].append(1).", wide))
        XCTAssertEqual("print(x)?", QuestionTextFit.withCodeBreaks("print(x)?", wide))
        // Never inside an index.
        XCTAssertEqual("geometry.attributes.position.array[index]",
                       QuestionTextFit.withCodeBreaks("geometry.attributes.position.array[index]", wide))
    }

    func testOperatorsNumbersAndEmptyPairsStayWhole() {
        XCTAssertEqual("values.map((x)=>x*2)", withoutBreaks(QuestionTextFit.withCodeBreaks("values.map((x)=>x*2)", wide)))
        let arrow = QuestionTextFit.withCodeBreaks("valuesList.map(x=>x*2)", wide)
        XCTAssertFalse(arrow.contains("=\(b)>"), arrow)
        XCTAssertFalse(arrow.contains("(\(b))"), arrow)
        let number = QuestionTextFit.withCodeBreaks("3.14159265358979323846", wide)
        XCTAssertEqual("3.14159265358979323846", number)
        let comparison = QuestionTextFit.withCodeBreaks("firstValue==secondValue", wide)
        XCTAssertEqual("firstValue==\(b)secondValue", comparison)
    }

    func testIsolatesStayAroundTheirRunAndTheResultIsStable() {
        let hebrew = QuestionBidi.forRtl("למה קוראים ל-renderer.setPixelRatio(window.devicePixelRatio)?")
        let once = QuestionTextFit.withCodeBreaks(hebrew) { _ in true }
        XCTAssertEqual(once, QuestionTextFit.withCodeBreaks(once) { _ in true })
        XCTAssertEqual(hebrew, withoutBreaks(once))
        XCTAssertTrue(once.contains("renderer.setPixelRatio(\(b)window.devicePixelRatio)"), once)
    }

    /** Owner, 2026-12-02: `d["a"]` ended line 1 and ",.append(1)" started line 2 (prog_python_178 in Hebrew). */
    func testCodeInAHebrewSentenceThatFitsOnALineGetsNoBreakChance() {
        let prompt = "אחרי d = dict.fromkeys([\"a\", \"b\"], []); d[\"a\"].append(1), מה הערך של d[\"b\"]?"
        let hebrew = QuestionBidi.forRtl(prompt)
        XCTAssertEqual(hebrew, QuestionTextFit.withCodeBreaks(hebrew))
        // Even a line too narrow for every run would not cut `d["a"].append(1)`: no dot, no index, no two-letter tail.
        XCTAssertEqual(hebrew, QuestionTextFit.withCodeBreaks(hebrew) { _ in true })
        // It still breaks between its statements, at the space after ";".
        let pieces = QuestionTextFit.unbreakablePieces(hebrew)
        XCTAssertTrue(["[]);", "d[\"a\"].append(1),"].allSatisfy { pieces.contains($0) }, "\(pieces)")
    }

    func testCodeInAHebrewSentenceWiderThanALineBreaksOnlyWhereBothPiecesRead() {
        var asked: [String] = []
        let hebrew = QuestionBidi.forRtl("למה קוראים ל-renderer.setPixelRatio(window.devicePixelRatio)?")
        let measuredOnly = QuestionTextFit.withCodeBreaks(hebrew) { run in
            asked.append(run)
            return false
        }
        XCTAssertEqual(hebrew, measuredOnly)
        // The run is measured as shown, with its Hebrew prefix and question mark and without the isolate marks.
        XCTAssertTrue(asked.contains("ל-renderer.setPixelRatio(window.devicePixelRatio)?"), "\(asked)")

        let answer = QuestionBidi.forRtl("Optional.ofNullable(null).orElse(\"none\")")
        XCTAssertEqual(
            "\u{2066}Optional.ofNullable(\(b)null).orElse(\(b)\"none\")\u{2069}",
            QuestionTextFit.withCodeBreaks(answer) { _ in true }
        )
        let chain = QuestionBidi.forRtl("מה זה geometry.attributes.position.array[index]?")
        XCTAssertEqual(chain, QuestionTextFit.withCodeBreaks(chain) { _ in true })
        let call = QuestionBidi.forRtl("מה מדפיס print(x)?")
        XCTAssertEqual(call, QuestionTextFit.withCodeBreaks(call) { _ in true })
    }

    /** Owner, 2026-12-02: English prog_python_178 broke as `d["a"].append(` / `1). What is d["b"]?`. */
    func testEnglishCodeFollowsTheSameRule() {
        let python = "d = dict.fromkeys([\"a\", \"b\"], []); d[\"a\"].append(1). What is d[\"b\"]?"
        XCTAssertEqual(python, QuestionTextFit.withCodeBreaks(python))
        XCTAssertEqual(python, QuestionTextFit.withCodeBreaks(python, wide))
        let english = "Why call renderer.setPixelRatio(window.devicePixelRatio)?"
        XCTAssertEqual(english, QuestionTextFit.withCodeBreaks(english))
        XCTAssertEqual(
            "Why call renderer.setPixelRatio(\(b)window.devicePixelRatio)?",
            QuestionTextFit.withCodeBreaks(english, wide)
        )
        // A long word with no readable place is left whole for the step-down.
        let word = "When is ExpressionChangedAfterItHasBeenCheckedError thrown?"
        XCTAssertEqual(word, QuestionTextFit.withCodeBreaks(word, wide))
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
