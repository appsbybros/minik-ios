import Foundation

// Port of model/ScoreCellText.kt (Android 111205e; new in 9b10934), statement by statement. Kotlin
// `object ScoreCellText` -> an enum with static members. Kotlin's default argument `separator: String = " "` is a
// Swift default argument. Every function has the labelled form (the Kotlin parameter names) and the positional form
// the callers use (Kotlin also calls `compose(name, score, true, separator)` positionally).

/**
 * A name and its score in one score-bar cell (screenshot check, 2026-12-04: in Hebrew the Shooting Challenge bar
 * showed "Mia Essence / 0 Skies", the score inside the name). The name is isolated ([PlayerNameText]), so its letters
 * and the score never swap places. When the name and the score do not fit on one line, the score goes on a line of
 * its own, so a line break inside the name can never put the score among the name's words.
 *
 * Plain Kotlin, so the iOS port can copy it; the view only says whether the one-line form fits.
 */
enum ScoreCellText {
    /** "name score" on one line when [fitsOnOneLine], otherwise the name, a line break and the score. */
    static func compose(name: String, score: String, fitsOnOneLine: Bool, separator: String = " ") -> String {
        let isolated = PlayerNameText.isolate(name)
        return fitsOnOneLine ? "\(isolated)\(separator)\(score)" : "\(isolated)\n\(score)"
    }

    /** The one-line form, to measure against the cell's width before choosing. */
    static func oneLine(name: String, score: String, separator: String = " ") -> String {
        return compose(name: name, score: score, fitsOnOneLine: true, separator: separator)
    }

    // Kotlin positional call forms.
    static func compose(_ name: String, _ score: String, _ fitsOnOneLine: Bool, _ separator: String = " ") -> String {
        return compose(name: name, score: score, fitsOnOneLine: fitsOnOneLine, separator: separator)
    }

    static func oneLine(_ name: String, _ score: String, _ separator: String = " ") -> String {
        return oneLine(name: name, score: score, separator: separator)
    }
}
