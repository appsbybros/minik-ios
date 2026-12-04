import XCTest
@testable import MinikTripleShot

// Port of the Android unit test file StealReachMetresTest.kt (Android b0a04a9, new in 7bcead3; 780eaf2
// PersonStealOddsTest, c8a39a6 / 08c9ab5 ComputerStealOddsTest and StealBallHeightTest, c7c30ae ContactRadiusTest;
// app/src/test/.../game): its five test classes, the same cases and numbers. JUnit `assertEquals(expected, actual,
// delta)` is XCTAssertEqual with that accuracy; `DefenseLevel.entries` is `allCases`. Kotlin calls that mix positional
// and named arguments are written with all labels.

/** The steal hand judged on the floor in world metres (owner 2026-12-04: "I couldn't steal"). */
final class StealReachMetresTests: XCTestCase {
    private func height(_ id: String) -> Float { return TripleShotCharacterRoster.find(id)!.ratings.heightM }

    func testTallerPlayersReachFurtherLikeTheirPictures() {
        let buddy = StealReach.handReachM(height(TripleShotCharacterRoster.ID_BUDDY_23))
        let maya = StealReach.handReachM(height(TripleShotCharacterRoster.ID_WOMAN_DARK))
        let flare = StealReach.handReachM(height(TripleShotCharacterRoster.ID_FLARE))
        XCTAssertTrue(buddy < maya && maya < flare)
        XCTAssertEqual(1.41, maya, accuracy: 0.02)
        XCTAssertEqual(1.49, flare, accuracy: 0.02)
        XCTAssertEqual(1.15, buddy, accuracy: 0.03)
    }

    func testTheBodyBetweenShortensTheReach() {
        let h: Float = 1.74
        XCTAssertEqual(StealReach.handReachM(h) * StealReach.AROUND_BODY_SHARE, StealReach.reachM(heightM: h, aroundBody: true),
                       accuracy: 1e-5)
        XCTAssertTrue(StealReach.handGetsThere(feetToBallM: 1.3, heightM: h, aroundBody: false))
        XCTAssertFalse(StealReach.handGetsThere(feetToBallM: 1.3, heightM: h, aroundBody: true))
        // A ball 1.7 m away is never reached, whatever the screen.
        XCTAssertFalse(StealReach.handGetsThere(feetToBallM: 1.7, heightM: 1.90, aroundBody: false))
    }

    func testAroundTheBodyMeansTheBallIsOnTheDribblersFarSide() {
        // Dribbler at the origin, defender 1 m in front (z = -1).
        XCTAssertFalse(StealReach.aroundBody(0, -1, 0, 0, 0.4, -0.3))   // ball on the defender's side
        XCTAssertFalse(StealReach.aroundBody(0, -1, 0, 0, 0.45, 0))     // ball beside the dribbler
        XCTAssertTrue(StealReach.aroundBody(0, -1, 0, 0, 0.2, 0.4))     // ball behind him
        XCTAssertFalse(StealReach.aroundBody(0, 0, 0, 0, 0.2, 0.4))     // no direction: not around
    }
}

/** The person's reaches against the computer's dribble, by the Defender level (owner 2026-12-04). */
final class PersonStealOddsTests: XCTestCase {
    func testToughProtectsTheBallBestAndNormalIsTheTeamShareOfBefore() {
        XCTAssertEqual(StealOdds.TEAM_REACH_SHARE, StealOdds.personReachShare(DefenseLevel.NORMAL), accuracy: 0)
        XCTAssertTrue(StealOdds.personReachShare(DefenseLevel.EASY) > StealOdds.personReachShare(DefenseLevel.NORMAL))
        XCTAssertTrue(StealOdds.personReachShare(DefenseLevel.TOUGH) < StealOdds.personReachShare(DefenseLevel.NORMAL))
    }

