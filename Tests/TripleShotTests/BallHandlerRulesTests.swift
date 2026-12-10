import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/BallHandlerRulesTest.kt (Android fea74ed): the same cases,
// numbers and tolerances. Kotlin `x in a..b` on Long is `a <= x && x <= b`; kotlin.math.hypot on Float is khypot;
// the helper `Math.toDegrees(atan2(v[0].toDouble(), v[1].toDouble())).toFloat()` is computed in Double; a Kotlin call
// that mixes positional and named arguments uses the fully labelled Swift form.

final class BallHandlerRulesTest: XCTestCase {

    private func angleDeg(_ v: [Float]) -> Float {
        return Float(mathToDegrees(atan2(Double(v[0]), Double(v[1]))))
    }

    func testAnOpenWayIsKept() {
        // Nobody near.
        let far = BallHandlerRules.steerAroundGuard(0, 4, 0, 3)
        XCTAssertEqual(0, far[0], accuracy: 0.0001); XCTAssertEqual(4, far[1], accuracy: 0.0001)
        // Guard close but beside the way, not in it.
        let beside = BallHandlerRules.steerAroundGuard(0, 4, 1.2, 0.2)
        XCTAssertEqual(0, beside[0], accuracy: 0.0001)
        // Guard behind the handler.
        let behind = BallHandlerRules.steerAroundGuard(0, 4, 0, -1)
        XCTAssertEqual(4, behind[1], accuracy: 0.0001)
    }

    func testAGuardSquareInFrontIsDribbledAround() {
        let v = BallHandlerRules.steerAroundGuard(0, 4, 0.05, 1.0)
        // Same length, turned the full turn away from the guard (the guard is a little to the right: go left).
        XCTAssertEqual(4, khypot(v[0], v[1]), accuracy: 0.001)
        XCTAssertEqual(-BallHandlerRules.TURN_DEG, angleDeg(v), accuracy: 0.5)
        // A guard a little to the left: go right. Still forward.
        let w = BallHandlerRules.steerAroundGuard(0, 4, -0.2, 1.0)
        XCTAssertTrue(w[0] > 0 && w[1] > 0)
    }

    func testCloseToTheBasketAGuardInFrontStopsTheDrive() {
        let far = BallHandlerRules.steerAroundGuard(toTargetX: 0, toTargetZ: 4, toGuardX: 0.05, toGuardZ: 1.0,
                                                    fromRimM: 9)
        XCTAssertTrue(abs(far[0]) > 1)
        let close = BallHandlerRules.steerAroundGuard(toTargetX: 0, toTargetZ: 4, toGuardX: 0.05, toGuardZ: 1.0,
                                                      fromRimM: 4)
        XCTAssertEqual(0, close[0], accuracy: 0.0001)
        XCTAssertEqual(4, close[1], accuracy: 0.0001)
    }

    func testABallJustCaughtIsNotStrippedInTheSameMoment() {
        XCTAssertTrue(!BallHandlerRules.mayStrip(0))
        XCTAssertTrue(!BallHandlerRules.mayStrip(BallHandlerRules.CATCH_PROTECT_MS - 1))
        XCTAssertTrue(BallHandlerRules.mayStrip(BallHandlerRules.CATCH_PROTECT_MS))
        XCTAssertTrue(400 <= BallHandlerRules.CATCH_PROTECT_MS && BallHandlerRules.CATCH_PROTECT_MS <= 1000)
    }

    func testATargetJustBeyondTheGuardIsStillReachedAround() {
        // The handler wants a spot 1.5 m away with the guard 1 m in front: still turn, the run goes on next frame.
        let v = BallHandlerRules.steerAroundGuard(1.5, 0, 1.0, 0.1)
        XCTAssertTrue(abs(v[1]) > 0.5)
        // A target right here (standing dribble) is never changed.
        let here = BallHandlerRules.steerAroundGuard(0.1, 0.1, 0.5, 0.5)
        XCTAssertEqual(0.1, here[0], accuracy: 0.0001)
    }
}
