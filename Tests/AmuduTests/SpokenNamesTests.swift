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

    @MainActor func testTheRecordingIsInTheApp() async {
        let calls = HebrewStopCalls()
        await calls.loaded()
        XCTAssertTrue(calls.isMinikNameReady)
        XCTAssertTrue(calls.isReady(.funny))
        XCTAssertTrue(calls.isReady(.regular))
        XCTAssertTrue(calls.isReady(.female))
    }

    /// The sounds are prepared off the main thread (2026-12-19), and all of them still load.
    @MainActor func testEverySoundIsPreparedAfterLaunch() async {
        let audio = GameAudio()
        await audio.loaded()
        for kind in GameAudio.files.keys {
            XCTAssertTrue(audio.hasSound(kind), kind)
        }
    }
}
