import Foundation

// Port of game/BlockHand.kt (Android 890dd28, new there), statement by statement. Kotlin `object BlockHand` -> an enum with
// static members (`const val` -> `static let`). A Kotlin `FloatArray` is a `[Float]`; `Float.MAX_VALUE` is
// `Float.greatestFiniteMagnitude`; `PI.toFloat()` is `Float(Double.pi)`. kotlin.math `sin` / `cos` / `hypot` on Float
// compute in Double like the JVM (`ksin`, `kcos`, `khypot`). Float maths in the Kotlin operation order. Every function
// has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin default arguments.

/**
 * Where a 1-on-1 blocker's raised hand is, and how much of it still gets the ball (owner 2026-12-06: "change it", height
 * and ratings decide, not the old block picture).
 *
 * Before, a 1-on-1 block was decided at the ball point of each character's old block picture (the old drawing with both
 * arms up), so the drawing decided most of the odds: Dunkicorn's hands were drawn high, Kyra's old picture held the ball
 * at her chest and she practically never blocked. Now the hand comes from the body, in real metres, the same way for the
 * person and the computer:
 * - Height: the standing reach ([PlayerBody.standingReachM]) with the arm raised [ARM_FORWARD_DEG] forward of straight
 *   up, toward the shooter. A shot-blocker reaches up and out toward the ball, not straight up: the hand is [forwardM]
 *   (0.15 x the height) in front of the body and at most [dropM] (0.03 x the height) below the straight-up reach.
 * - Jumping: the vertical jump ([PlayerBody.verticalJumpM]) on the game's block-jump curve ([jump01]: up and down again
 *   in [JUMP_MS], highest in the middle). That is the highest the hand gets at each moment ([handHeightM]); for a ball
 *   that comes lower the blocker brings the hand down to it, as far as shoulder height ([lowestHandM], [HAND_DOWN_PER_HEIGHT]
 *   of the height lower). So a taller or higher-jumping blocker always gets to at least the balls a smaller one gets to,
 *   and a ball over the hand's highest point is out of reach.
 * - Blocking: how far from the middle of the hand the ball's centre still gets touched ([touchRadiusM]), with the team
 *   games' share BlockRules.skill01 (0.4 at Blocking 0, 1.0 at 100). In the team games a block is reach x skill
 *   (BlockRules.blockChance); here the reach is the real hand against the real ball, and the skill is the same factor.
 * A shot is blocked when the ball's centre comes within [touchRadiusM] of the hand while the block is on.
 *
 * The 1-on-1 court draws the bodies, their jumps and the shooter's ball in his hand [WORLD_PER_REAL] world metres per real
 * metre (game/PlayerSize), so the hand is put into the world on that scale ([worldOffsetM], [touchRadiusWorldM]).
 * Pure maths for the iOS port; tests in BlockHandTest and OneOnOneBlockOddsTest.
 */
enum BlockHand {
    /** The block jump goes up and comes down in this time (the 1-on-1 court's jump, TripleShotCourtView). */
    static let JUMP_MS: Int64 = 470

    /** Shoulder to fingertips, as a share of the height (an adult's arm is about 0.44 of the height). */
    static let ARM_PER_HEIGHT: Float = 0.44

    /**
     * How far below its highest point the hand can come down to meet a lower ball, as a share of the height: from the
     * raised hand to shoulder height (the standing reach is 1.33 x the height, the shoulders about 0.82 x).
     */
    static let HAND_DOWN_PER_HEIGHT: Float = 0.45

    /** The blocking arm is raised this many degrees forward of straight up, toward the shooter. */
    static let ARM_FORWARD_DEG: Float = 20

    /**
     * The ball's centre must come this close (real metres) to the middle of a Blocking-100 hand: the hand gets squarely
     * on the ball (less than the ball's own 0.12 m radius), a glancing touch does not stop a shot. At Blocking 50 it is
     * 0.063 m, at Blocking 0 0.036 m. Chosen so that 1-on-1 blocks stay as frequent overall as before
     * (OneOnOneBlockOddsTest).
     */
    static let TOUCH_RADIUS_M: Float = 0.09

    /** World metres per real metre of a player's body in the court (PlayerSize.PICTURE_M_PER_REAL_M). */
    static let WORLD_PER_REAL: Float = PlayerSize.PICTURE_M_PER_REAL_M

    private static let armForwardRad: Float = ARM_FORWARD_DEG * Float(Double.pi) / 180

    /** Share of the whole jump the feet are off the floor at [progress01] of the block jump (0 before and after it). */
    static func jump01(progress01: Float) -> Float {
        return progress01 <= 0 || progress01 >= 1 ? 0 : ksin(progress01 * Float(Double.pi))
    }

