import Foundation

// Port of model/CountText.kt (Android 35474fa; new in fee4748), statement by statement.
// Kotlin `object CountText` -> an enum with static members; the nested `enum class Form` is a `String, KotlinEnum`
// enum whose raw value is the Kotlin name. `form` has the labelled form (the Kotlin parameter name) and the positional
// form the screens call. The Hebrew examples below are \u{...} escapes.

/**
 * Which wording a count takes (owner, 2026-12-05: My progress said "1 answers"). The app speaks English and Hebrew,
 * and in both exactly 1 has its own wording ("1 answer"; Hebrew puts "one" after the noun:
 * "\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4} \u{05D0}\u{05D7}\u{05EA}") while every other whole number takes the plural
 * ("0 answers", "2 answers", "21 answers"; "0 \u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D5}\u{05EA}",
 * "2 \u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D5}\u{05EA}"). So each count text has two strings: "..._one" for 1, and the
 * plural with the number for everything else.
 *
 * Decided here rather than with Android's <plurals>: Android picks the plural form by the phone's language, which is
 * not always the language of the words on the screen (a phone set to French or Russian shows the default strings,
 * which are Hebrew, and French counts 0 as "one", Russian 21). This rule depends only on the number, needs no Android
 * to test, and ports to iOS line for line.
 */
enum CountText {
    enum Form: String, KotlinEnum {
        /** Exactly 1: the "..._one" string, with no number to fill in. */
        case ONE
        /** Every other count (0, 2, 11, 21...): the plural string, with the number. */
        case OTHER
    }

    static func form(count: Int) -> Form {
        return count == 1 ? Form.ONE : Form.OTHER
    }

    /// Kotlin positional call form `CountText.form(count)`.
    static func form(_ count: Int) -> Form {
        return form(count: count)
    }
}
