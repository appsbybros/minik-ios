import Foundation

// Port of model/QuestionDirection.kt (Android 111205e; new in 9b10934), statement by statement. Kotlin
// `object QuestionDirection` -> an enum with static members (`private const val` Char -> `private static let`
// Character). The isolate marks and the Hebrew of the doc comment are written as \u{...} escapes (no raw bidi controls
// in Swift sources). Kotlin `text.any(QuestionBidi::isRtl)` tests every UTF-16 char of the String, so it runs over
// `text.utf16` with QuestionBidi's `isRtl(UInt16)`. Every function has the labelled form (the Kotlin parameter names)
// and the positional form the callers use.

/**
 * A question or answer shown in its own language's direction, whatever the screen's language (screenshot check,
 * 2026-12-04: the English My progress laid a Hebrew question out left to right, "INCLUDE (name)
 * \u{05DE}\u{05D4} \u{05E2}\u{05D5}\u{05E9}\u{05D4} ,PostgreSQL-\u{05D1}"). A text with a Hebrew letter is a Hebrew
 * text, read right to left, even when it starts with code ("enum Color {...} ...
 * \u{05DE}\u{05D4} \u{05D4}\u{05EA}\u{05D5}\u{05E6}\u{05D0}\u{05D4}?"); its code and Latin runs are isolated
 * ([QuestionBidi]). Any other text is read left to right. Plain Kotlin, so the iOS port can copy it.
 */
enum QuestionDirection {
    /** Left-to-right isolate, right-to-left isolate and their end (U+2066, U+2067, U+2069). */
    private static let LRI: Character = "\u{2066}"
    private static let RLI: Character = "\u{2067}"
    private static let PDI: Character = "\u{2069}"

    /** True for a Hebrew (right-to-left) question or answer. */
    static func isRtl(text: String) -> Bool {
        return text.utf16.contains(where: { QuestionBidi.isRtl($0) })
    }

    /** The text ready for a paragraph of its own direction ([isRtl]). */
    static func display(text: String) -> String {
        return isRtl(text: text) ? QuestionBidi.forRtl(text) : text
    }

    /**
     * The text inside a line of the screen's language, such as "Your answer: \u{2026}": isolated in its own direction,
     * so it reads correctly and cannot move the label's words or colon.
     */
    static func inSentence(text: String) -> String {
        return "\(isRtl(text: text) ? RLI : LRI)\(display(text: text))\(PDI)"
    }

    // Kotlin positional call forms.
    static func isRtl(_ text: String) -> Bool { return isRtl(text: text) }
    static func display(_ text: String) -> String { return display(text: text) }
    static func inSentence(_ text: String) -> String { return inSentence(text: text) }
}
