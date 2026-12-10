import XCTest
@testable import MinikTripleShot

// Port of the Android unit test game/TurnResultFlowTest.kt (Android 26e145b, new in d1b80ca): the same cases. Android
// aada212: the panel's last paragraph is the tap hint (`tapHint = tapToContinueHint()`, model/AnswerFeedbackText).
// Android reads the Kotlin source of ui/TripleShotGameFragment.kt; here the Swift port of that file is read
// (TripleShot/UI/TripleShotGameFragment.swift and its part 2, found next to this test file through #filePath, as
// HebrewPlayerWordingTests does; where the sources are not on disk those checks are skipped). The Kotlin snippets the
// test looks for are their Swift translations: `runBotResponse(q)` is `runBotResponse(question: q)` inside a
// `[weak self]` closure, `private fun buildFeedback(` is `func buildFeedback(`, `tapHint = tapToContinueHint()` is
// `tapHint: tapToContinueHint()`, and `if (!config.isBotMatch) {` is `if !config.isBotMatch {`.

/** The person's own result waits for a tap in every mode; against the computer that tap starts its turn (2026-12-05). */
final class TurnResultFlowTests: XCTestCase {

    /** Part 1 and part 2 of the game fragment's Swift port, with line feeds only (a Windows checkout has CRLF). */
    private func fragmentParts() throws -> (part1: String, all: String) {
        let ui = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("TripleShot/UI", isDirectory: true)
        let first = ui.appendingPathComponent("TripleShotGameFragment.swift")
        let second = ui.appendingPathComponent("TripleShotGameFragment+Part2.swift")
        guard FileManager.default.fileExists(atPath: first.path), FileManager.default.fileExists(atPath: second.path) else {
            throw XCTSkip("The Swift sources are not on this machine (\(ui.path)).")
        }
        let part1 = try String(contentsOf: first, encoding: .utf8).replacingOccurrences(of: "\r\n", with: "\n")
        let part2 = try String(contentsOf: second, encoding: .utf8).replacingOccurrences(of: "\r\n", with: "\n")
        return (part1, part1 + part2)
    }

    /** The Shooting Challenge's handling of the person's shot, from the shot's score to the end of its panel's tap. */
    private func personResult() throws -> String {
        let part1 = try fragmentParts().part1
        guard let start = part1.range(of: "let delta =\n                    scoring.score(") else {
            XCTFail("the person's shot result was not found")
            return ""
        }
        guard let end = part1.range(of: "// Local HORSE", range: start.upperBound..<part1.endIndex) else {
            XCTFail("the end of the person's shot result was not found")
            return ""
        }
        return String(part1[start.lowerBound..<end.lowerBound])
    }

    func testAgainstTheComputerTheTapStartsTheComputersTurn() {
        XCTAssertEqual(TurnResultFlow.Next.COMPUTER_TURN, TurnResultFlow.afterPersonResult(againstComputer: true))
    }

    func testOtherwiseTheTapShowsTheNextQuestion() {
        XCTAssertEqual(TurnResultFlow.Next.NEXT_QUESTION, TurnResultFlow.afterPersonResult(againstComputer: false))
    }

    func testThePersonsResultIsNotHiddenOnATimer() throws {
        let fragment = try fragmentParts().all
        let person = try personResult()
        // It vanished after 260 ms, when the computer player's turn began.
        XCTAssertFalse(fragment.contains("BOT_RESPONSE_DELAY_MS"))
        XCTAssertTrue(person.contains("TurnResultFlow.afterPersonResult(config.isBotMatch)"))
        XCTAssertFalse(person.contains("postDelayed"), "no timed hand-off after the person's result")
        let computerTurn = try NSRegularExpression(
            pattern: "waitForTapToContinue \\{ \\[weak self\\] in\\s*guard let self else \\{ return \\}\\s*" +
                "if isAdded && !ended \\{ runBotResponse\\(question: q\\) \\}\\s*\\}"
        )
        XCTAssertNotNil(computerTurn.firstMatch(in: person, range: NSRange(person.startIndex..., in: person)),
                        "the tap on the person's result starts the computer's turn")
    }

    func testThePersonsResultPromisesTheTapItWaitsFor() throws {
        // The panel ends with "Tap anywhere to continue" in every mode.
        let fragment = try fragmentParts().all
        guard let start = fragment.range(of: "func buildFeedback(") else { return XCTFail("buildFeedback not found") }
        let build = fragment[start.lowerBound...]
        guard let end = build.range(of: "\n    func ") else { return XCTFail("the end of buildFeedback not found") }
        let body = String(build[build.startIndex..<end.lowerBound])
        XCTAssertTrue(body.contains("tapHint: tapToContinueHint()"), body)
        let panel = AnswerFeedbackText.paragraphs("Heading", "Answer", "Why", "Shot", "Tap")
        XCTAssertEqual("Tap", panel.last?.text)
    }

    func testTheAnswerReviewShowsUnderThePersonsResultInEveryMode() throws {
        let person = try personResult()
        XCTAssertFalse(person.contains("if !config.isBotMatch {\n                    showQuestionUi()"))
        XCTAssertTrue(person.contains("showQuestionUi()"))
        XCTAssertTrue(person.contains("showAnswerReview("))
    }
}
