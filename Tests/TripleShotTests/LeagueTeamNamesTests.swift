import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test LeagueTeamNamesTest.kt (Android 2ba5512, app/src/test/.../game): the same cases and
// names. Kotlin `it in 'א'..'ת'` compares UTF-16 units (U+05D0 ... U+05EA).

final class LeagueTeamNamesTests: XCTestCase {
    /** What versions before 2026-12-02 saved for team ids 1 to 7, in English and in Hebrew. */
    private let savedEnglish = ["Golden Bolts", "Moon Dragons", "Tidal Waves", "Fire Stars", "Night Wolves", "Rainbow Wings", "Sun Lions"]
    private let savedHebrew = ["ברקי הזהב", "דרקוני הירח", "גלי הטורקיז", "כוכבי האש", "זאבי הלילה", "כנפי הקשת", "אריות השמש"]

    func testEveryHouseTeamHasAHebrewAndAnEnglishName() {
        XCTAssertEqual(7, LeagueTeamNames.house.count)
        XCTAssertEqual(savedEnglish, LeagueTeamNames.houseNames(hebrew: false))
        let hebrew = LeagueTeamNames.houseNames(hebrew: true)
        XCTAssertTrue(hebrew.allSatisfy { name in name.utf16.allSatisfy { $0 == 0x20 || (0x05D0...0x05EA).contains($0) } })
        XCTAssertEqual(7, Set(hebrew).count)
        XCTAssertFalse(hebrew.contains(LeagueTeamNames.playerSuggestion.hebrew))
    }

    func testSeasonsSavedInEitherLanguageShowInTheScreensLanguage() {
        for id in 1...7 {
            let i = id - 1
            XCTAssertEqual(LeagueTeamNames.house[i].hebrew, LeagueTeamNames.display(id, savedEnglish[i], hebrew: true))
            XCTAssertEqual(LeagueTeamNames.house[i].hebrew, LeagueTeamNames.display(id, savedHebrew[i], hebrew: true))
            XCTAssertEqual(savedEnglish[i], LeagueTeamNames.display(id, savedHebrew[i], hebrew: false))
            XCTAssertEqual(savedEnglish[i], LeagueTeamNames.display(id, LeagueTeamNames.house[i].hebrew, hebrew: false))
        }
        XCTAssertEqual("הזאבים", LeagueTeamNames.display(5, "Night Wolves", hebrew: true))
    }

    func testTheSuggestedNameFollowsTheLanguageButATypedNameStaysAsTyped() {
        XCTAssertEqual("השביטים", LeagueTeamNames.display(0, "Sky Comets", hebrew: true))
        XCTAssertEqual("Sky Comets", LeagueTeamNames.display(0, "שביטי השמיים", hebrew: false))
        XCTAssertEqual("Hapoel Noa", LeagueTeamNames.display(0, "Hapoel Noa", hebrew: true))
        XCTAssertEqual("מכבי נועה", LeagueTeamNames.display(0, "מכבי נועה", hebrew: false))
        // The player's own team is never renamed to a house name, even if they typed one.
        XCTAssertEqual("Night Wolves", LeagueTeamNames.display(0, "Night Wolves", hebrew: true))
        // A house team saved with an unknown name (a future version) is shown as saved.
        XCTAssertEqual("Comet Kids", LeagueTeamNames.display(3, "Comet Kids", hebrew: true))
    }
}
