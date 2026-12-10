import Foundation

/// Port of `ui/GameBottomBar.kt` (Android 26e145b; new in aada212), statement by statement (Kotlin lines 1-66).
///
/// `GameBottomBar(context, attrs)` is `GameBottomBar()` (AndroidKit views take no context; the layout builder of
/// fragment_triple_shot_game.xml creates it). Kotlin's `HashMap<Button, Normal>` is keyed by the button's identity
/// (`ObjectIdentifier`, as a Kotlin HashMap of Views is: View does not override equals); the buttons are this row's own
/// children, so the map holds nothing the row does not. `filterIsInstance<Button>()` is `as? AButton`;
/// `(b as? MaterialButton)` is an AButton whose `isMaterialButton` is true. `TextPaint(b.paint)` is a copy of the
/// button's APaint. `setTextSize(TypedValue.COMPLEX_UNIT_PX, px)` and the padding are AndroidKit's. Swift API: the
/// Kotlin parameter names are the labels; the positional form the fragment's Kotlin call uses forwards to them.

/**
 * The shooting games' bottom row: "How to shoot" beside "Exit game" (owner 2026-12-09, item 1.2). Both buttons keep
 * their height; on a screen too narrow for the two at their normal size ([BottomBarFit]) their side padding shrinks
 * first, then their letters, so neither is ever cut. The row itself stays centred at the bottom of the screen.
 */
final class GameBottomBar: ALinearLayout {
    private final class Normal {
        let textPx: Float
        let padding: Int

        init(textPx: Float, padding: Int) {
            self.textPx = textPx
            self.padding = padding
        }
    }

    private var normals: [ObjectIdentifier: Normal] = [:]

    /** [button]'s normal letters ([textPx]) and side padding, once it is styled. */
    func setNormal(button: AButton, textPx: Float, padding: Int) {
        normals[ObjectIdentifier(button)] = Normal(textPx: textPx, padding: padding)
        requestLayout()
    }

    /// Kotlin positional call form `setNormal(button, textPx, padding)`.
    func setNormal(_ button: AButton, _ textPx: Float, _ padding: Int) {
        setNormal(button: button, textPx: textPx, padding: padding)
    }

    override func onMeasure(_ widthMeasureSpec: Int, _ heightMeasureSpec: Int) {
        var shown: [AButton] = []
        for i in kuntil(0, childCount) {
            guard let b = getChildAt(i) as? AButton else { continue }
            if b.visibility != AView.GONE && normals[ObjectIdentifier(b)] != nil { shown.append(b) }
        }
        if !shown.isEmpty && AMeasureSpec.getMode(widthMeasureSpec) != AMeasureSpec.UNSPECIFIED {
            let texts: [Float] = shown.map { b in
                let paint = APaint(b.paint)
                paint.textSize = normals[ObjectIdentifier(b)]!.textPx
                return paint.measureText(b.text)
            }
            let fixed: [Float] = shown.map { b in
                // `(b as? MaterialButton)?.takeIf { it.icon != null }`
                let icon: AButton? = b.isMaterialButton && b.icon != nil ? b : nil
                if icon == nil { return 0 }
                return Float(icon!.iconSize + icon!.iconPadding)
            }
            // `shown.drop(1).sumOf { b -> (b.layoutParams as? MarginLayoutParams)?.let { it.marginStart + it.marginEnd } ?: 0 }`
            var gapSum = 0
            for b in shown.dropFirst() {
                if let lp = b.layoutParams as? AViewGroup.MarginLayoutParams {
                    gapSum += lp.marginStart + lp.marginEnd
                }
            }
            let gaps = Float(gapSum)
            // `shown.maxOf { normals.getValue(it).padding }`
            var maxPadding = normals[ObjectIdentifier(shown[0])]!.padding
            for b in shown { maxPadding = Swift.max(maxPadding, normals[ObjectIdentifier(b)]!.padding) }
            let normalPadding = Float(maxPadding)
            let fit = BottomBarFit.fit(
                BottomBarFit.Spec(
                    texts: texts,
                    fixed: fixed,
                    padding: normalPadding,
                    minPadding: 10 * resources.displayMetrics.density,
                    gaps: gaps,
                    // One pixel of air per button, for rounding.
                    available: Float(AMeasureSpec.getSize(widthMeasureSpec) - paddingLeft - paddingRight - shown.count)
                )
            )
            for b in shown {
                let normal = normals[ObjectIdentifier(b)]!
                let padding = Swift.min(normal.padding, fit.padding.toInt())
                if b.paddingStart != padding || b.paddingEnd != padding {
                    b.setPaddingRelative(padding, b.paddingTop, padding, b.paddingBottom)
                }
                let px = normal.textPx * fit.textScale
                if abs(b.textSize - px) > 0.5 { b.setTextSize(ATypedValue.COMPLEX_UNIT_PX, px) }
            }
        }
        super.onMeasure(widthMeasureSpec, heightMeasureSpec)
    }
}
