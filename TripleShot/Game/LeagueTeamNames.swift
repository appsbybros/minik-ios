import Foundation

// Port of game/LeagueTeamNames.kt (Android 2ba5512), statement by statement.
// Kotlin `object LeagueTeamNames` -> an enum with static members; the `data class Name` -> a Hashable struct with the
// same members. Kotlin `String.trim()` (Char.isWhitespace) is AndroidKit `ktrim()`.

/**
 * Names of the house-league teams in English and Hebrew (owner, 2026-12-02: the Hebrew league table showed
 * "Night Wolves", "Sky Comets"...). Hebrew uses short plural team names, the way Israeli fans name a team.
 *
 * A saved season keeps each team's name as it was written when the season was made, in that day's language (see
 * TripleShotLeagueStore; nothing saved changes). The screen shows [display]: a house team's name, and the player's
 * team while it still has the suggested name, in the screen's language. A name the player typed stays as typed.
 */
enum LeagueTeamNames {
    /** One team name: English, Hebrew, and the Hebrew name that older versions saved. */
    struct Name: Hashable {
        let english: String
        let hebrew: String
        let olderHebrew: String

        init(english: String, hebrew: String, olderHebrew: String) {
            self.english = english
            self.hebrew = hebrew
            self.olderHebrew = olderHebrew
        }

        /// Kotlin positional constructor `Name(english, hebrew, olderHebrew)`.
        init(_ english: String, _ hebrew: String, _ olderHebrew: String) {
            self.init(english: english, hebrew: hebrew, olderHebrew: olderHebrew)
        }

        func forLanguage(hebrew: Bool) -> String {
            return hebrew ? self.hebrew : english
        }

        func forLanguage(_ hebrew: Bool) -> String {
            return forLanguage(hebrew: hebrew)
        }

        func matches(saved: String) -> Bool {
            let it = saved.ktrim()
            return it == english || it == hebrew || it == olderHebrew
        }

        func matches(_ saved: String) -> Bool {
            return matches(saved: saved)
        }
    }

    /** The seven house teams, in the order a new season hands them out (team ids 1 to 7). */
    static let house: [Name] = [
        Name("Golden Bolts", "הברקים", "ברקי הזהב"),
        Name("Moon Dragons", "הדרקונים", "דרקוני הירח"),
        Name("Tidal Waves", "הגלים", "גלי הטורקיז"),
        Name("Fire Stars", "הכוכבים", "כוכבי האש"),
        Name("Night Wolves", "הזאבים", "זאבי הלילה"),
        Name("Rainbow Wings", "הנשרים", "כנפי הקשת"),
        Name("Sun Lions", "האריות", "אריות השמש"),
    ]

    /** The name suggested for the player's own team (team id 0). */
    static let playerSuggestion: Name = Name("Sky Comets", "השביטים", "שביטי השמיים")

    /** The house names a new season saves, in the screen's language. */
    static func houseNames(hebrew: Bool) -> [String] {
        return house.map { $0.forLanguage(hebrew) }
    }

    static func houseNames(_ hebrew: Bool) -> [String] {
        return houseNames(hebrew: hebrew)
    }

    /** What the league screens show for team [teamId] saved as [saved]. */
    static func display(teamId: Int, saved: String, hebrew: Bool) -> String {
        let known: Name?
        if teamId == 0 {
            known = playerSuggestion.matches(saved) ? playerSuggestion : nil
        } else {
            known = house.first { $0.matches(saved) }
        }
        return known?.forLanguage(hebrew) ?? saved
    }

    static func display(_ teamId: Int, _ saved: String, hebrew: Bool) -> String {
        return display(teamId: teamId, saved: saved, hebrew: hebrew)
    }

    static func display(_ teamId: Int, _ saved: String, _ hebrew: Bool) -> String {
        return display(teamId: teamId, saved: saved, hebrew: hebrew)
    }
}
