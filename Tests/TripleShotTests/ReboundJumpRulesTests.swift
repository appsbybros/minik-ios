import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/ReboundJumpRulesTest.kt (Android 26e145b; new in ae68165,
// 97f5327: three waiting defenders never share a spot): the same cases, numbers and tolerances. JUnit
// `assertEquals(expected, actual, delta)` is XCTAssertEqual with that accuracy; kotlin.math.hypot on Float is khypot;
// `emptyList()` / `listOf(...)` of FloatArray are `[[Float]]`; the Kotlin pairs `a to b` are tuples.

/** Owner's review 2026-12-09, item 7.4: only players who can really reach a rebound jump. */
final class ReboundJumpRulesTests: XCTestCase {
    private let reference = ReboundPhysics.reachFor(1.80)       // a 1.80 m player
    private let referenceLift = PlayerBody.jumpLiftWorldM(70)

    func testAPlayerUnderTheRingWithTheReachJumps() {
        XCTAssertTrue(ReboundJumpRules.mayJumpAtRim(0.8, reference, referenceLift))
        XCTAssertTrue(ReboundJumpRules.mayJumpAtRim(ReboundJumpRules.AT_RIM_RADIUS_M, reference, referenceLift))
    }

    func testNobodyJumpsFromFarAwayWhateverTheReach() {
        // The old rule let a player about 7 m up the court go up; now 1.6 m is the limit, for the tallest too.
        XCTAssertFalse(ReboundJumpRules.mayJumpAtRim(7, reference, referenceLift))
        XCTAssertFalse(ReboundJumpRules.mayJumpAtRim(ReboundJumpRules.AT_RIM_RADIUS_M + 0.05, 3, 1.2))
    }

    func testAShortPlayerWhoCannotReachTheRimStaysDownEvenUnderIt() {
        let shortReach = ReboundPhysics.reachFor(1.28)
        let lowLift = PlayerBody.jumpLiftWorldM(40)
        XCTAssertTrue(shortReach + lowLift < ReboundJumpRules.RIM_M - ReboundJumpRules.BELOW_RIM_SLACK_M)
        XCTAssertFalse(ReboundJumpRules.mayJumpAtRim(0.5, shortReach, lowLift))
    }

    func testCrashersComeOnlyFromCloseEnoughAndOnlyAsManyAsTheTeamSends() {
        XCTAssertTrue(ReboundJumpRules.crashes(0, 1, 3))
        XCTAssertFalse(ReboundJumpRules.crashes(1, 1, 3))                       // the team sends one
        XCTAssertTrue(ReboundJumpRules.crashes(1, 2, 5.5))
        XCTAssertFalse(ReboundJumpRules.crashes(0, 2, 8))                       // near midcourt: too far
    }

    func testTheDefenceSpreadsForTheOutletOnItsOwnSideThenLeaksOut() {
        let first = ReboundJumpRules.waitSpotM(false, -3, 4, 50, 50, "sunset", [])
        XCTAssertEqual(-ReboundJumpRules.OUTLET_LATERAL_M, first[0], accuracy: 0.001)
        XCTAssertEqual(ReboundJumpRules.OUTLET_TOWARD_M, first[1], accuracy: 0.001)
        let second = ReboundJumpRules.waitSpotM(false, -2, 3, 50, 50, "sunset", [first])
        XCTAssertEqual(ReboundJumpRules.LEAK_LATERAL_M, second[0], accuracy: 0.001)      // the other side
        XCTAssertTrue(second[1] > first[1])                                                // further up the court
    }

    func testThreeWaitingDefendersNeverShareASpot() {
        let a = ReboundJumpRules.waitSpotM(false, 3, 9, 50, 50, "sunset", [])
        let b = ReboundJumpRules.waitSpotM(false, 2, 6, 50, 50, "sunset", [a])
        let c = ReboundJumpRules.waitSpotM(false, -1, 5, 50, 50, "sunset", [a, b])
        for (p, q) in [(a, b), (a, c), (b, c)] {
            XCTAssertTrue(ReboundJumpRules.distanceM(p, q) >= TeamOffBallRules.CROWDED_M)
        }
    }

    func testTheOffenceGetsOpenBehindTheLineOrAtAnElbowByItsShooting() {
        let shooter = ReboundJumpRules.waitSpotM(true, 4, 3, 80, 70, "sunset", [])
        let behindLine = TeamCourtMetres.threePointLineM("sunset", shooter[0] / khypot(shooter[0], shooter[1]),
                                                         shooter[1] / khypot(shooter[0], shooter[1]))
        XCTAssertTrue(khypot(shooter[0], shooter[1]) > behindLine)
        let midRange = ReboundJumpRules.waitSpotM(true, 2, 3, 40, 80, "sunset", [])
        let elbow = TeamOffBallRules.spotM(TeamOffBallRules.Spot.ELBOW_RIGHT, "sunset")
        XCTAssertEqual(elbow[0], midRange[0], accuracy: 0.001)
        XCTAssertEqual(elbow[1], midRange[1], accuracy: 0.001)
    }

    func testTheOffenceKeepsAwayFromATeammatesSpot() {
        let taken = TeamOffBallRules.spotM(TeamOffBallRules.Spot.WING_RIGHT, "sunset")
        let spot = ReboundJumpRules.waitSpotM(true, 4.5, 4, 80, 70, "sunset", [taken])
        XCTAssertTrue(ReboundJumpRules.distanceM(spot, taken) >= TeamOffBallRules.CROWDED_M)
    }

    func testAThreeShooterWithinTheMarginStillSpotsUp() {
        XCTAssertTrue(ReboundJumpRules.prefersThree(66, 70))
        XCTAssertFalse(ReboundJumpRules.prefersThree(60, 70))
    }
}
