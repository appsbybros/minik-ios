import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/TeamPlayRulesTest.kt (Android 69f01a4): the same cases,
// numbers and tolerances. Kotlin `x in a..b` on Float is `a <= x && x <= b`; a Kotlin destructured Pair is a Swift
// tuple.

final class TeamPlayRulesTest: XCTestCase {

    // ---- Steal (6.1) ----

    func testATapFromTooFarRunsToTheBallAndReachesWhenInRange() {
        XCTAssertEqual(TeamStealRules.ChaseStep.RUN, TeamStealRules.chaseStep(4.0, 0))
        XCTAssertEqual(TeamStealRules.ChaseStep.RUN, TeamStealRules.chaseStep(1.6, 1500))
        XCTAssertEqual(TeamStealRules.ChaseStep.REACH, TeamStealRules.chaseStep(TeamStealRules.REACH_M, 1500))
        XCTAssertEqual(TeamStealRules.ChaseStep.REACH, TeamStealRules.chaseStep(1.0, 0))
        // In range always reaches, even at the very end of the run.
        XCTAssertEqual(TeamStealRules.ChaseStep.REACH, TeamStealRules.chaseStep(1.2, TeamStealRules.CHASE_MAX_MS + 10))
        // A handler who keeps running away is not chased forever.
        XCTAssertEqual(TeamStealRules.ChaseStep.GIVE_UP, TeamStealRules.chaseStep(3.0, TeamStealRules.CHASE_MAX_MS))
    }

    func testTheRunToTheBallStepsAroundABodyInTheWay() {
        // Nobody in the way: straight at the handler.
        let (sx, sz) = TeamStealRules.runDirection(0, -4, [])
        XCTAssertEqual(0, sx, accuracy: 0.0001)
        XCTAssertEqual(-1, sz, accuracy: 0.0001)
        // A player 1.5 m ahead, a little to the right of the line: the run bends left, still forward.
        let (bx, bz) = TeamStealRules.runDirection(0, -4, [0.3, -1.5])
        XCTAssertTrue(bx < -0.2)
        XCTAssertTrue(bz < -0.4)
        // Bodies behind the runner or beyond the handler do not matter.
        let (cx, cz) = TeamStealRules.runDirection(0, -4, [0, 1, 0, -5])
        XCTAssertEqual(0, cx, accuracy: 0.0001)
        XCTAssertEqual(-1, cz, accuracy: 0.0001)
    }

    func testTheReachLungesTowardTheBallButNeverIntoTheHandler() {
        XCTAssertEqual(TeamStealRules.LUNGE_M, TeamStealRules.lungeM(1.5), accuracy: 0.0001)
        let tight = TeamStealRules.lungeM(1.0)
        XCTAssertTrue(tight > 0 && tight < TeamStealRules.LUNGE_M)
        XCTAssertTrue(1.0 - tight >= TeamStealRules.BODY_GAP_M)
        XCTAssertEqual(0, TeamStealRules.lungeM(0.88), accuracy: 0.0001)
    }

    // ---- Pass targeting and accuracy (6.2) ----

    func testAPressNearerATeammateThanTheBasketIsAPass() {
        // On the body: always a pass.
        XCTAssertEqual(1, TeamPassRules.passTarget([80, 0], 200, 300))
        // Near teammate 0 (40 dp), basket 300 dp away, own body 150 dp away: pass to 0.
        XCTAssertEqual(0, TeamPassRules.passTarget([40, 90], 150, 300))
        // Nearer the basket than the teammate: not a pass (a shot / finish as before).
        XCTAssertEqual(-1, TeamPassRules.passTarget([60], 150, 50))
        // A press on or around your own player keeps shooting.
        XCTAssertEqual(-1, TeamPassRules.passTarget([60], 0, 400))
        XCTAssertEqual(-1, TeamPassRules.passTarget([60], 30, 400))
        // Far from everybody: not a pass.
        XCTAssertEqual(-1, TeamPassRules.passTarget([TeamPassRules.MAX_TAP_OFFSET_DP + 1], 400, 600))
        // No teammates.
        XCTAssertEqual(-1, TeamPassRules.passTarget([], 100, 100))
    }

