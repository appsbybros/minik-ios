import AVFoundation
import XCTest
@testable import MinikPlus

/// Android BridgeVideoTest: the bridge's success video speaks the interface language (the owner, 2026-12-28): Hebrew
/// only for a Hebrew interface, English for every other one, and always English in Minik Plus English.
final class LetterBridgeVideoTests: XCTestCase {
    func testHebrewOnlyWhenTheInterfaceIsHebrew() {
        XCTAssertEqual(LetterBridgeVideo.name(interfaceLocale: .hebrew, englishOnly: false), LetterBridgeVideo.hebrew)
        for locale in InterfaceLocaleID.allCases where locale != .hebrew {
            XCTAssertEqual(
                LetterBridgeVideo.name(interfaceLocale: locale, englishOnly: false), LetterBridgeVideo.english,
                locale.rawValue
            )
        }
    }

    func testMinikPlusEnglishAlwaysPlaysTheEnglishVideo() {
        for locale in InterfaceLocaleID.allCases {
            XCTAssertEqual(
                LetterBridgeVideo.name(interfaceLocale: locale, englishOnly: true), LetterBridgeVideo.english,
                locale.rawValue
            )
        }
    }

    /// The tests run in Minik Plus: it has both videos, each with its voice (an MP4's sound track has a "soun"
    /// handler). Minik Plus English's bundle is checked by its last build phase (Scripts/english_only_bundle.py).
    func testMinikPlusHasBothVideosWithTheirVoices() throws {
        XCTAssertFalse(LetterBridgeVideo.isEnglishOnlyApp)
        let hebrew = try XCTUnwrap(LetterBridgeVideo.url(interfaceLocale: .hebrew))
        XCTAssertEqual(hebrew.lastPathComponent, "letter_bridge_success_hebrew.mp4")
        let english = try XCTUnwrap(LetterBridgeVideo.url(interfaceLocale: .english))
        XCTAssertEqual(english.lastPathComponent, "letter_bridge_success_english.mp4")
        XCTAssertEqual(LetterBridgeVideo.url(interfaceLocale: .arabic)?.lastPathComponent, english.lastPathComponent)
        for url in [hebrew, english] {
            XCTAssertNotNil(try Data(contentsOf: url).range(of: Data("soun".utf8)), url.lastPathComponent)
        }
        // The old single video (Hebrew in Minik Plus, silent in Minik Plus English) is gone.
        XCTAssertNil(Bundle.main.url(forResource: "letter_bridge_success", withExtension: "mp4"))
    }

    private func playing(_ player: AVPlayer?) -> String? {
        (player?.currentItem?.asset as? AVURLAsset)?.url.lastPathComponent
    }

    @MainActor
    func testTheBridgesVideoFollowsTheInterfaceLanguage() {
        let letters = LetterBridgeGame(
            language: .english, store: LetterBridgeMemoryStore(), playsMedia: false, loadsVideo: true
        )
        XCTAssertEqual(playing(letters.videoPlayer), "letter_bridge_success_english.mp4")
        letters.interfaceLocale = .hebrew
        XCTAssertEqual(playing(letters.videoPlayer), "letter_bridge_success_hebrew.mp4")
        letters.interfaceLocale = .russian
        XCTAssertEqual(playing(letters.videoPlayer), "letter_bridge_success_english.mp4")
        letters.stop()

        // Number Bridge (and Shape Bridge) play the same video; a child who learns Hebrew with an English interface
        // hears it in English.
        let numbers = SequenceBridgeGame(
            kind: .numbers, language: .hebrew, store: SequenceBridgeMemoryStore(), playsMedia: false, loadsVideo: true
        )
        XCTAssertEqual(playing(numbers.videoPlayer), "letter_bridge_success_english.mp4")
        numbers.interfaceLocale = .hebrew
        XCTAssertEqual(playing(numbers.videoPlayer), "letter_bridge_success_hebrew.mp4")
        numbers.interfaceLocale = .english
        XCTAssertEqual(playing(numbers.videoPlayer), "letter_bridge_success_english.mp4")
        numbers.stop()
    }
}
