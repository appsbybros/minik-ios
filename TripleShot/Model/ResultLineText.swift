import Foundation

// Port of model/ResultLineText.kt (Android 35474fa; new in d1323d4), statement by statement.
// Kotlin `object ResultLineText` -> an enum with static members (`const val` -> `static let`). Kotlin
// `listOf(...).joinToString(GAP) { "$FSI$it$PDI" }` maps each part to FSI + part + PDI (PlayerNameText's
// U+2068 / U+2069) and joins them with GAP. `line` has the labelled form (the Kotlin parameter names) and the
// positional form. The Hebrew examples below are \u{...} escapes.

/**
 * The person's result line in a Shooting Challenge (practice, against the computer, live), built from its parts:
 * the answer result ("\u{2705} \u{05E0}\u{05DB}\u{05D5}\u{05DF} \u{2022} \u{1F9E0} x2", "\u{1F7E1} ... (50%)" or
 * "\u{274C} ... \u{2022} ...: 73"), the shot ("\u{1F3C0} SWISH!") and the points ("+9").
 *
 * Joined as plain text, the Hebrew line mixed its directions (2026-12-05): "answer \u{2022} \u{1F9E0} x2   \u{1F3C0}
 * SWISH!   +9" showed with "x2", "SWISH!" and "+9" as one left-to-right run, so the \u{1F9E0} stood beside "+9"
 * instead of "x2". Each part is now a first-strong isolate (FSI ... PDI, as in [PlayerNameText]): the parts follow
 * the line's direction (right to left in Hebrew: answer, shot, points), and each part keeps its own order inside, so
 * "\u{1F9E0} x2" stays together and "+9" never shows as "9+". The marks are invisible, and in English nothing
 * visible changes.
 *
 * Plain Kotlin, so the iOS port can copy it (Swift: each part as "\u{2068}" + part + "\u{2069}", joined by [GAP]).
 */
enum ResultLineText {
    /** Between two parts. */
    static let GAP = "   "

    /** The answer, shot and points parts, each isolated, in this order. */
    static func line(answer: String, shot: String, points: String) -> String {
        return [answer, shot, points]
            .map { "\(PlayerNameText.FSI)\($0)\(PlayerNameText.PDI)" }
            .joined(separator: GAP)
    }

    /// Kotlin positional call form `ResultLineText.line(answer, shot, points)`.
    static func line(_ answer: String, _ shot: String, _ points: String) -> String {
        return line(answer: answer, shot: shot, points: points)
    }
}
