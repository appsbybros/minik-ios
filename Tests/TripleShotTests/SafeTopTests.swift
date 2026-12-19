import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../ui/SafeTopTest.kt (Android b0a04a9, 0b49e58): the same cases and
// numbers. `dp(n)` is the test's own `Math.round(n * 2.625f)`.

final class SafeTopTests: XCTestCase {
    private let density: Float = 2.625
    private func dp(_ n: Int) -> Int { return Int(KMath.round(Float(n) * density)) }

    func testAnOrdinaryStatusBarKeepsTheDesignedGap() {
        // The home title: 34 dp from the top, 10 dp below a 24 dp status bar.
        XCTAssertEqual(SafeTop.heading(designed: dp(34), statusBar: dp(24), cutout: 0, gap: dp(10)), dp(34))
    }

    func testATallStatusBarPushesTheHeadingBelowIt() {
        // A punch-hole phone with a 43 dp status bar: the title starts 10 dp under it.
        XCTAssertEqual(SafeTop.heading(designed: dp(34), statusBar: dp(43), cutout: 0, gap: dp(10)), dp(43) + dp(10))
    }

    func testACutoutTallerThanTheBarWins() {
        XCTAssertEqual(SafeTop.heading(designed: dp(34), statusBar: dp(24), cutout: dp(60), gap: dp(10)), dp(60) + dp(10))
        XCTAssertEqual(SafeTop.page(own: dp(18), statusBar: dp(24), cutout: dp(60)), dp(18) + dp(60))
    }

    func testAWindowThatAlreadyStartsBelowTheBarKeepsItsDesign() {
        // Older Android draws the page below the status bar and reports no top inset to it.
        XCTAssertEqual(SafeTop.heading(designed: dp(34), statusBar: 0, cutout: 0, gap: dp(10)), dp(34))
        XCTAssertEqual(SafeTop.page(own: dp(18), statusBar: 0, cutout: 0), dp(18))
    }

    func testAPageAddsTheBarToItsOwnPadding() {
        XCTAssertEqual(SafeTop.page(own: dp(18), statusBar: dp(24), cutout: 0), dp(18) + dp(24))
    }
}
