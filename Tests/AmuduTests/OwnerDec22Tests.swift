import XCTest
@testable import MinikAmudu

/// Port of Android `OwnerDec22Test.kt` (Spud 0.35): the owner's notes of 2026-12-22, the time to choose a nickname
/// and the time-to-act wording.
final class OwnerDec22Tests: XCTestCase {
    func testChoosingANicknameTakesFifteenSecondsMoreThanBefore() throws {
        XCTAssertEqual(39.0, try GameConfig().huddleSeconds)
        // A room's config from an older app without the value, and one saved with it, both read right.
        var withoutValue = AmuduCodec.config(try GameConfig())
        withoutValue.removeValue(forKey: "huddleSeconds")
        XCTAssertEqual(39.0, try AmuduCodec.readConfig(withoutValue).huddleSeconds)
        XCTAssertEqual(24.0, try AmuduCodec.readConfig(AmuduCodec.config(try GameConfig(huddleSeconds: 24.0))).huddleSeconds)
    }

    func testTheTimeToActSaysSecondsInEveryLanguage() {
        let before = AppText.language
        defer { AppText.configure(before) }
        let expected = ["en": "30 seconds", "he": "30 שניות", "es": "30 segundos", "ar": "30 ثانية", "hi": "30 सेकंड", "nl": "30 seconden"]
        for (language, text) in expected {
            AppText.configure(language)
            XCTAssertEqual(text, RuleText.seconds(30), language)
            for n in [20, 45, 60] { XCTAssertFalse(RuleText.seconds(n).hasSuffix(" s"), "\(language) \(n)") }
        }
    }

    func testTheLandingRingIsBlueOnTheSandAndYellowElsewhere() {
        XCTAssertEqual(0xff1f8fff, ArenaView.landingBlue)
        XCTAssertEqual(0xffffe14a, ArenaView.landingYellow)
    }
}
