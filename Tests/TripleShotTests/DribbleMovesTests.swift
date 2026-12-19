import XCTest
@testable import MinikTripleShot

// Port of the Android unit test DribbleMovesTest.kt (Android 01d5c69, new in 30884dd, app/src/test/.../game):
// DribbleMovesTest, DribbleRhythmTest and DribbleHandTest, the same cases and numbers. JUnit
// `assertEquals(expected, actual, delta)` is XCTAssertEqual with that accuracy; a Kotlin `Pair` result is a
// `(first, second)` tuple. 01d5c69 (595e3d5): four cases of the hand switch from hand to hand at knee-to-hip height
// (DribbleMoves.switchCentreM / switchDip01); Kotlin `i / 1000f` is `Float(i) / 1000`, `minOf(Float, Float)` is `kmin`
// and `Float.MAX_VALUE` is `Float.greatestFiniteMagnitude`.

final class DribbleMovesTests: XCTestCase {
    private let ahead: Float = 0.06

    func testForwardFollowsTheBodysFacingAsTheCameraSeesIt() {
        // Back to the camera: the front of the body is away from the camera.
        let (bx, bz) = DribbleMoves.forward(0)
        XCTAssertEqual(0, bx, accuracy: 1e-5); XCTAssertEqual(-1, bz, accuracy: 1e-5)
        // Facing the camera.
        let (fx, fz) = DribbleMoves.forward(180)
        XCTAssertEqual(0, fx, accuracy: 1e-5); XCTAssertEqual(1, fz, accuracy: 1e-5)
        // Facing the screen's right and left.
        XCTAssertEqual(1, DribbleMoves.forward(90).first, accuracy: 1e-5)
        XCTAssertEqual(-1, DribbleMoves.forward(270).first, accuracy: 1e-5)
    }

    func testACrossoverPassesInFrontOfTheBodyAndABehindTheBackBehindIt() {
        XCTAssertEqual(ahead, DribbleMoves.switchAheadM(t01: 0, behind: false, aheadM: ahead), accuracy: 1e-5)
        XCTAssertEqual(ahead, DribbleMoves.switchAheadM(t01: 1, behind: false, aheadM: ahead), accuracy: 1e-5)
        XCTAssertEqual(DribbleMoves.CLEAR_M, DribbleMoves.switchAheadM(t01: 0.5, behind: false, aheadM: ahead), accuracy: 1e-5)
        XCTAssertEqual(-DribbleMoves.CLEAR_M, DribbleMoves.switchAheadM(t01: 0.5, behind: true, aheadM: ahead), accuracy: 1e-5)
    }

    func testTheBallNeverPassesThroughTheBody() {
        // Body half-depth plus the ball's radius (a generous 0.2 m body).
        let clear: Float = 0.20 + DribbleBall.RADIUS_M
        XCTAssertTrue(DribbleMoves.CLEAR_M > clear)
        // At the middle of the move the ball is clear of the body for every facing, in front or behind.
        for facing: Float in [0, 45, 90, 135, 180, 225, 270, 315] {
            for behind in [false, true] {
                let a = DribbleMoves.switchAheadM(0.5, behind, ahead)
                let (x, z) = DribbleMoves.cameraOffset(facing, a, 0)
                let (fx, fz) = DribbleMoves.forward(facing)
                // Distance from the body's middle along its own front direction.
                XCTAssertTrue(abs(x * fx + z * fz) > clear, "facing=\(facing) behind=\(behind)")
            }
        }
    }

    func testSeenFromBehindACrossoverIsHiddenAndABehindTheBackIsSeen() {
        // Back to the camera: in front of the body is away from the camera (negative), behind it toward the camera.
        let front = DribbleMoves.cameraOffset(0, DribbleMoves.switchAheadM(0.5, false, ahead), ahead).second
        let back = DribbleMoves.cameraOffset(0, DribbleMoves.switchAheadM(0.5, true, ahead), ahead).second
        XCTAssertTrue(front < -0.4)
        XCTAssertTrue(back > 0.4)
        // Facing the camera it is the other way round.
        XCTAssertTrue(DribbleMoves.cameraOffset(180, DribbleMoves.switchAheadM(0.5, false, ahead), ahead).second > 0.4)
        XCTAssertTrue(DribbleMoves.cameraOffset(180, DribbleMoves.switchAheadM(0.5, true, ahead), ahead).second < -0.4)
    }

    func testSidewaysTheMoveBulgesAlongTheScreenAndTheBallStaysOnTheCamerasSide() {
        let (x, z) = DribbleMoves.cameraOffset(90, DribbleMoves.switchAheadM(0.5, false, ahead), ahead)
        XCTAssertEqual(DribbleMoves.CLEAR_M, x, accuracy: 1e-5)
        XCTAssertEqual(ahead, z, accuracy: 1e-5)
        // Behind the back of a player facing right is to the screen's left.
        XCTAssertTrue(DribbleMoves.cameraOffset(90, DribbleMoves.switchAheadM(0.5, true, ahead), ahead).first < -0.4)
    }