    func testRatingsStillDecideAtEveryLevel() {
        for level in DefenseLevel.allCases {
            // Comet (Stealing 86) against Mia (Ball handle 88) beats Maya (74) against Rooza (94), at every level.
            XCTAssertTrue(StealOdds.personReachChance(86, 88, level) > 2 * StealOdds.personReachChance(74, 94, level))
            XCTAssertEqual(StealOdds.personReachShare(level) * StealOdds.contactChance(80, 85),
                           StealOdds.personReachChance(80, 85, level), accuracy: 1e-6)
        }
        // A decent stealer against a good dribbler on Normal: about one reach in four takes the ball.
        XCTAssertEqual(0.25, StealOdds.personReachChance(80, 88, DefenseLevel.NORMAL), accuracy: 0.01)
    }
}

/** The computer's reaches against the person's team, by the Defender level (lead 2026-12-04: "make it symmetric"). */
final class ComputerStealOddsTests: XCTestCase {
    func testEasyIsThePersonsBestCaseAtBothEnds() {
        XCTAssertTrue(StealOdds.computerReachShare(DefenseLevel.EASY) < StealOdds.computerReachShare(DefenseLevel.NORMAL))
        XCTAssertTrue(StealOdds.computerReachShare(DefenseLevel.NORMAL) < StealOdds.computerReachShare(DefenseLevel.TOUGH))
        // The computer reaches by itself many times as often as a person taps, so each of its reaches gets less.
        for level in DefenseLevel.allCases {
            XCTAssertTrue(StealOdds.personReachShare(level) > StealOdds.computerReachShare(level))
        }
    }

    func testRatingsStillDecideTheComputersReaches() {
        for level in DefenseLevel.allCases {
            // Buddy (Stealing 92) against Flare (Ball handle 82) is far likelier than Coach 67 (52) against Maya (92).
            XCTAssertTrue(StealOdds.computerReachChance(92, 82, level) > 5 * StealOdds.computerReachChance(52, 92, level))
            XCTAssertEqual(StealOdds.computerReachShare(level) * StealOdds.contactChance(92, 82),
                           StealOdds.computerReachChance(92, 82, level), accuracy: 1e-6)
        }
    }
}

final class StealBallHeightTests: XCTestCase {
    func testABallUpForAShotIsNotASteal() {
        XCTAssertTrue(StealReach.ballLowEnough(0.9, 1.74))      // the dribble
        XCTAssertFalse(StealReach.ballLowEnough(3.1, 1.74))     // the 2026-12-04 case
        XCTAssertTrue(StealReach.ballLowEnough(2.5, 1.90))      // Flare reaches higher than Buddy
        XCTAssertFalse(StealReach.ballLowEnough(2.5, 1.28))
    }
}

/** 1-on-1 bodies on the floor in world metres by real size (lead 2026-12-04: Buddy, Stealing 92, must be a threat). */
final class ContactRadiusTests: XCTestCase {
    private func r(_ id: String) -> BasketballRatings { return TripleShotCharacterRoster.find(id)!.ratings }
    private func radius(_ id: String) -> Float {
        let it = r(id)
        return PlayerBody.contactRadiusM(it.heightM, it.strength, it.weight)
    }

    func testTwoAveragePlayersStandAsFarApartAsOnTheTeamCourt() {
        XCTAssertEqual(TeamStealRules.BODY_GAP_M, 2 * PlayerBody.contactRadiusM(PlayerBody.REFERENCE_HEIGHT_M, 50, 50),
                       accuracy: 0.01)
    }

    func testSmallerPlayersAreSmallerAndAShortStealerCanReachPastATallHandlersBody() {
        let buddy = radius(TripleShotCharacterRoster.ID_BUDDY_23)
        let maya = radius(TripleShotCharacterRoster.ID_WOMAN_DARK)
        let flare = radius(TripleShotCharacterRoster.ID_FLARE)
        XCTAssertTrue(buddy < maya && maya < flare)
        // Buddy pressed against Flare: a dribble on Flare's near side is well inside Buddy's hand.
        let contact = buddy + flare
        let ballNearSide = contact - 0.35
        XCTAssertTrue(StealReach.handGetsThere(feetToBallM: ballNearSide,
                                               heightM: r(TripleShotCharacterRoster.ID_BUDDY_23).heightM, aroundBody: false))
        // ...while the bodies themselves never overlap.
        XCTAssertTrue(contact > 0.7)
    }
}
