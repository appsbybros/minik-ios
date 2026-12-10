import Foundation

// Port of model/NoBreakText.kt (Android 35474fa; new in d1323d4), statement by statement.
// Kotlin `object NoBreakText` -> an enum with static members (`const val` Char -> `static let` Character, written as a
// \u{...} escape). Kotlin `text.replace(' ', NBSP)` replaces every U+0020 with U+00A0, as the Kotlin comment's Swift
// line does. `keepTogether` has the labelled form (the Kotlin parameter name) and the positional form.

/**
 * One item of a line of several items ("Speed 62", "Height 5\u{2032}5\u{2033}", "Coach 67"), kept on one line
 * (2026-12-05: Create Live room's stats line wrapped as "\u{2026} \u{2022} Speed" / "62"). Its spaces become
 * non-breaking spaces (U+00A0), so a long line wraps only between items. The labels and their numbers in the string
 * resources use U+00A0 for the same reason.
 *
 * Plain Kotlin, so the iOS port can copy it (Swift: text.replacingOccurrences(of: " ", with: "\u{00A0}")).
 */
enum NoBreakText {
    /** U+00A0 NO-BREAK SPACE. */
    static let NBSP: Character = "\u{00A0}"

    /** [text] with every ordinary space made a non-breaking one. */
    static func keepTogether(text: String) -> String {
        return text.replacingOccurrences(of: " ", with: String(NBSP))
    }

    /// Kotlin positional call form `NoBreakText.keepTogether(text)`.
    static func keepTogether(_ text: String) -> String {
        return keepTogether(text: text)
    }
}
