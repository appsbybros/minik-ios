import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/ShotFollowThroughTest.kt (Android 26e145b; new in ae68165,
// e8eb5be: the aim of the shot's start): the same cases and numbers. JUnit `assertEquals(expected, actual, delta)` is
// XCTAssertEqual with that accuracy; a Kotlin call that mixes positional and named arguments uses the fully labelled
// Swift form.

/** Owner's review 2026-12-09, item 7.5: the shooter faces the basket about half a second after landing. */
final class ShotFollowThroughTests: XCTestCase {
    func testTheHoldLastsHalfASecondFromTheLanding() {
        XCTAssertEqual(10_500, ShotFollowThrough.holdUntil(10_000))
        XCTAssertEqual(500, ShotFollowThrough.HOLD_AFTER_LANDING_MS)
    }

    func testHeFacesTheBasketUntilTheHoldEndsThenMayTurn() {
        let until = ShotFollowThrough.holdUntil(10_000)
        XCTAssertTrue(ShotFollowThrough.keepsFacingBasket(now: 10_000, holdUntil: until, hasBall: false))
        XCTAssertTrue(ShotFollowThrough.keepsFacingBasket(now: 10_499, holdUntil: until, hasBall: false))
        XCTAssertFalse(ShotFollowThrough.keepsFacingBasket(now: 10_500, holdUntil: until, hasBall: false))
    }

    func testWithTheBallBackHePlaysOnAtOnce() {
        XCTAssertFalse(ShotFollowThrough.keepsFacingBasket(now: 10_100, holdUntil: ShotFollowThrough.holdUntil(10_000),
                                                           hasBall: true))
    }

    func testInTheShotAndTheHoldHeKeepsTheDirectionHeShotFrom() {
        // A layup that ends past the rim: from there the basket is behind him (about 180 degrees round).
        XCTAssertEqual(10, ShotFollowThrough.aimDeg(startAimDeg: 10, liveAimDeg: 190, inShotOrHold: true), accuracy: 0)
        // After the hold the live direction decides again.
        XCTAssertEqual(190, ShotFollowThrough.aimDeg(startAimDeg: 10, liveAimDeg: 190, inShotOrHold: false), accuracy: 0)
        // A shot begun right under the rim has no start direction: the live one is used.
        XCTAssertEqual(190, ShotFollowThrough.aimDeg(startAimDeg: Float.nan, liveAimDeg: 190, inShotOrHold: true), accuracy: 0)
    }

    func testNoShotNoHold() {
        XCTAssertFalse(ShotFollowThrough.keepsFacingBasket(now: 5, holdUntil: 0, hasBall: false))
    }
}
