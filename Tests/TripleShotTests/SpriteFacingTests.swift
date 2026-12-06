import XCTest
@testable import MinikTripleShot

// Port of the Android unit test SpriteFacingTest.kt (Android fea74ed, new in bad1ea6, app/src/test/.../game): the same
// cases and numbers. `SpriteFacing.View` is written `View` through a typealias; Kotlin named arguments are the labelled
// call forms.

final class SpriteFacingTests: XCTestCase {
    private typealias View = SpriteFacing.View

    func testAnglesAsTheCameraSeesThem() {
        XCTAssertEqual(0, SpriteFacing.angleDeg(0, -1), accuracy: 0.01)
        XCTAssertEqual(90, SpriteFacing.angleDeg(1, 0), accuracy: 0.01)
        XCTAssertEqual(180, SpriteFacing.angleDeg(0, 1), accuracy: 0.01)
        XCTAssertEqual(270, SpriteFacing.angleDeg(-1, 0), accuracy: 0.01)
    }

    func testAShotOrPassFacesTheNearestPictureToTheRealDirection() {
        XCTAssertEqual(View.AWAY, SpriteFacing.nearest(30))
        XCTAssertEqual(View.RIGHT, SpriteFacing.nearest(50))
        XCTAssertEqual(View.RIGHT, SpriteFacing.nearest(130))
        XCTAssertEqual(View.TOWARD, SpriteFacing.nearest(140))
        XCTAssertEqual(View.LEFT, SpriteFacing.nearest(300))
        XCTAssertEqual(View.AWAY, SpriteFacing.nearest(350))
    }

    func testARunAlongTheLineBetweenTwoViewsDoesNotFlicker() {
        // Wobbling around 45 degrees (between AWAY and RIGHT) keeps whichever view is showing.
        for a: Float in [40, 48, 52, 44, 57, 33] {
            XCTAssertEqual(View.AWAY, SpriteFacing.nearestWithHysteresis(a, View.AWAY))
            XCTAssertEqual(View.RIGHT, SpriteFacing.nearestWithHysteresis(a, View.RIGHT))
        }
        // Clearly in the other quarter: it turns.
        XCTAssertEqual(View.RIGHT, SpriteFacing.nearestWithHysteresis(64, View.AWAY))
        XCTAssertEqual(View.AWAY, SpriteFacing.nearestWithHysteresis(26, View.RIGHT))
        XCTAssertEqual(View.TOWARD, SpriteFacing.nearestWithHysteresis(180, View.AWAY))
    }

    func testAHalfTurnGoesThroughTheViewBetween() {
        XCTAssertEqual(2, SpriteFacing.steps(View.LEFT, View.RIGHT))
        XCTAssertEqual(1, SpriteFacing.steps(View.LEFT, View.AWAY))
        // Side to side: through the front when coming toward the camera, the back when going away.
        XCTAssertEqual(View.TOWARD, SpriteFacing.between(View.LEFT, View.RIGHT, 1, 0.5))
        XCTAssertEqual(View.AWAY, SpriteFacing.between(View.LEFT, View.RIGHT, 1, -0.5))
        // Back to front: through the side it is moving to.
        XCTAssertEqual(View.LEFT, SpriteFacing.between(View.AWAY, View.TOWARD, -1, 1))
        XCTAssertEqual(View.RIGHT, SpriteFacing.between(View.AWAY, View.TOWARD, 1, 1))
    }

    func testTheTurnerIgnoresShortWobblesAndPassesThroughTheMiddle() {
        let t = SpriteFacingTurner()
        t.update(nowMs: 0, wantedView: View.LEFT, committed: false)
        XCTAssertEqual(View.LEFT, t.view)
        // A wobble shorter than STABLE_MS is ignored.
        t.update(300, View.RIGHT, false)
        t.update(300 + SpriteFacingTurner.STABLE_MS - 20, View.LEFT, false)
        t.update(300 + SpriteFacingTurner.STABLE_MS + 10, View.LEFT, false)
        XCTAssertEqual(View.LEFT, t.view)
        // A real reversal: first the front (coming toward the camera), then the right side.
        t.update(nowMs: 1000, wantedView: View.RIGHT, committed: false, lateral: 1, depth: 0.3)
        t.update(1000 + SpriteFacingTurner.STABLE_MS, View.RIGHT, false, 1, 0.3)
        XCTAssertEqual(View.TOWARD, t.view)
        t.update(1000 + SpriteFacingTurner.STABLE_MS + SpriteFacingTurner.BETWEEN_MS - 10, View.RIGHT, false, 1, 0.3)
        XCTAssertEqual(View.TOWARD, t.view)
        t.update(1000 + SpriteFacingTurner.STABLE_MS + SpriteFacingTurner.BETWEEN_MS, View.RIGHT, false, 1, 0.3)
        XCTAssertEqual(View.RIGHT, t.view)
    }

    func testEveryViewIsShownLongEnough() {
        let t = SpriteFacingTurner()
        t.update(0, View.AWAY, false)
        var last = View.AWAY
        var since: Int64 = 0
        var shortest = Int64.max
        // A wanted view that keeps changing every 150 ms between neighbours.
        for i in 1...60 {
            let now = Int64(i) * 50
            let wanted = (now / 150) % 2 == 0 ? View.AWAY : View.RIGHT
            t.update(now, wanted, false)
            if t.view != last { shortest = Swift.min(shortest, now - since); last = t.view; since = now }
        }
        XCTAssertTrue(shortest >= SpriteFacingTurner.HOLD_MS, "shortest \(shortest)")
    }

    func testCommittedActionsTurnAtOnce() {
        let t = SpriteFacingTurner()
        t.update(0, View.AWAY, false)
        t.update(nowMs: 10, wantedView: View.TOWARD, committed: true)
        XCTAssertEqual(View.TOWARD, t.view)
        t.update(nowMs: 20, wantedView: View.LEFT, committed: true)
        XCTAssertEqual(View.LEFT, t.view)
    }
}
