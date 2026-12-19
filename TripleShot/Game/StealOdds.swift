import Foundation

// Port of game/StealOdds.kt (Android b0a04a9; new in d01feaf; 780eaf2: the person's reaches by the Defender level,
// c8a39a6 / 08c9ab5: the computer's reaches by the level), statement by statement (Kotlin lines 1-77). Kotlin
// `object StealOdds` -> an enum with static members (`const val` -> `static let`); a `when` over DefenseLevel is an
// exhaustive `switch`. Every function has the labelled form (the Kotlin parameter names) and the positional form.
// Float maths in the Kotlin operation order; `Int * Float` converts the Int first.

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

    /**
     * The person's reaches against the computer's dribble (owner 2026-12-04: "I couldn't steal"; the lead: a decent
     * stealer on Normal gets a steal now and then, Tough stays hard, ratings stay meaningful): the share of the
     * person's reaches that get a hand on the ball, by the Defender level - the computer's dribblers protect the
     * ball better at Tough. Normal is the team games' share of before ([TEAM_REACH_SHARE]).
     */
    static func personReachShare(level: DefenseLevel) -> Float {
        switch level {
        case .EASY: return 0.85
        case .NORMAL: return TEAM_REACH_SHARE
        case .TOUGH: return 0.45
        }
    }

    /** Chance that one of the person's reaches takes the computer's ball: the level's share, then the ratings. */
    static func personReachChance(stealing: Int, ballHandling: Int, level: DefenseLevel) -> Float {
        return personReachShare(level: level) * contactChance(stealing: stealing, ballHandling: ballHandling)
    }

    /**
     * The computer's reaches against the person's team (lead 2026-12-04: "make it symmetric"; Buddy against Flare stole
     * 6 times in a short 2x2 on Normal): the share of them that get a hand on the ball, by the Defender level, then the
     * ratings decide as for the person. The computer reaches by itself whenever it is close (every 1-2.5 s by the
     * level), many times more often than a person taps, so its share per reach is smaller than the person's.
     * Set from emulator measurements (2x2 Flare and Maya against Buddy and Coach 67, and 1-on-1 Flare against Buddy)
     * for the lead's aims: the computer steals on under 10 % of the person's possessions on Easy, about 10-20 % on
     * Normal and 25-35 % on Tough. Easy also reaches least often and from closest (DefenseTuning).
     */
    static func computerReachShare(level: DefenseLevel) -> Float {
        switch level {
        case .EASY: return COMPUTER_SHARE_EASY
        case .NORMAL: return COMPUTER_SHARE_NORMAL
        case .TOUGH: return COMPUTER_SHARE_TOUGH
        }
    }

    static let COMPUTER_SHARE_EASY: Float = 0.08
    static let COMPUTER_SHARE_NORMAL: Float = 0.10
    static let COMPUTER_SHARE_TOUGH: Float = 0.14

    /** Chance that one of the computer's reaches takes the person's team's ball: the level's share, then the ratings. */
    static func computerReachChance(stealing: Int, ballHandling: Int, level: DefenseLevel) -> Float {
        return computerReachShare(level: level) * contactChance(stealing: stealing, ballHandling: ballHandling)
    }

    // Kotlin positional call forms.
    static func contactChance(_ stealing: Int, _ ballHandling: Int) -> Float {
        return contactChance(stealing: stealing, ballHandling: ballHandling)
    }
    static func teamReachChance(_ stealing: Int, _ ballHandling: Int) -> Float {
        return teamReachChance(stealing: stealing, ballHandling: ballHandling)
    }
    static func personReachShare(_ level: DefenseLevel) -> Float { return personReachShare(level: level) }
    static func personReachChance(_ stealing: Int, _ ballHandling: Int, _ level: DefenseLevel) -> Float {
        return personReachChance(stealing: stealing, ballHandling: ballHandling, level: level)
    }
    static func computerReachShare(_ level: DefenseLevel) -> Float { return computerReachShare(level: level) }
    static func computerReachChance(_ stealing: Int, _ ballHandling: Int, _ level: DefenseLevel) -> Float {
        return computerReachChance(stealing: stealing, ballHandling: ballHandling, level: level)
    }
}
