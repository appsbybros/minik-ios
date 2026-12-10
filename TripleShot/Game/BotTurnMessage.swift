import Foundation

// Port of game/BotTurnMessage.kt (Android 35474fa; new in 7706cc6), statement by statement.
// Kotlin `object BotTurnMessage` -> an enum with static members; the nested `enum class ShotLine` is a `String,
// KotlinEnum` enum whose raw value is the Kotlin name. Kotlin `when { ... }` is an if / else chain in the same order.
// `shotLine` has the labelled form (the Kotlin parameter names) and the positional form the game fragment calls.

/**
 * The line that tells what the computer player's Shooting Challenge turn earned (owner, 2026-12-05: the panel said
 * "Buddy 23 answered incorrectly…" and then "Buddy 23 scored.", which read as if a wrong answer had scored).
 *
 * The rule is the same for the computer player and the person ([TripleShotScoringEngine]): the ball is shot from the
 * chosen answer's spot whatever the answer, a basket always counts (3 points after a fully correct answer, 2 otherwise),
 * and the answer adds its own points (none for a wrong one). The person's own line already shows the points ("+2"),
 * the computer player's did not. So the line names the turn's points and where they came from: the answer, the
 * basket, or both.
 */
enum BotTurnMessage {
    enum ShotLine: String, KotlinEnum {
        /** A basket after a fully or partly correct answer: "%1$s scored: %2$s for the answer and the basket." */
        case MADE
        /** A basket after a wrong answer: "%1$s still scored: %2$s for the basket only, because the answer was wrong." */
        case MADE_AFTER_WRONG_ANSWER
        /** A miss after a fully or partly correct answer: "%1$s missed: %2$s for the answer." */
        case MISSED_ANSWER_POINTS
        /** A miss after a wrong answer: "%1$s missed: no points this turn." */
        case MISSED_NO_POINTS
    }

    /** [answerQualityPercent] as the scoring engine takes it: 100 correct, 1-99 partly correct, 0 wrong. */
    static func shotLine(answerQualityPercent: Int, made: Bool) -> ShotLine {
        let answerScores = answerQualityPercent > 0
        if made && answerScores {
            return ShotLine.MADE
        } else if made {
            return ShotLine.MADE_AFTER_WRONG_ANSWER
        } else if answerScores {
            return ShotLine.MISSED_ANSWER_POINTS
        } else {
            return ShotLine.MISSED_NO_POINTS
        }
    }

    /// Kotlin positional call form `BotTurnMessage.shotLine(answerQualityPercent, made)`.
    static func shotLine(_ answerQualityPercent: Int, _ made: Bool) -> ShotLine {
        return shotLine(answerQualityPercent: answerQualityPercent, made: made)
    }
}