    /** How far the hand is in front of the body, toward the shooter, real metres. */
    static func forwardM(heightM: Float) -> Float { return heightM * ARM_PER_HEIGHT * ksin(armForwardRad) }

    /** How far below the straight-up standing reach the forward-raised hand is, real metres. */
    static func dropM(heightM: Float) -> Float { return heightM * ARM_PER_HEIGHT * (1 - kcos(armForwardRad)) }

    /** How high the middle of the hand gets above the floor at [progress01] of the block jump, real metres. */
    static func handHeightM(heightM: Float, jumping: Int, progress01: Float) -> Float {
        return PlayerBody.standingReachM(heightM: heightM) - dropM(heightM: heightM) +
            PlayerBody.verticalJumpM(jumping: jumping) * jump01(progress01: progress01)
    }

    /** The lowest the hand comes down to a ball at [progress01] of the block jump (shoulder height), real metres. */
    static func lowestHandM(heightM: Float, jumping: Int, progress01: Float) -> Float {
        return handHeightM(heightM: heightM, jumping: jumping, progress01: progress01) - heightM * HAND_DOWN_PER_HEIGHT
    }

    /** How far from the middle of the hand the ball's centre is still touched, real metres. */
    static func touchRadiusM(blocking: Int) -> Float { return TOUCH_RADIUS_M * BlockRules.skill01(blocking: blocking) }

    /** [touchRadiusM] in the court's world metres. */
    static func touchRadiusWorldM(blocking: Int) -> Float { return touchRadiusM(blocking: blocking) * WORLD_PER_REAL }

    /**
     * The hand from the blocker's feet in the court's world metres (x, up, z), when the shooter's feet are [towardX],
     * [towardZ] world metres away on the floor (straight up when they are on the same spot) and the ball is [ballWorldY]
     * world metres high: at the ball's height when the hand can get there ([lowestHandM] to [handHeightM]), else as near
     * as it gets. Without a ball, the hand's highest point.
     */
    static func worldOffsetM(heightM: Float, jumping: Int, progress01: Float, towardX: Float, towardZ: Float,
                             ballWorldY: Float = Float.greatestFiniteMagnitude) -> [Float] {
        let distance = khypot(towardX, towardZ)
        let forward = forwardM(heightM: heightM) * WORLD_PER_REAL
        let ux: Float = distance > 0.001 ? towardX / distance : 0
        let uz: Float = distance > 0.001 ? towardZ / distance : 0
        let y = ballWorldY.coerceIn(lowestHandM(heightM: heightM, jumping: jumping, progress01: progress01) * WORLD_PER_REAL,
                                    handHeightM(heightM: heightM, jumping: jumping, progress01: progress01) * WORLD_PER_REAL)
        return [ux * forward, y, uz * forward]
    }

    /** True when the ball's centre, ([dx], [dy], [dz]) world metres from the middle of the hand, touches the hand. */
    static func touches(dx: Float, dy: Float, dz: Float, blocking: Int) -> Bool {
        let r = touchRadiusWorldM(blocking: blocking)
        return dx * dx + dy * dy + dz * dz <= r * r
    }

    // Kotlin positional call forms.
    static func jump01(_ progress01: Float) -> Float { return jump01(progress01: progress01) }
    static func forwardM(_ heightM: Float) -> Float { return forwardM(heightM: heightM) }
    static func dropM(_ heightM: Float) -> Float { return dropM(heightM: heightM) }
    static func handHeightM(_ heightM: Float, _ jumping: Int, _ progress01: Float) -> Float {
        return handHeightM(heightM: heightM, jumping: jumping, progress01: progress01)
    }
    static func lowestHandM(_ heightM: Float, _ jumping: Int, _ progress01: Float) -> Float {
        return lowestHandM(heightM: heightM, jumping: jumping, progress01: progress01)
    }
    static func touchRadiusM(_ blocking: Int) -> Float { return touchRadiusM(blocking: blocking) }
    static func touchRadiusWorldM(_ blocking: Int) -> Float { return touchRadiusWorldM(blocking: blocking) }
    static func worldOffsetM(_ heightM: Float, _ jumping: Int, _ progress01: Float, _ towardX: Float, _ towardZ: Float,
                             _ ballWorldY: Float = Float.greatestFiniteMagnitude) -> [Float] {
        return worldOffsetM(heightM: heightM, jumping: jumping, progress01: progress01, towardX: towardX, towardZ: towardZ,
                            ballWorldY: ballWorldY)
    }
    static func touches(_ dx: Float, _ dy: Float, _ dz: Float, _ blocking: Int) -> Bool {
        return touches(dx: dx, dy: dy, dz: dz, blocking: blocking)
    }
}
