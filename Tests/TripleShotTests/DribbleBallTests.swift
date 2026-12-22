import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/DribbleBallTest.kt (Android 2ba5512, new in ac5edd6 /
// 856864a): the same cases, numbers and tolerances. Kotlin `x in a..b` on Float is `a <= x && x <= b`;
// `it / 1000f` (Int / Float) converts the Int first.

final class DribbleBallTest: XCTestCase {
    func testBallIsInTheHandAtTheTopAndOnTheFloorAtHalfPhase() {
        XCTAssertEqual(1, DribbleBall.height01(0), accuracy: 0)
        XCTAssertEqual(1, DribbleBall.height01(0.999), accuracy: 0)
        XCTAssertEqual(0, DribbleBall.height01(0.5), accuracy: 1e-6)
        XCTAssertTrue(DribbleBall.inHand(0.05))
        XCTAssertTrue(DribbleBall.inHand(0.95))
        XCTAssertFalse(DribbleBall.inHand(0.3))
    }

    func testHandHoldsTheBallForAShareOfEachBounce() {
        let inHand = (0..<1000).filter { DribbleBall.inHand(Float($0) / 1000) }.count
        XCTAssertEqual(DribbleBall.HAND_SHARE * 1000, Float(inHand), accuracy: 3)
    }

    func testBallSlowsDownIntoTheHandAndLeavesTheFloorFast() {
        // Same phase step near the floor and near the hand: the ball travels much further near the floor.
        let nearFloor = DribbleBall.height01(0.52) - DribbleBall.height01(0.50)
        let free = (1 - DribbleBall.HAND_SHARE) / 2
        let nearHand = DribbleBall.height01(free - 0.001) - DribbleBall.height01(free - 0.021)
        XCTAssertTrue(nearFloor > 3 * nearHand)
        // Same height on the way down and up.
        XCTAssertEqual(DribbleBall.height01(0.3), DribbleBall.height01(0.7), accuracy: 1e-6)
    }

    func testTopOfTheBallMeetsTheBottomOfTheHand() {
        let hand: Float = 1.10
        let centre = DribbleBall.centreM(hand, 1)
        let top = centre + DribbleBall.RADIUS_M
        XCTAssertEqual(hand + DribbleBall.RADIUS_M * DribbleBall.HAND_OVERLAP, top, accuracy: 1e-5)
        XCTAssertEqual(DribbleBall.FLOOR_CENTRE_M, DribbleBall.centreM(hand, 0), accuracy: 1e-6)
        // A hand lower than a ball's height keeps the ball on the floor instead of under it.
        XCTAssertEqual(DribbleBall.FLOOR_CENTRE_M, DribbleBall.centreM(0.1, 1), accuracy: 1e-6)
    }

    func testBallStaysNearTheBodyInTheHandAndIsSeenAtTheHand() {
        let inHand = DribbleBall.depthM(true, 1)
        XCTAssertEqual(DribbleBall.HAND_DEPTH_M, inHand, accuracy: 1e-6)
        XCTAssertEqual(-DribbleBall.FLOOR_DEPTH_M, DribbleBall.depthM(false, 0), accuracy: 1e-6)
        // Nearer the camera = seen lower, so the lift raises it by depth * camera rise; none at the floor.
        XCTAssertEqual(inHand * DribbleBall.CAMERA_RISE, DribbleBall.cameraLiftM(inHand, 1), accuracy: 1e-6)
        XCTAssertEqual(0, DribbleBall.cameraLiftM(DribbleBall.depthM(true, 0), 0), accuracy: 0)
    }

    func testCrossoverLeavesOneHandAndArrivesInTheOther() {
        XCTAssertEqual(0, DribbleBall.crossLateral01(0), accuracy: 0)
        XCTAssertEqual(0, DribbleBall.crossLateral01(0.05), accuracy: 0)
        XCTAssertEqual(0.5, DribbleBall.crossLateral01(0.5), accuracy: 1e-6)
        XCTAssertEqual(1, DribbleBall.crossLateral01(0.95), accuracy: 0)
        XCTAssertEqual(1, DribbleBall.crossLateral01(1), accuracy: 0)
        XCTAssertEqual(-DribbleBall.BEHIND_BACK_DEPTH_M, DribbleBall.behindBackDepthM(0.5), accuracy: 1e-5)
        XCTAssertEqual(0, DribbleBall.behindBackDepthM(0), accuracy: 1e-6)
    }

    func testPhaseRestartsFromTheHandAfterAMove() {
        XCTAssertEqual(0, DribbleBall.phase01(5000, 5000, 740), accuracy: 0)
        XCTAssertEqual(0.5, DribbleBall.phase01(5370, 5000, 740), accuracy: 1e-6)
        let before = DribbleBall.phase01(4900, 5000, 740)
        XCTAssertTrue(before >= 0 && before <= 1)
    }

    func testSoloBouncesStartInTheHandAfterACatchOrAHandSwitch() {
        // Got the ball at 10 000 ms: in the hand then, on the floor half a bounce later.
        XCTAssertEqual(0, DribbleBall.soloPhase01(10_000, -100_000, 10_000), accuracy: 0)
        XCTAssertEqual(0.5, DribbleBall.soloPhase01(10_300, -100_000, 10_000), accuracy: 1e-6)
        // A crossover at 12 000 ms ends in the other hand at 12 420 ms; the next bounce starts there.
        XCTAssertEqual(0, DribbleBall.soloPhase01(12_420, 12_000, 10_000), accuracy: 0)
        XCTAssertTrue(DribbleBall.inHand(DribbleBall.soloPhase01(12_430, 12_000, 10_000)))
        XCTAssertEqual(0, DribbleBall.crossProgress01(12_000, 12_000), accuracy: 0)
        XCTAssertEqual(0.5, DribbleBall.crossProgress01(12_210, 12_000), accuracy: 1e-6)
        XCTAssertEqual(1, DribbleBall.crossProgress01(20_000, 12_000), accuracy: 0)
    }

    func testPicksTheHandOnTheAskedSide() {
        XCTAssertEqual(1, DribbleBall.handOnSide(-0.4, 0.5, 1))
        XCTAssertEqual(0, DribbleBall.handOnSide(-0.4, 0.5, -1))
        XCTAssertEqual(0, DribbleBall.handOnSide(0.6, 0.1, 1))
    }
}
