import XCTest
@testable import MinikTripleShot

// Port of the Android unit test game/ShotGripTest.kt (Android 26e145b, new in 90c1a97): the same cases, numbers and
// tolerances. Kotlin `x in a..b` on Float is `a <= x && x <= b`; kotlin.math hypot on Float is `khypot`; a Kotlin
// `Pair<Float, Float>` is a `(first:, second:)` tuple; the named arguments `awayX =` / `awayY =` are the labelled form.

/** The ball in the hands from the start of a shot until the release (owner 2026-12-09, review S3; game/ShotGrip). */
final class ShotGripTests: XCTestCase {
    private let r: Float = 0.26
    private var touch: Float { return r * ShotGrip.TOUCH_RADII }

    func testHandsApartHoldTheBallHalfwayBetweenThem() {
        let (x, y) = ShotGrip.ballCentre(-0.25, 1.1, 0.25, 1.3, r)
        XCTAssertEqual(0, x, accuracy: 1e-5)
        XCTAssertEqual(1.2, y, accuracy: 1e-5)
    }

    func testHandsApartStayBetweenEvenWithADirection() {
        // Palms further apart than the ball is wide: the ball is between them, whatever the side view says.
        let (x, y) = ShotGrip.ballCentre(ax: 0, ay: 1, bx: 0.6, by: 1, radius: r, awayX: 1, awayY: 0)
        XCTAssertEqual(0.3, x, accuracy: 1e-5)
        XCTAssertEqual(1, y, accuracy: 1e-5)
    }

    func testHandsTogetherInASideViewHoldTheBallJustPastThemTouchingBoth() {
        // One hand above the other, the body to the left: the ball is in front of both, touching both.
        let (x, y) = ShotGrip.ballCentre(ax: 0.50, ay: 1.20, bx: 0.50, by: 1.30, radius: r, awayX: 1, awayY: 0)
        XCTAssertEqual(touch, khypot(x - 0.50, y - 1.20), accuracy: 1e-4)
        XCTAssertEqual(touch, khypot(x - 0.50, y - 1.30), accuracy: 1e-4)
        XCTAssertEqual(1.25, y, accuracy: 1e-5)
        XCTAssertTrue(x > 0.50)
    }

    func testHandsTogetherAtAnAngleBothStayOnTheBall() {
        let a: (first: Float, second: Float) = (first: 0.50, second: 1.20)
        let b: (first: Float, second: Float) = (first: 0.56, second: 1.26)
        let (x, y) = ShotGrip.ballCentre(ax: a.first, ay: a.second, bx: b.first, by: b.second, radius: r, awayX: 1, awayY: 0.5)
        // Past the hands, away from the body (in front of the fingers, not on the arm), each palm on the ball's edge.
        XCTAssertTrue(x > b.first && y > a.second)
        for p in [a, b] {
            let ratio = khypot(x - p.first, y - p.second) / touch
            XCTAssertTrue(ratio >= 0.7 && ratio <= 1.25)
        }
    }

    func testRaisedHandsInASideViewHoldTheBallAboveThem() {
        // Mia's side gather (S3): both hands up in front of her face, the shoulder below and behind them.
        let (x, y) = ShotGrip.ballCentre(ax: 0.40, ay: 2.30, bx: 0.46, by: 2.36, radius: r, awayX: 0.43, awayY: 0.80)
        XCTAssertTrue(y > 2.36, "above the hands, not at the elbows: \(y)")
        XCTAssertTrue(x > 0.40)
    }

    func testOneHandOnlyIsAPalmUnderTheBall() {
        // Both palms on one point: the ball rests on it, one radius less the palm's press away (as ShotForm.ballOnPalm).
        let (x, y) = ShotGrip.ballCentre(ax: 0.3, ay: 1, bx: 0.3, by: 1, radius: r, awayX: 0, awayY: 1)
        XCTAssertEqual(0.3, x, accuracy: 1e-5)
        XCTAssertEqual(1 + touch, y, accuracy: 1e-5)
        let (px, py) = ShotForm.ballOnPalm(0.3, 1, 0.3, 2, r)
        XCTAssertEqual(px, x, accuracy: 1e-5)
        XCTAssertEqual(py, y, accuracy: 1e-5)
    }
}
