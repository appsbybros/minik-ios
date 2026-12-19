import Foundation

// Port of ui/OneOpenWindow.kt (Android 8720cf8, new in 3be1db6), statement by statement.
// Kotlin `class OneOpenWindow<T : Any>(private val isOpen: (T) -> Boolean)` -> a final generic class over class types
// (`T: AnyObject`: the window is held weakly, as Kotlin's `WeakReference<T>`, so `weak var last: T?` is that
// reference's `get()`). Its two members keep the Kotlin names; Kotlin's trailing-lambda constructor call
// `OneOpenWindow<T> { ... }` is the Swift trailing-closure initialiser (one unlabelled initialiser, so that call is
// never ambiguous).

/**
 * Lets a window open only once at a time (owner's report of 2026-12-02: in the topic picker the first tap on Cancel
 * seemed to restore the saved topics and leave the window open, and a second tap closed it). A quick second tap on
 * the button that opens the window, made before the first window appeared, opened a second copy under it; Cancel
 * closed the top copy and showed the untouched one below.
 *
 * Plain Kotlin, so the iOS port can copy it: [isOpen] says whether a window this guard opened is still on screen.
 */
final class OneOpenWindow<T: AnyObject> {
    private let isOpen: (T) -> Bool
    private weak var last: T? = nil

    init(_ isOpen: @escaping (T) -> Bool) {
        self.isOpen = isOpen
    }

    /** True when no window from this guard is open, so a new one may open; false for a repeated tap. */
    func mayOpen() -> Bool {
        guard let window = last else { return true }
        return !isOpen(window)
    }

    /** Remembers [window] as the one that is open now. */
    func opened(_ window: T) {
        last = window
    }
}
