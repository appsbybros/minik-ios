import Foundation

// Port of game/ShootingControls.kt (Android b0a04a9; new in 5c4a67e), statement by statement (Kotlin lines 1-69).
// Kotlin `object ShootingControls` -> an enum with static members (`const val` / `val` -> `static let`). The two
// `enum class`es are `String, KotlinEnum` enums whose raw value is the Kotlin name; their constructor values (`saved`,
// `seenKey`) are computed properties. Kotlin `Method.values()` / `Game.values()` are `allCases` (declaration order).
// Every function has the labelled form (the Kotlin parameter names) and the positional form.

/**
 * How the shooting games are controlled: free practice, the Shooting Challenge, HORSE and the live rooms (owner
 * 2026-12-04, item 7: "The control, at least in the challenge, is not clear, like the arc, the control with the phone
 * physical rotation and movement. It should show a popup explaining it, and a way to change it. Also it should be
 * changeable from settings").
 *
 * Touch always works: once an answer is chosen, drag on the court (sideways to aim, down for the arc and the power)
 * and let go to shoot. Phone motion works on top of it unless it is turned off: tilt the phone left or right to aim,
 * tilt it back for the arc, flick it forward to shoot; in HORSE tilting also walks the player to a spot. The choice is
 * saved in the [PREFS] preferences and applies to every shooting game (not to 1 on 1 or the team games, which have
 * their own controls).
 *
 * Plain Kotlin, so the iOS app can copy it line by line.
 */
enum ShootingControls {
    /** The control choices. [saved] is the value stored in the preferences: never rename one. */
    enum Method: String, KotlinEnum {
        /** Touch, and the phone's tilt and flick as well (the game's behaviour before 2026-12-04). */
        case TOUCH_AND_MOTION
        /** Touch only: the phone's movement is ignored. */
        case TOUCH_ONLY

        var saved: String {
            switch self {
            case .TOUCH_AND_MOTION: return "touch_motion"
            case .TOUCH_ONLY: return "touch"
            }
        }
    }

    /** The preferences file the shooting controls are saved in (HORSE's shot style is saved there too). */
    static let PREFS = "basketball_controls"

    /** The chosen [Method.saved]. */
    static let PREF_METHOD = "shootingControls"

    static let DEFAULT = Method.TOUCH_AND_MOTION

    /** The method saved as [value]; [DEFAULT] when nothing (or something unknown) was saved. */
    static func fromSaved(value: String?) -> Method {
        return Method.allCases.first(where: { $0.saved == value }) ?? DEFAULT
    }

    /** Whether the phone's tilt and flick aim, shoot and walk with [method]. */
    static func usesMotion(method: Method) -> Bool { return method == Method.TOUCH_AND_MOTION }

    /** The shooting games, each with its own "controls explained" mark. [seenKey] is saved: never rename one. */
    enum Game: String, KotlinEnum {
        case PRACTICE
        case CHALLENGE
        case HORSE
        case LIVE
        case LIVE_HORSE

        var seenKey: String {
            switch self {
            case .PRACTICE: return "controlsSeenPractice"
            case .CHALLENGE: return "controlsSeenChallenge"
            case .HORSE: return "controlsSeenHorse"
            case .LIVE: return "controlsSeenLive"
            case .LIVE_HORSE: return "controlsSeenLiveHorse"
            }
        }
    }

    /** Which [Game] a match is: HORSE or not, live (a room) or local. */
    static func gameFor(practice: Bool, horse: Bool, live: Bool) -> Game {
        if horse && live {
            return Game.LIVE_HORSE
        } else if horse {
            return Game.HORSE
        } else if live {
            return Game.LIVE
        } else if practice {
            return Game.PRACTICE
        } else {
            return Game.CHALLENGE
        }
    }

    /**
     * Whether the controls window opens by itself when [game] starts, given the games whose controls were already
     * explained ([seen]). Every game shows it the first time it is played. A live game's clock is shared with the
     * other players and cannot wait, so a live game shows it only when the same controls were never explained: a
     * live match after practice or the Challenge, or live HORSE after HORSE, starts without it.
     */
    static func showAtStart(game: Game, seen: Set<Game>) -> Bool {
        switch game {
        case .LIVE:
            return !seen.contains(game) && !seen.contains(Game.PRACTICE) && !seen.contains(Game.CHALLENGE)
        case .LIVE_HORSE:
            return !seen.contains(game) && !seen.contains(Game.HORSE)
        default:
            return !seen.contains(game)
        }
    }

    // Kotlin positional call forms.
    static func fromSaved(_ value: String?) -> Method { return fromSaved(value: value) }
    static func usesMotion(_ method: Method) -> Bool { return usesMotion(method: method) }
    static func gameFor(_ practice: Bool, _ horse: Bool, _ live: Bool) -> Game {
        return gameFor(practice: practice, horse: horse, live: live)
    }
    static func showAtStart(_ game: Game, _ seen: Set<Game>) -> Bool { return showAtStart(game: game, seen: seen) }
}
