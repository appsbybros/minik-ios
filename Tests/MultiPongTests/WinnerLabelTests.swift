import XCTest
@testable import MinikMultiPingPong

// Android pingpong/WinnerLabelTest.kt (MinikCrossPong 0e834a7).
// Name map: Kotlin `MatchResultWords.winnerLabel(id, he, lang)` -> `MPResultWords.winnerLabel(id, hebrew:, language:)`, the same
// for `winnerTitle`; `BotRoster.all` -> `MPRoster.all`.

/// Owner's report Multiplayer_Ping_Pong_Feedback_EN.pdf, section 6 (13 December 2026): "המנצחת:" for a female winner, "המנצח:" for
/// a male one. A person's gender is not known, so a person gets הזוכה (the same letters for both).
final class WinnerLabelTests: XCTestCase {
    // Kotlin: hebrewFollowsTheHousePlayersGender
    func testHebrewFollowsTheHousePlayersGender() {
        for id in ["kyra", "gaya", "mia", "amber", "june"] { XCTAssertEqual("המנצחת: ", MPResultWords.winnerLabel(id, hebrew: true), id) }
        for id in ["minik", "flare", "miniko", "moshiko", "coach67", "comet"] { XCTAssertEqual("המנצח: ", MPResultWords.winnerLabel(id, hebrew: true), id) }
        XCTAssertEqual("הזוכה: ", MPResultWords.winnerLabel(nil, hebrew: true))
        XCTAssertEqual("🏆 המנצחת!", MPResultWords.winnerTitle("mia", hebrew: true)); XCTAssertEqual("🏆 המנצח!", MPResultWords.winnerTitle("flare", hebrew: true))
        XCTAssertEqual("🏆 הזוכה!", MPResultWords.winnerTitle(nil, hebrew: true))
    }

    // Kotlin: everyHousePlayerHasAGender
    func testEveryHousePlayerHasAGender() {
        for c in MPRoster.all { XCTAssertNotEqual("הזוכה: ", MPResultWords.winnerLabel(c.id, hebrew: true), c.id) }
    }

    // Kotlin: otherLanguages
    func testOtherLanguages() {
        XCTAssertEqual("Winner: ", MPResultWords.winnerLabel("mia", hebrew: false, language: "en"))
        XCTAssertEqual("Ganadora: ", MPResultWords.winnerLabel("mia", hebrew: false, language: "es")); XCTAssertEqual("Ganador: ", MPResultWords.winnerLabel("flare", hebrew: false, language: "es"))
        XCTAssertEqual("الفائزة: ", MPResultWords.winnerLabel("mia", hebrew: false, language: "ar")); XCTAssertEqual("الفائز: ", MPResultWords.winnerLabel(nil, hebrew: false, language: "ar"))
        XCTAssertEqual("विजेता: ", MPResultWords.winnerLabel("mia", hebrew: false, language: "hi")); XCTAssertEqual("Winnaar: ", MPResultWords.winnerLabel("mia", hebrew: false, language: "nl"))
        // An English screen on a Hebrew phone stays English.
        XCTAssertEqual("Winner: ", MPResultWords.winnerLabel("mia", hebrew: false, language: "he"))
    }
}