    func testTheFurtherThePressFromTheTeammateTheMoreTheBallGoesOffLine() {
        XCTAssertEqual(0, TeamPassRules.aimErrorM(0), accuracy: 0.0001)
        XCTAssertEqual(0, TeamPassRules.aimErrorM(TeamPassRules.CLEAN_TAP_DP), accuracy: 0.0001)
        let near = TeamPassRules.aimErrorM(40)
        let far = TeamPassRules.aimErrorM(100)
        XCTAssertTrue(near > 0.4 && near < 0.8)
        XCTAssertTrue(far > 1.7 && far < 2.2)
        XCTAssertEqual(TeamPassRules.MAX_AIM_ERROR_M, TeamPassRules.aimErrorM(10_000), accuracy: 0.0001)
    }

    func testAComputerPassersQualityStandsInForTheTap() {
        let good: Float = 0.88
        let weak: Float = 0.62
        // The same luck: the weaker passer "presses" further from the receiver.
        for r: Float in [0.2, 0.5, 0.9, 1] {
            XCTAssertTrue(TeamPassRules.botTapOffsetDp(good, r) < TeamPassRules.botTapOffsetDp(weak, r))
        }
        // A good passer's worst pass is still close; a weak passer's worst one is clearly off line.
        XCTAssertTrue(TeamPassRules.aimErrorM(TeamPassRules.botTapOffsetDp(good, 1)) < 0.8)
        XCTAssertTrue(TeamPassRules.aimErrorM(TeamPassRules.botTapOffsetDp(weak, 1)) > 1.2)
        XCTAssertEqual(0, TeamPassRules.botTapOffsetDp(weak, 0), accuracy: 0.0001)
    }

    func testACleanPassIsHeldAndAWideOneIsNot() {
        XCTAssertEqual(0.99, TeamPassRules.catchChance(0.1, 0.8), accuracy: 0.0001)
        let stretch = TeamPassRules.catchChance(0.7, 0.8)
        XCTAssertTrue(stretch >= 0.4 && stretch <= 0.95)
        XCTAssertEqual(0, TeamPassRules.catchChance(TeamPassRules.catchReachM(0.8) + 0.01, 0.8), accuracy: 0.0001)
        // Better hands reach further.
        XCTAssertTrue(TeamPassRules.catchReachM(0.9) > TeamPassRules.catchReachM(0.5))
    }

    func testASloppyPassIsEasierToStealAndAFarDefenderCannot() {
        let clean = TeamPassRules.interceptionChance(0.8, 0.3, 0, 0.85, 1)
        let sloppy = TeamPassRules.interceptionChance(0.8, 0.3, 1.5, 0.85, 1)
        XCTAssertTrue(clean < 0.12)
        XCTAssertTrue(sloppy > clean * 2)
        XCTAssertEqual(0, TeamPassRules.interceptionChance(0.9, TeamPassRules.INTERCEPT_REACH_M, 2, 0.5, 1),
                       accuracy: 0.0001)
        // An easier computer defense intercepts less.
        XCTAssertTrue(TeamPassRules.interceptionChance(0.8, 0.3, 1, 0.85, 0.6) <
                      TeamPassRules.interceptionChance(0.8, 0.3, 1, 0.85, 1))
        // Lane distance: beside the middle of the path, and past its end.
        XCTAssertEqual(1, TeamPassRules.laneDistanceM(1, -3, 0, -6), accuracy: 0.0001)
        XCTAssertEqual(2, TeamPassRules.laneDistanceM(0, -8, 0, -6), accuracy: 0.0001)
    }

    // ---- The passing picture (6.4) ----

