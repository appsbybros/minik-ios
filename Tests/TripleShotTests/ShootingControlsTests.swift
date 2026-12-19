import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ShootingControlsTest.kt (Android b0a04a9, new in 5c4a67e, app/src/test/.../game): the
// same cases. Kotlin `values()` is `allCases`, `emptySet()` / `setOf(...)` are Set literals, and JUnit's message
// argument comes last in XCTest.

final class ShootingControlsTests: XCTestCase {
    private typealias Game = ShootingControls.Game
    private typealias Method = ShootingControls.Method

    func testNothingSavedMeansTouchAndPhoneMotionAsBefore() {
        XCTAssertEqual(Method.TOUCH_AND_MOTION, ShootingControls.fromSaved(nil))
        XCTAssertEqual(Method.TOUCH_AND_MOTION, ShootingControls.fromSaved("something old"))
        XCTAssertTrue(ShootingControls.usesMotion(ShootingControls.DEFAULT))
    }

    func testTheSavedChoiceComesBackAndTouchOnlyIgnoresThePhonesMovement() {
        for it in Method.allCases { XCTAssertEqual(it, ShootingControls.fromSaved(it.saved)) }
        XCTAssertFalse(ShootingControls.usesMotion(Method.TOUCH_ONLY))
        // Saved values never change once shipped.
        XCTAssertEqual("touch_motion", Method.TOUCH_AND_MOTION.saved)
        XCTAssertEqual("touch", Method.TOUCH_ONLY.saved)
    }

    func testEachMatchIsOneOfTheShootingGames() {
        XCTAssertEqual(Game.PRACTICE, ShootingControls.gameFor(practice: true, horse: false, live: false))
        XCTAssertEqual(Game.CHALLENGE, ShootingControls.gameFor(practice: false, horse: false, live: false))
        XCTAssertEqual(Game.HORSE, ShootingControls.gameFor(practice: false, horse: true, live: false))
        XCTAssertEqual(Game.LIVE, ShootingControls.gameFor(practice: false, horse: false, live: true))
        XCTAssertEqual(Game.LIVE_HORSE, ShootingControls.gameFor(practice: false, horse: true, live: true))
    }

    func testTheControlsWindowOpensTheFirstTimeEachGameIsPlayed() {
        for game in Game.allCases {
            XCTAssertTrue(ShootingControls.showAtStart(game, Set<ShootingControls.Game>()), game.name)
            XCTAssertFalse(ShootingControls.showAtStart(game, [game]), game.name)
        }
        XCTAssertTrue(ShootingControls.showAtStart(Game.CHALLENGE, [Game.PRACTICE, Game.HORSE]))
        XCTAssertTrue(ShootingControls.showAtStart(Game.HORSE, [Game.PRACTICE, Game.CHALLENGE]))
    }

    func testALiveGameWhoseClockCannotWaitSkipsItWhenTheSameControlsWereExplained() {
        XCTAssertFalse(ShootingControls.showAtStart(Game.LIVE, [Game.CHALLENGE]))
        XCTAssertFalse(ShootingControls.showAtStart(Game.LIVE, [Game.PRACTICE]))
        XCTAssertTrue(ShootingControls.showAtStart(Game.LIVE, [Game.HORSE]))
        XCTAssertFalse(ShootingControls.showAtStart(Game.LIVE_HORSE, [Game.HORSE]))
        XCTAssertTrue(ShootingControls.showAtStart(Game.LIVE_HORSE, [Game.CHALLENGE, Game.PRACTICE]))
    }

    func testSavedKeysAreDistinct() {
        XCTAssertEqual(Game.allCases.count, Set(Game.allCases.map { $0.seenKey }).count)
        XCTAssertFalse(Game.allCases.contains(where: { $0.seenKey == ShootingControls.PREF_METHOD }))
    }
}
