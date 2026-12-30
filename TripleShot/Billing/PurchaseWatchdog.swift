import Foundation

// Port of billing/PurchaseWatchdog.kt (Android cc31da2), statement by statement.
//
// The store may report nothing when it cannot even start a purchase. Start this when the purchase is requested and
// cancel it when the App Store's purchase sheet opens (the window is paused: the app resigns active under the sheet)
// or any purchase answer arrives; on timeout the window says the purchase can't be started instead of leaving the
// player with no answer.
final class PurchaseWatchdog {
    private let timeoutMs: Int64
    private let onTimeout: () -> Void
    private let handler = AHandler(ALooper.getMainLooper())
    private var pending: ARunnable?

    init(timeoutMs: Int64 = 8_000, onTimeout: @escaping () -> Void) {
        self.timeoutMs = timeoutMs
        self.onTimeout = onTimeout
    }

    func start() {
        cancel()
        let runnable = ARunnable { [weak self] in
            self?.pending = nil
            self?.onTimeout()
        }
        pending = runnable
        handler.postDelayed(runnable, timeoutMs)
    }

    func cancel() {
        if let runnable = pending { handler.removeCallbacks(runnable) }
        pending = nil
    }
}
