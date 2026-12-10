import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/TeamOffBallRulesTest.kt (Android 111205e; d01feaf: the guard's
// size is BasketballRatings.sizeRating; a268ead: one 3v3 decision in four cannot screen): the same cases,
// numbers and tolerances. Kotlin `Random(seed)` is `KotlinRandom(seed: Int)` (bit-exact XorWow) and every draw is
// made in the Kotlin order (the player, the guard, then the pressure / screen draws, then the choice); `x in a..b` on
// Float/Long is `a <= x && x <= b`; `Move.values()` is `Move.allCases`; `FloatArray.sum()` is a Float
// `reduce(0, +)` in index order; kotlin.math.hypot on Float is khypot; `Long * Float` converts the Long first. The
// Kotlin instance property `averageGuard` is a static here because a Swift default argument (the helper `share`)
// cannot read an instance property. A Kotlin call that mixes positional and named arguments uses the fully labelled
// Swift form.

final class TeamOffBallRulesTest: XCTestCase {

    private static let averageGuardValue = TeamOffBallRules.Guard(height: 75, agility: 80)

    private func ratings(_ id: String) -> BasketballRatings { return TripleShotCharacterRoster.find(id: id)!.ratings }
    // 3pt 88, inside 82
    private var shooter: BasketballRatings { return ratings(TripleShotCharacterRoster.ID_ACE_23) }
    // inside 92, 3pt 58, height 89
    private var insidePlayer: BasketballRatings { return ratings(TripleShotCharacterRoster.ID_UNICORN_32) }
    private var averageGuard: TeamOffBallRules.Guard { return TeamOffBallRulesTest.averageGuardValue }

    private func share(_ r: BasketballRatings, _ move: TeamOffBallRules.Move,
                       _ g: TeamOffBallRules.Guard? = TeamOffBallRulesTest.averageGuardValue,
                       _ canScreen: Bool = true, _ pressured: Bool = false) -> Float {
        return TeamOffBallRules.shares(r, g, canScreen, pressured)[move.ordinal]
    }

    func testEveryCharacterScreensThirtyToFortyPercentAndDriftsTenToFifteen() {
        for profile in TripleShotCharacterRoster.all {
            for pressured in [false, true] {
                let s = TeamOffBallRules.shares(r: profile.ratings, guard: averageGuard, canScreen: true,
                                                handlerPressured: pressured)
                XCTAssertEqual(1, s.reduce(0, +), accuracy: 0.0001, profile.id)
                let screen = s[TeamOffBallRules.Move.SCREEN.ordinal]
                XCTAssertTrue(0.30 <= screen && screen <= 0.40, profile.id)
                let drift = s[TeamOffBallRules.Move.DRIFT.ordinal]
                XCTAssertTrue(0.10 <= drift && drift <= 0.15, profile.id)
                for m in TeamOffBallRules.Move.allCases { XCTAssertTrue(s[m.ordinal] >= 0, "\(profile.id) \(m)") }
            }
        }
    }

    func testOverManyDecisionsTheMixIsScreensAThirdAndLittleDrifting() {
        let random = KotlinRandom(seed: 20261202 as Int)
        var counts = [Int](repeating: 0, count: TeamOffBallRules.Move.allCases.count)
        let roster = TripleShotCharacterRoster.all
        let n = 20000
        for _ in 0..<n {
            let r = roster[random.nextInt(roster.count)].ratings
            let guardRatings = roster[random.nextInt(roster.count)].ratings
            let g = TeamOffBallRules.Guard(guardRatings.sizeRating, guardRatings.agility)
            let s = TeamOffBallRules.shares(r: r, guard: g, canScreen: true, handlerPressured: random.nextBoolean())
            counts[TeamOffBallRules.choose(s, random.nextFloat()).ordinal] += 1
        }
        let screen = Float(counts[TeamOffBallRules.Move.SCREEN.ordinal]) / Float(n)
        let drift = Float(counts[TeamOffBallRules.Move.DRIFT.ordinal]) / Float(n)
        XCTAssertTrue(0.30 <= screen && screen <= 0.40, "screen=\(screen)")
        XCTAssertTrue(0.10 <= drift && drift <= 0.15, "drift=\(drift)")
        // Every way of getting free is really used.
        let ways: [TeamOffBallRules.Move] = [.V_CUT, .SPOT_UP, .ELBOW, .POST_UP]
        for m in ways {
            XCTAssertTrue(Float(counts[m.ordinal]) > Float(n) * 0.05, "\(m)=\(counts[m.ordinal])")
        }
    }

    func testInThreeOnThreeTheScreensKeepTheirShareAlthoughSomeDecisionsCannotScreen() {
        // About one 3v3 decision in four cannot screen: the other teammate is on his way to a screen or still in one.
        let random = KotlinRandom(seed: 1202 as Int)
        let roster = TripleShotCharacterRoster.all
        var screens = 0
        var drifts = 0
        let n = 20000
        for _ in 0..<n {
            let r = roster[random.nextInt(roster.count)].ratings
            let canScreen = random.nextFloat() >= 0.25
            let pressured = random.nextFloat() < 0.8
            let s = TeamOffBallRules.shares(r: r, guard: averageGuard, canScreen: canScreen,
                                            handlerPressured: pressured, threeOnThree: true)
            switch TeamOffBallRules.choose(s, random.nextFloat()) {
            case .SCREEN: screens += 1
            case .DRIFT: drifts += 1
            default: break
            }
        }
        let screenShare = Float(screens) / Float(n)
        let driftShare = Float(drifts) / Float(n)
        XCTAssertTrue(0.30 <= screenShare && screenShare <= 0.40, "screen=\(screenShare)")
        XCTAssertTrue(0.10 <= driftShare && driftShare <= 0.15, "drift=\(driftShare)")
        // A single 3v3 decision that can screen still leaves most of the time to getting free.
        let one = TeamOffBallRules.shares(r: shooter, guard: averageGuard, canScreen: true, handlerPressured: true,
                                          threeOnThree: true)
        XCTAssertTrue(one[TeamOffBallRules.Move.SCREEN.ordinal] < 0.5)
    }

    func testASharpShooterSpotsUpForThreeFarMoreThanAnInsidePlayer() {
        XCTAssertTrue(share(shooter, .SPOT_UP) > 4 * share(insidePlayer, .SPOT_UP))
        XCTAssertTrue(share(shooter, .SPOT_UP) >= 0.12)
    }

    func testAnInsidePlayerPostsUpFarMoreThanAShooter() {
        XCTAssertTrue(share(insidePlayer, .POST_UP) > 4 * share(shooter, .POST_UP))
        XCTAssertTrue(share(insidePlayer, .POST_UP) >= 0.30)
    }

    func testAPlayerTallerThanHisGuardPostsUpMore() {
        let r = ratings(TripleShotCharacterRoster.ID_NOVA) // 1.78 m: size 73
        let shortGuard = TeamOffBallRules.Guard(height: 38, agility: 99)
        let tallGuard = TeamOffBallRules.Guard(height: 89, agility: 57)
        XCTAssertTrue(share(r, .POST_UP, shortGuard) > share(r, .POST_UP, tallGuard) + 0.05)
    }

    func testAMidRangeShooterGoesToTheElbowMoreThanAnInsidePlayer() {
        let r = BasketballRatings(inside: 60, midRange: 92, threePoint: 62, speed: 70, strength: 55, heightM: 1.68,
                                  blocking: 40, stealing: 50, ballHandling: 70, agility: 65, offense: 75)
        XCTAssertTrue(share(r, .ELBOW) > 2 * share(insidePlayer, .ELBOW))
        XCTAssertTrue(share(r, .ELBOW) > share(r, .SPOT_UP))
    }

    func testAPlayerQuickerThanHisGuardVCutsMore() {
        let r = ratings(TripleShotCharacterRoster.ID_BUDDY_23) // agility 99
        let slowGuard = TeamOffBallRules.Guard(height: 85, agility: 50)
        let quickGuard = TeamOffBallRules.Guard(height: 85, agility: 97)
        XCTAssertTrue(share(r, .V_CUT, slowGuard) > share(r, .V_CUT, quickGuard))
        XCTAssertTrue(share(r, .V_CUT, slowGuard) > share(insidePlayer, .V_CUT, slowGuard) * 4)
    }

    func testNoScreenWhenNoneIsPossibleAndTheDriftStaysSmall() {
        let s = TeamOffBallRules.shares(r: shooter, guard: averageGuard, canScreen: false, handlerPressured: true)
        XCTAssertEqual(0, s[TeamOffBallRules.Move.SCREEN.ordinal], accuracy: 0)
        XCTAssertEqual(TeamOffBallRules.DRIFT_SHARE, s[TeamOffBallRules.Move.DRIFT.ordinal], accuracy: 0.0001)
        XCTAssertEqual(1, s.reduce(0, +), accuracy: 0.0001)
    }

    func testATeammateNeverDoublesADriftOrThePost() {
        let s = TeamOffBallRules.shares(r: insidePlayer, guard: averageGuard, canScreen: true, handlerPressured: false,
                                        excluded: [.DRIFT, .POST_UP])
        XCTAssertEqual(0, s[TeamOffBallRules.Move.DRIFT.ordinal], accuracy: 0)
        XCTAssertEqual(0, s[TeamOffBallRules.Move.POST_UP.ordinal], accuracy: 0)
        XCTAssertEqual(TeamOffBallRules.SCREEN_SHARE, s[TeamOffBallRules.Move.SCREEN.ordinal], accuracy: 0.0001)
        XCTAssertEqual(1, s.reduce(0, +), accuracy: 0.0001)
        for i in 0..<200 {
            XCTAssertNotEqual(TeamOffBallRules.Move.DRIFT, TeamOffBallRules.choose(s, Float(i) / 200))
        }
    }

    func testChooseWalksTheShares() {
        var s = [Float](repeating: 0, count: TeamOffBallRules.Move.allCases.count)
        s[TeamOffBallRules.Move.SCREEN.ordinal] = 0.4
        s[TeamOffBallRules.Move.ELBOW.ordinal] = 0.6
        XCTAssertEqual(TeamOffBallRules.Move.SCREEN, TeamOffBallRules.choose(s, 0))
        XCTAssertEqual(TeamOffBallRules.Move.SCREEN, TeamOffBallRules.choose(s, 0.39))
        XCTAssertEqual(TeamOffBallRules.Move.ELBOW, TeamOffBallRules.choose(s, 0.41))
        XCTAssertEqual(TeamOffBallRules.Move.ELBOW, TeamOffBallRules.choose(s, 1))
    }

    func testTheSpotsAreWhereTheirShotsAre() {
        for court in ["sunset_pulse", "sunset_cove"] {
            for spot in TeamOffBallRules.Spot.allCases {
                let p = TeamOffBallRules.spotM(spot, court)
                let dist = khypot(p[0], p[1])
                let line = TeamCourtMetres.threePointLineM(court, p[0], p[1])
                switch spot {
                case .CORNER_LEFT, .CORNER_RIGHT, .WING_LEFT, .WING_RIGHT, .TOP:
                    XCTAssertTrue(AiShotPolicy.isThree(dist, line), "\(court) \(spot) behind the line")
                    // A free three from there is allowed (no further out than the policy's limit).
                    XCTAssertTrue(dist <= line + AiShotPolicy.MAX_BEYOND_LINE_M, "\(court) \(spot)")
                case .ELBOW_LEFT, .ELBOW_RIGHT:
                    XCTAssertTrue(dist > TeamCourtMetres.INSIDE_RANGE_M && dist < line, "\(court) \(spot) mid-range")
                case .POST_LEFT, .POST_RIGHT:
                    XCTAssertTrue(dist < TeamCourtMetres.INSIDE_RANGE_M, "\(court) \(spot)")
                }
                // On the floor: the team court's playable width is about 7.35 m each side of the basket.
                XCTAssertTrue(abs(p[0]) < 7.2, "\(court) \(spot) lateral \(p[0])")
                XCTAssertTrue(p[1] > 0 && p[1] < 6.5, "\(court) \(spot) depth \(p[1])")
                // Left spots are on the left.
                if spot.angleDeg < 0 { XCTAssertTrue(p[0] < 0) }
                if spot.angleDeg > 0 { XCTAssertTrue(p[0] > 0) }
            }
        }
    }

    func testTwoTeammatesDoNotPickTheSameSpot() {
        let court = "sunset_pulse"
        let taken = TeamOffBallRules.spotM(TeamOffBallRules.Spot.CORNER_RIGHT, court)
        // A player standing right next to the right corner still goes elsewhere when a teammate is going there.
        let picked = TeamOffBallRules.pickSpot(candidates: TeamOffBallRules.spotsFor(TeamOffBallRules.Move.SPOT_UP),
                                               courtId: court, fromLat: taken[0] - 0.5, fromToward: taken[1],
                                               avoid: [taken])
        XCTAssertNotEqual(TeamOffBallRules.Spot.CORNER_RIGHT, picked)
        // With nobody around, the nearest spot wins.
        let alone = TeamOffBallRules.pickSpot(candidates: TeamOffBallRules.spotsFor(TeamOffBallRules.Move.SPOT_UP),
                                              courtId: court, fromLat: taken[0] - 0.5, fromToward: taken[1],
                                              avoid: [])
        XCTAssertEqual(TeamOffBallRules.Spot.CORNER_RIGHT, alone)
    }

    func testAVCutDipsTowardTheBasketThenPopsOutTheOtherWay() {
        let turn = TeamOffBallRules.vCutTurn(fromLat: 3, fromToward: 4, reverse: false) // 5 m out
        XCTAssertEqual(5 - TeamOffBallRules.DIP_M, khypot(turn[0], turn[1]), accuracy: 0.01)
        // Same direction from the basket: straight in.
        XCTAssertEqual(0.6, turn[0] / khypot(turn[0], turn[1]), accuracy: 0.01)
        // Never into the paint under the basket.
        let close = TeamOffBallRules.vCutTurn(fromLat: 0, fromToward: 2.5, reverse: false)
        XCTAssertEqual(TeamOffBallRules.DIP_MIN_FROM_RIM_M, khypot(close[0], close[1]), accuracy: 0.01)
        // The reverse steps out first.
        let out = TeamOffBallRules.vCutTurn(fromLat: 3, fromToward: 4, reverse: true)
        XCTAssertTrue(khypot(out[0], out[1]) > 5.5)
        // From the left wing the pop goes to the other side of the floor.
        let court = "sunset_pulse"
        let start = TeamOffBallRules.spotM(TeamOffBallRules.Spot.WING_LEFT, court)
        let dip = TeamOffBallRules.vCutTurn(fromLat: start[0], fromToward: start[1], reverse: false)
        let pop = TeamOffBallRules.pickSpot(candidates: TeamOffBallRules.spotsFor(TeamOffBallRules.Move.V_CUT),
                                            courtId: court, fromLat: dip[0], fromToward: dip[1], avoid: [],
                                            awayFromLat: start[0], awayFromToward: start[1])
        XCTAssertNotEqual(TeamOffBallRules.Spot.WING_LEFT, pop)
    }

    func testAQuickCutterLosesASlowGuardForLonger() {
        let quick = TeamOffBallRules.vCutLagMs(agility: 99, offense: 90, guardAgility: 50, guardDefense: 60,
                                               random01: 0.5)
        let slow = TeamOffBallRules.vCutLagMs(agility: 57, offense: 74, guardAgility: 97, guardDefense: 90,
                                              random01: 0.5)
        XCTAssertTrue(quick > slow + 200)
        XCTAssertTrue(slow >= 150 && quick <= 750)
    }

    func testAGuardRecoversSoonerOnABackdoorCut() {
        let vCut = TeamOffBallRules.vCutLagMs(agility: 95, offense: 90, guardAgility: 60, guardDefense: 60,
                                              random01: 0.5)
        let backdoor = TeamOffBallRules.vCutLagMs(agility: 95, offense: 90, guardAgility: 60, guardDefense: 60,
                                                  random01: 0.5, backdoor: true)
        XCTAssertTrue(backdoor < vCut)
        XCTAssertEqual((vCut.toFloat() * TeamOffBallRules.BACKDOOR_LAG_SCALE).toLong(), backdoor)
    }

    func testAPostUpIsACutToTheBasketOnlyWhenTheGuardDoesNotDenyIt() {
        // Guard on the player's hip and between him and the rim: denied.
        XCTAssertTrue(!TeamOffBallRules.postCutOpen(guardGapM: 0.9, guardToRimM: 2.0, playerToRimM: 3.0))
        // A step away, or behind him: open.
        XCTAssertTrue(TeamOffBallRules.postCutOpen(guardGapM: 1.5, guardToRimM: 2.0, playerToRimM: 3.0))
        XCTAssertTrue(TeamOffBallRules.postCutOpen(guardGapM: 0.9, guardToRimM: 3.2, playerToRimM: 3.0))
    }

    func testARimFinishOnTheCatchNeedsAFreeLane() {
        XCTAssertEqual(TeamOffBallRules.CatchShot.RIM,
                       TeamOffBallRules.catchShot(move: .POST_UP, distM: 1.8, lineM: 4.6, open01: 0.2, r: insidePlayer,
                                                  clockSecondsLeft: 12, rimFree: true))
        XCTAssertEqual(TeamOffBallRules.CatchShot.NONE,
                       TeamOffBallRules.catchShot(move: .POST_UP, distM: 1.8, lineM: 4.6, open01: 0.2, r: insidePlayer,
                                                  clockSecondsLeft: 12, rimFree: false))
        XCTAssertEqual(TeamOffBallRules.CatchShot.NONE,
                       TeamOffBallRules.catchShot(move: .V_CUT, distM: 2.0, lineM: 4.6, open01: 0.9, r: shooter,
                                                  clockSecondsLeft: 12, rimFree: false))
    }

    func testAComputerCutterStaysGuardableByThePersonsTeam() {
        for r: Float in [0, 0.5, 1] {
            let full = TeamOffBallRules.vCutLagMs(agility: 99, offense: 93, guardAgility: 50, guardDefense: 40,
                                                  random01: r)
            let vsPerson = TeamOffBallRules.vCutLagMs(agility: 99, offense: 93, guardAgility: 50, guardDefense: 40,
                                                      random01: r, guardOnPersonsTeam: true)
            XCTAssertTrue(vsPerson <= TeamOffBallRules.PERSONS_TEAM_MAX_LAG_MS)
            XCTAssertTrue(vsPerson <= full / 2 + 1)
        }
    }

    func testTheCatchShotFitsWhereThePlayerWent() {
        let r = shooter
        // Corner three, open: shoot it.
        XCTAssertEqual(TeamOffBallRules.CatchShot.THREE,
                       TeamOffBallRules.catchShot(move: .SPOT_UP, distM: 6.8, lineM: 6.4, open01: 0.9, r: r,
                                                  clockSecondsLeft: 12))
        // Covered in the corner: play on.
        XCTAssertEqual(TeamOffBallRules.CatchShot.NONE,
                       TeamOffBallRules.catchShot(move: .SPOT_UP, distM: 6.8, lineM: 6.4, open01: 0.3, r: r,
                                                  clockSecondsLeft: 12))
        // A poor three-point shooter does not settle for it.
        XCTAssertEqual(TeamOffBallRules.CatchShot.NONE,
                       TeamOffBallRules.catchShot(move: .SPOT_UP, distM: 6.8, lineM: 6.4, open01: 0.9, r: insidePlayer,
                                                  clockSecondsLeft: 12))
        // Elbow, open: the mid-range jumper; contested: the fadeaway for a good mid-range shooter.
        XCTAssertEqual(TeamOffBallRules.CatchShot.JUMPER,
                       TeamOffBallRules.catchShot(move: .ELBOW, distM: 3.3, lineM: 4.4, open01: 0.8, r: r,
                                                  clockSecondsLeft: 12))
        XCTAssertEqual(TeamOffBallRules.CatchShot.FADEAWAY,
                       TeamOffBallRules.catchShot(move: .ELBOW, distM: 3.3, lineM: 4.4, open01: 0.4, r: r,
                                                  clockSecondsLeft: 12))
        XCTAssertEqual(TeamOffBallRules.CatchShot.NONE,
                       TeamOffBallRules.catchShot(move: .ELBOW, distM: 3.3, lineM: 4.4, open01: 0.1, r: r,
                                                  clockSecondsLeft: 12))
        // Post-up near the basket: layup or dunk; caught far away from it: play on.
        XCTAssertEqual(TeamOffBallRules.CatchShot.RIM,
                       TeamOffBallRules.catchShot(move: .POST_UP, distM: 1.8, lineM: 4.6, open01: 0.2, r: insidePlayer,
                                                  clockSecondsLeft: 12))
        XCTAssertEqual(TeamOffBallRules.CatchShot.NONE,
                       TeamOffBallRules.catchShot(move: .POST_UP, distM: 4.0, lineM: 4.6, open01: 0.9, r: insidePlayer,
                                                  clockSecondsLeft: 12))
        // Screens and drifts have no shot of their own.
        XCTAssertEqual(TeamOffBallRules.CatchShot.NONE,
                       TeamOffBallRules.catchShot(move: .DRIFT, distM: 6.8, lineM: 6.4, open01: 1, r: r,
                                                  clockSecondsLeft: 12))
    }

    func testAStandingFadeawayDriftsStraightAwayFromTheBasket() {
        let plan = TeamOffBallRules.fadeawayPlan(toHoopXM: 0, toHoopZM: -3)
        XCTAssertEqual(TeamShotPlanner.Finish.FADEAWAY, plan.finish)
        XCTAssertEqual(0, plan.driftXM, accuracy: 0.0001)
        XCTAssertEqual(0.6, plan.driftZM, accuracy: 0.0001)
    }

    func testADecisionLastsAFewSeconds() {
        XCTAssertTrue(TeamOffBallRules.driftMs(0) >= 1500)
        XCTAssertTrue(TeamOffBallRules.driftMs(1) <= 3000)
        XCTAssertTrue(800 <= TeamOffBallRules.HOLD_AT_SPOT_MS && TeamOffBallRules.HOLD_AT_SPOT_MS <= 2000)
    }
}
