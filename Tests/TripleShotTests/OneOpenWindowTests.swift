import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../ui/OneOpenWindowTest.kt (Android 8720cf8, new in 3be1db6): the same
// cases. The guard holds its window weakly (Kotlin's WeakReference), so each test keeps its windows alive with
// `withExtendedLifetime`, as the Kotlin locals are. The last test is iOS-only: ui/OneOpenDialog.kt on AndroidKit's
// dialogs (Android checks it on a device), a dialog counting as open while it shows over a screen that is not finishing.

final class OneOpenWindowTests: XCTestCase {
    private final class FakeWindow {
        var showing: Bool

        init(showing: Bool = true) {
            self.showing = showing
        }
    }

    func testASecondTapWhileTheWindowIsOpenOpensNothing() {
        let guardian = OneOpenWindow<FakeWindow> { $0.showing }
        XCTAssertTrue(guardian.mayOpen())
        let first = FakeWindow()
        withExtendedLifetime(first) {
            guardian.opened(first)
            XCTAssertFalse(guardian.mayOpen())
            XCTAssertFalse(guardian.mayOpen())
        }
    }

    func testAfterCancelOrApplyTheWindowOpensAgain() {
        let guardian = OneOpenWindow<FakeWindow> { $0.showing }
        let first = FakeWindow()
        let second = FakeWindow()
        withExtendedLifetime([first, second]) {
            guardian.opened(first)
            first.showing = false
            XCTAssertTrue(guardian.mayOpen())
            guardian.opened(second)
            XCTAssertFalse(guardian.mayOpen())
        }
    }

    func testADialogCountsAsOpenWhileItShowsOverAScreenThatIsNotFinishing() {
        AndroidKitTestLoop.install(startNanos: 1_000_000_000_000)
        defer { AndroidKitTestLoop.uninstall() }
        let activity = AActivity()
        activity.performCreate()
        activity.performStart()
        activity.performPostCreate()
        activity.performResume()
        defer { activity.performDestroy() }
        let guardian = oneOpenDialog()
        XCTAssertTrue(guardian.mayOpen())

        let first = ADialog(activity)
        first.setContentView(AFrameLayout())
        first.show()
        guardian.opened(first)
        XCTAssertFalse(guardian.mayOpen())
        first.dismiss()
        XCTAssertTrue(guardian.mayOpen())

        // A dialog left behind by a closing screen never blocks the next one.
        let second = ADialog(activity)
        second.setContentView(AFrameLayout())
        second.show()
        guardian.opened(second)
        XCTAssertFalse(guardian.mayOpen())
        activity.finish()
        XCTAssertTrue(activity.isFinishing)
        XCTAssertTrue(guardian.mayOpen())
        second.dismiss()
    }
}
