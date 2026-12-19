import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/AnswerFeedbackTextTest.kt (Android 26e145b, new in aada212): every case, with the
// same texts and numbers.
// - Not ported as such: the visual-order checks (`visual`, `assertRightToLeft`), which lay a Hebrew line out with the
//   JDK's java.text.Bidi (the Unicode bidi algorithm) to show what the screen draws; Foundation has no public
//   bidi-reordering API to run them with (as in QuestionBidiTests and the former ResultLineTextTests). In their place the
//   same Hebrew lines are checked exactly, with the isolate marks that make them read in order: "SWISH!" between LRI
//   and PDI (so the "9" after it can no longer join its left-to-right run, the 2026-12-09 bug) and the English answer
//   between FSI and PDI (PlayerNameText.isolate).
// - Android reads res/values(-en)/minik_swish_feedback.xml; here the synced tables AResources.hebrew / .english, with
//   AFormat.format for `String.format`.
// - The emoji, the isolate marks and the Hebrew words are \u{...} escapes.

/** The person's result after a shot (owner 2026-12-09, item 2.1). */
final class AnswerFeedbackTextTests: XCTestCase {
    private func he(_ name: String, _ args: Any?...) -> String {
        return AFormat.format(ALocale.US, AResources.hebrew.strings[name] ?? "", args)
    }

    private func en(_ name: String, _ args: Any?...) -> String {
        return AFormat.format(ALocale.US, AResources.english.strings[name] ?? "", args)
    }

    // Hebrew words of the expected lines.
    private let points9He = "9 \u{05E0}\u{05E7}\u{05D5}\u{05D3}\u{05D5}\u{05EA}"                     // 9 points
    private let forTheAnswerHe = "\u{05E2}\u{05DC} \u{05D4}\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4}"  // for the answer
    private let forTheBasketHe = "\u{05E2}\u{05DC} \u{05D4}\u{05E1}\u{05DC}"                          // for the basket

    func testHeadingFollowsTheAnswer() {
        XCTAssertEqual(AnswerFeedbackText.Heading.CORRECT, AnswerFeedbackText.heading(100))
        XCTAssertEqual(AnswerFeedbackText.Heading.PARTIAL, AnswerFeedbackText.heading(50))
        XCTAssertEqual(AnswerFeedbackText.Heading.INCORRECT, AnswerFeedbackText.heading(0))
        XCTAssertFalse(AnswerFeedbackText.showsCorrectAnswer(100))
        XCTAssertTrue(AnswerFeedbackText.showsCorrectAnswer(50))
        XCTAssertTrue(AnswerFeedbackText.showsCorrectAnswer(0))
    }

    func testPointsSentenceFollowsTheScoringEngine() {
        // The owner's case: a wrong answer and a swish gave "+2". The engine gives 2 for the basket and none for the answer.
        let wrongMade = TripleShotScoringEngine().score(answerQualityPercent: 0, made: true)
        XCTAssertEqual(2, wrongMade.totalPoints)
        XCTAssertEqual(AnswerFeedbackText.Points.BASKET_ONLY_WRONG_ANSWER,
                       AnswerFeedbackText.points(wrongMade.knowledgePoints, wrongMade.basketPoints))
        let rightMade = TripleShotScoringEngine().score(answerQualityPercent: 100, made: true)
        XCTAssertEqual(9, rightMade.totalPoints) // 6 for the answer (x2) and 3 for the basket
        XCTAssertEqual(AnswerFeedbackText.Points.ANSWER_AND_BASKET,
                       AnswerFeedbackText.points(rightMade.knowledgePoints, rightMade.basketPoints))
        let rightMissed = TripleShotScoringEngine().score(answerQualityPercent: 100, made: false)
        XCTAssertEqual(AnswerFeedbackText.Points.ANSWER_ONLY,
                       AnswerFeedbackText.points(rightMissed.knowledgePoints, rightMissed.basketPoints))
        let partialMade = TripleShotScoringEngine().score(answerQualityPercent: 50, made: true)
        XCTAssertEqual(AnswerFeedbackText.Points.ANSWER_AND_BASKET,
                       AnswerFeedbackText.points(partialMade.knowledgePoints, partialMade.basketPoints))
        let wrongMissed = TripleShotScoringEngine().score(answerQualityPercent: 0, made: false)
        XCTAssertEqual(0, wrongMissed.totalPoints)
        XCTAssertEqual(AnswerFeedbackText.Points.NONE,
                       AnswerFeedbackText.points(wrongMissed.knowledgePoints, wrongMissed.basketPoints))
    }

    func testShotLineAddsAFullStopOnlyWhenTheShotHasNone() {
        XCTAssertEqual("\u{1F3C0} SWISH! No points.", AnswerFeedbackText.shotLine("\u{1F3C0} SWISH!", "No points."))
        XCTAssertEqual("\u{1F3C0} Miss. No points.", AnswerFeedbackText.shotLine("\u{1F3C0} Miss", "No points."))
        // The isolate marks around "SWISH!" in Hebrew do not hide its "!".
        XCTAssertEqual("\u{1F3C0} \u{2066}SWISH!\u{2069} x", AnswerFeedbackText.shotLine("\u{1F3C0} \u{2066}SWISH!\u{2069}", "x"))
    }

