import Foundation

/// Port of `ui/TutorialPanelCard.kt` (Android f5bc7f9), statement by statement.
///
/// `TutorialPanelCard(context, attrs, defStyleAttr)` is `TutorialPanelCard()` (the default `materialCardViewStyle`
/// MaterialCardView: AndroidKit ACardView). Kotlin's backing `field` of `maxHeightPx` is `maxHeightPxField`.

/**
 * The tutorial panel. It is as tall as its page, but never taller than [maxHeightPx]; when a page needs more, its
 * body text (a weighted ScrollView in the layout) gets the height that is left and scrolls, so the title and the
 * buttons are never cut off.
 *
 * The height cap lives here rather than in ConstraintLayout's `constrainedHeight`: with that flag the layout kept
 * the panel at the height of an earlier, shorter page and cut the last page's link in half.
 */
final class TutorialPanelCard: ACardView {

    private var maxHeightPxField = 0

    /** Tallest the panel may be, in pixels; 0 = no cap. */
    var maxHeightPx: Int {
        get { return maxHeightPxField }
        set {
            let clean = newValue.coerceAtLeast(0)
            if maxHeightPxField != clean {
                maxHeightPxField = clean
                requestLayout()
            }
        }
    }

    private var measuringNaturalHeight = false

    override func onMeasure(_ widthMeasureSpec: Int, _ heightMeasureSpec: Int) {
        let cap = maxHeightPx
        if cap <= 0 || measuringNaturalHeight {
            super.onMeasure(widthMeasureSpec, heightMeasureSpec)
            return
        }
        let size = AMeasureSpec.getSize(heightMeasureSpec)
        let limited: Int
        switch AMeasureSpec.getMode(heightMeasureSpec) {
        case AMeasureSpec.UNSPECIFIED: limited = AMeasureSpec.makeMeasureSpec(cap, AMeasureSpec.AT_MOST)
        case AMeasureSpec.AT_MOST: limited = AMeasureSpec.makeMeasureSpec(Swift.min(cap, size), AMeasureSpec.AT_MOST)
        default: limited = heightMeasureSpec
        }
        super.onMeasure(widthMeasureSpec, limited)
    }

    /**
     * Height the current page needs at [width] pixels, ignoring the cap. Measures the panel off-layout and asks for
     * a fresh layout afterwards, so the next layout pass measures it for real.
     */
    func naturalHeight(width: Int) -> Int {
        measuringNaturalHeight = true
        // Kotlin try/finally: measure does not throw here.
        measure(
            AMeasureSpec.makeMeasureSpec(width.coerceAtLeast(1), AMeasureSpec.EXACTLY),
            AMeasureSpec.makeMeasureSpec(0, AMeasureSpec.UNSPECIFIED)
        )
        measuringNaturalHeight = false
        requestLayout()
        return measuredHeight
    }

    /// Kotlin positional call form `naturalHeight(width)`.
    func naturalHeight(_ width: Int) -> Int {
        return naturalHeight(width: width)
    }
}
