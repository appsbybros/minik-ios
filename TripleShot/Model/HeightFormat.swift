import Foundation

// Port of model/HeightFormat.kt (Android 6b21d6b; new in d01feaf), statement by statement. Kotlin
// `object HeightFormat` -> an enum with static members (`const val` -> `static let`); `enum class Unit` is a KotlinEnum
// (inside HeightFormat it hides Foundation's `Unit` class). Every function has the labelled form (the Kotlin parameter
// names) and the positional form. A Kotlin `Pair<Int, Int>` result is a `(first: Int, second: Int)` tuple. The Hebrew
// metre abbreviation and the primes are written as \u{...} escapes. Kotlin `lowercase()` / `uppercase()` (locale
// independent) are `lowercased()` / `uppercased()`.

/**
 * A character's real height as the person reads it (owner, 2026-12-03): "for English speakers in feet, not metres or
 * centimetres, unless you know the country itself, then go by country".
 *
 * - Hebrew: metres with the Hebrew abbreviation for metre, "1.78 \u{05DE}\u{05F3}" (geresh U+05F3).
 * - English in the countries that measure people in feet and inches (US, UK, Canada, Liberia, Myanmar) and English
 *   with no country: feet and inches, "5\u{2032}10\u{2033}" (prime U+2032, double prime U+2033), rounded to the
 *   nearest inch.
 * - Everything else (English in India, Australia, ..., other languages): metres, "1.78 m".
 *
 * Pure: the language and country codes come from the screen's locale (`Locale.language`, `Locale.country`).
 */
enum HeightFormat {
    enum Unit: String, KotlinEnum { case METRES, FEET_INCHES }

    /** Countries where people's heights are given in feet and inches (ISO 3166 codes). */
    static let FEET_COUNTRIES: Set<String> = ["US", "GB", "CA", "LR", "MM"]

    static let METRES_PER_INCH: Float = 0.0254
    static let HEBREW_METRE = "\u{05DE}\u{05F3}"
    static let PRIME = "\u{2032}"
    static let DOUBLE_PRIME = "\u{2033}"

    static func unitFor(language: String, country: String) -> Unit {
        let lang = language.lowercased()
        let region = country.uppercased()
        return lang == "en" && (region.isEmpty || FEET_COUNTRIES.contains(region)) ? Unit.FEET_INCHES : Unit.METRES
    }

    /** Whole feet and inches of [heightM], rounded to the nearest inch: 1.78 m -> (5, 10). */
    static func feetInches(heightM: Float) -> (first: Int, second: Int) {
        let inches = (heightM / METRES_PER_INCH).roundToInt().coerceAtLeast(0)
        return (first: inches / 12, second: inches % 12)
    }

    /** Metres with two decimals and a dot, whatever the locale: 1.78 m -> "1.78". */
    static func metres(heightM: Float) -> String {
        let centimetres = (heightM * 100).roundToInt().coerceAtLeast(0)
        let cents = centimetres % 100
        return "\(centimetres / 100)." + (cents < 10 ? "0\(cents)" : "\(cents)")
    }

    /** [heightM] for a screen in [language] (ISO 639, "he"/"iw" for Hebrew) and [country] (ISO 3166, may be empty). */
    static func format(heightM: Float, language: String, country: String) -> String {
        let lang = language.lowercased()
        if lang == "he" || lang == "iw" { return "\(metres(heightM: heightM)) \(HEBREW_METRE)" }
        switch unitFor(language: lang, country: country) {
        case .FEET_INCHES:
            let (feet, inches) = feetInches(heightM: heightM)
            return "\(feet)\(PRIME)\(inches)\(DOUBLE_PRIME)"
        case .METRES:
            return "\(metres(heightM: heightM)) m"
        }
    }

    // Kotlin positional call forms.
    static func unitFor(_ language: String, _ country: String) -> Unit { return unitFor(language: language, country: country) }
    static func feetInches(_ heightM: Float) -> (first: Int, second: Int) { return feetInches(heightM: heightM) }
    static func metres(_ heightM: Float) -> String { return metres(heightM: heightM) }
    static func format(_ heightM: Float, _ language: String, _ country: String) -> String {
        return format(heightM: heightM, language: language, country: country)
    }
}
