import Foundation

// Port of game/TeamDefenseLevels.kt (Android fea74ed, new in cd8882f / 6735fa6), statement by statement.
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels (DESIGN 2.1), and
// every function also has its Kotlin positional call form. A Kotlin `FloatArray` result is `[Float]`.
// Numbers: Float maths in the Kotlin operation order; kotlin.math.hypot on Float goes through khypot and
// kotlin.math.min(Float, Float) through kmin (Math.min).

/**
 * Which [DefenseLevel] each team's computer defenders play in a team game (lead's decision, 2026-12-03).
 *
 * The level chosen in the game setup is how closely the computer team guards the person's team, so Easy stays the
 * easiest and Tough the hardest for the person. The person's own computer teammates always defend at
 * [PERSONS_TEAMMATES_LEVEL], whatever level is chosen: at Tough (the old behaviour) they stole almost every
 * computer possession, so the computer team's offence never got going.
 */
enum TeamDefenseLevels {
    /** The person's computer teammates defend at this level. One-line switch. */
    static let PERSONS_TEAMMATES_LEVEL: DefenseLevel = DefenseLevel.NORMAL

    /** The level a defender plays: [chosen] for the computer team, [PERSONS_TEAMMATES_LEVEL] for the person's team. */
    static func levelFor(defenderOnPersonsTeam: Bool, chosen: DefenseLevel) -> DefenseLevel {
        return defenderOnPersonsTeam ? PERSONS_TEAMMATES_LEVEL : chosen
    }

    /**
     * Steal and interception success of a computer defender against a ball that a computer player holds or passes
     * (lead, 2026-12-03: at most about 30 % of the computer team's possessions may end in a steal). The person's own
     * ball - dribbling or passing - and the person's own steals are never scaled: what the person faces at each level
     * stays exactly as it was.
     */
    static let COMPUTER_ON_COMPUTER_STEAL_SCALE: Float = 0.3

    static func stealScale(defenderIsComputer: Bool, ballIsComputers: Bool) -> Float {
        return defenderIsComputer && ballIsComputers ? COMPUTER_ON_COMPUTER_STEAL_SCALE : 1
    }

    /**
     * Rim help by the person's computer teammates: when a computer ball handler gets this close to the basket (floor
     * metres), one of them who is not guarding him steps into the way to the rim, so the computer team's drives meet a
     * second defender (fewer free dunks, more kick-outs). It never applies when the person has the ball.
     */
    static let RIM_HELP_M: Float = 3.4
    /** The helper stands this far out from the middle of the basket, toward the handler. */
    static let RIM_HELP_SPOT_M: Float = 1.1

    static func needsRimHelp(handlerIsComputer: Bool, handlerToRimM: Float) -> Bool {
        return handlerIsComputer && handlerToRimM <= RIM_HELP_M
    }

    /**
     * Where the rim helper stands, as floor metres from the basket (lateral, toward the court), for a handler at
     * ([handlerLat], [handlerToward]) from the basket: on the line from the rim to the handler.
     */
    static func rimHelpSpot(handlerLat: Float, handlerToward: Float) -> [Float] {
        let d = khypot(handlerLat, handlerToward)
        if d < 0.01 { return [0, RIM_HELP_SPOT_M] }
        let k: Float = kmin(RIM_HELP_SPOT_M, d * 0.6) / d
        return [handlerLat * k, handlerToward * k]
    }

    /// Kotlin positional call forms.
    static func levelFor(_ defenderOnPersonsTeam: Bool, _ chosen: DefenseLevel) -> DefenseLevel {
        return levelFor(defenderOnPersonsTeam: defenderOnPersonsTeam, chosen: chosen)
    }
    static func stealScale(_ defenderIsComputer: Bool, _ ballIsComputers: Bool) -> Float {
        return stealScale(defenderIsComputer: defenderIsComputer, ballIsComputers: ballIsComputers)
    }
    static func needsRimHelp(_ handlerIsComputer: Bool, _ handlerToRimM: Float) -> Bool {
        return needsRimHelp(handlerIsComputer: handlerIsComputer, handlerToRimM: handlerToRimM)
    }
    static func rimHelpSpot(_ handlerLat: Float, _ handlerToward: Float) -> [Float] {
        return rimHelpSpot(handlerLat: handlerLat, handlerToward: handlerToward)
    }
}
