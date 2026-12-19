import Foundation

// Port of ui/QaTapLog.kt (Android 2ba5512), statement by statement.
// Kotlin `internal object QaTapLog` -> an enum with static members, called positionally as in Kotlin (the Kotlin
// parameter `where` is a Swift keyword, so it is `place` here). `BuildConfig.DEBUG` is the Swift DEBUG build flag
// (`debugBuild`); `Log.i` is ALog.i, which also writes in DEBUG builds only. Release builds log nothing and add no
// touch listener, as on Android. `IntArray(2).also { v.getLocationOnScreen(it) }` is an inout [Int].

/**
 * Debug builds only: logs (tag TRIPLE_TAP) where taps land on the possession-question answers, so a test can tap
 * the moment a question appears and see whether the answer received the tap. Release builds log nothing.
 */
enum QaTapLog {
    static let TAG = "TRIPLE_TAP"

    /// `BuildConfig.DEBUG`.
    private static var debugBuild: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    static func log(_ message: String) {
        if debugBuild { ALog.i(QaTapLog.TAG, message) }
    }

    /** The answers' places on screen, once they are laid out. */
    static func questionShown(_ place: String, _ answers: [AView]) {
        if !debugBuild { return }
        answers.first?.post {
            let boxes = answers.filter { $0.visibility == AView.VISIBLE }.map { (v: AView) -> String in
                var p = [Int](repeating: 0, count: 2)
                v.getLocationOnScreen(&p)
                return "\(p[0]),\(p[1]),\(v.width),\(v.height)"
            }.joined(separator: " ")
            ALog.i(QaTapLog.TAG, "\(place) question shown answers=\(boxes)")
        }
    }

    /** Every touch an answer receives (never consumes it). */
    static func watch(_ place: String, _ index: Int, _ answer: AView) {
        if !debugBuild { return }
        answer.setOnTouchListener { (v: AView, e: AMotionEvent) -> Bool in
            if e.actionMasked == AMotionEvent.ACTION_DOWN || e.actionMasked == AMotionEvent.ACTION_UP || e.actionMasked == AMotionEvent.ACTION_CANCEL {
                ALog.i(QaTapLog.TAG, "\(place) answer \(index) touch=\(e.actionMasked) clickable=\(v.isClickable) enabled=\(v.isEnabled) shown=\(v.isShown)")
            }
            return false
        }
    }
}
