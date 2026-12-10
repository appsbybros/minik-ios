import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/TeamShotMechanicsTest.kt (Android fea74ed): the same cases,
// numbers and tolerances. Kotlin `x in a..b` on Float/Long is `a <= x && x <= b`; a Kotlin `mapOf(...)` iterated in
// insertion order is an array of (court, metres) pairs; `listOf(...).toSet().size` is `Set(...).count`; a Kotlin
// assertion message is the XCTest message argument.

final class TeamShotMechanicsTest: XCTestCase {

    func testPaintedThreePointLineIsMeasuredInMetresAndWidensTowardTheCorners() {
        let straight = TeamCourtMetres.threePointLineM(courtId: "sunset_pulse", lateralM: 0, towardCourtM: 5)
        let wing = TeamCourtMetres.threePointLineM(courtId: "sunset_pulse", lateralM: 3, towardCourtM: 3)
        let corner = TeamCourtMetres.threePointLineM(courtId: "sunset_pulse", lateralM: 6, towardCourtM: 0.2)
        XCTAssertEqual(4.80, straight, accuracy: 0.02)
        XCTAssertTrue(straight < wing && wing < corner)
        XCTAssertEqual(7.2, corner, accuracy: 0.15)
        // The photographed line is a little tighter on the left side than on the right.
        let leftWing = TeamCourtMetres.threePointLineM(courtId: "sunset_pulse", lateralM: -3, towardCourtM: 3)
        XCTAssertTrue(leftWing < wing && leftWing > straight)
        // Mermaid Lagoon's painted arc reaches a little further out straight on.
        XCTAssertTrue(TeamCourtMetres.threePointLineM(courtId: "sunset_cove", lateralM: 0, towardCourtM: 5) >
                      straight + 0.1)
    }

    func testTheFourMagicalCourtsUseTheirOwnPaintedLineInTeamGames() {
        // Measured from each picture through the team floor (2026-12-02): straight on, on both wings, in the corners.
        let straight: [(String, Float)] = [("skyforge_peaks", 4.72), ("frostline", 4.60), ("rain_break", 4.58),
                                           ("midnight_arena", 4.62)]
        for (court, metres) in straight {
            XCTAssertEqual(metres, TeamCourtMetres.threePointLineM(courtId: court, lateralM: 0, towardCourtM: 5),
                           accuracy: 0.01, court)
            let leftWing = TeamCourtMetres.threePointLineM(courtId: court, lateralM: -3, towardCourtM: 3)
            let rightWing = TeamCourtMetres.threePointLineM(courtId: court, lateralM: 3, towardCourtM: 3)
            let leftCorner = TeamCourtMetres.threePointLineM(courtId: court, lateralM: -6, towardCourtM: 0.2)
            let rightCorner = TeamCourtMetres.threePointLineM(courtId: court, lateralM: 6, towardCourtM: 0.2)
            XCTAssertTrue(metres < leftWing && leftWing < leftCorner, court)
            XCTAssertTrue(metres < rightWing && rightWing < rightCorner, court)
            // Like the other pictures, the painted arc reaches a little further out on the right.
            XCTAssertTrue(rightCorner > leftCorner, court)
            XCTAssertTrue(6.0 <= leftCorner && leftCorner <= 6.4 && 6.5 <= rightCorner && rightCorner <= 6.9, court)
            // Not the default court's table.
            XCTAssertTrue(TeamCourtMetres.threePointLineM(courtId: court, lateralM: 3, towardCourtM: 3) !=
                          TeamCourtMetres.threePointLineM(courtId: "sunset_pulse", lateralM: 3, towardCourtM: 3), court)
            XCTAssertFalse(TeamCourtMetres.isThree(courtId: court, lateralM: 0, towardCourtM: metres - 0.1), court)
            XCTAssertTrue(TeamCourtMetres.isThree(courtId: court, lateralM: 0, towardCourtM: metres + 0.1), court)
        }
    }

    /**
     * Owner 2026-12-03: the 3-point line was about 4 m from the ring. With each painted court laid around the
     * baskets (TeamCourtFloor) it is 4.6-5.1 m straight on and 5.6-7.3 m toward the end line on every team court,
     * and never the same table as another court.
     */
    func testEveryTeamCourtHasItsOwnThreePointLineAroundTheRing() {
        let courts = ["sunset_pulse", "neon_tide", "sunset_cove", "neon_falls", "skyforge_peaks", "frostline",
                      "rain_break", "midnight_arena"]
        for court in courts {
            let straight = TeamCourtMetres.threePointLineM(courtId: court, lateralM: 0, towardCourtM: 5)
            XCTAssertTrue(4.55 <= straight && straight <= 5.1, "\(court) straight \(straight)")
            for side: Float in [-1, 1] {
                let baseline = TeamCourtMetres.threePointLineM(courtId: court, lateralM: side * 6, towardCourtM: 0)
                XCTAssertTrue(5.5 <= baseline && baseline <= 7.35, "\(court) side \(side) \(baseline)")
                XCTAssertTrue(baseline > straight, court)
            }
        }
        let wings = courts.map { TeamCourtMetres.threePointLineM(courtId: $0, lateralM: 3, towardCourtM: 3) }
        XCTAssertEqual(courts.count, Set(wings).count)
    }

