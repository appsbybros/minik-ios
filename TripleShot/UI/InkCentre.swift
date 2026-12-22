import Foundation

// Port of ui/InkCentre.kt (Android b0a04a9, new in 741624a and f971eaa), statement by statement.
// Kotlin `object InkCentre` -> an enum with static members. A Kotlin `Pair<Float, Float>` / `Pair<Int, Int>` result is
// a `(first:, second:)` tuple. `minOf` / `maxOf` on Floats are `kmin` / `kmax`; `Math.round(Float)` is
// `KMath.round` (Int32, widened to Int). Swift API: the Kotlin parameter names are the labels; the unlabelled forms
// forward to them (Kotlin positional calls).

/**
 * The owner's rule 1 for text that is not on a button (2026-12-04): the menu's section titles with their + and −,
 * and the bouncing arrow next to "More below". Positions are in pixels, y grows downwards. Pure maths, so the iOS
 * port can copy it line by line; the Android views only measure the ink and apply the result (MenuInk).
 */
enum InkCentre {
    /** How far the ink must move (positive = down) so that its middle is the middle of the band. */
    static func shift(bandTop: Float, bandBottom: Float, inkMiddle: Float) -> Float {
        return (bandTop + bandBottom) / 2 - inkMiddle
    }

    static func shift(_ bandTop: Float, _ bandBottom: Float, _ inkMiddle: Float) -> Float {
        return shift(bandTop: bandTop, bandBottom: bandBottom, inkMiddle: inkMiddle)
    }

    /**
     * The band a section's title and its + / − are centred in. A folded section is one bar, so the title is centred on
     * its whole face (the raised lower edge is not part of it). An open section's title row is the strip from the top
     * of the face down to the bottom of the title row, where its buttons begin.
     */
    static func headingBand(faceTop: Float, faceBottom: Float, rowBottom: Float, folded: Bool) -> (first: Float, second: Float) {
        return (faceTop, folded ? faceBottom : kmin(rowBottom, faceBottom))
    }

    static func headingBand(_ faceTop: Float, _ faceBottom: Float, _ rowBottom: Float, _ folded: Bool) -> (first: Float, second: Float) {
        return headingBand(faceTop: faceTop, faceBottom: faceBottom, rowBottom: rowBottom, folded: folded)
    }

    /**
     * How far to lift a bouncing arrow (positive = up) so that it lines up with the text beside it. The arrow moves
     * from its resting place down by [bounce] and back, so the middle of that movement goes on the text's middle.
     * When it does not move (animations off), its resting place goes there.
     */
    static func arrowLift(arrowMiddle: Float, textMiddle: Float, bounce: Float, animated: Bool) -> Float {
        return arrowMiddle - textMiddle + (animated ? bounce / 2 : 0)
    }

    static func arrowLift(_ arrowMiddle: Float, _ textMiddle: Float, _ bounce: Float, _ animated: Bool) -> Float {
        return arrowLift(arrowMiddle: arrowMiddle, textMiddle: textMiddle, bounce: bounce, animated: animated)
    }

    /**
     * Top and bottom padding of a one-line text field whose line is centred between its paddings, so that the middle
     * of the letters (the baseline less half the letters' body height) is the middle of the field. The two paddings
     * keep their total [sum], so the field keeps its height; neither goes below [minimum] (the shared form style's
     * own minimum). [lineHeight] and [baseline] are the line's height and its baseline from the line's top.
     */
    static func fieldPadding(sum: Int, lineHeight: Float, baseline: Float, body: Float, minimum: Int) -> (first: Int, second: Int) {
        let total = max(sum, 2 * minimum)
        // The line's top is at top + (field - top - bottom - line) / 2; its letters' middle is half the field's height
        // when top - bottom = line - 2 * (baseline - body / 2).
        let difference = lineHeight - 2 * baseline + body
        let top = Int(KMath.round((Float(total) + difference) / 2)).coerceIn(minimum, total - minimum)
        return (top, total - top)
    }

    static func fieldPadding(_ sum: Int, _ lineHeight: Float, _ baseline: Float, _ body: Float, _ minimum: Int) -> (first: Int, second: Int) {
        return fieldPadding(sum: sum, lineHeight: lineHeight, baseline: baseline, body: body, minimum: minimum)
    }
}
