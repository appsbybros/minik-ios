import Foundation

// Port of game/StealOdds.kt (Android 6b21d6b; new in d01feaf), statement by statement. Kotlin `object StealOdds` -> an
// enum with static members (`const val` -> `static let`). Every function has the labelled form (the Kotlin parameter
// names) and the positional form. Float maths in the Kotlin operation order; `Int * Float` converts the Int first.

/**
 * Steals (owner, 2026-12-03): "ball handling makes it harder to steal. The one trying to steal depends on the
 * stealing to succeed, even at Tough level."
 *
 * Whether a reach takes the ball comes only from the stealer's Stealing against the ball handler's Ball handling, at
 * every defence level and for the person's steals exactly as for the computer's. The level only changes how often and
 * from how close the computer reaches (DefenseTuning). Pure maths, one rule for both court views.
 */
enum StealOdds {
    /** Equal Stealing and Ball handling: half of the reaches that get to the ball take it. */
    static let EVEN_CHANCE: Float = 0.5

    /** Each point of Stealing above the handler's Ball handling adds this much (and each point below takes it off). */
    static let PER_POINT: Float = 0.015

    static let MIN_CHANCE: Float = 0.05
    static let MAX_CHANCE: Float = 0.95

    /**
     * In a team game a reach has no hand-meets-ball test: this share of the reaches gets a hand to the ball.
     * (The 1-on-1 court tests the hand against the ball itself.)
     */
    static let TEAM_REACH_SHARE: Float = 0.65

    /**
     * Chance that a hand which got to the ball takes it: Kyra (Stealing 88) against Maya (Ball handling 92) 0.44,
     * against Coach 67 (64) 0.86; Coach 67 (Stealing 52) against Kyra (88) 0.05.
     */
    static func contactChance(stealing: Int, ballHandling: Int) -> Float {
        let points = stealing.coerceIn(0, 100) - ballHandling.coerceIn(0, 100)
        return (EVEN_CHANCE + Float(points) * PER_POINT).coerceIn(MIN_CHANCE, MAX_CHANCE)
    }

    /** Chance that a team-game reach takes the ball (before the lead's computer-against-computer scale). */
    static func teamReachChance(stealing: Int, ballHandling: Int) -> Float {
        return TEAM_REACH_SHARE * contactChance(stealing: stealing, ballHandling: ballHandling)
    }

    // Kotlin positional call forms.
    static func contactChance(_ stealing: Int, _ ballHandling: Int) -> Float {
        return contactChance(stealing: stealing, ballHandling: ballHandling)
    }
    static func teamReachChance(_ stealing: Int, _ ballHandling: Int) -> Float {
        return teamReachChance(stealing: stealing, ballHandling: ballHandling)
    }
}
