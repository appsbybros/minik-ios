import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/OneOnOneTakeBackTest.kt (Android 26e145b; new in 0a6af6d): the
// same cases, numbers and tolerances. JUnit `assertEquals(expected, actual, delta)` is XCTAssertEqual with that
// accuracy; a Kotlin call with named arguments uses the labelled Swift form.

final class OneOnOneTakeBackTests: XCTestCase {
    private let eps: Float = 0.001

    func testTheFeetStopJustShortOfTheBallOnTheWayToIt() {
        let feet = OneOnOneTakeBack.pickUpFeet(0, 5, 3, 1)
        // 5 m from the ball; the feet stop 0.45 m short of it, on the straight line.
        XCTAssertEqual(OneOnOneTakeBack.PICK_UP_M, OneOnOneTakeBack.distanceM(feet[0], feet[1], 3, 1), accuracy: eps)
        XCTAssertEqual(5 - OneOnOneTakeBack.PICK_UP_M, OneOnOneTakeBack.distanceM(0, 5, feet[0], feet[1]), accuracy: eps)
    }

    func testAPlayerBesideTheBallPicksItUpWhereHeStands() {
        let feet = OneOnOneTakeBack.pickUpFeet(3.2, 0.9, 3.33, 1.1)
        XCTAssertEqual(3.2, feet[0], accuracy: eps)
        XCTAssertEqual(0.9, feet[1], accuracy: eps)
    }

    func testAShortDetourIsWalkedAtTheUsualPace() {
        // The ball under the basket, the player 2 m from it, the check spot 6.7 m from the ball and 5 m from him.
        XCTAssertEqual(OneOnOneTakeBack.JOG_MPS, OneOnOneTakeBack.speedMps(fetchM: 2, carryM: 6.7, directM: 5), accuracy: eps)
    }

    func testALongDetourIsRunSoItAddsAtMostTheAllowedTime() {
        // A ball that rolled far: 5 m to fetch, 7 m back to the check spot, 3 m straight to the check spot.
        let speed = OneOnOneTakeBack.speedMps(fetchM: 5, carryM: 7, directM: 3)
        XCTAssertTrue(speed > OneOnOneTakeBack.JOG_MPS)
        let takeBackS: Float = 12 / speed
        let straightS: Float = 3 / OneOnOneTakeBack.JOG_MPS
        XCTAssertEqual(OneOnOneTakeBack.MAX_EXTRA_S, takeBackS - straightS, accuracy: 0.01)
    }

    func testNeverFasterThanARun() {
        XCTAssertEqual(OneOnOneTakeBack.RUN_MPS, OneOnOneTakeBack.speedMps(fetchM: 20, carryM: 20, directM: 0), accuracy: eps)
    }

    func testLegsTakeTheirDistanceOverThePaceButNeverLessThanAMoment() {
        XCTAssertEqual(1000, OneOnOneTakeBack.legMs(4.3, 4.3))
        XCTAssertEqual(OneOnOneTakeBack.MIN_LEG_MS, OneOnOneTakeBack.legMs(0, 4.3))
    }

    func testHeWaitsForABouncingBallToComeDownButNotForever() {
        XCTAssertTrue(OneOnOneTakeBack.waitsForBall(1.5, 0))
        XCTAssertTrue(OneOnOneTakeBack.waitsForBall(1.5, OneOnOneTakeBack.MAX_PICK_UP_WAIT_MS - 1))
        XCTAssertFalse(OneOnOneTakeBack.waitsForBall(1.5, OneOnOneTakeBack.MAX_PICK_UP_WAIT_MS))
        XCTAssertFalse(OneOnOneTakeBack.waitsForBall(0.4, 0))
    }

    func testOnlyALowBallCanBePickedUp() {
        XCTAssertTrue(OneOnOneTakeBack.mayPickUp(ReboundPhysics.BALL_RADIUS))
        XCTAssertTrue(OneOnOneTakeBack.mayPickUp(OneOnOneTakeBack.PICK_UP_HEIGHT_M))
        XCTAssertFalse(OneOnOneTakeBack.mayPickUp(1.6))
    }
}
