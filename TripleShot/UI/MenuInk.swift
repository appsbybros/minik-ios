import UIKit

/// Port of `ui/MenuInk.kt` (Android b0a04a9, new in 741624a), statement by statement.
///
/// Kotlin `internal object MenuInk` -> an enum with static members (labelled forms with the Kotlin parameter names and
/// the positional forms the Kotlin calls use). The listener closures hold the row / cue weakly (Android's GC collects
/// the view / listener cycle, ARC would not); they do exactly what the Kotlin listeners do while the view exists.
/// `AccessibilityManager.isTouchExplorationEnabled` (TalkBack) is VoiceOver on iOS and `ValueAnimator.areAnimatorsEnabled`
/// is AValueAnimator's, the same tests FamilyMoreFrame.swift makes for its arrow. Kotlin `Char.isLetterOrDigit()` runs
/// on UTF-16 units (general categories L* and Nd; a surrogate is neither).

/**
 * Rule 1 on the home menu's parts that are not buttons (owner, 2026-12-04: "Results & standings, and Advanced texts
 * are not centered vertically and not their '+'"; "the arrow near the 'More below' should be centered vertically to
 * the text"). The shared family menu builds them; this only moves the painted letters, never the touch targets.
 * The maths is in InkCentre.
 */
enum MenuInk {
    /** A FamilyMenu section heading: a row [title, + or −] at the top of the section's raised box. */
    static func centreHeading(row: ALinearLayout) {
        onEveryFrame(view: row) { [weak row] in
            guard let row = row else { return }
            alignHeading(row: row)
        }
    }

    /// Kotlin `?.let(MenuInk::centreHeading)`.
    static func centreHeading(_ row: ALinearLayout) {
        centreHeading(row: row)
    }

    /** The "More below" strip under the menu: [label, bouncing arrow]. */
    static func centreMoreBelow(frame: FamilyMoreFrame) {
        guard let cue = frame.getChildAt(1) as? ALinearLayout else { return }
        onEveryFrame(view: cue) { [weak cue] in
            guard let cue = cue else { return }
            alignArrow(cue: cue)
        }
    }

    /// Kotlin `?.let(MenuInk::centreMoreBelow)`.
    static func centreMoreBelow(_ frame: FamilyMoreFrame) {
        centreMoreBelow(frame: frame)
    }

    private static func onEveryFrame(view: AView, align: @escaping () -> Void) {
        let listener = AOnPreDrawListener { align(); return true }
        view.addOnAttachStateChangeListener(AOnAttachStateChangeListener(
            { v in v.viewTreeObserver.addOnPreDrawListener(listener) },
            { v in v.viewTreeObserver.removeOnPreDrawListener(listener) }
        ))
        if view.isAttachedToWindow { view.viewTreeObserver.addOnPreDrawListener(listener) }
    }

    private static let face = ARectF()

    private static func alignHeading(row: ALinearLayout) {
        guard let box = row.parentGroup else { return }
        guard let sky = box.background as? FamilySkyDrawable else { return }
        if row.height == 0 || box.width == 0 || box.height == 0 { return }
        // The face is only known once the drawable has the box's size (View sets it later, while drawing).
        if sky.bounds.width() != box.width || sky.bounds.height() != box.height { sky.setBounds(0, 0, box.width, box.height) }
        sky.copyFaceBounds(out: face)
        let body = box.getChildAt(1)
        let folded = body == nil || body!.visibility != AView.VISIBLE
        let band = InkCentre.headingBand(faceTop: face.top - Float(row.top), faceBottom: face.bottom - Float(row.top),
                                         rowBottom: Float(row.height), folded: folded)
        for i in kuntil(0, row.childCount) {
            guard let text = row.getChildAt(i) as? ATextView else { continue }
            guard let middle = inkMiddle(view: text) else { continue }
            let dy = InkCentre.shift(bandTop: band.first, bandBottom: band.second, inkMiddle: Float(text.top) + middle)
            if abs(text.translationY - dy) > 0.5 { text.translationY = dy }
        }
    }

    private static func alignArrow(cue: ALinearLayout) {
        guard let label = cue.getChildAt(0) as? ATextView else { return }
        guard let arrow = cue.getChildAt(1) as? ATextView else { return }
        guard let params = arrow.layoutParams as? AViewGroup.MarginLayoutParams else { return }
        if arrow.height == 0 || label.height == 0 { return }
        guard let labelInk = inkMiddle(view: label) else { return }
        let labelMiddle = Float(label.top) + labelInk
        // The cue centres its children, so a bottom margin lifts the arrow by that much and a top margin lowers it.
        let applied = params.bottomMargin - params.topMargin
        guard let arrowInk = inkMiddle(view: arrow) else { return }
        let arrowMiddle = Float(arrow.top + applied) + arrowInk
        let lift = InkCentre.arrowLift(arrowMiddle: arrowMiddle, textMiddle: labelMiddle, bounce: bounce(view: cue),
                                       animated: animated()).roundToInt()
        if lift == applied { return }
        params.topMargin = lift < 0 ? -lift : 0
        params.bottomMargin = lift > 0 ? lift : 0
        arrow.layoutParams = params
    }

    /** FamilyMoreFrame moves its arrow 4 dp down and back. */
    private static func bounce(view: AView) -> Float {
        return 4 * view.resources.displayMetrics.density
    }

    /** FamilyMoreFrame's own test for whether the arrow moves. */
    private static func animated() -> Bool {
        if UIAccessibility.isVoiceOverRunning { return false }
        // Build.VERSION.SDK_INT >= 26 (always on iOS).
        return AValueAnimator.areAnimatorsEnabled()
    }

    /** Middle of the letters (letterMiddle), or of the drawn shape for a sign or an arrow, in the view's coordinates. */
    static func inkMiddle(view: ATextView) -> Float? {
        let text = view.text
        if text.utf16.contains(where: { isLetterOrDigit($0) }) { return letterMiddle(view: view) }
        guard let layout = view.layout else { return nil }
        if text.isEmpty || layout.lineCount == 0 { return nil }
        let bounds = ARect()
        view.paint.getTextBounds(text, 0, text.length, bounds)
        if bounds.isEmpty() { return nil }
        return Float(view.totalPaddingTop + layout.getLineBaseline(0)) + bounds.exactCenterY()
    }

    /// Kotlin positional call form `MenuInk.inkMiddle(view)`.
    static func inkMiddle(_ view: ATextView) -> Float? {
        return inkMiddle(view: view)
    }

    /// `Char.isLetterOrDigit()` = java.lang.Character.isLetterOrDigit(char): general category Lu, Ll, Lt, Lm, Lo or Nd.
    private static func isLetterOrDigit(_ unit: UInt16) -> Bool {
        guard let scalar = Unicode.Scalar(unit) else { return false }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter, .decimalNumber:
            return true
        default:
            return false
        }
    }
}
