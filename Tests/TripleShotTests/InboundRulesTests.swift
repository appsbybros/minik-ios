import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/InboundRulesTest.kt (Android 26e145b; new in ae68165, c8af690:
// choosePair and walks with courtWasCovered): the same cases, numbers and tolerances. JUnit `assertEquals(expected,
// actual, delta)` is XCTAssertEqual with that accuracy; `Math.signum` on Float is `ksign`; `x in a..b` on Float is
// `a <= x && x <= b`; `assertArrayEquals(intArrayOf(...), ...)` compares `[Int]`. A Kotlin call that mixes positional
// and named arguments uses the fully labelled Swift form.

/** Owner's review 2026-12-09, items 7.2 and 7.3: a real inbound after a basket or a whistle. */
final class InboundRulesTests: XCTestCase {
    private typealias Phase = InboundRules.Phase

    func testAfterABasketTheThrowInIsBehindThatEndLineBesideThePole() {
        for ringZ in [-TeamCourtFloor.RING_M, TeamCourtFloor.RING_M] {
            for side: Float in [-2, 3] {
                let spot = InboundRules.afterBasket(ringZ, side)
                // Out of bounds, behind this basket's end line, on the ball's side, clear of the pole's base.
                XCTAssertTrue(abs(spot.inbounder.z) > TeamCourtFloor.END_LINE_M)
                XCTAssertEqual(ringZ.ksign, spot.inbounder.z.ksign)
                XCTAssertEqual(side.ksign, spot.inbounder.x.ksign)
                XCTAssertTrue(abs(spot.inbounder.x) > Float(0.475) + Float(0.6))
                XCTAssertTrue(InboundRules.outside(spot.inbounder.x, spot.inbounder.z))
                // The catch is inside the court, nearer midcourt, a short pass away.
                XCTAssertFalse(InboundRules.outside(spot.receiver.x, spot.receiver.z))
                XCTAssertTrue(abs(spot.receiver.z) < abs(spot.inbounder.z))
                let pass = InboundRules.distanceM(spot.inbounder.x, spot.inbounder.z, spot.receiver.x, spot.receiver.z)
                XCTAssertTrue(3 <= pass && pass <= 5)
            }
        }
    }

    func testAfterAWhistleInTheMiddleTheThrowInIsFromTheNearerSideline() {
        let spot = InboundRules.afterWhistle(-5, 1.5)
        XCTAssertEqual(-(TeamCourtFloor.SIDELINE_M + InboundRules.OUTSIDE_M), spot.inbounder.x, accuracy: 0.001)
        XCTAssertEqual(1.5, spot.inbounder.z, accuracy: 0.001)
        XCTAssertFalse(InboundRules.outside(spot.receiver.x, spot.receiver.z))
    }

    func testAWhistleNearAnEndLineUsesThatEndLineAndNeverTheCorner() {
        let spot = InboundRules.afterWhistle(6.9, 8.5)
        XCTAssertTrue(spot.inbounder.z > TeamCourtFloor.END_LINE_M)
        XCTAssertTrue(spot.inbounder.x <= TeamCourtFloor.SIDELINE_M - InboundRules.CORNER_KEEP_M + 0.001)
        let sideline = InboundRules.afterWhistle(6.9, 7.0)            // 2.35 m from the end line: a sideline
        XCTAssertTrue(sideline.inbounder.x > TeamCourtFloor.SIDELINE_M)
        XCTAssertTrue(sideline.inbounder.z <= TeamCourtFloor.END_LINE_M - InboundRules.CORNER_KEEP_M + 0.001)
    }

    func testABallThatWentOutIsThrownInFromWhereItWent() {
        let spot = InboundRules.afterWhistle(8.4, -2)
        XCTAssertTrue(spot.inbounder.x > TeamCourtFloor.SIDELINE_M)
        XCTAssertEqual(-2, spot.inbounder.z, accuracy: 0.001)
    }

    func testTheNearestPlayerWhoIsNotTheReceiverThrowsItIn() {
        XCTAssertEqual(2, InboundRules.chooseInbounder(distancesToBallM: [0.5, 3, 1], receiverIndex: 0))
        XCTAssertEqual(1, InboundRules.chooseInbounder(distancesToBallM: [4, 2], receiverIndex: 0))
        XCTAssertEqual(0, InboundRules.chooseInbounder(distancesToBallM: [4], receiverIndex: 0))   // nobody else
    }

    func testAShortWalkIsWalkedALongOneStartsAtTheSpotOnlyAfterAQuestion() {
        XCTAssertTrue(InboundRules.walks(inbounderToBallM: 2, ballToSpotM: 3, courtWasCovered: true))
        XCTAssertFalse(InboundRules.walks(inbounderToBallM: 1, ballToSpotM: 17, courtWasCovered: true))
        // With the court in view nobody jumps to the spot, however far it is.
        XCTAssertTrue(InboundRules.walks(inbounderToBallM: 1, ballToSpotM: 17, courtWasCovered: false))
    }

    func testThePersonsPlayerAlwaysCatchesTheComputersPointGuardThrowsWhenHeIsNearest() {
        // The person's team: the receiver is fixed (index 0), the nearest of the others throws.
        XCTAssertEqual([2, 0], InboundRules.choosePair(distancesToBallM: [0.5, 3, 1], preferredReceiver: 0, receiverFixed: true))
        // The computer's team: the point guard (index 0) is the nearest, so he throws and the next nearest catches.
        XCTAssertEqual([0, 2], InboundRules.choosePair(distancesToBallM: [0.5, 3, 1], preferredReceiver: 0, receiverFixed: false))
        // ...and when somebody else is nearer, the point guard catches as usual.
        XCTAssertEqual([1, 0], InboundRules.choosePair(distancesToBallM: [5, 1, 3], preferredReceiver: 0, receiverFixed: false))
        // A team of one: he is both (nobody else).
        XCTAssertEqual([0, 0], InboundRules.choosePair(distancesToBallM: [2], preferredReceiver: 0, receiverFixed: false))
    }

    func testTheBallIsPickedUpCloseAndLowOnly() {
        XCTAssertTrue(InboundRules.mayPickUp(0.5, 0.2))
        XCTAssertFalse(InboundRules.mayPickUp(0.5, 1.6))       // still bouncing high
        XCTAssertFalse(InboundRules.mayPickUp(1.2, 0.2))
    }

    func testARollingBallStopsNearTheCourt() {
        let p = InboundRules.keepNearCourt(14, -20)
        XCTAssertEqual(TeamCourtFloor.SIDELINE_M + InboundRules.BALL_STOP_OUTSIDE_M, p.x, accuracy: 0.001)
        XCTAssertEqual(-(TeamCourtFloor.END_LINE_M + InboundRules.BALL_STOP_OUTSIDE_M), p.z, accuracy: 0.001)
        let inside = InboundRules.keepNearCourt(1, 2)
        XCTAssertEqual(1, inside.x, accuracy: 0.001)
        XCTAssertEqual(2, inside.z, accuracy: 0.001)
    }

    func testThePhasesFollowTheWalkTheBeatAndTheReceiver() {
        XCTAssertEqual(Phase.FETCH, InboundRules.next(Phase.FETCH, 100, 2, 0.2, 3, 2))
        XCTAssertEqual(Phase.FETCH, InboundRules.next(Phase.FETCH, 100, 0.4, 1.5, 3, 2))      // ball still high
        XCTAssertEqual(Phase.STEP_OUT, InboundRules.next(Phase.FETCH, 100, 0.4, 0.2, 3, 2))
        XCTAssertEqual(Phase.STEP_OUT, InboundRules.next(Phase.STEP_OUT, 100, 0, 0, 1, 2))
        XCTAssertEqual(Phase.READY, InboundRules.next(Phase.STEP_OUT, 100, 0, 0, 0.2, 2))
        // At the spot: a short beat, and the receiver must be there (or the wait ends).
        XCTAssertEqual(Phase.READY, InboundRules.next(Phase.READY, 200, 0, 0, 0, 0.5))
        XCTAssertEqual(Phase.READY, InboundRules.next(Phase.READY, 600, 0, 0, 0, 3))
        XCTAssertEqual(Phase.PASS, InboundRules.next(Phase.READY, 600, 0, 0, 0, 0.5))
        XCTAssertEqual(Phase.PASS, InboundRules.next(Phase.READY, InboundRules.MAX_RECEIVER_WAIT_MS, 0, 0, 0, 3))
        XCTAssertEqual(Phase.PASS, InboundRules.next(Phase.PASS, 5000, 0, 0, 0, 3))
    }

    func testABlockedWalkDoesNotHoldTheGameForever() {
        XCTAssertEqual(Phase.STEP_OUT, InboundRules.next(Phase.FETCH, InboundRules.GIVE_UP_MS, 3, 0.2, 3, 2))
        XCTAssertEqual(Phase.READY, InboundRules.next(Phase.STEP_OUT, InboundRules.GIVE_UP_MS, 0, 0, 2, 2))
    }
}
