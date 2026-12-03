import Foundation

// Port of game/BlockRules.kt (Android 6b21d6b; new in d01feaf, computer blocks of jump shots in 9a6e3a4, rarer in
// 857d370), statement by statement. Kotlin `object BlockRules` -> an enum with static members (`const val` ->
// `static let`). Every function has the labelled form (the Kotlin parameter names) and the positional form, with the
// Kotlin default arguments on both. Float maths in the Kotlin operation order (long expressions are split into
// sequential Float statements, never reassociated); `Float * Int` converts the Int first.

/**
 * Blocks (owner, 2026-12-03): "a short player with low jump should be very hard to block a high thrower with high
 * jumping, and of course the defender's blocking should also matter".
 *
 * The shooter lets the ball go at [releaseHeightM] (his height and part of his jump for a jump shot, the whole jump
 * at the rim); the defender's hand gets to [PlayerBody.rimReachM] (his height and his whole jump). The difference
 * (the margin) says whether the hand can get to the ball at all ([reach01]); the Blocking rating says how well he
 * times it ([skill01]). Real metres, pure maths, one rule for both teams and for every mode.
 */
enum BlockRules {
    /** The ball leaves the hands this far below the shooter's standing reach (arms not quite straight). */
    static let RELEASE_BELOW_REACH_M: Float = 0.15

    /** A jump shot is let go near the top of the jump: this share of the vertical jump. */
    static let JUMP_SHOT_JUMP_SHARE: Float = 0.7

    /** A layup, dunk or alley-oop finish uses the whole jump. */
    static let RIM_FINISH_JUMP_SHARE: Float = 1.0

    /** The defender's highest hand this far (or more) below the release point never gets to the ball... */
    static let NO_REACH_MARGIN_M: Float = -0.35

    /** ...and this far above it always does. Two equal players at a jump shot are at about +0.35 m. */
    static let FULL_REACH_MARGIN_M: Float = 0.45

    /** Where the shooter lets the ball go, real metres above the floor. */
    static func releaseHeightM(heightM: Float, jumping: Int, jumpShare: Float = BlockRules.JUMP_SHOT_JUMP_SHARE) -> Float {
        let reach = PlayerBody.standingReachM(heightM: heightM) - RELEASE_BELOW_REACH_M
        return reach + PlayerBody.verticalJumpM(jumping: jumping) * jumpShare
    }

    /** How far the defender's highest hand gets above the release point, real metres (negative: below it). */
    static func marginM(
        shooterHeightM: Float,
        shooterJumping: Int,
        defenderHeightM: Float,
        defenderJumping: Int,
        jumpShare: Float = BlockRules.JUMP_SHOT_JUMP_SHARE
    ) -> Float {
        return PlayerBody.rimReachM(heightM: defenderHeightM, jumping: defenderJumping) -
            releaseHeightM(heightM: shooterHeightM, jumping: shooterJumping, jumpShare: jumpShare)
    }

    /** 0 = the hand cannot get to the ball, 1 = it easily can. */
    static func reach01(
        shooterHeightM: Float,
        shooterJumping: Int,
        defenderHeightM: Float,
        defenderJumping: Int,
        jumpShare: Float = BlockRules.JUMP_SHOT_JUMP_SHARE
    ) -> Float {
        let margin = marginM(
            shooterHeightM: shooterHeightM,
            shooterJumping: shooterJumping,
            defenderHeightM: defenderHeightM,
            defenderJumping: defenderJumping,
            jumpShare: jumpShare
        )
        return ((margin - NO_REACH_MARGIN_M) / (FULL_REACH_MARGIN_M - NO_REACH_MARGIN_M)).coerceIn(0, 1)
    }

    /** The Blocking rating's share: 0.4 for a rating of 0, 1.0 for 100. */
    static func skill01(blocking: Int) -> Float { return 0.4 + 0.6 * Float(blocking.coerceIn(0, 100)) / 100 }

    /** The person's block tap in a team game succeeds at most this often (a tall, perfect blocker). */
    static let TEAM_TAP_MAX_CHANCE: Float = 0.45

    /** A defender next to an alley-oop catcher blocks it at most this often (the old fixed 28 % for big blockers). */
    static let ALLEY_OOP_MAX_CHANCE: Float = 0.32

    /** Chance that a block attempt within reach takes the ball: [maxChance] x reach x skill. */
    static func blockChance(reach01: Float, blocking: Int, maxChance: Float = BlockRules.TEAM_TAP_MAX_CHANCE) -> Float {
        return maxChance * reach01.coerceIn(0, 1) * skill01(blocking: blocking)
    }

    /**
     * How strongly a defender at the rim bothers a finish (RimFinishRules' size factor, 0.3..1.2): a body in the way
     * always bothers a little; a tall, high-jumping shot-blocker a lot.
     */
    static func rimContestSize(reach01: Float, blocking: Int) -> Float {
        let skill: Float = 0.5 + 0.5 * Float(blocking.coerceIn(0, 100)) / 100
        return (0.3 + 0.9 * reach01.coerceIn(0, 1) * skill).coerceIn(0.3, 1.2)
    }

    /**
     * The 1-on-1 defender's hand is a ball-vs-hand collision; this scales its radius. 0 when the hand cannot get to
     * the ball, 1 for two equal players, up to 1.15.
     */
    static func handRadiusScale(reach01: Float) -> Float { return (reach01.coerceIn(0, 1) * 1.15).coerceAtMost(1.15) }

    // -----------------------------------------------------------------------------------------------
    // Computer defenders against jump shots in team games (lead, 2026-12-03). The same reach rule both
    // ways: a short, low-jumping defender hardly ever blocks a tall, high-jumping shooter, and the other
    // way round he blocks the most. Real life: about 5-8 % of jump shots are blocked, more by a tall
    // shot-blocker close in front of the shooter.
    // -----------------------------------------------------------------------------------------------

