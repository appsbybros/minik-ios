import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/OneScreenAtATimeTest.kt (Android 35474fa, new in a268ead; f081296 and
// bb21382 added aScreenerDropsHisScreenWhenThePlayerHeScreensForPasses and aScreenAskedForWaitsWhileAnyScreenOfTheTeamIsSetAndNotOver): the
// same cases, numbers and draws. The Kotlin helper `mate(id, onTheWaySince = 0L, overAt = 0L)` keeps its defaults;
// a Kotlin call that mixes positional and named arguments uses the fully labelled Swift form. Kotlin `Random(seed)` is
// `KotlinRandom(seed: Int)` (bit-exact XorWow) and every draw is made in the Kotlin order (the game length, the two
// first decisions, the two players' ratings, then per decision the pressure draw, the choice and its own draws);
// `nextLong(n)` is `nextLong(n)` on Int64; `longArrayOf` is `[Int64]`; `Array(2) { ... }` draws in index order;
// `mates.single()` is the only element; `x in a..b` on Float is `a <= x && x <= b`; `guard` (a Swift keyword) is
// `guardian` and the local `set` is `setScreen`.

/** Owner 2026-12-04 evening: screens on the ball handler's guard, "and not the 2 other players at the same time". */
final class OneScreenAtATimeTests: XCTestCase {
    private func mate(_ id: String, onTheWaySince: Int64 = 0, overAt: Int64 = 0) -> TeamOffBallRules.MateScreen {
        return TeamOffBallRules.MateScreen(id, onTheWaySince, overAt)
    }

    func testAScreenStartsOnlyWhenNoTeammateIsOnTheWayToOneOrStillInOne() {
        XCTAssertTrue(TeamOffBallRules.screenSlotFree([], 1000))
        XCTAssertTrue(TeamOffBallRules.screenSlotFree([mate("H1"), mate("H2")], 1000))
        // On the way (planting included: he has not set it yet).
        XCTAssertFalse(TeamOffBallRules.screenSlotFree([mate("H1"), mate("H2", onTheWaySince: 900)], 1000))
        // Set at 2000: busy while he holds the guard and steps out of the way, free when it is over.
        let over = TeamOffBallRules.screenOverAt(2000)
        XCTAssertFalse(TeamOffBallRules.screenSlotFree([mate("H1", overAt: over)], 2000 + TeamOffBallRules.SCREEN_HOLD_MS))
        XCTAssertFalse(TeamOffBallRules.screenSlotFree([mate("H1", overAt: over)], over - 1))
        XCTAssertTrue(TeamOffBallRules.screenSlotFree([mate("H1", overAt: over)], over))
    }

    func testAScreenIsOverAfterTheHoldAndTheStepOutOfTheWay() {
        XCTAssertEqual(TeamOffBallRules.SCREEN_HOLD_MS + TeamOffBallRules.SCREEN_CLEAR_MS, TeamOffBallRules.screenOverAt(0))
        // The guard is held up for 1.1-1.6 s after the screen is set (the view); the next screen waits at least that.
        XCTAssertTrue(TeamOffBallRules.screenOverAt(0) >= 1600)
        // ...but less than the screener's own pop or roll, so screens keep their share of the decisions.
        XCTAssertTrue(TeamOffBallRules.screenOverAt(0) < TeamOffBallRules.AFTER_SCREEN_MS)
    }

    func testAPlayersOwnLastScreenStillWaitsForItsCooldown() {
        XCTAssertFalse(TeamOffBallRules.mayScreen(now: 1000, ownCooldownUntil: 2000, mates: []))
        XCTAssertTrue(TeamOffBallRules.mayScreen(now: 2000, ownCooldownUntil: 2000, mates: []))
        XCTAssertFalse(TeamOffBallRules.mayScreen(now: 5000, ownCooldownUntil: 0,
                                                  mates: [mate("O2", onTheWaySince: 4000)]))
    }

    func testOfTwoOnTheWayExactlyOneKeepsTheScreen() {
        let first = mate("H2", onTheWaySince: 500)
        let second = mate("H1", onTheWaySince: 800)
        XCTAssertTrue(TeamOffBallRules.keepsScreen(first, [second], 1000))
        XCTAssertFalse(TeamOffBallRules.keepsScreen(second, [first], 1000))
        // Started on the same frame: the smaller id keeps it.
        let a = mate("O1", onTheWaySince: 700)
        let b = mate("O2", onTheWaySince: 700)
        XCTAssertTrue(TeamOffBallRules.keepsScreen(a, [b], 1000))
        XCTAssertFalse(TeamOffBallRules.keepsScreen(b, [a], 1000))
        // A teammate's screen that is set and not over beats one on the way; once it is over, the runner goes on.
        let setScreen = mate("H2", overAt: 2000)
        XCTAssertFalse(TeamOffBallRules.keepsScreen(second, [setScreen], 1500))
        XCTAssertTrue(TeamOffBallRules.keepsScreen(second, [setScreen], 2000))
        // A teammate doing something else does not matter.
        XCTAssertTrue(TeamOffBallRules.keepsScreen(second, [mate("H0")], 1000))
    }

    /** Owner 2026-12-05: a screen is for the guard of the player WITH the ball; the screener does not follow a cutter. */
    func testAScreenerDropsHisScreenWhenThePlayerHeScreensForPasses() {
        // H2 runs to screen for H1, who has the ball: he goes on.
        XCTAssertTrue(TeamOffBallRules.keepsScreenTarget("H1", "H1"))
        // H1 passes to H3 (who caught it): H2 drops the screen at once instead of following H1 to the basket.
        XCTAssertFalse(TeamOffBallRules.keepsScreenTarget("H1", "H3"))
        // Nobody holds the ball (a pass or a shot in the air): nobody to screen for.
        XCTAssertFalse(TeamOffBallRules.keepsScreenTarget("H1", nil))

        // After the drop H2 is on his way to nothing, so he may screen for the new ball handler H3 straight away
        // (his own cooldown starts only at a screen he sets)...
        let passer = mate("H1")
        XCTAssertTrue(TeamOffBallRules.mayScreen(now: 5000, ownCooldownUntil: 0, mates: [passer]))
        // ...and H1, now without the ball, may not while H2 is on his way to H3's guard.
        let h2OnTheWay = mate("H2", onTheWaySince: 5000)
        XCTAssertFalse(TeamOffBallRules.mayScreen(now: 5100, ownCooldownUntil: 0, mates: [h2OnTheWay]))
        // A screen H2 had already set for H1 still keeps the slot until it is over: one screen at a time.
        let setScreen = mate("H2", overAt: TeamOffBallRules.screenOverAt(4800))
        XCTAssertFalse(TeamOffBallRules.mayScreen(now: 5000, ownCooldownUntil: 0, mates: [setScreen]))
        XCTAssertTrue(TeamOffBallRules.mayScreen(now: TeamOffBallRules.screenOverAt(4800), ownCooldownUntil: 0, mates: [setScreen]))
    }

    /** Owner 2026-12-05: in 2x2 a long press on the teammate during his own set screen started it again. */
    func testAScreenAskedForWaitsWhileAnyScreenOfTheTeamIsSetAndNotOver() {
        let setAt: Int64 = 3000
        let over = TeamOffBallRules.screenOverAt(setAt)
        // 2x2: the pressed teammate's own set screen - he holds the guard, then steps out of the way - waits.
        let ownSet = mate("H2", overAt: over)
        XCTAssertTrue(TeamOffBallRules.askedScreenWaits(ownSet, [], setAt))
        XCTAssertTrue(TeamOffBallRules.askedScreenWaits(ownSet, [], setAt + TeamOffBallRules.SCREEN_HOLD_MS))
        XCTAssertTrue(TeamOffBallRules.askedScreenWaits(ownSet, [], over - 1))
        XCTAssertFalse(TeamOffBallRules.askedScreenWaits(ownSet, [], over))
        // He is still on his way (not set yet): no wait, he goes on as before.
        XCTAssertFalse(TeamOffBallRules.askedScreenWaits(mate("H2", onTheWaySince: 2500), [], 3000))
        // Nobody screening: no wait.
        XCTAssertFalse(TeamOffBallRules.askedScreenWaits(mate("H2"), [], 3000))
        // 3x3 as before: another teammate's set screen waits; another teammate only on his way does not (he gives way).
        XCTAssertTrue(TeamOffBallRules.askedScreenWaits(mate("H2"), [mate("H3", overAt: over)], setAt + 100))
        XCTAssertFalse(TeamOffBallRules.askedScreenWaits(mate("H2"), [mate("H3", onTheWaySince: 2500)], 3000))
    }

    /**
     * A 3x3 team's two players without the ball, decision after decision, with the times measured on the emulator
     * on 2026-12-04 (3x3, three 170 s games): a screen is set 1.2-2.8 s after the decision (78 %) or given up after
     * 3.8 s; the pop or roll after it lasts [TeamOffBallRules.AFTER_SCREEN_MS]; other moves last 2-3.4 s, a quarter of
     * them 4.6-8 s. One screen at a time, and screens still 30-40 % of all the decisions.
     */
    func testInThreeOnThreeTheScreensComeOneAtATimeAndKeepTheirShare() {
        let random = KotlinRandom(seed: 20261204 as Int)
        let roster = TripleShotCharacterRoster.all
        let guardian = TeamOffBallRules.Guard(70, 70)
        let cooldownMs: Int64 = 2200   // the view's TEAM_SCREEN_COOLDOWN_MS
        var decisions = 0
        var screens = 0
        var overlaps = 0
        for _ in 0..<3000 {
            let length: Int64 = 8000 + random.nextLong(8000)
            let next0: Int64 = 2500 + random.nextLong(1000)
            let next1: Int64 = 2500 + random.nextLong(1000)
            var next: [Int64] = [next0, next1]
            var onTheWaySince: [Int64] = [0, 0]
            var onTheWayUntil: [Int64] = [0, 0]
            var overAt: [Int64] = [0, 0]
            var cooldown: [Int64] = [0, 0]
            let ratings0 = roster[random.nextInt(roster.count)].ratings
            let ratings1 = roster[random.nextInt(roster.count)].ratings
            let ratings = [ratings0, ratings1]
            while true {
                let i = next[0] <= next[1] ? 0 : 1
                let now = next[i]
                if now >= length { break }
                let j = 1 - i
                let mates = [TeamOffBallRules.MateScreen("M\(j)", now < onTheWayUntil[j] ? onTheWaySince[j] : 0,
                                                         overAt[j])]
                let canScreen = TeamOffBallRules.mayScreen(now, cooldown[i], mates)
                let pressured = random.nextFloat() < 0.8
                let shares = TeamOffBallRules.shares(r: ratings[i], guard: guardian, canScreen: canScreen,
                                                     handlerPressured: pressured, threeOnThree: true)
                decisions += 1
                if TeamOffBallRules.choose(shares, random.nextFloat()) == TeamOffBallRules.Move.SCREEN {
                    screens += 1
                    XCTAssertEqual(mates.count, 1)
                    if mates[0].busy(now) { overlaps += 1 }
                    onTheWaySince[i] = now
                    if random.nextFloat() < 0.78 {
                        let setAt: Int64 = now + 1200 + random.nextLong(1600)
                        onTheWayUntil[i] = setAt
                        overAt[i] = TeamOffBallRules.screenOverAt(setAt)
                        cooldown[i] = setAt + cooldownMs
                        next[i] = setAt + TeamOffBallRules.AFTER_SCREEN_MS
                    } else {
                        onTheWayUntil[i] = now + TeamOffBallRules.SCREEN_REACH_MS
                        next[i] = onTheWayUntil[i]
                    }
                } else {
                    if random.nextFloat() < 0.75 {
                        next[i] = now + 2000 + random.nextLong(1400)
                    } else {
                        next[i] = now + 4600 + random.nextLong(3400)
                    }
                }
            }
        }
        XCTAssertEqual(0, overlaps)
        let share = Float(screens) / Float(decisions)
        XCTAssertTrue(share >= 0.30 && share <= 0.40, "screen share=\(share)")
    }
}
