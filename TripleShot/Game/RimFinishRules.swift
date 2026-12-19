import Foundation

// Port of game/RimFinishRules.kt (Android 6b21d6b, new in 60dbfad; d01feaf: the defender's reach in metres decides the
// contest, BlockRules), statement by statement: RimFinishRules and OpenShotRules.
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels (DESIGN 2.1), and
// every function also has its Kotlin positional call form.
// Numbers: Float maths in the Kotlin operation order (long expressions are split into sequential Float statements,
// never reassociated); `Int * Float` and `Int / Float` convert the Int first; kotlin.math.sqrt on Float goes through
// ksqrt (computed in Double like the JVM).

/**
 * Contested finishes at the rim, one rule for both teams (lead, 2026-12-03; owner: "the same rules for my team and the
 * computer's"). A dunk or layup keeps its free chance when nobody bothers it ("free and close: dunk"); a defender
 * close to the finisher and between him and the rim (or at the rim) takes points off, more for a tall shot-blocker,
 * less against a strong finisher. Real-life guide: free about 90 %, lightly contested 60-70 %, well contested by a tall
 * shot-blocker 40-50 %. Distances are floor metres.
 */
enum RimFinishRules {
    /** A defender this close (or closer) contests fully ... */
    static let FULL_GAP_M: Float = 0.9
    /** ... and from this far away not at all. */
    static let NO_GAP_M: Float = 2.4
    /** Within this much of the finisher's distance to the rim, the defender is level with him (beside him). */
    static let LEVEL_M: Float = 0.4
    /** A defender this close to the rim is "at the rim", wherever the finisher comes from. */
    static let AT_RIM_M: Float = 1.2
    /** Share of the chance a full contest takes away from an average finisher (before the square root). */
    static let MAX_SHARE_LOST: Float = 0.6

    /**
     * How much one defender bothers a finish (0 = not at all .. 1 = fully). [gapM]: defender to finisher;
     * [defenderToRimM]/[finisherToRimM]: each to the middle of the rim; [blocking]: the defender's rating. How high the
     * defender's hand gets against where the finisher lets the ball go (both in real metres, from height and jumping,
     * BlockRules) decides how much a defender in the way can do (owner, 2026-12-03): a short, low-jumping defender
     * hardly bothers a tall, high-jumping finisher.
     */
    static func defenderContest01(
        gapM: Float,
        defenderToRimM: Float,
        finisherToRimM: Float,
        blocking: Int,
        defenderHeightM: Float,
        defenderJumping: Int,
        finisherHeightM: Float,
        finisherJumping: Int
    ) -> Float {
        let proximity: Float = ((NO_GAP_M - gapM) / (NO_GAP_M - FULL_GAP_M)).coerceIn(0, 1)
        if proximity <= 0 { return 0 }
        let position: Float
        if defenderToRimM <= AT_RIM_M || defenderToRimM < finisherToRimM - LEVEL_M {
            position = 1      // between him and the rim
        } else if defenderToRimM <= finisherToRimM + LEVEL_M {
            position = 0.7    // beside him
        } else {
            position = 0.3    // beaten, trailing
        }
        let reach = BlockRules.reach01(finisherHeightM, finisherJumping, defenderHeightM, defenderJumping,
            BlockRules.RIM_FINISH_JUMP_SHARE)
        let size = BlockRules.rimContestSize(reach, blocking)
        return (proximity * position * size).coerceIn(0, 1)
    }

    /** The finisher's touch at the rim (0..1): inside scoring and dunking. */
    static func finishing01(inside: Int, dunking: Int) -> Float {
        let insidePart: Float = inside.coerceIn(0, 100).toFloat() * 0.5
        let dunkingPart: Float = dunking.coerceIn(0, 100).toFloat() * 0.5
        return ((insidePart + dunkingPart) / 100).coerceIn(0, 1)
    }

    /**
     * The make chance of a finish whose free chance is [freePercent], against the strongest [contest01] (already
     * scaled by the defending level, see DefenseTuning.Team.shotContestPenaltyScale). 0 contest = unchanged.
     */
    static func contestedPercent(freePercent: Float, contest01: Float, finishing01: Float) -> Float {
        let c = contest01.coerceIn(0, 1)
        if c <= 0 { return freePercent }
        let resist: Float = (1.1 - 0.3 * finishing01.coerceIn(0, 1)).coerceIn(0.7, 1.1)
        return freePercent * (1 - MAX_SHARE_LOST * resist * ksqrt(c))
    }

    /// Kotlin positional call forms.
    static func defenderContest01(_ gapM: Float, _ defenderToRimM: Float, _ finisherToRimM: Float, _ blocking: Int,
                                  _ defenderHeightM: Float, _ defenderJumping: Int, _ finisherHeightM: Float,
                                  _ finisherJumping: Int) -> Float {
        return defenderContest01(gapM: gapM, defenderToRimM: defenderToRimM, finisherToRimM: finisherToRimM,
                                 blocking: blocking, defenderHeightM: defenderHeightM, defenderJumping: defenderJumping,
                                 finisherHeightM: finisherHeightM, finisherJumping: finisherJumping)
    }
    static func finishing01(_ inside: Int, _ dunking: Int) -> Float {
        return finishing01(inside: inside, dunking: dunking)
    }
    static func contestedPercent(_ freePercent: Float, _ contest01: Float, _ finishing01: Float) -> Float {
        return contestedPercent(freePercent: freePercent, contest01: contest01, finishing01: finishing01)
    }
}

/**
 * Open catch-and-shoot jumpers (lead, 2026-12-03): a computer player who catches the ball open (nobody within
 * [OPEN_M]) and inside his range may shoot it early in the shot clock, not only when the clock runs down. Good
 * shooters do it often, inside players hardly ever, by the rating for that distance.
 */
enum OpenShotRules {
    /** Nobody nearer than this (floor metres): open. */
    static let OPEN_M: Float = 1.5
    /** Below this rating at that distance the player never takes it early. */
    static let MIN_RATING = 62
    /** The chance for a perfect shooter. */
    static let MAX_CHANCE: Float = 0.75

    /**
     * The chance to shoot an open catch right away. [distM]/[lineM]: floor metres to the basket and to the painted
     * 3-point line there; [nearestDefenderM]: floor metres to the nearest defender.
     */
    static func earlyShotChance(distM: Float, lineM: Float, nearestDefenderM: Float, threePoint: Int,
                                midRange: Int) -> Float {
        if nearestDefenderM < OPEN_M { return 0 }
        if distM > lineM + AiShotPolicy.MAX_BEYOND_LINE_M { return 0 }      // out of range
        if distM <= TeamCourtMetres.INSIDE_RANGE_M { return 0 }             // close in: the rim rules decide
        let rating = AiShotPolicy.isThree(distanceM: distM, threeLineM: lineM) ? threePoint : midRange
        return ((rating - MIN_RATING).toFloat() / 30).coerceIn(0, 1) * MAX_CHANCE
    }

    /// Kotlin positional call form.
    static func earlyShotChance(_ distM: Float, _ lineM: Float, _ nearestDefenderM: Float, _ threePoint: Int,
                                _ midRange: Int) -> Float {
        return earlyShotChance(distM: distM, lineM: lineM, nearestDefenderM: nearestDefenderM,
                               threePoint: threePoint, midRange: midRange)
    }
}