    func testAHeldDribbleKeepsTodaysDepthForTheFourViews() {
        XCTAssertEqual(-ahead, DribbleMoves.cameraOffset(0, ahead, ahead).second, accuracy: 1e-5)
        XCTAssertEqual(ahead, DribbleMoves.cameraOffset(180, ahead, ahead).second, accuracy: 1e-5)
        XCTAssertEqual(ahead, DribbleMoves.cameraOffset(90, ahead, ahead).second, accuracy: 1e-5)
        XCTAssertEqual(0, DribbleMoves.cameraOffset(0, ahead, ahead).first, accuracy: 1e-5)
    }

    func testAThreeQuarterDribbleIsInFrontOfTheBodyItFaces() {
        // Back three-quarter (45 degrees): a little away from the camera; front three-quarter (135): toward it.
        XCTAssertTrue(DribbleMoves.cameraOffset(45, ahead, ahead).second < 0)
        XCTAssertTrue(DribbleMoves.cameraOffset(315, ahead, ahead).second < 0)
        XCTAssertTrue(DribbleMoves.cameraOffset(135, ahead, ahead).second > 0)
        XCTAssertTrue(DribbleMoves.cameraOffset(225, ahead, ahead).second > 0)
    }

    // Owner 2026-12-10 (video 0:52.4): the crossover behind Mia's body was drawn low, between her legs.

    func testAHandSwitchStartsInOneHandAndEndsInTheOther() {
        let from: Float = 1.07; let to: Float = 0.98
        XCTAssertEqual(from, DribbleMoves.switchCentreM(0, from, to), accuracy: 1e-6)
        XCTAssertEqual(to, DribbleMoves.switchCentreM(1, from, to), accuracy: 1e-6)
        // Held for a moment at both ends, like the sideways path.
        let half = DribbleBall.HAND_SHARE / 2
        XCTAssertEqual(from, DribbleMoves.switchCentreM(half, from, to), accuracy: 1e-6)
        XCTAssertEqual(to, DribbleMoves.switchCentreM(1 - half, from, to), accuracy: 1e-6)
    }

    func testAHandSwitchNeverGoesDownToTheFloor() {
        // Maya: her dribbling hands hold the ball's centre about 1.07 m up; her knees are about 0.72 m up, her hips 1.3 m.
        let hand: Float = 1.07
        var lowest = Float.greatestFiniteMagnitude
        for i in 0...1000 {
            let y = DribbleMoves.switchCentreM(Float(i) / 1000, hand, hand)
            XCTAssertTrue(y <= hand + 1e-6, "t=\(Float(i) / 1000): \(y) above the hands")
            lowest = kmin(lowest, y)
        }
        // The lowest point is the middle of the move: the ball's bottom at the knees, its top below the hips.
        XCTAssertEqual(DribbleMoves.SWITCH_LOW_SHARE * hand, DribbleMoves.switchCentreM(0.5, hand, hand), accuracy: 1e-6)
        XCTAssertEqual(DribbleMoves.SWITCH_LOW_SHARE * hand, lowest, accuracy: 1e-4)
        XCTAssertTrue(lowest - DribbleBall.RADIUS_M > 0.66 && lowest + DribbleBall.RADIUS_M < 1.3)
        XCTAssertTrue(lowest - DribbleBall.RADIUS_M > DribbleBall.FLOOR_CENTRE_M + 0.3)
    }

    func testAHandSwitchDipsSmoothly() {
        var last = DribbleMoves.switchCentreM(0, 1, 1)
        for i in 1...420 {
            let y = DribbleMoves.switchCentreM(Float(i) / 420, 1, 1)
            // Steps of a millisecond of the 420 ms move: never a jump of more than a centimetre.
            XCTAssertTrue(abs(y - last) < 0.01, "step \(i)")
            last = y
        }
        XCTAssertEqual(0, DribbleMoves.switchDip01(0), accuracy: 0)
        XCTAssertEqual(1, DribbleMoves.switchDip01(0.5), accuracy: 1e-6)
        XCTAssertEqual(0, DribbleMoves.switchDip01(1), accuracy: 0)
    }

    func testAShortPlayersHandSwitchStaysAboveTheFloor() {
        // A hand so low that the ball in it already touches the floor (DribbleBall.centreInHandM's lowest centre).
        for i in 0...100 {
            XCTAssertTrue(DribbleMoves.switchCentreM(Float(i) / 100, DribbleBall.FLOOR_CENTRE_M, 0.3) >= DribbleBall.FLOOR_CENTRE_M)
        }
    }
}

