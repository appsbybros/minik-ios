import XCTest
@testable import MinikTripleShot

// Port of the Android unit test AnswerSpotClearanceTest.kt (Android b0a04a9, new in 5c4a67e, app/src/test/.../game):
// the same cases and numbers. JUnit `assertEquals(expected, actual)` is XCTAssertEqual; the Kotlin imports of
// AnswerSpotClearance.Ground / View / Body are class-scoped typealiases; kotlin.math.hypot on Float is khypot.

final class AnswerSpotClearanceTests: XCTestCase {
    private typealias Ground = AnswerSpotClearance.Ground
    private typealias View = AnswerSpotClearance.View
    private typealias Body = AnswerSpotClearance.Body
    private typealias Person = AnswerSpotClearance.Person

    /** The shooting camera looks from +x +z: (0.55, 0.835) on the floor is the direction toward the lens. */
    private let towardX: Float = 0.55
    private let towardZ: Float = 0.8351647
    private let body = Body(halfWidthM: 0.45, heightM: 2.5)

    /** A point [toward] metres nearer the lens and [across] metres sideways (on the screen) from [from]. */
    private func move(_ from: Ground, _ toward: Float, _ across: Float) -> Ground {
        return Ground(from.x + toward * towardX + across * towardZ, from.z + toward * towardZ - across * towardX)
    }

    private let bot = Ground(-3, 1)

    /** The lens 10 m from the bot along the camera's direction, 6.4 m up: a 2.5 m body and its letter's height hide
     * about 9.4 m of floor behind it. */
    private var view: View {
        let it = move(bot, 10, 0)
        return View(it.x, it.z, 6.4)
    }

    func testFeetOnASpotCoverIt() {
        XCTAssertTrue(AnswerSpotClearance.covers(bot, bot, body, view))
        XCTAssertTrue(AnswerSpotClearance.covers(bot, move(bot, 0.6, 0.3), body, view)) // just in front of the feet
        XCTAssertFalse(AnswerSpotClearance.standsOn(bot, move(bot, 2, 0)))
    }

    func testASpotFarBehindAPlayerOffTheMiddleShowsOnTheBodyThroughPerspective() {
        let view = self.view
        // The lens looks at this player from the side: the floor hidden behind the body leans away from the lens.
        let player = move(bot, 0, -3)
        let behindAlongTheLine = Ground(player.x + (player.x - view.eyeX) * 0.5, player.z + (player.z - view.eyeZ) * 0.5)
        XCTAssertTrue(AnswerSpotClearance.hides(player, behindAlongTheLine, body, view))
        // The same distance straight back along the camera's middle direction is beside the body as the lens sees it.
        let distance = khypot(behindAlongTheLine.x - player.x, behindAlongTheLine.z - player.z)
        XCTAssertFalse(AnswerSpotClearance.hides(player, move(player, -distance, 0), body, view))
    }

    func testASpotBehindTheBodyShowsOnItButOneBesideItDoesNot() {
        XCTAssertTrue(AnswerSpotClearance.hides(bot, move(bot, -3, 0.2), body, view))
        XCTAssertTrue(AnswerSpotClearance.hides(bot, move(bot, -6, -0.5), body, view))
        // Beside the outline, nearer the camera, or further back than the head reaches on the screen.
        XCTAssertFalse(AnswerSpotClearance.hides(bot, move(bot, -3, 1.2), body, view))
        XCTAssertFalse(AnswerSpotClearance.hides(bot, move(bot, 2, 0), body, view))
        XCTAssertFalse(AnswerSpotClearance.hides(bot, move(bot, -10, 0), body, view))
    }

    func testABotThatCoversNothingStays() {
        let spots = [move(bot, 0, 3), move(bot, 2, -3)]
        XCTAssertEqual(-1, AnswerSpotClearance.stepAside(bot, spots, [move(bot, 0, 1.5)], [], body, view))
    }

