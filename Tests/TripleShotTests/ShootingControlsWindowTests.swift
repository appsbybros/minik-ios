import XCTest
@testable import MinikTripleShot

// The saved part of ui/ShootingControlsWindow.kt (Android b0a04a9, 6aeefb4): the controls choice and the "controls
// explained" marks live in the "basketball_controls" preferences under game/ShootingControls' names, as on Android, so
// a choice made in Settings is the one every shooting game reads. (Android has no unit test for the window itself;
// game/ShootingControlsTest covers the rules.)

final class ShootingControlsWindowTests: XCTestCase {
    private let context: AContext = AApplication.shared

    private var prefs: ASharedPreferences { return getSharedPreferences(ShootingControls.PREFS, MODE_PRIVATE) }

    override func setUp() {
        super.setUp()
        clearControls()
    }

    override func tearDown() {
        clearControls()
        super.tearDown()
    }

    private func clearControls() {
        let editor = prefs.edit()
        editor.remove(ShootingControls.PREF_METHOD)
        for game in ShootingControls.Game.allCases { editor.remove(game.seenKey) }
        editor.commit()
    }

    func testTheChoiceIsSavedUnderTheAndroidNames() {
        // Nothing saved: touch and phone motion, the game's behaviour before 2026-12-04.
        XCTAssertEqual(ShootingControlsWindow.method(context: context), ShootingControls.Method.TOUCH_AND_MOTION)
        ShootingControlsWindow.saveMethod(context: context, method: ShootingControls.Method.TOUCH_ONLY)
        XCTAssertEqual(prefs.getString("shootingControls", nil), "touch")
        XCTAssertEqual(ShootingControlsWindow.method(context: context), ShootingControls.Method.TOUCH_ONLY)
        ShootingControlsWindow.saveMethod(context: context, method: ShootingControls.Method.TOUCH_AND_MOTION)
        XCTAssertEqual(prefs.getString("shootingControls", nil), "touch_motion")
        XCTAssertEqual(ShootingControlsWindow.method(context), ShootingControls.Method.TOUCH_AND_MOTION)
    }

    func testEachShootingGameKeepsItsOwnExplainedMark() {
        XCTAssertEqual(ShootingControlsWindow.seenGames(context: context), [])
        ShootingControlsWindow.markSeen(context: context, game: ShootingControls.Game.HORSE)
        XCTAssertTrue(prefs.getBoolean("controlsSeenHorse", false))
        XCTAssertEqual(ShootingControlsWindow.seenGames(context), [ShootingControls.Game.HORSE])
        ShootingControlsWindow.markSeen(context: context, game: ShootingControls.Game.PRACTICE)
        XCTAssertEqual(ShootingControlsWindow.seenGames(context: context),
                       [ShootingControls.Game.HORSE, ShootingControls.Game.PRACTICE])
    }

    func testTheMethodNamesAreTheStringResources() {
        XCTAssertEqual(ShootingControlsWindow.methodName(context: context, method: ShootingControls.Method.TOUCH_AND_MOTION),
                       getString(R.string.minik_swish_controls_method_motion))
        XCTAssertEqual(ShootingControlsWindow.methodName(context, ShootingControls.Method.TOUCH_ONLY),
                       getString(R.string.minik_swish_controls_method_touch))
    }

    func testHorsesShotStyleIsReadFromTheSamePreferences() {
        let before = prefs.getBoolean(HorseShotChoice.PREF_JUMP, false)
        defer { prefs.edit().putBoolean(HorseShotChoice.PREF_JUMP, before).commit() }
        prefs.edit().putBoolean(HorseShotChoice.PREF_JUMP, true).commit()
        XCTAssertTrue(ShootingControlsWindow.horseJump(context: context))
        prefs.edit().putBoolean(HorseShotChoice.PREF_JUMP, false).commit()
        XCTAssertFalse(ShootingControlsWindow.horseJump(context))
    }
}