final class DribbleRhythmTests: XCTestCase {
    func testARunnerBouncesFasterThanAWalker() {
        XCTAssertEqual(DribbleRhythm.STANDING_PERIOD_MS, DribbleRhythm.periodMs(0), accuracy: 1e-3)
        XCTAssertEqual(DribbleRhythm.SPRINT_PERIOD_MS, DribbleRhythm.periodMs(DribbleRhythm.SPRINT_MPS), accuracy: 1e-3)
        XCTAssertEqual(DribbleRhythm.SPRINT_PERIOD_MS, DribbleRhythm.periodMs(20), accuracy: 1e-3)
        XCTAssertTrue(DribbleRhythm.periodMs(3) < DribbleRhythm.periodMs(1))
    }

    func testTheBounceLandsAheadOfARunnerButNotInTheHand() {
        XCTAssertEqual(0, DribbleRhythm.leadM(6, 1), accuracy: 1e-6)
        XCTAssertEqual(0, DribbleRhythm.leadM(0, 0), accuracy: 1e-6)
        XCTAssertEqual(DribbleRhythm.SPRINT_LEAD_M, DribbleRhythm.leadM(6, 0), accuracy: 1e-6)
    }

    func testTheClockRunsAtTheRhythmOfThePlayersSpeed() {
        let standing = DribbleClock()
        standing.update(0, 0, 0)
        var t: Int64 = 0
        while t < 600 { t += 20; standing.update(t, 0, 0) }
        // One standing period: back at the top.
        XCTAssertTrue(standing.phase01 < 0.02 || standing.phase01 > 0.98, "\(standing.phase01)")

        let runner = DribbleClock()
        runner.update(0, 0, 0)
        t = 0
        var x: Float = 0
        while t < 2000 { t += 20; x += 6 * 0.02; runner.update(t, x, 0) }
        XCTAssertEqual(6, runner.speedMps, accuracy: 0.2)
    }

    func testAHandSwitchRestartsTheBounceInTheHand() {
        let clock = DribbleClock()
        clock.update(0, 0, 0)
        clock.update(200, 0, 0)
        clock.update(nowMs: 240, xM: 0, zM: 0, restartAtMs: 230)
        XCTAssertEqual(10 / DribbleRhythm.STANDING_PERIOD_MS, clock.phase01, accuracy: 1e-3)
        // The same restart is not applied twice.
        clock.update(nowMs: 300, xM: 0, zM: 0, restartAtMs: 230)
        XCTAssertEqual(70 / DribbleRhythm.STANDING_PERIOD_MS, clock.phase01, accuracy: 1e-3)
    }

    func testAJumpToANewPlaceIsNotARun() {
        let clock = DribbleClock()
        clock.update(0, 0, 0)
        clock.update(20, 5, 0)
        XCTAssertEqual(0, clock.speedMps, accuracy: 1e-6)
    }
}

final class DribbleHandTests: XCTestCase {
    func testTheHandFollowsTheBallDownWhileItHoldsIt() {
        XCTAssertEqual(0, DribbleHand.dropM(0), accuracy: 1e-6)
        let half = DribbleBall.HAND_SHARE / 2
        XCTAssertEqual(DribbleHand.FOLLOW_M, DribbleHand.dropM(half), accuracy: 1e-6)
        XCTAssertEqual(DribbleHand.FOLLOW_M, DribbleHand.dropM(1 - half), accuracy: 1e-6)
        // Back at rest while the ball is away.
        XCTAssertEqual(0, DribbleHand.dropM(0.5), accuracy: 1e-6)
        XCTAssertEqual(0, DribbleHand.dropM(DribbleHand.REST_AT), accuracy: 1e-6)
    }

    func testTheBallTouchesTheHandWhereverTheHandIs() {
        let hand: Float = 1.2
        for i in 0...1000 {
            let phase = Float(i) / 1000
            if !DribbleBall.inHand(phase) { continue }
            let top = DribbleHand.ballCentreM(hand, phase) + DribbleBall.RADIUS_M
            let palm = hand - DribbleHand.dropM(phase)
            XCTAssertEqual(palm + DribbleBall.RADIUS_M * DribbleBall.HAND_OVERLAP, top, accuracy: 1e-4, "phase=\(phase)")
        }
    }

    func testTheBallLeavesTheHandWithoutAJumpAndReachesTheFloor() {
        let hand: Float = 1.2
        let half = DribbleBall.HAND_SHARE / 2
        let inHand = DribbleHand.ballCentreM(hand, half)
        let justFree = DribbleHand.ballCentreM(hand, half + 0.0005)
        XCTAssertEqual(inHand, justFree, accuracy: 0.01)
        XCTAssertEqual(DribbleBall.FLOOR_CENTRE_M, DribbleHand.ballCentreM(hand, 0.5), accuracy: 1e-5)
    }
}