    /** A defender this close (floor metres) or closer is right on the shooter... */
    static let CONTEST_FULL_GAP_M: Float = 0.9

    /** ...and from this far he cannot get to the ball at all. */
    static let CONTEST_NO_GAP_M: Float = 1.8

    /** A defender who goes up and whose hand gets there blocks at most this often (a tall, perfect blocker). */
    static let JUMP_SHOT_MAX_CHANCE: Float = 0.20

    /** A fadeaway takes the ball away from the defender: his reach counts this much. */
    static let FADEAWAY_REACH_SCALE: Float = 0.5

    /** A shot drifting sideways is a little harder to get to. */
    static let DRIFT_REACH_SCALE: Float = 0.8

    /** 1 when the defender is right on the shooter, 0 from [CONTEST_NO_GAP_M] away. */
    static func closeness01(gapM: Float) -> Float {
        return ((CONTEST_NO_GAP_M - gapM) / (CONTEST_NO_GAP_M - CONTEST_FULL_GAP_M)).coerceIn(0, 1)
    }

    /**
     * Where the defender stands: [forwardM] is how far he is from the shooter toward the basket, [gapM] how far
     * from the shooter at all. In front (between him and the basket) 1, beside 0.6, behind him 0.
     */
    static func position01(forwardM: Float, gapM: Float) -> Float {
        if forwardM >= 0.3 * gapM {
            return 1
        } else if forwardM >= -0.2 * gapM {
            return 0.6
        } else {
            return 0
        }
    }

    /**
     * Chance that a computer defender goes up to block a jump shot: his Block aggression (a bot tendency), how close
     * and where he is, times [levelScale] (the defence level's shot contest scale: an easier level goes up less).
     */
    static func goesUpChance(blockAggression: Int, closeness01: Float, position01: Float, levelScale: Float) -> Float {
        let eager: Float = 0.35 + 0.55 * Float(blockAggression.coerceIn(0, 100)) / 100
        var chance = eager * closeness01.coerceIn(0, 1)
        chance = chance * position01.coerceIn(0, 1)
        chance = chance * levelScale.coerceIn(0, 1)
        return chance.coerceIn(0, 1)
    }

    /** Chance that a defender who went up blocks the jump shot: reach (height and jump, [reach01]) and Blocking. */
    static func jumpShotBlockChance(reach01: Float, blocking: Int) -> Float {
        return blockChance(reach01: reach01, blocking: blocking, maxChance: JUMP_SHOT_MAX_CHANCE)
    }

    /**
     * How much a close defender's contest counts against a jump shot, from his reach against the release point:
     * about 1 for two equal players, 1.05 for a defender who easily gets up there, 0.55 for one who cannot.
     */
    static func jumpShotContestSize(reach01: Float) -> Float {
        return (0.55 + 0.5 * reach01.coerceIn(0, 1)).coerceIn(0.55, 1.05)
    }

    // Kotlin positional call forms.
    static func releaseHeightM(_ heightM: Float, _ jumping: Int,
                               _ jumpShare: Float = BlockRules.JUMP_SHOT_JUMP_SHARE) -> Float {
        return releaseHeightM(heightM: heightM, jumping: jumping, jumpShare: jumpShare)
    }
    static func marginM(_ shooterHeightM: Float, _ shooterJumping: Int, _ defenderHeightM: Float, _ defenderJumping: Int,
                        _ jumpShare: Float = BlockRules.JUMP_SHOT_JUMP_SHARE) -> Float {
        return marginM(shooterHeightM: shooterHeightM, shooterJumping: shooterJumping, defenderHeightM: defenderHeightM,
                       defenderJumping: defenderJumping, jumpShare: jumpShare)
    }
    static func reach01(_ shooterHeightM: Float, _ shooterJumping: Int, _ defenderHeightM: Float, _ defenderJumping: Int,
                        _ jumpShare: Float = BlockRules.JUMP_SHOT_JUMP_SHARE) -> Float {
        return reach01(shooterHeightM: shooterHeightM, shooterJumping: shooterJumping, defenderHeightM: defenderHeightM,
                       defenderJumping: defenderJumping, jumpShare: jumpShare)
    }
    static func skill01(_ blocking: Int) -> Float { return skill01(blocking: blocking) }
    static func blockChance(_ reach01: Float, _ blocking: Int,
                            _ maxChance: Float = BlockRules.TEAM_TAP_MAX_CHANCE) -> Float {
        return blockChance(reach01: reach01, blocking: blocking, maxChance: maxChance)
    }
    static func rimContestSize(_ reach01: Float, _ blocking: Int) -> Float {
        return rimContestSize(reach01: reach01, blocking: blocking)
    }
    static func handRadiusScale(_ reach01: Float) -> Float { return handRadiusScale(reach01: reach01) }
    static func closeness01(_ gapM: Float) -> Float { return closeness01(gapM: gapM) }
    static func position01(_ forwardM: Float, _ gapM: Float) -> Float { return position01(forwardM: forwardM, gapM: gapM) }
    static func goesUpChance(_ blockAggression: Int, _ closeness01: Float, _ position01: Float, _ levelScale: Float) -> Float {
        return goesUpChance(blockAggression: blockAggression, closeness01: closeness01, position01: position01,
                            levelScale: levelScale)
    }
    static func jumpShotBlockChance(_ reach01: Float, _ blocking: Int) -> Float {
        return jumpShotBlockChance(reach01: reach01, blocking: blocking)
    }
    static func jumpShotContestSize(_ reach01: Float) -> Float { return jumpShotContestSize(reach01: reach01) }
}
