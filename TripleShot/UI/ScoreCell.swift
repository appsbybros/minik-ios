import Foundation

// Port of ui/ScoreCell.kt (Android 111205e; new in 9b10934), statement by statement. Kotlin
// `internal object ScoreCell` -> an enum with a static member. `TextPaint(view.paint)` is a copy of the view's APaint
// (as in WholeText); `TypedValue.applyDimension(COMPLEX_UNIT_SP, sp, metrics)` is ATypedValue's. Kotlin
// `view.maxWidth in 1 until Int.MAX_VALUE` reads the AndroidKit TextView's maxWidth, whose default is Java's
// Int.MAX_VALUE (`Int(Int32.max)`) and -1 under a maxEms, as on Android. Kotlin compares the measured Float with the
// Int width as a Float. Kotlin's default arguments (`separator = " "`, `sp = null`) are Swift default arguments.
// Swift API: the Kotlin parameter names are the labels; the unlabelled form forwards to them.

/**
 * A score-bar cell with a name and a score ([ScoreCellText]): on one line when that fits the cell, otherwise the
 * name and then the score on its own line, so the score can never land among the name's words.
 */
enum ScoreCell {
    /**
     * The text for [view]. [sp] is the size the cell shows it at (null: the view's own). Until the cell's width is
     * known the one-line form is used; callers show the cell again when its width changes.
     */
    static func text(view: ATextView, name: String, score: String, separator: String = " ", sp: Float? = nil) -> String {
        let oneLine = ScoreCellText.oneLine(name, score, separator)
        let limit = (1..<Int(Int32.max)).contains(view.maxWidth) ? view.maxWidth : view.width
        let available = limit - view.compoundPaddingLeft - view.compoundPaddingRight
        if available <= 0 { return oneLine }
        let paint = APaint(view.paint)
        if let sp = sp {
            paint.textSize = ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_SP, sp, view.resources.displayMetrics)
        }
        return ScoreCellText.compose(name, score, paint.measureText(oneLine) <= available.toFloat(), separator)
    }

    static func text(_ view: ATextView, _ name: String, _ score: String, _ separator: String = " ", sp: Float? = nil) -> String {
        return text(view: view, name: name, score: score, separator: separator, sp: sp)
    }
}