    func testInTheOwnHalfThePasserAlwaysLooksAtThePass() {
        // Running right (+x), passing left: in the back court the passer turns left.
        XCTAssertEqual(PassLookRules.Look.LEFT,
                       PassLookRules.look(passDx: -200, passDy: 10, runVxMps: 4, runVzMps: 0, inOwnBackHalf: true))
        XCTAssertEqual(PassLookRules.Look.RIGHT,
                       PassLookRules.look(passDx: 200, passDy: 10, runVxMps: -4, runVzMps: 0, inOwnBackHalf: true))
        // A pass up the court faces away from the camera, down the court toward it.
        XCTAssertEqual(PassLookRules.Look.AWAY_FROM_CAMERA,
                       PassLookRules.look(passDx: 20, passDy: -200, runVxMps: 4, runVzMps: 0, inOwnBackHalf: true))
        XCTAssertEqual(PassLookRules.Look.TOWARD_CAMERA,
                       PassLookRules.look(passDx: 20, passDy: 200, runVxMps: 4, runVzMps: 0, inOwnBackHalf: true))
    }

    func testInTheFrontCourtAPassAgainstTheRunIsANoLookFake() {
        // Going left and passing left: looks left.
        XCTAssertEqual(PassLookRules.Look.LEFT,
                       PassLookRules.look(passDx: -200, passDy: 10, runVxMps: -4, runVzMps: 0, inOwnBackHalf: false))
        // Going right and passing left: keeps looking right (the fake).
        XCTAssertEqual(PassLookRules.Look.RIGHT,
                       PassLookRules.look(passDx: -200, passDy: 10, runVxMps: 4, runVzMps: 0, inOwnBackHalf: false))
        XCTAssertEqual(PassLookRules.Look.LEFT,
                       PassLookRules.look(passDx: 200, passDy: 10, runVxMps: -4, runVzMps: 0, inOwnBackHalf: false))
        // Standing still (or only walking): looks at the pass.
        XCTAssertEqual(PassLookRules.Look.LEFT,
                       PassLookRules.look(passDx: -200, passDy: 10, runVxMps: 0.5, runVzMps: 0, inOwnBackHalf: false))
        // Running at the basket (not sideways): looks at the pass.
        XCTAssertEqual(PassLookRules.Look.LEFT,
                       PassLookRules.look(passDx: -200, passDy: 10, runVxMps: 1.3, runVzMps: -4, inOwnBackHalf: false))
        // A pass straight up the court while running sideways: looks up the court.
        XCTAssertEqual(PassLookRules.Look.AWAY_FROM_CAMERA,
                       PassLookRules.look(passDx: -30, passDy: -200, runVxMps: 4, runVzMps: 0, inOwnBackHalf: false))
    }

    // ---- Dunks (6.5) ----

    func testADefenderTrailingBehindHardlyBothersADunk() {
        // Same 1.2 m gap: in front of the dunker (closer to the rim) versus beaten and trailing.
        let ahead = TeamDunkRules.rimContest01(gapM: 1.2, defenderToRimM: 1.0, attackerToRimM: 2.0, defense: 80)
        let trailing = TeamDunkRules.rimContest01(gapM: 1.2, defenderToRimM: 3.0, attackerToRimM: 2.0, defense: 80)
        XCTAssertTrue(!TeamDunkRules.isFree(ahead))
        XCTAssertTrue(TeamDunkRules.isFree(trailing))
        // Nobody within about 3.4 m: completely free.
        XCTAssertEqual(0, TeamDunkRules.rimContest01(3.5, 1, 2, 99), accuracy: 0.0001)
    }

