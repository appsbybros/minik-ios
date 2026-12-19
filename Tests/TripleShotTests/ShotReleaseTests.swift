import XCTest
@testable import MinikTripleShot

// Ports of the Android unit tests game/ShotReleaseTest.kt and game/AiShotPolicyTest.kt (Android f5bc7f9): the same
// cases and numbers. A Kotlin call that mixes positional and named arguments uses the labelled Swift form.

final class ShotReleaseTests: XCTestCase {
    private typealias Timing = ShotRelease.Timing

    func testLettingGoAtTheTopOfTheJumpIsPerfect() {
        let apex = ShotRelease.apexMs(jumping: 70)
        let top = ShotRelease.judge(heldMs: apex, jumping: 70, shooting: 70)
        XCTAssertEqual(Timing.PERFECT, top.timing)
        XCTAssertEqual(1, top.factor, accuracy: 0)
    }

    func testAQuickThrowFromTheFloorIsTooEarly() {
        let tap = ShotRelease.judge(heldMs: 60, jumping: 70, shooting: 70)
        XCTAssertEqual(Timing.TOO_EARLY, tap.timing)
        XCTAssertEqual(ShotRelease.OFF_FLOOR_FACTOR, tap.factor, accuracy: 0)
    }

    func testHoldingUntilLandingIsTooLate() {
        let land = ShotRelease.landMs(jumping: 70)
        let late = ShotRelease.judge(heldMs: land + 50, jumping: 70, shooting: 70)
        XCTAssertEqual(Timing.TOO_LATE, late.timing)
        XCTAssertEqual(ShotRelease.OFF_FLOOR_FACTOR, late.factor, accuracy: 0)
    }

    func testTheChanceFallsTheFurtherFromTheTop() {
        let apex = ShotRelease.apexMs(50)
        let early = ShotRelease.judge(apex - 150, 50, 50)
        let earlier = ShotRelease.judge(apex - 250, 50, 50)
        let late = ShotRelease.judge(apex + 150, 50, 50)
        XCTAssertEqual(Timing.EARLY, early.timing)
        XCTAssertEqual(Timing.LATE, late.timing)
        XCTAssertTrue(early.factor < 1 && earlier.factor < early.factor)
        XCTAssertEqual(early.factor, late.factor, accuracy: 0.001)
        XCTAssertTrue(earlier.factor >= ShotRelease.WORST_AIR_FACTOR)
    }

    func testBetterShootersHaveAWiderPerfectWindow() {
        let apex = ShotRelease.apexMs(50)
        XCTAssertEqual(Timing.PERFECT, ShotRelease.judge(heldMs: apex + 80, jumping: 50, shooting: 95).timing)
        XCTAssertEqual(Timing.LATE, ShotRelease.judge(heldMs: apex + 80, jumping: 50, shooting: 20).timing)
    }

    func testChanceIsBaseTimesTimingAndStaysInRange() {
        let perfect = ShotRelease.judge(ShotRelease.apexMs(50), 50, 50)
        XCTAssertEqual(64, ShotRelease.chance(64, perfect))
        XCTAssertEqual(95, ShotRelease.chance(120, perfect))
        let tooEarly = ShotRelease.judge(10, 50, 50)
        XCTAssertEqual(5, ShotRelease.chance(8, tooEarly))
    }

    func testMeterAndBandAreFractionsOfTheJump() {
        XCTAssertEqual(0, ShotRelease.meter01(0, 50), accuracy: 0)
        XCTAssertEqual(1, ShotRelease.meter01(ShotRelease.landMs(50) + 100, 50), accuracy: 0)
        let (start, end) = ShotRelease.perfectBand01(50, 50)
        // Kotlin `apexMs(50).toFloat() / landMs(50)`: the Long divisor is converted to Float.
        let apex01 = Float(ShotRelease.apexMs(50)) / Float(ShotRelease.landMs(50))
        XCTAssertTrue(start < apex01 && apex01 < end)
    }
}

final class AiShotPolicyTests: XCTestCase {
    private let line: Float = 5.7

    func testNeverFromHalfCourtUnlessTheClockIsRunningOut() {
        XCTAssertFalse(AiShotPolicy.maySettleForJumper(distanceM: 8.5, threeLineM: line, threePointRating: 99,
                                                       midRangeRating: 99, open01: 1, clockSecondsLeft: nil))
        XCTAssertFalse(AiShotPolicy.maySettleForJumper(distanceM: 8.5, threeLineM: line, threePointRating: 99,
                                                       midRangeRating: 99, open01: 1, clockSecondsLeft: 10))
        XCTAssertTrue(AiShotPolicy.maySettleForJumper(distanceM: 8.5, threeLineM: line, threePointRating: 40,
                                                      midRangeRating: 40, open01: 0, clockSecondsLeft: 2))
    }

    func testAFreeThreeJustBehindTheLineOnlyForAGoodShooter() {
        let justBehind = line + 1.0
        XCTAssertTrue(AiShotPolicy.maySettleForJumper(justBehind, line, 80, 60, 0.8, nil))
        XCTAssertFalse(AiShotPolicy.maySettleForJumper(justBehind, line, 55, 60, 0.8, nil))
        XCTAssertFalse(AiShotPolicy.maySettleForJumper(justBehind, line, 80, 60, 0.3, nil))
        XCTAssertFalse(AiShotPolicy.maySettleForJumper(line + 1.5, line, 99, 60, 1, nil))
    }

    func testMidRangeNeedsSpaceAndCloseShotsAreAlwaysFine() {
        XCTAssertTrue(AiShotPolicy.maySettleForJumper(4.5, line, 50, 70, 0.7, nil))
        XCTAssertFalse(AiShotPolicy.maySettleForJumper(4.5, line, 50, 70, 0.2, nil))
        XCTAssertTrue(AiShotPolicy.maySettleForJumper(2.0, line, 10, 10, 0, nil))
    }

    func testThreePointsOnlyBeyondThePaintedLine() {
        XCTAssertTrue(AiShotPolicy.isThree(6.0, line))
        XCTAssertFalse(AiShotPolicy.isThree(5.0, line))
    }
}
