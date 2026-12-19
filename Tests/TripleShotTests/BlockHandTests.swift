import XCTest
@testable import MinikTripleShot

// Port of the Android unit test BlockHandTest.kt (Android 890dd28, new there; app/src/test/.../game): the same cases and
// numbers, on the same shots (OneOnOneBlockShots, ported beside it with Kotlin's seeded Random). JUnit
// `assertEquals(expected, actual, delta)` is XCTAssertEqual with that accuracy; Kotlin's `average()` of Floats is
// `kotlinAverage` (a Double); `take(n)` / `drop(n)` are `prefix(n)` / `dropFirst(n)`; the string templates in the
// messages print the Swift values.

/** The 1-on-1 blocker's hand from the body and the ratings (BlockHand, owner 2026-12-06). */
final class BlockHandTests: XCTestCase {

    private func blocker(_ heightM: Float, _ jumping: Int, _ blocking: Int) -> BasketballRatings {
        return BasketballRatings(inside: 60, midRange: 60, threePoint: 60, speed: 60, strength: 60, heightM: heightM,
                                 blocking: blocking, stealing: 60, ballHandling: 60, jumping: jumping)
    }

    private var shooter: BasketballRatings { return blocker(1.75, 75, 60) }
    private lazy var spots: [OneOnOneBlockShots.Spot] = OneOnOneBlockShots.spots(4000)

    func testTheHandIsHigherWithHeightAndJumping() {
        for p: Float in [0, 0.25, 0.5, 0.75] {
            XCTAssertTrue(BlockHand.handHeightM(1.85, 70, p) > BlockHand.handHeightM(1.65, 70, p))
            if p > 0 { XCTAssertTrue(BlockHand.handHeightM(1.75, 90, p) > BlockHand.handHeightM(1.75, 60, p)) }
        }
        // On the floor: the standing reach with the arm leaned toward the shooter; at the top: the whole vertical jump more.
        let standing = PlayerBody.standingReachM(1.75) - BlockHand.dropM(1.75)
        XCTAssertEqual(standing, BlockHand.handHeightM(1.75, 80, 0), accuracy: 1e-5)
        XCTAssertEqual(standing, BlockHand.handHeightM(1.75, 80, 1), accuracy: 1e-5)
        XCTAssertEqual(standing + PlayerBody.verticalJumpM(80), BlockHand.handHeightM(1.75, 80, 0.5), accuracy: 1e-5)
    }

    func testMoreBlockingTouchesMoreOfTheBall() {
        XCTAssertEqual(0.036, BlockHand.touchRadiusM(0), accuracy: 1e-5)
        XCTAssertEqual(0.09, BlockHand.touchRadiusM(100), accuracy: 1e-5)
        for b in 0..<100 { XCTAssertTrue(BlockHand.touchRadiusM(b + 1) > BlockHand.touchRadiusM(b)) }
        XCTAssertTrue(BlockHand.touches(0, 0.08, 0, 90))
        XCTAssertTrue(!BlockHand.touches(0, 0.08, 0, 20))
    }

    func testTheHandReachesTowardTheShooterAtAnArmsLength() {
        let o = BlockHand.worldOffsetM(1.80, 80, 0.5, 3, 4)
        let forward = BlockHand.forwardM(1.80) * BlockHand.WORLD_PER_REAL
        XCTAssertEqual(forward * 0.6, o[0], accuracy: 1e-5)
        XCTAssertEqual(forward * 0.8, o[2], accuracy: 1e-5)
        XCTAssertEqual(BlockHand.handHeightM(1.80, 80, 0.5) * BlockHand.WORLD_PER_REAL, o[1], accuracy: 1e-5)
        // 0.15 of the height in front of the body, only 5 cm lower than straight up for a 1.80 m player.
        XCTAssertEqual(0.27, BlockHand.forwardM(1.80), accuracy: 0.005)
        XCTAssertEqual(0.048, BlockHand.dropM(1.80), accuracy: 0.005)
        let up = BlockHand.worldOffsetM(1.80, 80, 0.5, 0, 0)
        XCTAssertEqual(0, up[0], accuracy: 0)
        XCTAssertEqual(0, up[2], accuracy: 0)
        // A lower ball: the hand comes down to it, as far as the shoulders (0.45 x the height lower), never higher than the top.
        let top = BlockHand.handHeightM(1.80, 80, 0.5) * BlockHand.WORLD_PER_REAL
        XCTAssertEqual(top - 0.3, BlockHand.worldOffsetM(1.80, 80, 0.5, 3, 4, top - 0.3)[1], accuracy: 1e-5)
        XCTAssertEqual(top - 0.81 * BlockHand.WORLD_PER_REAL, BlockHand.worldOffsetM(1.80, 80, 0.5, 3, 4, 0)[1], accuracy: 1e-4)
        XCTAssertEqual(top, BlockHand.worldOffsetM(1.80, 80, 0.5, 3, 4, top + 1)[1], accuracy: 1e-5)
    }

