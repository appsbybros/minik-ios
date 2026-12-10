import Foundation

// Port of model/BottomBarFit.kt (Android 26e145b; new in aada212), statement by statement (Kotlin lines 1-43).
// Kotlin `object BottomBarFit` -> an enum with static members; the nested data classes `Spec` and `Fit` are Hashable
// structs whose initialisers keep the Kotlin parameter names (and the default of `minScale`); Kotlin `copy(...)` is
// `copy(texts:fixed:)` with the fields the callers change. Kotlin `List<Float>.sum()` adds from 0f in list order
// (`reduce(0, +)`); Float maths keeps Kotlin's operation order; `coerceIn` is AndroidKit's.

/**
 * Buttons side by side in one row that must fit the screen's width (owner 2026-12-09, item 1.2: "How to shoot" beside
 * "Exit game" at the bottom of the shooting games, "if it fits on every screen size and language").
 *
 * Each button keeps its normal side padding and text size when the row fits. On a narrower screen (a small phone, a
 * large font) the side padding shrinks first, down to [Spec.minPadding]; only then do the letters get smaller, never
 * below [Spec.minScale] of their size. The buttons' height never changes. Widths are in pixels.
 *
 * Plain Kotlin, so the iOS port can copy it.
 */
enum BottomBarFit {
    /**
     * [texts]: each shown button's text width at its normal size; [fixed]: the rest of each button's content that
     * does not scale (its icon and the gap beside it), same order. [gaps]: the space between the buttons.
     */
    struct Spec: Hashable {
        let texts: [Float]
        let fixed: [Float]
        let padding: Float
        let minPadding: Float
        let gaps: Float
        let available: Float
        let minScale: Float

        init(texts: [Float], fixed: [Float], padding: Float, minPadding: Float, gaps: Float, available: Float,
             minScale: Float = 0.8) {
            self.texts = texts
            self.fixed = fixed
            self.padding = padding
            self.minPadding = minPadding
            self.gaps = gaps
            self.available = available
            self.minScale = minScale
        }

        /// Kotlin positional call form `Spec(texts, fixed, padding, minPadding, gaps, available)`.
        init(_ texts: [Float], _ fixed: [Float], _ padding: Float, _ minPadding: Float, _ gaps: Float,
             _ available: Float, _ minScale: Float = 0.8) {
            self.init(texts: texts, fixed: fixed, padding: padding, minPadding: minPadding, gaps: gaps,
                      available: available, minScale: minScale)
        }

        /// Kotlin data class `copy(texts = ..., fixed = ...)`.
        func copy(texts: [Float]? = nil, fixed: [Float]? = nil) -> Spec {
            return Spec(texts: texts ?? self.texts, fixed: fixed ?? self.fixed, padding: padding,
                        minPadding: minPadding, gaps: gaps, available: available, minScale: minScale)
        }
    }

    /** The side padding (each side of each button) and the text scale (1 = normal). */
    struct Fit: Hashable {
        let padding: Float
        let textScale: Float

        init(padding: Float, textScale: Float) {
            self.padding = padding
            self.textScale = textScale
        }

        /// Kotlin positional call form `Fit(padding, textScale)`.
        init(_ padding: Float, _ textScale: Float) {
            self.init(padding: padding, textScale: textScale)
        }
    }

    static func fit(spec: Spec) -> Fit {
        let n = spec.texts.count
        if n == 0 || spec.available <= 0 { return Fit(spec.padding, 1) }
        let content = sum(spec.texts) + sum(spec.fixed)
        let sides = 2 * Float(n)
        if content + sides * spec.padding + spec.gaps <= spec.available { return Fit(spec.padding, 1) }
        let padding = (spec.available - content - spec.gaps) / sides
        if padding >= spec.minPadding { return Fit(padding, 1) }
        let textRoom = spec.available - spec.gaps - sides * spec.minPadding - sum(spec.fixed)
        let scale: Float = sum(spec.texts) <= 0 ? 1 : (textRoom / sum(spec.texts)).coerceIn(spec.minScale, 1)
        return Fit(spec.minPadding, scale)
    }

    /// Kotlin positional call form `BottomBarFit.fit(spec)`.
    static func fit(_ spec: Spec) -> Fit {
        return fit(spec: spec)
    }

    /// Kotlin `List<Float>.sum()`: from 0f, in list order.
    private static func sum(_ values: [Float]) -> Float {
        return values.reduce(Float(0), +)
    }
}
