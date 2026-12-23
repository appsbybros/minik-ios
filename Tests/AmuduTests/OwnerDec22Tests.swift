import XCTest
@testable import MinikAmudu

/// Port of Android `OwnerDec22Test.kt` (Spud 0.35): the owner's notes of 2026-12-22, the time to choose a nickname
/// and the time-to-act wording.
final class OwnerDec22Tests: XCTestCase {
    func testChoosingANicknameTakesTwoMinutesSinceDecember23() throws {
        // 39 s in 0.35-0.36; two minutes since the owner's notes of 2026-12-23 (OwnerDec23Tests has the room rules' side).
        XCTAssertEqual(120.0, try GameConfig().huddleSeconds)
        // A room's config from an older app without the value, and one saved with it, both read right.
        var withoutValue = AmuduCodec.config(try GameConfig())
        withoutValue.removeValue(forKey: "huddleSeconds")
        withoutValue.removeValue(forKey: "nicknameSeconds")
        XCTAssertEqual(120.0, try AmuduCodec.readConfig(withoutValue).huddleSeconds)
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

    /// The landing ring is shown only on the called player's own screen; in a bot's turn, or another online player's
    /// turn, the others see only the ball's shadow (the owner, 2026-12-22; Android Spud 0.36).
    func testTheLandingRingIsOnlyOnTheCalledPlayersOwnScreen() throws {
        let e = try AmuduEngine(members: [Member("me", "miniko", "Alex"), Member("bot", "kyra", "Kyra", bot: true),
                                          Member("friend", "mia", "Dana")],
                                config: GameConfig(scene: .beach, participants: 3, actionSeconds: 0))
        e.phase = .air
        e.called = "me"
        XCTAssertTrue(LandingRing.visible(e, "me"))
        XCTAssertFalse(LandingRing.visible(e, "friend"))
        e.called = "bot"
        XCTAssertFalse(LandingRing.visible(e, "me"))
        XCTAssertFalse(LandingRing.visible(e, "friend"))
        e.called = "friend"
        XCTAssertTrue(LandingRing.visible(e, "friend"))
        XCTAssertFalse(LandingRing.visible(e, "me"))
        // After the ball lands, the called player still sees it marked while fetching it.
        e.phase = .retrieve
        e.called = "me"
        XCTAssertTrue(LandingRing.visible(e, "me"))
        XCTAssertFalse(LandingRing.visible(e, "friend"))
        for p in Phase.allCases where p != .air && p != .retrieve {
            e.phase = p
            XCTAssertFalse(LandingRing.visible(e, "me"), p.rawValue)
        }
        e.phase = .air
        e.called = ""
        XCTAssertFalse(LandingRing.visible(e, ""))
    }
}