    func testBlocksAreMoreLikelyWithHeightJumpingAndBlocking() {
        let spots = self.spots
        let shooter = self.shooter
        func rate(_ heightM: Float, _ jumping: Int, _ blocking: Int) -> Float {
            return OneOnOneBlockShots.ruleRate(shooter, blocker(heightM, jumping, blocking), spots)
        }
        let base = rate(1.75, 75, 60)
        let rates: [Float] = [rate(1.90, 75, 60), rate(1.75, 95, 60), rate(1.75, 75, 90), rate(1.60, 75, 60), rate(1.75, 55, 60),
                              rate(1.75, 75, 30)]
        let all = "base \(base), taller/springier/better \(Array(rates.prefix(3))), shorter/lower/worse \(Array(rates.dropFirst(3)))"
        XCTAssertTrue(base > 0, all)
        for higher in rates.prefix(3) { XCTAssertTrue(higher > base, all) }
        for lower in rates.dropFirst(3) { XCTAssertTrue(lower < base, all) }
    }

    /**
     * The rule has no side: it knows only the blocker's body and ratings, the moment of the jump and the direction to the
     * shooter, and the court asks it in the same way for the person's block and the computer's
     * (TripleShotCourtView.oneOnOneBlockHandWorld and oneOnOneBlockTouchWorldM). So a character blocks a shooter as often
     * as the person or as the computer when the jump comes at the same moment (the person's tap keeps the block on for
     * 0.28 s, the computer's jump for 0.42 s: the game's own timing), and on either side of the basket.
     */
    func testTheRuleIsTheSameForEitherSide() {
        let spots = self.spots
        let mirrored = spots.map { OneOnOneBlockShots.Spot($0.distanceM, -$0.angleRad, $0.forward01, -$0.lateral11) }
        for s in ["buddy_23", "kyra_original", "flare"] {
            for b in ["unicorn_32", "kyra_original", "bob"] {
                let shooterRatings = TripleShotCharacterRoster.find(s)!.ratings
                let blockerRatings = TripleShotCharacterRoster.find(b)!.ratings
                XCTAssertEqual(OneOnOneBlockShots.ruleRate(shooterRatings, blockerRatings, spots),
                               OneOnOneBlockShots.ruleRate(shooterRatings, blockerRatings, mirrored), accuracy: 0.002, "\(s) / \(b)")
                // Swapping who shoots and who blocks: the taller, springier, better blocker of the two blocks more often.
                if blockerRatings.heightM >= shooterRatings.heightM && blockerRatings.jumping >= shooterRatings.jumping &&
                    blockerRatings.blocking >= shooterRatings.blocking {
                    XCTAssertTrue(OneOnOneBlockShots.ruleRate(shooterRatings, blockerRatings, spots) >=
                                  OneOnOneBlockShots.ruleRate(blockerRatings, shooterRatings, spots), "\(s) / \(b)")
                }
            }
        }
    }

    /** All 12 x 12 pairs: about as often as before the rule (2.3 % of the computer's contests, OneOnOneBlockOddsTest). */
    func testTheOverallAverageStaysWhereItWas() {
        let roster = TripleShotCharacterRoster.all.map { $0.ratings }
        let few = Array(spots.prefix(600))
        var rates: [Float] = []
        for s in roster { for b in roster { rates.append(OneOnOneBlockShots.ruleRate(s, b, few)) } }
        let mean = kotlinAverage(rates)
        XCTAssertTrue(mean >= 0.018 && mean <= 0.029, "mean \(mean)")
    }
}
