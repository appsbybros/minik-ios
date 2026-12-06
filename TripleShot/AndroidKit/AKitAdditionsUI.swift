import Foundation
import Network
import UIKit
#if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseDatabase)
import FirebaseAuth
import FirebaseCore
import FirebaseDatabase
#endif

// AndroidKit additions used by the Android 2ba5512 question cards (ui/QuestionScroll.kt), the offline message of
// My progress (ui/TripleShotProgressFragment.kt `isOnline`) and the Firebase warm-up when the app opens
// (firebase/TripleShotFirebaseRepository.kt `warmUp`). Owner area: ios-ui.

// MARK: - Firebase warm-up off the main thread

extension AFirebaseApp {
    /// The background part of Kotlin `TripleShotFirebaseRepository.warmUp`: `FirebaseAuth.getInstance()` and
    /// `FirebaseDatabase.getInstance(databaseUrl).getReference(rootNode)`, which load and start the SDK.
    ///
    /// Call it off the main thread. `getInstance()` configures the FirebaseApp on the main thread (it always does;
    /// a background caller waits for it). The SDK's Auth and Database instances are then created here: the SDK
    /// creates them thread-safely and keeps them, so AFirebaseAuth / AFirebaseDatabase, created later on the main
    /// thread by the first repository, get the started instances at once. AndroidKit's own instance caches are not
    /// touched here (they are main-thread only). Without a usable registration or SDK it does nothing, like every
    /// AndroidKit Firebase call.
    static func kitWarmUp(databaseUrl: String, rootNode: String) {
        let app = AFirebaseApp.getInstance()
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseDatabase)
        guard let firebaseApp = app.firebaseApp, isDatabaseRootURL(databaseUrl) else { return }
        _ = Auth.auth(app: firebaseApp)
        _ = Database.database(app: firebaseApp, url: databaseUrl).reference(withPath: rootNode)
        #else
        _ = app
        #endif
    }
}

// MARK: - android.widget.ScrollView: stopping a fling

extension AScrollView {
    /// Stops a drag or fling that UIKit is running on this scroll view, at its current position.
    ///
    /// On Android a ScrollView's fling lives in its OverScroller, which the ACTION_DOWN of `onTouchEvent` aborts
    /// (QuestionScroll.newQuestion relies on that). On iOS the drag and the fling are the UIScrollView's
    /// (`scrollHost`); `onTouchEvent(ACTION_DOWN)` only aborts AndroidKit's smooth scroller, so this stops UIKit's
    /// part the same way AScrollView stops it before a programmatic smooth scroll: a non-animated
    /// `setContentOffset` at the current offset (the delegate keeps `scrollY` in step).
    func kitStopUIKitScrolling() {
        guard let host = scrollHost, host.isDecelerating || host.isDragging else { return }
        host.setContentOffset(host.contentOffset, animated: false)
    }
}

// MARK: - android.net.ConnectivityManager / Network / NetworkCapabilities

/// android.net.Network: a handle of the active network (only its presence is used).
final class ANetwork {}

/// android.net.NetworkCapabilities: the capability My progress checks.
final class ANetworkCapabilities {
    /// NetworkCapabilities.NET_CAPABILITY_INTERNET.
    static let NET_CAPABILITY_INTERNET = 12

    private let internet: Bool

    init(internet: Bool) {
        self.internet = internet
    }

    func hasCapability(_ capability: Int) -> Bool {
        return capability == ANetworkCapabilities.NET_CAPABILITY_INTERNET && internet
    }
}

/// android.net.ConnectivityManager (`context.getSystemService(ConnectivityManager::class.java)`), answered from the iOS
/// network path (NWPathMonitor, started on first use). A satisfied path is an active network with
/// NET_CAPABILITY_INTERNET; an unsatisfied one is no active network (Android's `activeNetwork == null`). The first
/// path arrives asynchronously, so the first question waits for it briefly (at most 300 ms); if it is still unknown
/// then, the device counts as online, as Android does when it has no ConnectivityManager.
final class AConnectivityManager: @unchecked Sendable {
    static let shared = AConnectivityManager()

    private let monitor = NWPathMonitor()
    private let lock = NSLock()
    private let firstPath = DispatchSemaphore(value: 0)
    private var satisfied: Bool?

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.update(path.status == .satisfied)
        }
        monitor.start(queue: DispatchQueue(label: "androidkit.connectivity"))
    }

    private func update(_ value: Bool) {
        lock.lock()
        let first = satisfied == nil
        satisfied = value
        lock.unlock()
        if first { firstPath.signal() }
    }

    private func knownPath() -> Bool? {
        lock.lock()
        defer { lock.unlock() }
        return satisfied
    }

    /// ConnectivityManager.getActiveNetwork(): nil when the device has no usable network path.
    var activeNetwork: ANetwork? {
        var known = knownPath()
        if known == nil {
            _ = firstPath.wait(timeout: .now() + .milliseconds(300))
            known = knownPath()
        }
        return known == false ? nil : ANetwork()
    }

    func getActiveNetwork() -> ANetwork? {
        return activeNetwork
    }

    /// ConnectivityManager.getNetworkCapabilities(network): nil for no network.
    func getNetworkCapabilities(_ network: ANetwork?) -> ANetworkCapabilities? {
        guard network != nil else { return nil }
        return ANetworkCapabilities(internet: knownPath() != false)
    }
}
