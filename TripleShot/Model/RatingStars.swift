import Foundation

// Port of model/RatingStars.kt (Android 6b21d6b; new in 9a6e3a4), statement by statement. Kotlin `object RatingStars`
// -> an enum with static members (`const val` -> `static let`); the stars are written as \u{...} escapes. Kotlin
// `String.repeat(n)` is `String(repeating:count:)`; Int division truncates toward zero in both languages.

/**
 * A 0..100 quality as stars and its number, for the league's lists (lead, 2026-12-03: "81-100 all show five stars, so
 * 85 and 95 look the same"). The roster's qualities sit between about 35 and 99, so each star is 10 points above 50:
 * 51-60 one star, 61-70 two, 71-80 three, 81-90 four, 91-100 five; 50 or less none. The number follows, so every
 * difference shows. Pure, for the iOS port as well.
 */
enum RatingStars {
    static let MAX = 5
    static let FULL = "\u{2605}"
    static let EMPTY = "\u{2606}"

    /** Filled stars for [value]: 85 -> 4, 95 -> 5, 64 -> 2, 45 -> 0. */
    static func filled(value: Int) -> Int { return ((value.coerceIn(0, 100) - 41) / 10).coerceIn(0, MAX) }

    /** "\u{2605}\u{2605}\u{2605}\u{2605}\u{2606} 85": the stars, a space and the number. */
    static func text(value: Int) -> String {
        let n = filled(value: value)
        return String(repeating: FULL, count: n) + String(repeating: EMPTY, count: MAX - n) + " " + "\(value.coerceIn(0, 100))"
    }

    // Kotlin positional call forms.
    static func filled(_ value: Int) -> Int { return filled(value: value) }
    static func text(_ value: Int) -> String { return text(value: value) }
}
