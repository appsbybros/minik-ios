import XCTest
@testable import MinikTripleShot

// Port of the Android unit test StealOddsTest.kt (Android 6b21d6b, new in d01feaf, app/src/test/.../game): the same
// cases and numbers. JUnit `assertEquals(expected, actual, delta)` is XCTAssertEqual with that accuracy.

final class StealOddsTests: XCTestCase {
    private func r(_ id: String) -> BasketballRatings { return TripleShotCharacterRoster.find(id)!.ratings }

    func testStealingAgainstBallHandlingDecides() {
        XCTAssertEqual(StealOdds.EVEN_CHANCE, StealOdds.contactChance(80, 80), accuracy: 0)
        // Kyra (Stealing 88) against Maya (Ball handling 92), Buddy (94) and Coach 67 (64).
        let kyra = r(TripleShotCharacterRoster.ID_KYRA_ORIGINAL).stealing
        XCTAssertEqual(0.44, StealOdds.contactChance(kyra, r(TripleShotCharacterRoster.ID_WOMAN_DARK).ballHandling),
                       accuracy: 0.001)
        XCTAssertEqual(0.41, StealOdds.contactChance(kyra, r(TripleShotCharacterRoster.ID_BUDDY_23).ballHandling),
                       accuracy: 0.001)
        XCTAssertEqual(0.86, StealOdds.contactChance(kyra, r(TripleShotCharacterRoster.ID_COACH_67).ballHandling),
                       accuracy: 0.001)
        // A poor stealer hardly ever takes the ball from a good handler.
        XCTAssertEqual(StealOdds.MIN_CHANCE, StealOdds.contactChance(r(TripleShotCharacterRoster.ID_COACH_67).stealing, 88),
                       accuracy: 0)
        XCTAssertEqual(StealOdds.MAX_CHANCE, StealOdds.contactChance(100, 0), accuracy: 0)
    }

    func testBetterHandlingAlwaysMakesItHarderAndBetterStealingEasier() {
        for s in stride(from: 0, through: 100, by: 5) {
            for h in stride(from: 5, through: 100, by: 5) {
                XCTAssertTrue(StealOdds.contactChance(s, h) <= StealOdds.contactChance(s, h - 5))
                if s >= 5 { XCTAssertTrue(StealOdds.contactChance(s, h) >= StealOdds.contactChance(s - 5, h)) }
            }
        }
    }

    func testATeamReachIsTheSameRuleWithAShareOfReachesThatGetThere() {
        XCTAssertEqual(StealOdds.TEAM_REACH_SHARE * StealOdds.contactChance(88, 92), StealOdds.teamReachChance(88, 92),
                       accuracy: 0)
        XCTAssertTrue(StealOdds.teamReachChance(88, 64) > 1.8 * StealOdds.teamReachChance(88, 92))
    }
}
