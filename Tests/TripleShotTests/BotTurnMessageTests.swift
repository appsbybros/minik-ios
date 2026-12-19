import XCTest
@testable import MinikTripleShot

// Port of the Android unit test game/BotTurnMessageTest.kt (Android 35474fa, new in 7706cc6): the same cases and numbers.
// - A Kotlin call that mixes positional and named arguments (`shotLine(100, made = true)`) uses the fully labelled
//   Swift form. `TripleShotBotOpponent("Buddy 23", seed = 7L, characterProfile = ...) {}` is the labelled initialiser.
// - Android reads res/values/minik_swish_feedback.xml (Hebrew) and res/values-en; here the same strings are the synced
//   tables AResources.hebrew / AResources.english. The check that the game fragment calls BotTurnMessage reads the Swift
//   port (TripleShot/UI/TripleShotGameFragment+Part2.swift, found through #filePath; skipped where it is not on disk).
// - Hebrew words are \u{...} escapes.

/**
 * Owner, 2026-12-05: the Shooting Challenge said "Buddy 23 answered incorrectly…" and then "Buddy 23 scored.". A basket
 * after a wrong answer counts by the game's rule, for the person and the computer alike, for the basket only; the line
 * now says so, with the turn's points.
 */
final class BotTurnMessageTests: XCTestCase {

    func testEachTurnGetsTheLineThatFitsIt() {
        XCTAssertEqual(BotTurnMessage.ShotLine.MADE, BotTurnMessage.shotLine(answerQualityPercent: 100, made: true))
        XCTAssertEqual(BotTurnMessage.ShotLine.MADE, BotTurnMessage.shotLine(answerQualityPercent: 50, made: true))
        XCTAssertEqual(BotTurnMessage.ShotLine.MADE_AFTER_WRONG_ANSWER, BotTurnMessage.shotLine(answerQualityPercent: 0, made: true))
        XCTAssertEqual(BotTurnMessage.ShotLine.MISSED_ANSWER_POINTS, BotTurnMessage.shotLine(answerQualityPercent: 100, made: false))
        XCTAssertEqual(BotTurnMessage.ShotLine.MISSED_ANSWER_POINTS, BotTurnMessage.shotLine(answerQualityPercent: 20, made: false))
        XCTAssertEqual(BotTurnMessage.ShotLine.MISSED_NO_POINTS, BotTurnMessage.shotLine(answerQualityPercent: 0, made: false))
    }

    /** What each line says about the points is what the scoring engine really gives. */
    func testEveryLineTellsWhereThePointsCameFrom() {
        for quality in [0, 10, 50, 99, 100] {
            for made in [true, false] {
                let delta = TripleShotScoringEngine().score(answerQualityPercent: quality, made: made)
                let context = "quality=\(quality) made=\(made) \(delta)"
                switch BotTurnMessage.shotLine(answerQualityPercent: quality, made: made) {
                case BotTurnMessage.ShotLine.MADE:
                    XCTAssertTrue(delta.knowledgePoints > 0 && delta.basketPoints > 0, context)
                case BotTurnMessage.ShotLine.MADE_AFTER_WRONG_ANSWER:
                    XCTAssertTrue(delta.knowledgePoints == 0 && delta.basketPoints > 0, context)
                case BotTurnMessage.ShotLine.MISSED_ANSWER_POINTS:
                    XCTAssertTrue(delta.knowledgePoints > 0 && delta.basketPoints == 0, context)
                case BotTurnMessage.ShotLine.MISSED_NO_POINTS:
                    XCTAssertEqual(0, delta.totalPoints, context)
                }
            }
        }
    }