    func testAFreePlayerRunningToTheRimVeryCloseGoesUpForADunk() {
        let good = TeamDunkRules.ability(dunking: 88, jumping: 92)
        XCTAssertTrue(TeamDunkRules.goesUpForDunk(distanceM: 2.4, towardCos: 0.9, speedMps: 3, ability: good,
                                                  rimContest01: 0.2))
        // A jog counts as running to the rim.
        XCTAssertTrue(TeamDunkRules.goesUpForDunk(2.4, 0.9, 1.3, good, 0.2))
        // Not running to it, a little out: no.
        XCTAssertTrue(!TeamDunkRules.goesUpForDunk(2.4, 0.1, 3, good, 0.2))
        // Right under it: yes, even standing.
        XCTAssertTrue(TeamDunkRules.goesUpForDunk(1.2, 0, 0, good, 0.2))
        // Guarded at the rim or too far: layup / something else.
        XCTAssertTrue(!TeamDunkRules.goesUpForDunk(2.0, 0.9, 3, good, 0.7))
        XCTAssertTrue(!TeamDunkRules.goesUpForDunk(3.2, 0.9, 3, good, 0.1))
        // Not a dunker (BOB: dunking 45, jumping 62).
        XCTAssertTrue(!TeamDunkRules.goesUpForDunk(1.0, 0.9, 3, TeamDunkRules.ability(45, 62), 0.1))
        // A big jumper with a modest dunk rating can (Buddy 23: dunking 60, jumping 98).
        XCTAssertTrue(TeamDunkRules.ability(60, 98) >= TeamDunkRules.MIN_ABILITY)
        XCTAssertTrue(TeamDunkRules.standingDunk(1.4, good, 0.3))
        XCTAssertTrue(!TeamDunkRules.standingDunk(2.0, good, 0.3))
    }

