import Foundation

/// Port of `ui/FieldInk.kt` (Android b0a04a9, new in f971eaa), statement by statement.
///
/// Kotlin `internal object FieldInk` -> an enum with static members. `java.util.WeakHashMap` is FamilyWeakHashMap
/// (`put` returns nothing there, so the old value is read first). `EditText` is AEditText, `TextInputLayout`
/// ATextInputLayout. The listener closures hold the field weakly (Android's GC collects the field / listener cycle, ARC
/// would not); they do exactly what the Kotlin listeners do while the field exists. AndroidKit's TextView measures and
/// lays out the text and the hint exactly as Android (AWidgetsText) and places the UIKit editor on the Android
/// baseline, so moving the line with the paddings moves the typed text and the hint as on Android.
///
/// `HintLine` builds the hint's one line with AndroidKit's StaticLayout (ALayout) and the StaticLayout.Builder defaults
/// the Kotlin code keeps (ALIGN_NORMAL, FIRSTSTRONG_LTR, BREAK_STRATEGY_SIMPLE, no ellipsis). Kotlin's
/// `setUseLineSpacingFromFallbacks(field.isFallbackLineSpacing)` has no switch in ALayout: it always measures the lines
/// the way the TextView's own layouts (the same ALayout) are measured, which is what that call asks for.

/**
 * Rule 1 for the game's one-line text fields (owner, 2026-12-04: "Room code is also not centered ... it too high"):
 * the hint, and then the typed text, have the middle of their letters in the middle of the field's white face. The
 * line moves with the top and bottom padding, which keep their total, so the field keeps its size. A field under a
 * floating label (TextInputLayout's own hint) is left alone: the label and the text share the field there.
 */
enum FieldInk {
    private static let bound = FamilyWeakHashMap<AEditText, Bool>()

    static func centre(field: AEditText) {
        // `if (bound.put(field, true) == true) return`
        let previous = bound.get(field)
        bound.put(field, true)
        if previous == true { return }
        let hint = HintLine()
        let listener = AOnPreDrawListener { [weak field] in
            guard let field = field else { return true }
            return FieldInk.align(field: field, hint: hint)
        }
        field.addOnAttachStateChangeListener(AOnAttachStateChangeListener(
            { v in v.viewTreeObserver.addOnPreDrawListener(listener) },
            { v in v.viewTreeObserver.removeOnPreDrawListener(listener) }
        ))
        if field.isAttachedToWindow { field.viewTreeObserver.addOnPreDrawListener(listener) }
    }

    /// Kotlin positional call form `FieldInk.centre(view)`.
    static func centre(_ field: AEditText) {
        centre(field: field)
    }

    private static func align(field: AEditText, hint: HintLine) -> Bool {
        if !field.isShown || field.width == 0 || field.height == 0 || field.maxLines != 1 { return true }
        var parent: AViewGroup? = field.parentGroup
        while let current = parent, !(current is ATextInputLayout) { parent = current.parentGroup }
        if (parent as? ATextInputLayout)?.isHintEnabled == true { return true }
        let hintShown = field.text.isEmpty
        let shown = (hintShown ? field.hint : field.text) ?? ""
        if shown.isEmpty { return true }
        guard let line = (hintShown ? hint.layout(field: field, hint: shown) : field.layout) else { return true }
        if line.lineCount == 0 { return true }
        // The shared form style keeps at least 8 dp above and below the text.
        let minimum = (Float(8) * field.resources.displayMetrics.density).roundToInt()
        let padding = InkCentre.fieldPadding(sum: field.paddingTop + field.paddingBottom, lineHeight: Float(line.height),
                                             baseline: Float(line.getLineBaseline(0)),
                                             body: bodyHeight(paint: field.paint, label: shown), minimum: minimum)
        let top = padding.first
        let bottom = padding.second
        if top == field.paddingTop && bottom == field.paddingBottom { return true }
        field.setPadding(field.paddingLeft, top, field.paddingRight, bottom)
        return false // draw once the line is in place
    }

    /** The one line TextView draws an empty field's hint on (its own hint layout is not public), kept until it changes. */
    private final class HintLine {
        private var key = ""
        private var line: ALayout? = nil

        func layout(field: AEditText, hint: String) -> ALayout {
            let paint = field.paint
            let newKey = "\(hint)|\(paint.textSize)|\(String(describing: paint.typeface))|\(paint.letterSpacing)|"
                + "\(field.includeFontPadding)|\(field.lineSpacingExtra)|\(field.lineSpacingMultiplier)"
            if let line = line, newKey == key { return line }
            // StaticLayout.Builder.obtain(hint, 0, hint.length, paint, 1 shl 20).setIncludePad(...)
            //     .setLineSpacing(extra, multiplier).setMaxLines(1).build()
            let built = ALayout(text: hint, paint: paint, width: 1 << 20, alignment: .ALIGN_NORMAL,
                                textDir: .FIRSTSTRONG_LTR, spacingMult: field.lineSpacingMultiplier,
                                spacingAdd: field.lineSpacingExtra, includePad: field.includeFontPadding, ellipsize: nil,
                                ellipsizedWidth: 1 << 20, maxLines: 1, breakStrategy: ALayout.BREAK_STRATEGY_SIMPLE)
            line = built
            key = newKey
            return built
        }
    }
}