    func testParagraphsAreInTheOwnersOrder() {
        let wrong = AnswerFeedbackText.paragraphs("\u{274C} Incorrect", "Correct answer: B", "Because.",
                                                  "\u{1F3C0} SWISH! \u{2026}", "Tap")
        XCTAssertEqual(["\u{274C} Incorrect", "Correct answer: B", "Because.", "\u{1F3C0} SWISH! \u{2026}", "Tap"],
                       wrong.map { $0.text })
        XCTAssertEqual([true, false, false, true, true], wrong.map { $0.centred })
        XCTAssertEqual([false, false, false, true, false], wrong.map { $0.gapBefore })
        // A correct answer has no "Correct answer" line; a missing explanation leaves no empty line.
        let right = AnswerFeedbackText.paragraphs("\u{2705} Correct!", nil, "  ",
                                                  "\u{1F3C0} Miss. 6 points for the answer.", "Tap")
        XCTAssertEqual(["\u{2705} Correct!", "\u{1F3C0} Miss. 6 points for the answer.", "Tap"], right.map { $0.text })
        XCTAssertNil(right.first { $0.text.kotlinIsBlank })
    }

    func testEnglishSentencesSayWhatTheTurnEarned() {
        let basketOnly = AnswerFeedbackText.shotLine(
            en("minik_swish_feedback_shot_swish"),
            en("minik_swish_feedback_points_basket_only", en("minik_swish_feedback_bot_points", 2))
        )
        XCTAssertEqual("\u{1F3C0} SWISH! The basket still counts: 2 points for the basket only, because the answer was wrong.",
                       basketOnly)
        let both = en("minik_swish_feedback_points_answer_and_basket", en("minik_swish_feedback_bot_points", 9), 6, 3)
        XCTAssertEqual("9 points: 6 for the answer and 3 for the basket.", both)
        XCTAssertEqual("1 point for the answer.",
                       en("minik_swish_feedback_points_answer_only", en("minik_swish_feedback_bot_points_one")))
    }

    func testHebrewShotLineReadsInOrder() {
        // Before (2026-12-09): "SWISH!" and the points next to it made one left-to-right run, so "9" showed before it.
        // Now "SWISH!" is its own left-to-right isolate (LRI ... PDI) inside the Hebrew line, then the points sentence.
        XCTAssertEqual("\u{1F3C0} \u{2066}SWISH!\u{2069}", he("minik_swish_feedback_shot_swish"))
        let line = AnswerFeedbackText.shotLine(
            he("minik_swish_feedback_shot_swish"),
            he("minik_swish_feedback_points_answer_and_basket", he("minik_swish_feedback_bot_points", 9), 6, 3)
        )
        // Read from the right: the ball, SWISH!, 9 points, 6 for the answer, 3 for the basket.
        XCTAssertEqual(
            "\u{1F3C0} \u{2066}SWISH!\u{2069} \(points9He): 6 \(forTheAnswerHe) \u{05D5}\u{05BE}3 \(forTheBasketHe).",
            line
        )
        let basketOnly = AnswerFeedbackText.shotLine(
            he("minik_swish_feedback_shot_swish"),
            he("minik_swish_feedback_points_basket_only", he("minik_swish_feedback_bot_points", 2))
        )
        // The ball, SWISH!, "the basket still counts", 2 points, "for the basket only", "because the answer is wrong".
        XCTAssertEqual(
            "\u{1F3C0} \u{2066}SWISH!\u{2069} " +
                "\u{05D4}\u{05E1}\u{05DC} \u{05D1}\u{05DB}\u{05DC} \u{05D6}\u{05D0}\u{05EA} \u{05E0}\u{05D7}\u{05E9}\u{05D1}: " +
                "2 \u{05E0}\u{05E7}\u{05D5}\u{05D3}\u{05D5}\u{05EA} \(forTheBasketHe) \u{05D1}\u{05DC}\u{05D1}\u{05D3}, " +
                "\u{05DB}\u{05D9} \u{05D4}\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4} \u{05DC}\u{05D0} " +
                "\u{05E0}\u{05DB}\u{05D5}\u{05E0}\u{05D4}.",
            basketOnly
        )
    }

    func testHebrewCorrectAnswerLineKeepsAnEnglishAnswerWhole() {
        // "The correct answer:" then the English answer as one first-strong isolate (FSI ... PDI).
        let line = he("minik_swish_feedback_correct_answer", PlayerNameText.isolate("Arthur Eddington"))
        XCTAssertEqual(
            "\u{05D4}\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4} \u{05D4}\u{05E0}\u{05DB}\u{05D5}\u{05E0}\u{05D4}: " +
                "\u{2068}Arthur Eddington\u{2069}",
            line
        )
    }

    func testEveryFeedbackStringExistsInBothLanguages() {
        for name in [
            "minik_swish_feedback_heading_correct", "minik_swish_feedback_heading_wrong", "minik_swish_feedback_answer_partial",
            "minik_swish_feedback_correct_answer", "minik_swish_feedback_points_answer_and_basket",
            "minik_swish_feedback_points_basket_only", "minik_swish_feedback_points_answer_only", "minik_swish_feedback_points_none"
        ] {
            XCTAssertFalse((AResources.hebrew.strings[name] ?? "").kotlinIsBlank, name)
            XCTAssertFalse((AResources.english.strings[name] ?? "").kotlinIsBlank, name)
        }
    }
}
