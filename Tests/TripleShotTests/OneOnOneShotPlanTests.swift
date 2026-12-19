import XCTest
@testable import MinikTripleShot

// Port of the Android unit test OneOnOneShotPlanTest.kt (Android f5bc7f9, app/src/test/.../game): the same cases
// and numbers. Kotlin `assertEquals(expected, actual, delta)` is `XCTAssertEqual(actual, expected, accuracy:)`;
// `hypot` on Float is `khypot` (computed in Double like the JVM).

final class OneOnOneShotPlanTests: XCTestCase {
    private let cap = OneOnOneShotPlan.runSpeedCapMps(speedRating: 50)

    private func plan(
        _ dx: Float, _ dz: Float, _ vx: Float, _ vz: Float,
        dunk: Int = 80, laneOpen: Bool = true, contest: Float = 0
    ) -> OneOnOneShotPlan.Plan {
        return OneOnOneShotPlan.plan(dx: dx, dz: dz, vx: vx, vz: vz, speedCapMps: cap, dunkAbility: dunk,
                                     laneOpen: laneOpen, contest01: contest)
    }

    func testStandingIsAJumpShotInPlace() {
        let p = plan(0, 5, 0.3, 0)
        XCTAssertEqual(p.kind, OneOnOneShotPlan.Kind.STILL_JUMPER)
        XCTAssertEqual(khypot(p.driftX, p.driftZ), 0, accuracy: 0.0001)
    }

    func testRunningAtTheRimCloseAndFreeIsADunkOtherwiseALayupWithTwoSteps() {
        // 3.2 m straight out, running at the rim at 90% of top speed.
        let dunk = plan(0, 3.2, 0, -0.9 * cap)
        XCTAssertEqual(dunk.kind, OneOnOneShotPlan.Kind.DUNK)
        XCTAssertTrue((1...2).contains(dunk.steps))
        XCTAssertEqual(-dunk.approachZ, 3.2 - OneOnOneShotPlan.DUNK_TAKEOFF_M, accuracy: 0.01)

        let layup = plan(0, 3.5, 0, -0.9 * cap, dunk: 40)
        XCTAssertEqual(layup.kind, OneOnOneShotPlan.Kind.LAYUP)
        XCTAssertEqual(layup.steps, 2)
        let stepLength = -layup.approachZ / Float(layup.steps)
        XCTAssertEqual(stepLength, 0.8, accuracy: 0.01)
        XCTAssertTrue(layup.driftZ < 0, "jumps toward the rim")
        // Never closer than a metre from the middle of the basket.
        XCTAssertTrue(Float(3.5) + layup.approachZ + layup.driftZ >= OneOnOneShotPlan.MIN_RIM_GAP_M - 0.001)

        // A defender in the lane or a contested drive is never a dunk.
        XCTAssertEqual(plan(0, 3.2, 0, -0.9 * cap, laneOpen: false).kind, OneOnOneShotPlan.Kind.LAYUP)
        XCTAssertEqual(plan(0, 3.2, 0, -0.9 * cap, contest: 0.6).kind, OneOnOneShotPlan.Kind.LAYUP)
    }

    func testRunningAtTheRimFromFarIsAForwardDriftingJumper() {
        let p = plan(0, 6.5, 0, -cap)
        XCTAssertEqual(p.kind, OneOnOneShotPlan.Kind.DRIFT_JUMPER)
        XCTAssertTrue(p.driftZ < 0)
        XCTAssertEqual(khypot(p.driftX, p.driftZ), OneOnOneShotPlan.DRIFT_MIN_M + OneOnOneShotPlan.DRIFT_EXTRA_M, accuracy: 0.01)
    }

    func testRunningAwayIsAFadeawayThatDriftsAwayByUpToNinetyCentimetres() {
        let p = plan(0, 4.5, 0, cap)
        XCTAssertEqual(p.kind, OneOnOneShotPlan.Kind.FADEAWAY)
        XCTAssertTrue(p.driftZ > 0, "away from the basket")
        XCTAssertEqual(khypot(p.driftX, p.driftZ), 0.9, accuracy: 0.01)
        let slow = plan(0, 4.5, 0, 0.3 * cap)
        XCTAssertTrue((Float(0.5)...Float(0.9)).contains(khypot(slow.driftX, slow.driftZ)))
    }

    func testRunningSidewaysDriftsThatWay() {
        let p = plan(0, 5, cap * 0.5, 0)
        XCTAssertEqual(p.kind, OneOnOneShotPlan.Kind.DRIFT_JUMPER)
        XCTAssertTrue(p.driftX > 0)
        XCTAssertEqual(p.driftZ, 0, accuracy: 0.0001)
        XCTAssertTrue((Float(0.4)...Float(0.7)).contains(khypot(p.driftX, p.driftZ)))
    }

    func testFlightTimesAreRealBasketballTimes() {
        XCTAssertEqual(OneOnOneShotPlan.jumperFlightSeconds(horizontalDistanceM: 1.5), 1.0, accuracy: 0.001)
        XCTAssertEqual(OneOnOneShotPlan.jumperFlightSeconds(horizontalDistanceM: 2), 1.0, accuracy: 0.001)
        XCTAssertEqual(OneOnOneShotPlan.jumperFlightSeconds(horizontalDistanceM: 7), 1.35, accuracy: 0.001)
        XCTAssertTrue((Float(1.1)...Float(1.25)).contains(OneOnOneShotPlan.jumperFlightSeconds(horizontalDistanceM: 4.5)))
        XCTAssertEqual(OneOnOneShotPlan.layupFlightSeconds(horizontalDistanceM: 0.5), 0.6, accuracy: 0.001)
        XCTAssertEqual(OneOnOneShotPlan.layupFlightSeconds(horizontalDistanceM: 3), 0.8, accuracy: 0.001)
    }

    func testTheSameTopSpeedForHumanAndComputer() {
        XCTAssertEqual(OneOnOneShotPlan.runSpeedCapMps(speedRating: 0), 3.5, accuracy: 0.0001)
        XCTAssertEqual(OneOnOneShotPlan.runSpeedCapMps(speedRating: 100), 5.3, accuracy: 0.0001)
        XCTAssertEqual(OneOnOneShotPlan.runSpeedCapMps(speedRating: 140), 5.3, accuracy: 0.0001)
    }
}
