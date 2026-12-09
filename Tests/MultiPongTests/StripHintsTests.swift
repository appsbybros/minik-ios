import XCTest
@testable import MinikMultiPingPong

// Android cross/StripHintsTest.kt (MinikCrossPong 5d4719b, landscape strip).

/// v36 coordinator: in the landscape strip a serve or return hint that does not fit at 11 points gives way to the plain status of
/// that moment ("Your serve", "The ball is coming to you!"), in every language the game speaks.
final class StripHintsTests: XCTestCase {
    override func tearDown() {
        MPText.configure("en")
        super.tearDown()
    }

    // Kotlin: everyServeAndReturnHintFallsBackToItsPlainStatusInEveryLanguage
    func testEveryServeAndReturnHintFallsBackToItsPlainStatusInEveryLanguage() {
        for lang in ["en", "he", "es", "ar", "hi", "nl"] {
            MPText.configure(lang)
            let he = lang == "he"
            let serve = MPText.t("Your serve", "ההגשה שלכם", he)
            let ball = MPText.t("The ball is coming to you!", "הכדור בדרך אליכם!", he)
            if lang != "en" {
                XCTAssertNotEqual("Your serve", serve, lang)
                XCTAssertNotEqual("The ball is coming to you!", ball, lang)
            }
            for c in CrossControl.allCases {
                for players in 2...4 {
                    let s = CrossText.serveHint(c, players: players, hebrew: he), r = CrossText.returnHint(c, players: players, hebrew: he)
                    XCTAssertEqual(s, LandscapeStrip.stripStatus(s, LandscapeStrip.hints()) { _ in true }, "\(lang) \(c) \(players)")
                    XCTAssertEqual(serve, LandscapeStrip.stripStatus(s, LandscapeStrip.hints()) { _ in false }, "\(lang) \(c) \(players)")
                    XCTAssertEqual(ball, LandscapeStrip.stripStatus(r, LandscapeStrip.hints()) { _ in false }, "\(lang) \(c) \(players)")
                }
            }
        }
    }
}
