import XCTest
@testable import MinikTripleShot

// Port of the Android unit test MovesRulesTest.kt (Android 6b21d6b, new in 30884dd, BoxOut in 2720e9a, the diagonal
// follow-through and the palm in 5ad176d, app/src/test/.../game): DefenderFacingTest, BoxOutTest, StealReachTest,
// DunkReachTest and ShotFormTest, the same cases and numbers. JUnit `assertEquals(expected, actual, delta)` is
// XCTAssertEqual with that accuracy; a Kotlin `Pair` is a `(first, second)` tuple, compared field by field.

final class DefenderFacingTests: XCTestCase {
    private let man: (first: Float, second: Float) = (first: 0.2, second: -1.5)
    private let basket: (first: Float, second: Float) = (first: 1.0, second: -4)
    private let ball: (first: Float, second: Float) = (first: -2, second: 0)

    private func same(_ a: (first: Float, second: Float), _ b: (first: Float, second: Float)) -> Bool {
        return a.first == b.first && a.second == b.second
    }

    func testEachPhaseLooksAtItsOwnTarget() {
        XCTAssertTrue(same(man, DefenderFacing.target(DefenderFacing.Phase.GUARDING, man, basket, ball)))
        XCTAssertTrue(same(basket, DefenderFacing.target(DefenderFacing.Phase.SHOT_UP, man, basket, ball)))
        XCTAssertTrue(same(ball, DefenderFacing.target(DefenderFacing.Phase.LOOSE_BALL, man, basket, ball)))
    }

    func testAManBesideTheDefenderGivesTheSidePictureNotTheFront() {
        // Owner's video: Sonic level with Maya on her left; she showed the front picture (facing the camera).
        XCTAssertEqual(SpriteFacing.View.LEFT, DefenderFacing.view(-1.2, 0.05, SpriteFacing.View.TOWARD))
        XCTAssertEqual(SpriteFacing.View.RIGHT, DefenderFacing.view(1.2, -0.1, SpriteFacing.View.AWAY))
    }

    func testAManFurtherFromTheCameraIsFacedFromBehindAndANearerOneFromTheFront() {
        XCTAssertEqual(SpriteFacing.View.AWAY, DefenderFacing.view(0.1, -2, SpriteFacing.View.TOWARD))
        XCTAssertEqual(SpriteFacing.View.TOWARD, DefenderFacing.view(-0.1, 2, SpriteFacing.View.AWAY))
    }

    func testSmallWobblesAndAManOnTopOfTheDefenderKeepTheView() {
        // 50 degrees: still inside the hysteresis band of the back view.
        XCTAssertEqual(SpriteFacing.View.AWAY, DefenderFacing.view(1.19, -1, SpriteFacing.View.AWAY))
        XCTAssertEqual(SpriteFacing.View.RIGHT, DefenderFacing.view(0, 0.1, SpriteFacing.View.RIGHT))
    }
}

final class BoxOutTests: XCTestCase {
    func testTheDefenderStepsBetweenHisManAndTheBasket() {
        let (x, z) = BoxOut.spot(0, 0, 0, -4)!
        XCTAssertEqual(0, x, accuracy: 1e-5)
        XCTAssertEqual(-BoxOut.GAP_M, z, accuracy: 1e-5)
    }

    func testNeverUnderTheRimAndNotForAManFarAway() {
        let (_, z) = BoxOut.spot(0, 0, 0, -1.3)!
        XCTAssertEqual(-0.3, z, accuracy: 1e-5)
        XCTAssertNil(BoxOut.spot(0, 0, 0, -8))
    }
}

final class StealReachTests: XCTestCase {
    func testTheLungeGoesOutQuicklyHoldsAndComesBack() {
        XCTAssertEqual(0, StealReach.lunge01(0), accuracy: 1e-6)
        XCTAssertEqual(1, StealReach.lunge01(StealReach.OUT_SHARE), accuracy: 1e-6)
        XCTAssertEqual(1, StealReach.lunge01(0.6), accuracy: 1e-6)
        XCTAssertEqual(0, StealReach.lunge01(1), accuracy: 1e-6)
    }

    func testTheBodyLungesTowardTheBallAThirdOfTheGapAndNeverTooFar() {
        let (x, z) = StealReach.lungeM(1, 0, 0.5)
        XCTAssertEqual(StealReach.LUNGE_SHARE, x, accuracy: 1e-5); XCTAssertEqual(0, z, accuracy: 1e-6)
        let (fx, fz) = StealReach.lungeM(0, -3, 0.5)
        XCTAssertEqual(0, fx, accuracy: 1e-6); XCTAssertEqual(-StealReach.LUNGE_MAX_M, fz, accuracy: 1e-5)
        let (nx, nz) = StealReach.lungeM(0, 0, 0.5)
        XCTAssertEqual(0, khypot(nx, nz), accuracy: 1e-6)
    }

    func testThePoseIsLongerThanTheMomentTheHandIsJudged() {
        // 1-on-1 judges the hand 150 ms after the tap; the old pose lasted 310 ms.
        XCTAssertTrue(StealReach.POSE_MS >= 500)
    }