    func testABotOnASpotStepsToTheNearestFreePlaceAwayFromThePlayer() {
        let d = bot // the bot stands on D, as in the owner's picture
        let spots = [move(bot, -2, 1.6), move(bot, 1.5, 5), move(bot, 2.5, 7), d]
        let player = move(bot, 1, -4)
        let candidates = [
            move(bot, 0.3, 0.4),   // still on D
            move(bot, 0.9, -3.6),  // next to the person's player
            move(bot, 0, 1.6),     // off D, but A (behind it) would show on its body
            move(bot, 0.5, -2.2),  // free: the nearest good place
            move(bot, -0.5, 5.5)   // free but further
        ]
        let chosen = AnswerSpotClearance.stepAside(bot, spots, candidates, [player], body, view)
        XCTAssertEqual(3, chosen)
        XCTAssertFalse(AnswerSpotClearance.coversAny(candidates[chosen], spots, body, view))
        XCTAssertTrue(khypot(candidates[chosen].x - player.x, candidates[chosen].z - player.z) >= AnswerSpotClearance.KEEP_AWAY_M)
    }

    func testWithNoFullyFreePlaceItAtLeastStepsOffTheSpot() {
        let spots = [bot, move(bot, -2, 0)]
        // Both candidates have the second spot behind them; only one is off the first spot.
        let candidates = [move(bot, 0.5, 0.1), move(bot, 2, 0.1)]
        XCTAssertEqual(1, AnswerSpotClearance.stepAside(bot, spots, candidates, [], body, view))
    }

    func testABotThatOnlyHidesASpotAndHasNowhereBetterStays() {
        let spots = [move(bot, -2.5, 0)]
        XCTAssertEqual(-1, AnswerSpotClearance.stepAside(bot, spots, [move(bot, 0.2, 0)], [], body, view))
    }

    func testNoAnswerSpotGoesUnderOrBehindAPlayer() {
        let people = [Person(bot, body)]
        XCTAssertFalse(AnswerSpotClearance.freeOf(move(bot, 0.5, 0.5), people, view)) // at the feet
        XCTAssertFalse(AnswerSpotClearance.freeOf(move(bot, -3, 0), people, view))    // behind the body
        XCTAssertTrue(AnswerSpotClearance.freeOf(move(bot, 0, 3), people, view))      // beside it
        XCTAssertTrue(AnswerSpotClearance.freeOf(move(bot, 0, 3), [], view))
    }

    func testThePersonReadsElsewhereWhenTheUsualPlaceIsOnASpot() {
        let usual = bot // free practice: one of its four fixed spots is at the usual reading place
        let spots = [usual, move(usual, -1, 4), move(usual, 1, -4)]
        let computer = move(usual, 0.5, 2.6)
        let candidates = [move(usual, 0.3, 2.4), move(usual, 1.5, 2.5), move(usual, 2.5, -2)]
        // The first two are next to the computer player; the third covers no spot.
        XCTAssertEqual(2, AnswerSpotClearance.readingPlace(usual, spots, candidates, [computer], body, view))
        // The usual place is kept when it covers nothing.
        XCTAssertEqual(-1, AnswerSpotClearance.readingPlace(usual, Array(spots.dropFirst(1)), candidates, [computer], body,
                                                            view))
    }

    func testTwoPlayersOverlapWhenOneStandsJustBehindTheOther() {
        let person = Person(bot, body)
        func at(_ toward: Float, _ across: Float) -> Person { return Person(move(bot, toward, across), body) }
        XCTAssertTrue(AnswerSpotClearance.overlaps(person, at(0.5, 0.5), view))   // side by side, too close
        XCTAssertTrue(AnswerSpotClearance.overlaps(person, at(-2.5, 0.3), view))  // just behind her (seed 780)
        XCTAssertTrue(AnswerSpotClearance.overlaps(person, at(2.5, -0.3), view))  // just in front of her
        XCTAssertFalse(AnswerSpotClearance.overlaps(person, at(-2.5, 2.5), view)) // behind but well to the side
        XCTAssertFalse(AnswerSpotClearance.overlaps(person, at(-12, 0), view))    // so far back it shows above her head
    }

    func testTheBotStepsAwayFromBehindThePersonEvenWithNoSpotUnderIt() {
        let person = Person(move(bot, 2.5, 0), body) // the person stands just in front of the bot
        let candidates = [move(bot, 0, 0.6), move(bot, 0.5, 3)]
        XCTAssertEqual(1, AnswerSpotClearance.stepAside(bot, [], candidates, [], body, view, [person]))
        // Without the person it stays.
        XCTAssertEqual(-1, AnswerSpotClearance.stepAside(bot, [], candidates, [], body, view))
    }
}
