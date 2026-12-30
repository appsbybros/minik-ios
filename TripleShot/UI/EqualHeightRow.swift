import Foundation

/// Port of `ui/EqualHeightRow.kt` (Android cc31da2), statement by statement.
///
/// A horizontal row of buttons that grow with their labels and all take the tallest one's height (Minik's
/// EqualHeightRow). A label that wraps to two lines makes its button taller instead of being cut, and its neighbour
/// grows with it, so the row stays even (app-qa 2 and 9). Only children with layout_height wrap_content are evened;
/// each keeps its own minHeight as the smallest height.
final class EqualHeightRow: ALinearLayout {
    override init() {
        super.init()
        orientation = ALinearLayout.HORIZONTAL
        // Lined up by their tops, not their first text lines: a two-line label otherwise pushes its button down,
        // the row grows past the tallest button and cuts its bottom (Minik's rows set baselineAligned="false").
        isBaselineAligned = false
    }

    required init?(coder: NSCoder) { fatalError("EqualHeightRow is built in code") }

    override func onMeasure(_ widthMeasureSpec: Int, _ heightMeasureSpec: Int) {
        super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        var tallest = 0
        for i in kuntil(0, childCount) {
            guard let child = getChildAt(i) else { continue }
            if child.visibility != AView.GONE && child.layoutParams?.height == AViewGroup.LayoutParams.WRAP_CONTENT {
                tallest = max(tallest, child.measuredHeight)
            }
        }
        if tallest == 0 { return }
        for i in kuntil(0, childCount) {
            guard let child = getChildAt(i) else { continue }
            if child.visibility == AView.GONE || child.layoutParams?.height != AViewGroup.LayoutParams.WRAP_CONTENT ||
                child.measuredHeight == tallest { continue }
            child.measure(
                AMeasureSpec.makeMeasureSpec(child.measuredWidth, AMeasureSpec.EXACTLY),
                AMeasureSpec.makeMeasureSpec(tallest, AMeasureSpec.EXACTLY)
            )
        }
    }
}
