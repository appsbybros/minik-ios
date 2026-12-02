import Foundation

// Port of ui/WholeText.kt (Android 2ba5512), statement by statement.
// Kotlin `internal object WholeText` -> an enum with static members. `WeakHashMap<TextView, Spec>` is
// `FamilyWeakHashMap` (views held weakly, compared by identity); `specs.put(...) == null` (no earlier spec) is read
// before the put. `TextPaint(view.paint)` is a copy of the view's APaint. Kotlin's default argument
// `minSp = normalSp * QuestionTextFit.MIN_SCALE` is the overload without `minSp`. Every function has the labelled
// form (the Kotlin parameter names) and the positional form the fragments call.
//
// Everything it needs exists in the AndroidKit TextView: `maxLines = Int.MAX_VALUE` (Int(Int32.max), TextView's own
// default) and `ellipsize = null` show every line; the line breaker breaks at QuestionTextFit's U+200B break chances
// (ICU line-break rules, as minikin) and inside a word only as a last resort (minikin's desperate breaks);
// `setTextSize(COMPLEX_UNIT_SP, sp)` steps the size; layout-change listeners and `post` refit after a width change.

/**
 * Shows a whole text in a TextView (owner, 2026-12-02: never "..." and never a clipped line), for questions,
 * answers and score-bar names on every screen.
 *
 * The view wraps onto as many lines as it needs. Its normal size steps down only when one piece that cannot break
 * (a long word, a long run of code) is wider than the view, and never below the minimum ([QuestionTextFit]).
 * The size is checked again whenever the view's width changes, so rotation and late layout are covered.
 * Use it on views whose width does not follow their own text (match_parent, a weight or a fixed width): a
 * wrap_content view would shrink with every step down. Such a view is left at its normal size.
 */
enum WholeText {
    final class Spec {
        let normalSp: Float
        let minSp: Float

        init(_ normalSp: Float, _ minSp: Float) {
            self.normalSp = normalSp
            self.minSp = minSp
        }
    }

    private static let specs = FamilyWeakHashMap<ATextView, Spec>()

    /**
     * Posted, not run inside the layout pass: a size change made while the view is being laid out drops the text's
     * layout, and Android ignores that view's new layout request, so an OutlinedTextView would draw nothing.
     */
    private static let refit = AOnLayoutChangeListener { v, left, _, right, _, oldLeft, _, oldRight, _ in
        if right - left != oldRight - oldLeft {
            v.post {
                if let textView = v as? ATextView { WholeText.fit(textView) }
            }
        }
    }

    /** A question or an answer: long code runs get break chances, then the size fits the widest piece. */
    static func question(view: ATextView, text: String, normalSp: Float, minSp: Float) {
        show(view: view, text: QuestionTextFit.withCodeBreaks(text), normalSp: normalSp, minSp: minSp)
    }

    static func question(view: ATextView, text: String, normalSp: Float) {
        question(view: view, text: text, normalSp: normalSp, minSp: normalSp * QuestionTextFit.MIN_SCALE)
    }

    static func question(_ view: ATextView, _ text: String, _ normalSp: Float, _ minSp: Float) {
        question(view: view, text: text, normalSp: normalSp, minSp: minSp)
    }

    static func question(_ view: ATextView, _ text: String, _ normalSp: Float) {
        question(view: view, text: text, normalSp: normalSp)
    }

    /** Any other text (a name, a styled score label): wraps between words and steps down for a long word. */
    static func show(view: ATextView, text: ACharSequence, normalSp: Float, minSp: Float) {
        view.maxLines = Int(Int32.max)
        view.ellipsize = nil
        let hadSpec = specs.get(view) != nil
        specs.put(view, Spec(normalSp, minSp))
        if !hadSpec { view.addOnLayoutChangeListener(refit) }
        view.setText(text)
        fit(view)
    }

    static func show(view: ATextView, text: ACharSequence, normalSp: Float) {
        show(view: view, text: text, normalSp: normalSp, minSp: normalSp * QuestionTextFit.MIN_SCALE)
    }

    static func show(_ view: ATextView, _ text: ACharSequence, _ normalSp: Float, _ minSp: Float) {
        show(view: view, text: text, normalSp: normalSp, minSp: minSp)
    }

    static func show(_ view: ATextView, _ text: ACharSequence, _ normalSp: Float) {
        show(view: view, text: text, normalSp: normalSp)
    }

    /** The normal size, or the stepped-down one once the view's width is known. */
    private static func fit(_ view: ATextView) {
        guard let spec = specs.get(view) else { return }
        let metrics = view.resources.displayMetrics
        let available = (view.width - view.compoundPaddingLeft - view.compoundPaddingRight).toFloat()
        let followsText = view.layoutParams?.width == AViewGroup.LayoutParams.WRAP_CONTENT
        let sp: Float
        if available <= 0 || followsText {
            sp = spec.normalSp
        } else {
            let paint = APaint(view.paint)
            paint.textSize = ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_SP, spec.normalSp, metrics)
            let widest = QuestionTextFit.unbreakablePieces(view.text).map { paint.measureText($0) }.max() ?? 0
            sp = QuestionTextFit.fittedTextSize(spec.normalSp, spec.minSp, widest, available)
        }
        let px = ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_SP, sp, metrics)
        if abs(view.textSize - px) > 0.5 { view.setTextSize(ATypedValue.COMPLEX_UNIT_SP, sp) }
    }
}
