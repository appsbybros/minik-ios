import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../model/CharacterPickerHintTest.kt (Android 8720cf8, new in a037d16):
// the same cases, plus the two synced hint texts the picker joins (iOS-only check of the resources).

final class CharacterPickerHintTests: XCTestCase {
    func testWhenEveryCharacterCanBeChosenThePendingSentenceIsLeftOut() {
        XCTAssertFalse(CharacterPickerHint.mentionsPendingCharacters([true, true, true]))
        XCTAssertFalse(CharacterPickerHint.mentionsPendingCharacters([]))
    }

    func testACharacterWithoutItsPackBringsTheSentenceBack() {
        XCTAssertTrue(CharacterPickerHint.mentionsPendingCharacters([true, false, true]))
    }

    func testTheHintAndThePendingSentenceAreSeparateTextsInBothLanguages() {
        for language in ["he", "en"] {
            let hint = AResources.text(R.string.minik_swish_character_picker_hint, language: language)
            let pending = AResources.text(R.string.minik_swish_character_picker_pending_hint, language: language)
            XCTAssertFalse(hint.isEmpty, language)
            XCTAssertFalse(pending.isEmpty, language)
            XCTAssertFalse(hint.contains(pending), language)
        }
    }
}
