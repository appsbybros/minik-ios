import Foundation

// Port of ui/QuestionScroll.kt (Android 2ba5512), statement by statement.
// Kotlin `internal object QuestionScroll` -> an enum with static members; `ScrollView` is AScrollView (the team
// match's anonymous ScrollView subclass is one too). Each function has the labelled form (the Kotlin parameter name)
// and the positional form (Kotlin's `?.let(QuestionScroll::newQuestion)` and direct calls).
//
// iOS addition in `newQuestion`: on iOS the drag and the fling are UIKit's (the UIScrollView behind AScrollView),
// which the finger-down below does not reach, so `kitStopUIKitScrolling()` (AKitAdditionsUI.swift) also stops a
// fling UIKit is still running. A UIScrollView, like Android's, takes the next finger-down for itself while it is
// still moving, so without it the first tap on an answer could still be lost on iOS.

/**
 * A question card's scroll area must never take a tap meant for an answer (2026-12-02: the first tap on an answer was
 * sometimes ignored and a second tap was needed).
 *
 * A ScrollView takes the next finger-down for itself, instead of passing it to the answer under the finger, while a
 * scroll animation or an overscroll stretch is still running: on Android 12+ a stretch that is relaxing after the
 * player scrolled the card, and on older Android any smooth scroll that was cut off because the card was hidden
 * (a hidden card never finishes its animation). Every question card therefore:
 *  - has no overscroll stretch ([prepare]),
 *  - scrolls to the right answer at once, never animated (revealCorrectAnswer callers pass immediate = true),
 *  - starts each new question at the top with any old animation stopped ([newQuestion]).
 */
enum QuestionScroll {
    static func prepare(scroll: AScrollView) {
        scroll.overScrollMode = AView.OVER_SCROLL_NEVER
    }

    static func prepare(_ scroll: AScrollView) {
        prepare(scroll: scroll)
    }

    /** Stops a scroll animation left over from the previous question, then shows the new one from the top. */
    static func newQuestion(scroll: AScrollView) {
        // ScrollView has no public "stop": a finger-down stops its animation, the cancel ends that touch at once.
        let now = ASystemClock.uptimeMillis()
        let down = AMotionEvent.obtain(now, now, AMotionEvent.ACTION_DOWN, 0, 0, 0)
        let cancel = AMotionEvent.obtain(now, now, AMotionEvent.ACTION_CANCEL, 0, 0, 0)
        _ = scroll.onTouchEvent(down)
        _ = scroll.onTouchEvent(cancel)
        down.recycle()
        cancel.recycle()
        // iOS: the fling UIKit may still be running (see the header).
        scroll.kitStopUIKitScrolling()
        scroll.scrollTo(0, 0)
    }

    static func newQuestion(_ scroll: AScrollView) {
        newQuestion(scroll: scroll)
    }
}
