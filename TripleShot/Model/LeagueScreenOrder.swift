import Foundation

// Port of model/LeagueScreenOrder.kt (Android 26e145b; new in aada212), statement by statement (Kotlin lines 1-24).
// Kotlin `object LeagueScreenOrder` -> an enum with static members; the nested `enum class Section` is a `String,
// KotlinEnum` enum whose raw value is the Kotlin name. `sections` has the labelled form (the Kotlin parameter name) and
// the positional form the league screen calls.

/**
 * The order of the league screen's cards under its picture (owner 2026-12-09, item 6.2): once the player's team has
 * played at least one league match, the league table comes first, before the team's players; before the first match
 * the screen keeps its old order (the team's players, the next match, then the table).
 *
 * Plain Kotlin, so the iOS port can copy it.
 */
enum LeagueScreenOrder {
    enum Section: String, KotlinEnum {
        /** The player's own team: its players and their ratings. */
        case OWN_ROSTER
        /** The next match (with the opponent's players and "Play league match"), or the season's end. */
        case NEXT_MATCH
        /** The league table. */
        case TABLE
    }

    /** The cards in order, from the number of league matches the player's team has played. */
    static func sections(playedByPlayer: Int) -> [Section] {
        return playedByPlayer >= 1
            ? [Section.TABLE, Section.OWN_ROSTER, Section.NEXT_MATCH]
            : [Section.OWN_ROSTER, Section.NEXT_MATCH, Section.TABLE]
    }

    /// Kotlin positional call form `LeagueScreenOrder.sections(playedByPlayer)`.
    static func sections(_ playedByPlayer: Int) -> [Section] {
        return sections(playedByPlayer: playedByPlayer)
    }
}
