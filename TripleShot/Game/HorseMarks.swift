import Foundation

// Port of game/HorseMarks.kt (Android 2ba5512), statement by statement.
// Kotlin `object HorseMarks` -> an enum with static members (`const val` -> `static let`). Every function has the
// labelled form (the Kotlin parameter names) and the positional form. Kotlin `take` works on UTF-16 units
// (`ktake`); the two dots are written as escapes: U+25CF BLACK CIRCLE and U+25CB WHITE CIRCLE.

/**
 * How a player's marks in HORSE / חיובים are written (owner, 2026-12-02).
 *
 * English keeps the game's letters: each mark is the next letter of H-O-R-S-E. Hebrew calls the game "חיובים" and a
 * mark "סימון", so it shows five dots that fill one by one: ●●○○○ is two marks of five. Five marks lose the game.
 */
enum HorseMarks {
    static let MAX: Int = 5
    static let LETTERS: String = "HORSE"
    static let FILLED: Character = "\u{25CF}"
    static let EMPTY: Character = "\u{25CB}"

    /** Five dots, the first [count] filled: the Hebrew score bar and results. */
    static func dots(count: Int) -> String {
        let filled = count.coerceIn(0, MAX)
        var out = ""
        for i in 0..<MAX {
            out.append(i < filled ? FILLED : EMPTY)
        }
        return out
    }

    static func dots(_ count: Int) -> String {
        return dots(count: count)
    }

    /** The letters earned so far ("HO" for two marks), or "" for none: the English results. */
    static func letters(count: Int) -> String {
        return LETTERS.ktake(count.coerceIn(0, MAX))
    }

    static func letters(_ count: Int) -> String {
        return letters(count: count)
    }

    /** "2/5": the count beside the marks in both languages. */
    static func count(count: Int) -> String {
        return "\(count.coerceIn(0, MAX))/\(MAX)"
    }

    static func count(_ count: Int) -> String {
        return HorseMarks.count(count: count)
    }

    /** The marks as the score bar shows them: [dots] in Hebrew, all five letters (earned ones coloured) in English. */
    static func bar(count: Int, hebrew: Bool) -> String {
        return hebrew ? dots(count: count) : LETTERS
    }

    static func bar(_ count: Int, hebrew: Bool) -> String {
        return bar(count: count, hebrew: hebrew)
    }

    static func bar(_ count: Int, _ hebrew: Bool) -> String {
        return bar(count: count, hebrew: hebrew)
    }

    /** The marks as a results line shows them: [dots] in Hebrew, the earned [letters] in English, "—" for none. */
    static func result(count: Int, hebrew: Bool) -> String {
        if hebrew {
            return dots(count: count)
        } else if count <= 0 {
            return "\u{2014}"
        } else {
            return letters(count: count)
        }
    }

    static func result(_ count: Int, hebrew: Bool) -> String {
        return result(count: count, hebrew: hebrew)
    }

    static func result(_ count: Int, _ hebrew: Bool) -> String {
        return result(count: count, hebrew: hebrew)
    }
}