    func testTheShotPlannerDunksOnAJogAndLaysUpWhenGuarded() {
        // Before: under 2 m/s toward the rim was always a layup.
        let jog = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -2.5, velXM: 0, velZM: -1.5, dunking: 88,
                                         contest01: 0.2, jumping: 92)
        XCTAssertEqual(TeamShotPlanner.Finish.DUNK, jog.finish)
        let guarded = TeamShotPlanner.choose(toHoopXM: 0, toHoopZM: -2.5, velXM: 0, velZM: -4, dunking: 88,
                                             contest01: 0.7, jumping: 92)
        XCTAssertEqual(TeamShotPlanner.Finish.LAYUP, guarded.finish)
        let buddy = TeamShotPlanner.closeFinish(toHoopXM: 0, toHoopZM: -1.8, dunking: 60, contest01: 0.2, jumping: 98)
        XCTAssertEqual(TeamShotPlanner.Finish.DUNK, buddy.finish)
    }

    // ---- Alley-oop (6.6) ----

    func testAboutOneCutInThreeGoesUpForTheirTeammatesAndFewerForTheComputer() {
        XCTAssertEqual(0.34, AlleyOopRules.attemptChance(personsTeam: true, practiceFocus: false), accuracy: 0.0001)
        XCTAssertTrue(AlleyOopRules.attemptChance(false, false) < AlleyOopRules.attemptChance(true, false))
        XCTAssertEqual(1, AlleyOopRules.attemptChance(personsTeam: true, practiceFocus: true), accuracy: 0.0001)
    }

    func testALobOnTimeIsCaughtAndALateOrEarlyOneMisses() {
        let passing: Float = 0.88
        let catcher = AlleyOopRules.catcherSkill01(ballHandling: 88, jumping: 92, dunking: 88)
        let onTime = AlleyOopRules.catchChance(0, 0, passing, catcher)
        XCTAssertTrue(onTime > 0.85)
        // The window is fair, not frame-perfect: 200 ms off is still a sure timing.
        XCTAssertEqual(onTime, AlleyOopRules.catchChance(200, 0, passing, catcher), accuracy: 0.0001)
        XCTAssertEqual(onTime, AlleyOopRules.catchChance(-200, 0, passing, catcher), accuracy: 0.0001)
        // Near the edge it gets harder; past it the hands are not there.
        let edge = AlleyOopRules.catchChance(450, 0, passing, catcher)
        XCTAssertTrue(edge >= 0.2 && edge <= 0.5)
        XCTAssertEqual(0, AlleyOopRules.catchChance(AlleyOopRules.LATE_LIMIT_MS + 1, 0, passing, catcher),
                       accuracy: 0.0001)
        XCTAssertEqual(0, AlleyOopRules.catchChance(-(AlleyOopRules.LATE_LIMIT_MS + 1), 0, passing, catcher),
                       accuracy: 0.0001)
        // Off line: harder, and too far it cannot be reached.
        XCTAssertTrue(AlleyOopRules.catchChance(0, 0.6, passing, catcher) < onTime)
        XCTAssertEqual(0, AlleyOopRules.catchChance(0, AlleyOopRules.MAX_AIM_ERROR_M + 0.1, passing, catcher),
                       accuracy: 0.0001)
        // Better passers and catchers make it more often.
        XCTAssertTrue(AlleyOopRules.catchChance(0, 0, 0.6, 0.6) < onTime)
    }

    func testTheWindowIsAroundTheTopOfTheJump() {
        // Thrown 900 ms before the top with a 900 ms flight: exactly on time.
        XCTAssertEqual(0, AlleyOopRules.timingErrorMs(now: 1_000, flightMs: 900, apexAt: 1_900))
        XCTAssertTrue(AlleyOopRules.windowOpen(AlleyOopRules.timingErrorMs(1_300, 900, 1_900)))
        XCTAssertTrue(!AlleyOopRules.windowOpen(AlleyOopRules.timingErrorMs(1_600, 900, 1_900)))
        // A lob is slower for a longer distance, within human limits.
        XCTAssertTrue(AlleyOopRules.lobFlightMs(8) > AlleyOopRules.lobFlightMs(3))
        XCTAssertEqual(AlleyOopRules.MIN_FLIGHT_MS, AlleyOopRules.lobFlightMs(0))
        XCTAssertEqual(AlleyOopRules.MAX_FLIGHT_MS, AlleyOopRules.lobFlightMs(40))
    }

    func testTheFinishAndTheComputersTimingDependOnRatings() {
        let star = AlleyOopRules.finishPercent(dunking: 94, jumping: 93, rimContest01: 0)
        let weak = AlleyOopRules.finishPercent(dunking: 60, jumping: 70, rimContest01: 0)
        XCTAssertTrue(star > weak)
        XCTAssertTrue(AlleyOopRules.finishPercent(94, 93, 0.8) < star)
        XCTAssertTrue(star <= 97)
        // A good passer's timing spread is small, a weak one's wide.
        XCTAssertTrue(abs(AlleyOopRules.botTimingErrorMs(0.9, 1)) < AlleyOopRules.GOOD_WINDOW_MS)
        XCTAssertTrue(abs(AlleyOopRules.botTimingErrorMs(0.5, 1)) > AlleyOopRules.GOOD_WINDOW_MS)
        XCTAssertTrue(AlleyOopRules.botLobChance(0.9) > AlleyOopRules.botLobChance(0.5))
        // Caught in the air: close to the rim it is the alley-oop dunk.
        XCTAssertTrue(AlleyOopRules.airThrowIsAlleyOop(0.6))
        XCTAssertTrue(!AlleyOopRules.airThrowIsAlleyOop(2.5))
    }

    func testStealOddsAreTheSameRatingRuleAsBefore() {
        // Old formula: ((stealing*0.48 + agility*0.25) - (handling*0.48 + handlerAgility*0.12) + 30) / 100, 8%..58%.
        let chance = TeamStealRules.humanStealChance(stealing: 86, agility: 90, handlerBallHandling: 88,
                                                     handlerAgility: 91)
        let steal: Float = 86 * 0.48 + 90 * 0.25
        let protect: Float = 88 * 0.48 + 91 * 0.12
        let expected: Float = (steal - protect + 30) / 100
        XCTAssertEqual(expected, chance, accuracy: 0.0001)
        XCTAssertEqual(0.58, TeamStealRules.humanStealChance(100, 100, 0, 0), accuracy: 0.0001)
        XCTAssertEqual(0.08, TeamStealRules.humanStealChance(0, 0, 100, 100), accuracy: 0.0001)
    }
}
