import XCTest
@testable import MinikAmudu

/// Port of Android `SpokenNamesTest`: the Hebrew name Minik is played from the recording, other names by the voice.
final class SpokenNamesTests: XCTestCase {
    func testTheHebrewNameOfTheMinikCharacterIsPlayedFromTheRecording() {
        XCTAssertEqual(SpokenNames.minikHebrew, AmuduCharacters.get("minik").name(hebrew: true))
        XCTAssertTrue(SpokenNames.isHebrewMinik(AmuduCharacters.get("minik").name(hebrew: true)))
        XCTAssertTrue(SpokenNames.isHebrewMinik(" מיניק "))
    }

    func testOtherNamesStayWithThePhoneVoice() {
        XCTAssertFalse(SpokenNames.isHebrewMinik(AmuduCharacters.get("miniko").name(hebrew: true)))
        XCTAssertFalse(SpokenNames.isHebrewMinik("Minik"))
        XCTAssertFalse(SpokenNames.isHebrewMinik("מיניק הגדול"))
    }

    @MainActor func testTheRecordingIsInTheApp() {
        XCTAssertTrue(HebrewStopCalls().isMinikNameReady)
    }
}
