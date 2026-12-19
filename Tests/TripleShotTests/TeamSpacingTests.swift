import XCTest
@testable import MinikTripleShot

// Port of the Android unit test file TeamSpacingTest.kt (Android 111205e, new in 7bcead3, 66bd3b9: the ring round the
// basket; 982b3c9: GAP_M 4.6, the handler's room and the sag of help defence; cf2dcd8 / a864c05: the screen spot, the
// time for the run and the contact on the floor; app/src/test/.../game): its six test classes, the same cases and
// numbers (Kotlin `FooTest` is Swift `FooTests`). JUnit `assertEquals(expected, actual, delta)` is XCTAssertEqual with
// that accuracy; `floatArrayOf(...)` / `FloatArray(0)` are `[Float]` literals; kotlin.math.hypot on Float is khypot;
// `x in a..b` on Float is `a <= x && x <= b`; a Kotlin call that mixes positional and named arguments uses the fully
// labelled Swift form.

final class TeamSpacingTests: XCTestCase {
    func testCrowdedMeansCloserThanTheGap() {
        XCTAssertTrue(TeamSpacing.crowded(0, 0, [2, 2]))
        XCTAssertFalse(TeamSpacing.crowded(0, 0, [4, 4]))
        XCTAssertFalse(TeamSpacing.crowded(0, 0, []))
    }
}

final class TeamSpacingAroundBasketTests: XCTestCase {
    private func d(_ x: Float, _ z: Float, _ x2: Float, _ z2: Float) -> Float { return khypot(x - x2, z - z2) }

    func testACrowdedSpotSlidesAlongItsRingNotIntoThePaint() {
        // Basket at the origin, the court toward +z. Wing spot 5 m out; the ball handler 1.5 m from it.
        let (x, z) = TeamSpacing.spreadAroundBasket(3.5, 3.57, [2.5, 4.7], 0, 0, -8, 8, -1, 12)
        XCTAssertEqual(d(3.5, 3.57, 0, 0), d(x, z, 0, 0), accuracy: 0.05)          // same distance from the basket
        XCTAssertTrue(d(x, z, 2.5, 4.7) >= TeamSpacing.GAP_M)
    }

    func testAFreeSpotStaysAndTheCourtEdgeCounts() {
        let (fx, fz) = TeamSpacing.spreadAroundBasket(5, 1, [-5, 1], 0, 0, -8, 8, -1, 12)
        XCTAssertEqual(5, fx, accuracy: 0)
        XCTAssertEqual(1, fz, accuracy: 0)
        let (x, z) = TeamSpacing.spreadAroundBasket(6, 0.5, [5, 2], 0, 0, -6.5, 6.5, -1, 12)
        XCTAssertTrue(x >= -6.5 && x <= 6.5 && z >= -1 && z <= 12)
        XCTAssertTrue(TeamSpacing.room(x, z, [5, 2]) > TeamSpacing.room(6, 0.5, [5, 2]))
    }
}

final class HandlerRoomTests: XCTestCase {
    func testHelpDefendersStopAtTheHandlersRoom() {
        // Handler at (0, 5), basket at the origin; a help spot 1 m from the handler toward the basket.
        let (x, z) = TeamSpacing.outsideHandlerRoom(0, 4, 0, 5, 0, 0)
        XCTAssertEqual(0, x, accuracy: 1e-4)
        XCTAssertEqual(5 - TeamSpacing.HANDLER_ROOM_M, z, accuracy: 1e-4)
        // A spot already outside the room is kept.
        let (kx, kz) = TeamSpacing.outsideHandlerRoom(3, 5, 0, 5, 0, 0)
        XCTAssertEqual(3, kx, accuracy: 0)
        XCTAssertEqual(5, kz, accuracy: 0)
        // A spot right on the handler sags toward the basket.
        let (bx, bz) = TeamSpacing.outsideHandlerRoom(0, 5, 0, 5, 0, 0)
        XCTAssertEqual(0, bx, accuracy: 1e-4)
        XCTAssertEqual(5 - TeamSpacing.HANDLER_ROOM_M, bz, accuracy: 1e-4)
    }

    func testSpacingIsRealBasketballSpacing() {
        XCTAssertTrue(TeamSpacing.GAP_M >= 4.5 && TeamSpacing.GAP_M <= 5)
        XCTAssertTrue(TeamSpacing.HANDLER_ROOM_M >= 2)
    }
}

final class OffBallDefenderSpotTests: XCTestCase {
    func testHelpDefenceSagsTowardThePaintMoreAgainstAPoorShooter() {
        // Basket at the origin; the man in the corner (6, 1); the ball at the top (0, 6).
        let (px, pz) = TeamSpacing.offBallDefenderSpot(manX: 6, manZ: 1, hoopX: 0, hoopZ: 0, ballX: 0, ballZ: 6,
                                                       shooter01: 0)
        let (sx, sz) = TeamSpacing.offBallDefenderSpot(manX: 6, manZ: 1, hoopX: 0, hoopZ: 0, ballX: 0, ballZ: 6,
                                                       shooter01: 1)
        let poor = khypot(px - 6, pz - 1)
        let sharp = khypot(sx - 6, sz - 1)
        XCTAssertEqual(TeamSpacing.SAG_MAX_M, poor, accuracy: 1e-4)
        XCTAssertEqual(TeamSpacing.SAG_MIN_M, sharp, accuracy: 1e-4)
        // Toward the paint: closer to the basket than the man.
        XCTAssertTrue(khypot(px, pz) < khypot(6, 1))
    }
}

final class ScreenSpotTests: XCTestCase {
    func testTheScreenerPlantsBesideTheGuardOnHisOwnSide() {
        // Guard at (0, 4), handler at (0, 5) (the guard between him and the basket at the origin); screener coming from
        // the right.
        let (x, z) = TeamOffBallRules.screenSpot(0, 4, 0, 5, 5, 6)
        XCTAssertEqual(TeamOffBallRules.SCREEN_CONTACT_M, x, accuracy: 1e-4)
        XCTAssertEqual(4 + TeamOffBallRules.SCREEN_FORWARD_M, z, accuracy: 1e-4)
        // From the left: the other side.
        let (lx, _) = TeamOffBallRules.screenSpot(0, 4, 0, 5, -5, 6)
        XCTAssertEqual(-TeamOffBallRules.SCREEN_CONTACT_M, lx, accuracy: 1e-4)
    }

    func testALongerRunGetsMoreTimeButNeverLessThanBefore() {
        XCTAssertEqual(TeamOffBallRules.SCREEN_REACH_MS, TeamOffBallRules.screenReachMs(2))
        XCTAssertTrue(TeamOffBallRules.screenReachMs(10) > TeamOffBallRules.SCREEN_REACH_MS)
        XCTAssertTrue(TeamOffBallRules.screenReachMs(10) >= TeamOffBallRules.SCREEN_SETUP_MS + 2700)
    }
}

final class ScreenSetTests: XCTestCase {
    func testAScreenIsSetWhenTheBodiesTouchOnTheFloor() {
        XCTAssertTrue(TeamOffBallRules.screenTouches(TeamOffBallRules.SCREEN_CONTACT_M))
        XCTAssertTrue(TeamOffBallRules.screenTouches(0.88))   // the team court's body gap
        XCTAssertFalse(TeamOffBallRules.screenTouches(1.6))
    }
}