    func testAOneArmReachIsMirroredTowardTheBallOnly() {
        XCTAssertTrue(StealReach.mirrorToward(-1, 0.4))   // reaches left, ball on the right
        XCTAssertFalse(StealReach.mirrorToward(-1, -0.4))
        XCTAssertTrue(StealReach.mirrorToward(1, -0.4))
        XCTAssertFalse(StealReach.mirrorToward(0, -0.4))  // both arms or a shirt number: never mirrored
        XCTAssertFalse(StealReach.mirrorToward(1, 0))
    }
}

final class DunkReachTests: XCTestCase {
    func testAShortPlayerWithoutTheJumpLaysItUpEvenUnderTheRim() {
        // The owner's Buddy (1.28 m, 70) and Sonic / Dunkicorn (1.66 m, 65): their hands do not get over the rim.
        XCTAssertFalse(DunkReach.canDunk(1.0, 1.28, 70))
        XCTAssertFalse(DunkReach.canDunk(1.0, 1.66, 65))
        // Maya (1.74 m, 85) gets her hand only 3 cm over the rim: not enough to push the ball down.
        XCTAssertFalse(DunkReach.canDunk(1.0, 1.74, 85))
        // Flare (1.90 m, 90) and Comet (1.84 m, 95) dunk from a normal take-off.
        XCTAssertTrue(DunkReach.canDunk(1.2, 1.90, 90))
        XCTAssertTrue(DunkReach.canDunk(1.2, 1.84, 95))
    }

    func testATakeOffTooFarFromTheRimIsAOneHandFinish() {
        XCTAssertTrue(DunkReach.canDunk(1.5, 1.90, 90))
        // 2.2 m: the take-off of the owner's bb7 dunk.
        XCTAssertFalse(DunkReach.canDunk(2.2, 1.90, 90))
        // A better jumper flies further.
        XCTAssertTrue(DunkReach.maxTakeOffM(95) > DunkReach.maxTakeOffM(60))
    }

    func testRightUnderTheRingIsNoDunkEither() {
        XCTAssertFalse(DunkReach.canDunk(0.2, 2.0, 95))
    }

    func testTheReachIsPlayerBodys() {
        XCTAssertEqual(PlayerBody.aboveRimM(1.90, 90) >= DunkReach.HAND_OVER_RIM_M, DunkReach.canDunk(1.0, 1.90, 90))
    }
}

final class ShotFormTests: XCTestCase {
    func testABackFollowThroughShowsOnlyWhenTheBallFliesToItsArmsSide() {
        // Shooting straight away from the camera: the arm out to the right would be wrong.
        XCTAssertFalse(ShotForm.releasePictureFits(ShotForm.BACK_RELEASE_ARM, 0, -5))
        // Up and to the right: fits.
        XCTAssertTrue(ShotForm.releasePictureFits(ShotForm.BACK_RELEASE_ARM, 2.5, -4))
        // Up and to the left: the arm points the wrong way.
        XCTAssertFalse(ShotForm.releasePictureFits(ShotForm.BACK_RELEASE_ARM, -2.5, -4))
    }

    func testAFrontFollowThroughPointsLeft() {
        XCTAssertTrue(ShotForm.releasePictureFits(ShotForm.FRONT_RELEASE_ARM, -2, 3))
        XCTAssertFalse(ShotForm.releasePictureFits(ShotForm.FRONT_RELEASE_ARM, 2, 3))
    }

    func testSidePicturesAlwaysFit() {
        XCTAssertTrue(ShotForm.releasePictureFits(0, 0, -5))
        XCTAssertTrue(ShotForm.releasePictureFits(0, 0, 0))
    }

    func testADiagonalShotUsesItsOwnThreeQuarterFollowThrough() {
        // Up and to the left at 45 degrees: the back picture's arm points right, but a three-quarter picture fits.
        XCTAssertFalse(ShotForm.releasePictureFits(ShotForm.BACK_RELEASE_ARM, -3, -3))
        XCTAssertTrue(ShotForm.releasePictureFits(armSide: ShotForm.BACK_RELEASE_ARM, rightM: -3, towardM: -3,
                                                  diagonalPictures: true))
        // Straight away: no three-quarter view, so the arms-up picture stays.
        XCTAssertFalse(ShotForm.releasePictureFits(armSide: ShotForm.BACK_RELEASE_ARM, rightM: 0, towardM: -5,
                                                   diagonalPictures: true))
    }

    func testTheBallRestsOnThePalm() {
        let r: Float = 0.26
        let (x, y) = ShotForm.ballOnPalm(0, 2, 0.1, 2.6, r)
        XCTAssertEqual(r * (1 - ShotForm.PALM_HOLD), khypot(x, y - 2), accuracy: 1e-5)
        // Along the picture's own direction from the palm to its ball point.
        XCTAssertEqual(Float(0.1) / Float(0.6), x / (y - 2), accuracy: 1e-4)
    }
}
