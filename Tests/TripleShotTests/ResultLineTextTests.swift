import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/ResultLineTextTest.kt (Android 35474fa, new in d1323d4): every exact-output
// assertion, with the same texts.
// - Not ported: the visual-order checks (`visual`, `assertRightToLeft`), which lay the text out with the JDK's
//   java.text.Bidi (the Unicode bidi algorithm) to show what a Hebrew screen draws; Foundation has no public
//   bidi-reordering API to run them with (as in QuestionBidiTests). The exact FSI ... PDI output they were derived from
//   is checked here, for the same Hebrew and English parts, and English with the marks removed is the plain line.
// - Android reads res/values(-en)/minik_swish_feedback.xml; here the synced tables AResources.hebrew / .english, with
//   AFormat.format for `String.format`. The game check reads the Swift port of ui/TripleShotGameFragment.kt (found
//   through #filePath, skipped where the sources are not on disk).
// - The isolate marks, the Hebrew words and the emoji are \u{...} escapes.

/** The person's result line reads in order in Hebrew (2026-12-05: the brain emoji stood beside "+9" instead of "x2"). */
final class ResultLineTextTests: XCTestCase {
    private let fsi = "\u{2068}"
    private let pdi = "\u{2069}"

    private func he(_ name: String, _ args: Any?...) -> String {
        return AFormat.format(ALocale.US, AResources.hebrew.strings[name] ?? "", args)
    }

    private func en(_ name: String, _ args: Any?...) -> String {
        return AFormat.format(ALocale.US, AResources.english.strings[name] ?? "", args)
    }

    private func isolated(_ part: String) -> String { return "\(fsi)\(part)\(pdi)" }

    func testEachPartIsAFirstStrongIsolate() {
        XCTAssertEqual("\u{2068}a\u{2069}   \u{2068}b\u{2069}   \u{2068}c\u{2069}", ResultLineText.line("a", "b", "c"))
        XCTAssertEqual("   ", ResultLineText.GAP)
    }

    func testHebrewCorrectAnswerKeepsTheBrainWithItsMultiplier() {
        let answer = he("minik_swish_feedback_answer_correct", 2)
        let shot = he("minik_swish_feedback_shot_swish")
        let points = he("minik_swish_feedback_points", 9)
        // "Correct" in Hebrew, the brain and its multiplier in one part; the shot; the points.
        XCTAssertEqual("\u{2705} \u{05E0}\u{05DB}\u{05D5}\u{05DF} \u{2022} \u{1F9E0} x2", answer)
        XCTAssertEqual("\u{1F3C0} SWISH!", shot)
        XCTAssertEqual("+9", points)
        XCTAssertEqual(
            "\u{2068}\u{2705} \u{05E0}\u{05DB}\u{05D5}\u{05DF} \u{2022} \u{1F9E0} x2\u{2069}   \u{2068}\u{1F3C0} SWISH!\u{2069}   " +
                "\u{2068}+9\u{2069}",
            ResultLineText.line(answer, shot, points)
        )
    }

    func testHebrewPartialAndWrongAnswersReadInOrder() {
        let partial = ResultLineText.line(
            he("minik_swish_feedback_answer_partial", 50), he("minik_swish_feedback_shot_swish"),
            he("minik_swish_feedback_points", 4)
        )
        XCTAssertEqual(
            [he("minik_swish_feedback_answer_partial", 50), "\u{1F3C0} SWISH!", "+4"].map(isolated).joined(separator: "   "),
            partial
        )
        XCTAssertTrue(partial.contains("(50%)"), partial)
        // A wrong answer whose correct answer is English (isolated by QuestionBidi), and a miss: "+0" stays one part.
        let wrongAnswer = he("minik_swish_feedback_answer_wrong", QuestionBidi.forRtl("Paris"))
        let wrong = ResultLineText.line(wrongAnswer, he("minik_swish_feedback_shot_airball"), he("minik_swish_feedback_points", 0))
        XCTAssertEqual(
            [wrongAnswer, he("minik_swish_feedback_shot_airball"), "+0"].map(isolated).joined(separator: "   "),
            wrong
        )
        XCTAssertTrue(wrong.hasPrefix("\u{2068}\u{274C} "), wrong)
        XCTAssertTrue(wrong.contains("Paris"), wrong)
        XCTAssertTrue(wrong.hasSuffix("\u{2068}+0\u{2069}"), wrong)
    }

    func testEnglishLooksTheSame() {
        let answer = en("minik_swish_feedback_answer_correct", 2)
        let shot = en("minik_swish_feedback_shot_rim_in")
        let points = en("minik_swish_feedback_points", 9)
        // The marks are invisible: without them the English line is the plain line.
        let shown = String(String.UnicodeScalarView(
            ResultLineText.line(answer, shot, points).unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) }
        ))
        XCTAssertEqual("\(answer)   \(shot)   \(points)", shown)
        XCTAssertEqual("\u{2705} Correct \u{2022} \u{1F9E0} x2   \u{1F3C0} Rim and in!   +9", shown)
    }

    func testTheGameBuildsTheLineFromIsolatedParts() throws {
        // One builder for the person's result in practice, against the computer and live; HORSE shows its own lines.
        let ui = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("TripleShot/UI", isDirectory: true)
        let first = ui.appendingPathComponent("TripleShotGameFragment.swift")
        let second = ui.appendingPathComponent("TripleShotGameFragment+Part2.swift")
        guard FileManager.default.fileExists(atPath: first.path), FileManager.default.fileExists(atPath: second.path) else {
            throw XCTSkip("The Swift sources are not on this machine (\(ui.path)).")
        }
        let fragment = try String(contentsOf: first, encoding: .utf8) + String(contentsOf: second, encoding: .utf8)
        let call = try NSRegularExpression(pattern: "buildFeedback\\(\\s*q: q")
        XCTAssertEqual(1, call.numberOfMatches(in: fragment, range: NSRange(fragment.startIndex..., in: fragment)))
        XCTAssertTrue(fragment.contains("ResultLineText.line(answerPart, shotPart, pointsPart)"))
        XCTAssertFalse(fragment.contains("\\(answerPart)   \\(shotPart)   \\(pointsPart)"))
    }
}
