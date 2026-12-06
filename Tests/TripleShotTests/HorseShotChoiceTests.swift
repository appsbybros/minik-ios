import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test HorseShotChoiceTest.kt (Android 2ba5512, app/src/test/.../game): the same cases, plus
// the two preference keys the game fragment reads and writes ("basketball_controls" preferences).

final class HorseShotChoiceTests: XCTestCase {
    func testTheShotStyleWindowOpensByItselfOnlyUntilAStyleIsPickedOrTheWindowWasShown() {
        XCTAssertTrue(HorseShotChoice.askAtStart(pickedBefore: false, askedBefore: false))
        XCTAssertFalse(HorseShotChoice.askAtStart(pickedBefore: true, askedBefore: false))
        XCTAssertFalse(HorseShotChoice.askAtStart(pickedBefore: false, askedBefore: true))
        XCTAssertFalse(HorseShotChoice.askAtStart(pickedBefore: true, askedBefore: true))
    }

    func testThePreferenceKeysAreAndroids() {
        XCTAssertEqual(HorseShotChoice.PREF_JUMP, "horseJump")
        XCTAssertEqual(HorseShotChoice.PREF_ASKED, "horseShotChoiceAsked")
    }
}