    func testThreesAreScoredExactlyBeyondThePaintedLine() {
        XCTAssertFalse(TeamCourtMetres.isThree(courtId: "sunset_pulse", lateralM: 0, towardCourtM: 4.7))
        XCTAssertTrue(TeamCourtMetres.isThree(courtId: "sunset_pulse", lateralM: 0, towardCourtM: 4.9))
        // The old raw source-unit check gave 11.4 m straight on; half court is about 7.7 m.
        XCTAssertTrue(TeamCourtMetres.isThree(courtId: "sunset_pulse", lateralM: 0, towardCourtM: 7.0))
    }

    func testMetresUseDifferentScalesSidewaysAndInDepth() {
        XCTAssertEqual(1, TeamCourtMetres.distance(sourceDx: TeamCourtMetres.sourceX(metresDx: 1), sourceDy: 0),
                       accuracy: 0.0001)
        XCTAssertEqual(1, TeamCourtMetres.distance(sourceDx: 0, sourceDy: TeamCourtMetres.sourceY(metresDz: 1)),
                       accuracy: 0.0001)
        XCTAssertTrue(TeamCourtMetres.sourceX(metresDx: 1) > TeamCourtMetres.sourceY(metresDz: 1) * 2)
    }

    func testStandingShooterJumpsInPlace() {
        let plan = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -5, velXM: 0.3, velZM: 0.2, dunking: 90, contest01: 0)
        XCTAssertEqual(TeamShotPlanner.Finish.JUMP_SHOT, plan.finish)
        XCTAssertEqual(0, khypot(plan.driftXM, plan.driftZM), accuracy: 0.0001)
        XCTAssertFalse(plan.autoRelease)
    }

    func testDrivingAtTheBasketCloseEnoughIsATwoStepLayup() {
        // 3.2 m out, running at 4 m/s straight at the rim, not a dunker.
        let plan = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -3.2, velXM: 0, velZM: -4, dunking: 40, contest01: 0.2)
        XCTAssertEqual(TeamShotPlanner.Finish.LAYUP, plan.finish)
        XCTAssertEqual(2, plan.steps)
        XCTAssertTrue(plan.stepLengthM >= 0.7 && plan.stepLengthM <= 0.9)
        XCTAssertTrue(plan.autoRelease)
        // Never steps past the take-off spot when already close.
        let close = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -2.0, velXM: 0, velZM: -4, dunking: 40, contest01: 0.2)
        XCTAssertEqual(TeamShotPlanner.Finish.LAYUP, close.finish)
        XCTAssertTrue(close.steps.toFloat() * close.stepLengthM <= 2.0 - TeamShotPlanner.LAYUP_RELEASE_FROM_RIM_M)
    }

    func testAFreeGoodDunkerDunksButAContestedOneLaysItUp() {
        let free = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -3, velXM: 0, velZM: -4.5, dunking: 85, contest01: 0.1)
        XCTAssertEqual(TeamShotPlanner.Finish.DUNK, free.finish)
        let contested = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -3, velXM: 0, velZM: -4.5, dunking: 85,
                                               contest01: 0.8)
        XCTAssertEqual(TeamShotPlanner.Finish.LAYUP, contested.finish)
        let weak = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -3, velXM: 0, velZM: -4.5, dunking: 30, contest01: 0.1)
        XCTAssertEqual(TeamShotPlanner.Finish.LAYUP, weak.finish)
    }

    func testMovingAwayIsAFadeawayThatDriftsAwayByItsSpeed() {
        let slow = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -5, velXM: 0, velZM: 1.5, dunking: 50, contest01: 0.5)
        let fast = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -5, velXM: 0, velZM: 4.5, dunking: 50, contest01: 0.5)
        XCTAssertEqual(TeamShotPlanner.Finish.FADEAWAY, fast.finish)
        let slowDrift = khypot(slow.driftXM, slow.driftZM)
        let fastDrift = khypot(fast.driftXM, fast.driftZM)
        XCTAssertTrue(slowDrift >= 0.5 && slowDrift <= 0.9 && fastDrift >= 0.5 && fastDrift <= 0.9)
        XCTAssertTrue(fastDrift > slowDrift)
        // Away from the basket (which is toward -z here).
        XCTAssertTrue(fast.driftZM > 0)
    }

    func testSidewaysMovementDriftsThatWay() {
        let plan = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -5, velXM: 4, velZM: 0, dunking: 50, contest01: 0.5)
        XCTAssertEqual(TeamShotPlanner.Finish.DRIFT, plan.finish)
        let drift = khypot(plan.driftXM, plan.driftZM)
        XCTAssertTrue(drift >= 0.4 && drift <= 0.7)
        XCTAssertTrue(plan.driftXM > 0)
    }

    func testCloseFinishIsAlwaysALayupOrADunk() {
        XCTAssertEqual(TeamShotPlanner.Finish.DUNK,
                       TeamShotPlanner.closeFinish(toHoopXM: 0, toHoopZM: 1.8, dunking: 80, contest01: 0.1).finish)
        XCTAssertEqual(TeamShotPlanner.Finish.LAYUP,
                       TeamShotPlanner.closeFinish(toHoopXM: 0, toHoopZM: 1.8, dunking: 40, contest01: 0.1).finish)
        XCTAssertEqual(0, TeamShotPlanner.closeFinish(toHoopXM: 0, toHoopZM: 1.0, dunking: 40, contest01: 0.1).steps)
    }

    func testBallFlightIsSlowerAndFollowsOneGravity() {
        let close = TeamShotPlanner.flightMs(finish: TeamShotPlanner.Finish.JUMP_SHOT, distanceM: 1)
        let three = TeamShotPlanner.flightMs(finish: TeamShotPlanner.Finish.JUMP_SHOT, distanceM: 6.5)
        XCTAssertTrue(close >= 1000 && close <= 1020)
        XCTAssertTrue(three >= 1300 && three <= 1350)
        let layup = TeamShotPlanner.flightMs(finish: TeamShotPlanner.Finish.LAYUP, distanceM: 1)
        XCTAssertTrue(layup >= 600 && layup <= 800)
        // Apex above the straight line is g·T²/8.
        let t: Float = 1.2
        XCTAssertEqual(9.8 * t * t / 8, TeamShotPlanner.arcLiftM(t01: 0.5, flightMs: 1200), accuracy: 0.001)
        XCTAssertEqual(0, TeamShotPlanner.arcLiftM(t01: 0, flightMs: 1200), accuracy: 0.0001)
        XCTAssertEqual(0, TeamShotPlanner.arcLiftM(t01: 1, flightMs: 1200), accuracy: 0.0001)
    }

    func testJumpsRiseAsHighAsTheirAirTimeAllows() {
        // A 0.56 s jump shot rises about 0.38 m; a 0.70 s one about 0.60 m.
        XCTAssertEqual(0.384, TeamShotPlanner.apexHeightM(airMs: 560), accuracy: 0.002)
        XCTAssertEqual(0.600, TeamShotPlanner.apexHeightM(airMs: 700), accuracy: 0.002)
        XCTAssertEqual(TeamShotPlanner.apexHeightM(airMs: 600), TeamShotPlanner.jumpHeightM(elapsedMs: 300, airMs: 600),
                       accuracy: 0.0001)
        XCTAssertEqual(0, TeamShotPlanner.jumpHeightM(elapsedMs: 600, airMs: 600), accuracy: 0.0001)
        XCTAssertEqual(TeamShotPlanner.jumpHeightM(elapsedMs: 100, airMs: 600),
                       TeamShotPlanner.jumpHeightM(elapsedMs: 500, airMs: 600), accuracy: 0.0001)
        // Round trip.
        XCTAssertEqual(900,
                       TeamShotPlanner.airMsForHeight(heightM: TeamShotPlanner.apexHeightM(airMs: 900)).toFloat(),
                       accuracy: 2)
    }

    func testNoComputerPlayerRunsFasterThanAPersonWithTheSameRatings() {
        for urgency: Float in [0.5, 1, 1.22, 1.35, 2] {
            for boost: Float in [0, 0.10, 0.14, 0.35] {
                XCTAssertTrue(TeamMovementRules.aiScale(travelScale: urgency, boost01: boost) <=
                              TeamMovementRules.humanScale(boost01: boost) + 1e-6)
            }
        }
        XCTAssertEqual(1, TeamMovementRules.aiScale(travelScale: 1.35, boost01: 0), accuracy: 0.0001)
        XCTAssertEqual(0.5, TeamMovementRules.aiScale(travelScale: 0.5, boost01: 0), accuracy: 0.0001)
        // Same metres per second formula as BasketballMovement.step at full speed.
        let dt: Float = 0.04
        let step = BasketballMovement.step(10000, 0, 70, 60, 1, dt)
        XCTAssertEqual(TeamMovementRules.topSpeedMps(speed: 70, agility: 60, scale: 1) * dt,
                       step.x * TeamCourtMetres.METRES_PER_SOURCE_X, accuracy: 0.0005)
    }
}