    /** Wrong answer + basket: the computer gets exactly what the person gets for the same turn (2 points). */
    func testAWrongAnswerAndABasketScoreTheSameForTheComputerAndThePerson() {
        let person = TripleShotScoringEngine().score(answerQualityPercent: 0, made: true)
        let bot = TripleShotBotOpponent(
            displayName: "Buddy 23", seed: 7, characterProfile: TripleShotCharacterRoster.buddy23
        ) { _ in }
        bot.start()
        let turn = TripleShotBotOpponent.TurnPlan(
            selectedAnswerIndex: 1,
            answerQualityPercent: 0,
            skill: ShotSkill(aimError: 0, powerError: 0, arcError: 0, rawPeakGyro: 0, rawReleasePitchDeg: 0),
            pullBack: 0.7
        )
        bot.recordShot(turn: turn, made: true)
        XCTAssertEqual(2, person.totalPoints)
        XCTAssertEqual(person.totalPoints, bot.snapshot().score)
    }

    func testTheLinesExistInBothLanguagesWithThePoints() throws {
        let keys: [(String, Bool)] = [
            ("minik_swish_feedback_named_bot_scored", true),
            ("minik_swish_feedback_named_bot_scored_wrong_answer", true),
            ("minik_swish_feedback_named_bot_missed_answer_points", true),
            ("minik_swish_feedback_named_bot_missed_no_points", false)
        ]
        for (folder, table) in [("values", AResources.hebrew), ("values-en", AResources.english)] {
            let texts = table.strings
            for (key, withPoints) in keys {
                let text = try XCTUnwrap(texts[key], "\(folder): \(key) missing")
                XCTAssertTrue(text.contains("%1$s"), "\(folder) \(key)")
                XCTAssertEqual(withPoints, text.contains("%2$s"), "\(folder) \(key)")
            }
            // The old lines that only said "scored" or "missed" are gone.
            XCTAssertNil(texts["minik_swish_feedback_named_bot_made"], folder)
            XCTAssertNil(texts["minik_swish_feedback_named_bot_missed"], folder)
            XCTAssertNotNil(texts["minik_swish_feedback_correct_highlighted"], folder)
            // The points: "1 point" / "one point" for one (CountText), the number for any other count.
            XCTAssertTrue((texts["minik_swish_feedback_bot_points"] ?? "").contains("%1$d"), folder)
            XCTAssertFalse((texts["minik_swish_feedback_bot_points_one"] ?? "%").contains("%"), folder)
        }
        XCTAssertEqual("1 point", AResources.english.strings["minik_swish_feedback_bot_points_one"])
        XCTAssertEqual("\u{05E0}\u{05E7}\u{05D5}\u{05D3}\u{05D4} \u{05D0}\u{05D7}\u{05EA}",
                       AResources.hebrew.strings["minik_swish_feedback_bot_points_one"])
        // Hebrew names the shot, not the character, so a girl character is never told she "scored" or "missed" in the
        // masculine. Android filters minik_swish_feedback.xml; the merged table also holds the answer lines
        // (minik_swish_feedback_named_bot_answer_*) that Android keeps in strings_characters.xml, so they are left out.
        let hebrew = AResources.hebrew.strings.filter {
            $0.key.hasPrefix("minik_swish_feedback_named_bot_") && !$0.key.hasPrefix("minik_swish_feedback_named_bot_answer_")
        }.map { $0.value }
        XCTAssertEqual(4, hebrew.count)
        // "The shot of %1$s"; the masculine "scored" / "missed".
        let theShotOf = "\u{05D4}\u{05D6}\u{05E8}\u{05D9}\u{05E7}\u{05D4} \u{05E9}\u{05DC} %1$s"
        for text in hebrew {
            XCTAssertTrue(text.hasPrefix(theShotOf), text)
            XCTAssertFalse(text.contains("\u{05E7}\u{05DC}\u{05E2}") || text.contains("\u{05D4}\u{05D7}\u{05D8}\u{05D9}\u{05D0}"), text)
        }
        // The game fragment's bot result picks its line here and says "1 point" for one.
        let part2 = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("TripleShot/UI/TripleShotGameFragment+Part2.swift")
        guard FileManager.default.fileExists(atPath: part2.path) else {
            throw XCTSkip("The Swift sources are not on this machine (\(part2.path)).")
        }
        let game = try String(contentsOf: part2, encoding: .utf8)
        XCTAssertTrue(game.contains("BotTurnMessage.shotLine(") && game.contains("R.string.minik_swish_feedback_bot_points_one"))
    }
}
