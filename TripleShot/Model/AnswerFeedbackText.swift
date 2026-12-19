import Foundation

// Port of model/AnswerFeedbackText.kt (Android 26e145b; new in aada212), statement by statement. It replaces
// model/ResultLineText (deleted in aada212).
// Kotlin `object AnswerFeedbackText` -> an enum with static members; the nested `enum class Heading` / `Points` are
// `String, KotlinEnum` enums whose raw value is the Kotlin name; `data class Paragraph` is a Hashable struct whose
// initialiser keeps the Kotlin parameter names (and the default of `gapBefore`). Kotlin `when { ... }` is an if / else
// chain in the same order. Kotlin `trimEnd()` / `trim()` / `isNotBlank()` are AndroidKit's `ktrimEnd()` / `ktrim()` /
// `!kotlinIsBlank` (Char.isWhitespace); `trimEnd { it in ISOLATE_MARKS }` and `lastOrNull()` run on UTF-16 units, as
// Kotlin's Char does (every mark and ending is one BMP unit). Every function has the labelled form (the Kotlin parameter
// names) and the positional form. The emoji, the isolate marks and the Hebrew examples are \u{...} escapes.

/**
 * The person's result after a shot in the shooting games (practice, Shooting Challenge against the computer, live
 * rooms), laid out as the owner asked on 2026-12-09 (review item 2.1). It used to be one centred block: "\u{274C}
 * Incorrect \u{2022} Correct: No, it needs a material to travel in \u{1F3C0} SWISH! +2 Sound is a vibration of matter\u{2026}
 * Tap anywhere to continue". Now, one paragraph each:
 *  1. the heading, centred: "\u{274C} Incorrect", "\u{2705} Correct!" or "\u{1F7E1} Partially correct (50%)";
 *  2. after an answer that is not fully correct, "Correct answer: \u{2026}", from the reading edge (left in English,
 *     right in Hebrew);
 *  3. the explanation, from the reading edge;
 *  4. after a little space, centred: the shot and, in plain words, the points it earned and why;
 *  5. "Tap anywhere to continue", centred.
 *
 * The rule behind line 4 is [com.appsbybros.minik.swish.game.TripleShotScoringEngine]'s (the same as the computer
 * player's line, game/BotTurnMessage): the ball is shot from the chosen answer's spot whatever the answer, a basket
 * always counts (3 points after a fully correct answer, 2 otherwise), and the answer adds its own points (none for a
 * wrong one). So "SWISH! +2" after a wrong answer was the person's own clean basket, worth 2 points for the basket
 * only; the line now says exactly that.
 *
 * Plain Kotlin, so the iOS port can copy it; the screen turns [Paragraph.centred] into its own alignment.
 */
enum AnswerFeedbackText {
    enum Heading: String, KotlinEnum { case CORRECT, PARTIAL, INCORRECT }

    /** [answerQualityPercent] as the scoring engine takes it: 100 correct, 1-99 partly correct, 0 wrong. */
    static func heading(answerQualityPercent: Int) -> Heading {
        if answerQualityPercent >= 100 {
            return Heading.CORRECT
        } else if answerQualityPercent > 0 {
            return Heading.PARTIAL
        } else {
            return Heading.INCORRECT
        }
    }

    /** The "Correct answer: \u{2026}" line shows unless the answer was fully correct. */
    static func showsCorrectAnswer(answerQualityPercent: Int) -> Bool {
        return answerQualityPercent < 100
    }

    enum Points: String, KotlinEnum {
        /** A basket after a fully or partly correct answer: "9 points: 6 for the answer and 3 for the basket." */
        case ANSWER_AND_BASKET
        /** A basket after a wrong answer: "The basket still counts: 2 points for the basket only, because the answer was wrong." */
        case BASKET_ONLY_WRONG_ANSWER
        /** A miss after a fully or partly correct answer: "6 points for the answer." */
        case ANSWER_ONLY
        /** A miss after a wrong answer: "No points this turn." */
        case NONE
    }

    /** Which sentence tells the turn's points, from the points the scoring engine gave the answer and the basket. */
    static func points(knowledgePoints: Int, basketPoints: Int) -> Points {
        if basketPoints > 0 && knowledgePoints > 0 {
            return Points.ANSWER_AND_BASKET
        } else if basketPoints > 0 {
            return Points.BASKET_ONLY_WRONG_ANSWER
        } else if knowledgePoints > 0 {
            return Points.ANSWER_ONLY
        } else {
            return Points.NONE
        }
    }

    /** The shot ("\u{1F3C0} SWISH!", "\u{1F3C0} Miss") and the points sentence on one line, with a full stop between when needed. */
    static func shotLine(shot: String, points: String) -> String {
        // `shot.trimEnd().trimEnd { it in ISOLATE_MARKS }`
        var shownUnits = Array(shot.ktrimEnd().utf16)
        while let last = shownUnits.last, ISOLATE_MARKS.utf16.contains(last) { shownUnits.removeLast() }
        // `shown.lastOrNull()`
        let ends: UInt16? = shownUnits.last
        if ends == nil {
            return points
        } else if ENDINGS.utf16.contains(ends!) {
            return "\(shot.ktrimEnd()) \(points)"
        } else {
            return "\(shot.ktrimEnd()). \(points)"
        }
    }

    /** One paragraph of the result: [gapBefore] puts a little space above it. */
    struct Paragraph: Hashable {
        let text: String
        let centred: Bool
        let gapBefore: Bool

        init(text: String, centred: Bool, gapBefore: Bool = false) {
            self.text = text
            self.centred = centred
            self.gapBefore = gapBefore
        }

        /// Kotlin positional call form `Paragraph(text, centred = ..., gapBefore = ...)`.
        init(_ text: String, centred: Bool, gapBefore: Bool = false) {
            self.init(text: text, centred: centred, gapBefore: gapBefore)
        }
    }

    /** The result's paragraphs in order; [correctLine] null after a fully correct answer, a blank explanation is left out. */
    static func paragraphs(heading: String, correctLine: String?, explanation: String, shotLine: String, tapHint: String) -> [Paragraph] {
        var list: [Paragraph] = []
        list.append(Paragraph(heading, centred: true))
        if let correctLine = correctLine { list.append(Paragraph(correctLine, centred: false)) }
        if !explanation.kotlinIsBlank { list.append(Paragraph(explanation.ktrim(), centred: false)) }
        list.append(Paragraph(shotLine, centred: true, gapBefore: true))
        list.append(Paragraph(tapHint, centred: true))
        return list
    }

    private static let ENDINGS = "!.?\u{2026}"
    private static let ISOLATE_MARKS = "\u{2066}\u{2067}\u{2068}\u{2069}"

    // Kotlin positional call forms.
    static func heading(_ answerQualityPercent: Int) -> Heading {
        return heading(answerQualityPercent: answerQualityPercent)
    }
    static func showsCorrectAnswer(_ answerQualityPercent: Int) -> Bool {
        return showsCorrectAnswer(answerQualityPercent: answerQualityPercent)
    }
    static func points(_ knowledgePoints: Int, _ basketPoints: Int) -> Points {
        return points(knowledgePoints: knowledgePoints, basketPoints: basketPoints)
    }
    static func shotLine(_ shot: String, _ points: String) -> String {
        return shotLine(shot: shot, points: points)
    }
    static func paragraphs(_ heading: String, _ correctLine: String?, _ explanation: String, _ shotLine: String,
                           _ tapHint: String) -> [Paragraph] {
        return paragraphs(heading: heading, correctLine: correctLine, explanation: explanation, shotLine: shotLine,
                          tapHint: tapHint)
    }
}
