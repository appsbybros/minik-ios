import Foundation

// Port of model/PlayerNameText.kt (Android 6b21d6b; new in cbbbcf9), statement by statement. Kotlin
// `object PlayerNameText` -> an enum with static members (`const val` Char -> `static let` Character). The isolate
// marks are written as \u{...} escapes (no raw bidi controls in Swift sources). Kotlin `first()` / `last()` are UTF-16
// chars; the marks are single BMP scalars, so the first and last Unicode scalars are compared.

/**
 * A player's, bot's, nickname's or team's name inside a sentence (owner's video, 2026-12-03: the English app showed
 * ".scored \u{2014} 2 points \u{05D3}\u{05D5}\u{05D3}" for "\u{05D3}\u{05D5}\u{05D3} scored \u{2014} 2 points."). The name is
 * wrapped in Unicode's first-strong isolate (FSI ... PDI): it keeps its own direction (a Hebrew name in English text,
 * an English name in Hebrew text) and cannot move the sentence's words, numbers or full stop, nor decide the
 * sentence's direction. The marks are invisible. Use it on every name put into a sentence or a label made of several
 * parts, in both languages.
 *
 * Plain Kotlin, so the iOS port can copy it (Swift: "\u{2068}" + name + "\u{2069}").
 */
enum PlayerNameText {
    /** FIRST STRONG ISOLATE: the name's own first letter decides its direction. */
    static let FSI: Character = "\u{2068}"

    /** POP DIRECTIONAL ISOLATE: ends the isolate. */
    static let PDI: Character = "\u{2069}"

    /** The isolate openers (LRI, RLI, FSI) Kotlin's `name.first() in "..."` tests. */
    static let ISOLATE_OPENERS: Set<Unicode.Scalar> = ["\u{2066}", "\u{2067}", "\u{2068}"]

    /** [name] isolated; unchanged when it is empty or already isolated as a whole. */
    static func isolate(name: String) -> String {
        if name.isEmpty { return name }
        if let first = name.unicodeScalars.first, let last = name.unicodeScalars.last,
           ISOLATE_OPENERS.contains(first) && last == "\u{2069}" {
            return name
        }
        return "\(FSI)\(name)\(PDI)"
    }

    /// Kotlin positional call form `PlayerNameText.isolate(name)`.
    static func isolate(_ name: String) -> String { return isolate(name: name) }
}
