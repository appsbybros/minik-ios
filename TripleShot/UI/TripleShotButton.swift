import Foundation

/// Port of `ui/TripleShotButton.kt` (Android b0a04a9), statement by statement. Android b0a04a9 (f971eaa): `bodyHeight` is
/// `internal` (FieldInk measures a field's letters with it): the global `bodyHeight(paint:label:)` below.
///
/// TripleShot centres its lettering on the button face (see labelShift), not on the text box.
/// Only the painted letters move; background, hit target and layout stay intact.
///
/// `TripleShotButton(context)` is `TripleShotButton()` (default `materialButtonStyle`: a filled MaterialButton); an XML
/// style is `TripleShotButton(style: .OUTLINED)` (or `applyStyle(_:)`), like any AButton.
/// The Kotlin file's internal top-level functions `letterTarget` and `letterMiddle` are global functions here
/// (TripleShotControls.centreLetters uses them too).
final class TripleShotButton: AButton {
    var inkOverride: Int? = nil
    var labelOffsetDp: Float = 0
    override func setBackgroundTintList(_ tint: AColorStateList?) {
        let face = background as? FamilySkyDrawable
        if let face = face, let tint = tint {
            // Material tint cannot replace the state colours of a custom painted drawable.
            super.setBackgroundTintList(nil)
            face.setColor(tint)
        } else { super.setBackgroundTintList(tint) }
    }
    override func onDraw(_ canvas: ACanvas) {
        let face = background as? FamilySkyDrawable
        guard let face = face, !face.isPanel, !text.isEmpty else { super.onDraw(canvas); return }
        let state: [Int] = drawableState
        let color = FamilySkyDrawable.palette(color: face.sourceColors().getColorForState(state, face.sourceColors().defaultColor))
        if AColor.alpha(color) > 0 && AColor.alpha(currentTextColor) > 0 {
            let ink = inkOverride ?? TripleShotButton.ink(color: color, isEnabled: isEnabled)
            if currentTextColor != ink { setTextColor(ink) }
        }
        let save = canvas.save()
        canvas.translate(0, labelShift(face: face) + labelOffsetDp * resources.displayMetrics.density)
        super.onDraw(canvas); canvas.restoreToCount(save)
    }

    private func labelShift(face: FamilySkyDrawable) -> Float {
        guard let middle = letterMiddle(view: self) else { return 0 }
        return letterTarget(face: face, state: drawableState) - middle
    }

    /// The lettering colour `onDraw` picks for a palette-mapped face colour (inline in Kotlin; a function here so the
    /// parity tests can check it): `dark = (red*299 + green*587 + blue*114) / 1000 < 130` (integer maths);
    /// `ink = dark && isEnabled ? WHITE : #FF23384D`.
    static func ink(color: Int, isEnabled: Bool) -> Int {
        let dark = (AColor.red(color) * 299 + AColor.green(color) * 587 + AColor.blue(color) * 114) / 1000 < 130
        return dark && isEnabled ? AColor.WHITE : argbInt(0xff23384d)
    }
}

/**
 * The owner's rule 1 (2026-11-30, chosen from before/after pictures of the game's buttons): the letters sit in the
 * middle of the button face, measured on the glyphs (top of the letters to the baseline), not on the text box.
 * A strong (selected, white-lettered) face is centred alone: the owner calls it "perfect". A pale face's light
 * bottom edge reads a little as part of the button. Pale letters centred on the face alone looked "a tad too
 * high"; on the face plus the whole edge "a tad low"; on the face plus half the edge "a tad tad too low". They
 * sit on the face plus a quarter of the edge.
 * Returns where the middle of the letters belongs, in the view's coordinates.
 */
func letterTarget(face: FamilySkyDrawable, state: [Int]) -> Float {
    let faceRect = ARectF()
    face.copyFaceBounds(out: faceRect)
    let color = FamilySkyDrawable.palette(color: face.sourceColors().getColorForState(state, face.sourceColors().defaultColor))
    let dark = (AColor.red(color) * 299 + AColor.green(color) * 587 + AColor.blue(color) * 114) / 1000 < 130
    let edge = (Float(face.bounds.bottom) - faceRect.bottom).coerceAtLeast(0)
    return faceRect.centerY() + (dark ? 0 : edge / 8)
}

/// Kotlin positional call form `letterTarget(face, state)`.
func letterTarget(_ face: FamilySkyDrawable, _ state: [Int]) -> Float {
    return letterTarget(face: face, state: state)
}

/** Middle of the letters (top of the body of the first line to the baseline of the last), in the view's coordinates,
 * using the text as shown (for example in capitals). */
func letterMiddle(view: ATextView) -> Float? {
    guard let layout = view.layout else { return nil }
    if layout.lineCount == 0 { return nil }
    // `transformationMethod?.getTransformation(text, view) ?: text`: the text as drawn (capitals for textAllCaps).
    let shown = view.aw_transform(view.getText()).aw_plain
    let firstBaseline = view.totalPaddingTop + layout.getLineBaseline(0)
    let lastBaseline = view.totalPaddingTop + layout.getLineBaseline(layout.lineCount - 1)
    return (Float(firstBaseline) - tripleShotLetterBodyHeight(paint: view.paint, label: shown) + Float(lastBaseline)) / 2
}

/// Kotlin positional call form `letterMiddle(view)`.
func letterMiddle(_ view: ATextView) -> Float? {
    return letterMiddle(view: view)
}

/** Height of the letters' main body above the baseline: Hebrew letter height, capital/digit height, or x-height.
 * Thin strokes above or below it (ל, ק, descenders) are left out, as rule 1 allows.
 * (Kotlin `internal fun bodyHeight(paint, label)`, used by FieldInk too.) */
func bodyHeight(paint: APaint, label: String) -> Float {
    return tripleShotLetterBodyHeight(paint: paint, label: label)
}

/// Kotlin positional call form `bodyHeight(paint, label)`.
func bodyHeight(_ paint: APaint, _ label: String) -> Float {
    return tripleShotLetterBodyHeight(paint: paint, label: label)
}

/** The body of `bodyHeight` (the name letterMiddle has always called).
 * (Kotlin `internal fun bodyHeight`; Kotlin's Char tests run on UTF-16 units: `it in 'א'..'ת'`,
 * `Char.isUpperCase()` = Character.isUpperCase (Lu or Other_Uppercase), `Char.isDigit()` = Nd.) */
private func tripleShotLetterBodyHeight(paint: APaint, label: String) -> Float {
    let units = Array(label.utf16)
    let sample: String
    if units.contains(where: { $0 >= 0x05D0 && $0 <= 0x05EA }) {
        sample = "שבם"
    } else if units.contains(where: { unit in
        guard let scalar = Unicode.Scalar(unit) else { return false }
        return scalar.properties.isUppercase || scalar.properties.generalCategory == .decimalNumber
    }) {
        sample = "H"
    } else {
        sample = "x"
    }
    let bounds = ARect()
    paint.getTextBounds(sample, 0, sample.length, bounds)
    return Float(-bounds.top)
}
