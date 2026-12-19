import Foundation

// Port of game/DunkReach.kt (Android 6b21d6b; new in 30884dd), statement by statement. Kotlin `object DunkReach` -> an
// enum with static members (`const val` -> `static let`, the Kotlin-private G is internal). Every function has the
// labelled form (the Kotlin parameter names) and the positional form. Float maths in the Kotlin operation order;
// kotlin.math sqrt on Float is `ksqrt` (computed in Double like the JVM).

/**
 * Dunk or one-hand finish (owner 2026-12-03, bb7.png: "He just jumps with his hand through the basket like the basket is
 * air. Players that jumped from too far to dunk, or too short and without a jump that can help them dunk, should throw
 * with one hand near the basket (not through the basket).").
 *
 * Real-world metres. A dunk needs the hand [HAND_OVER_RIM_M] over the 3.05 m rim at the top of the jump to push the
 * ball down: PlayerBody.aboveRimM (height x 1.33 standing reach plus the jump of the Jumping rating). From the take-off
 * the body flies on at the run's speed until the top of the jump, and the hand meets the ball over the front of the rim
 * an arm ahead of the body: a take-off further from the rim than that cannot end over the rim.
 */
enum DunkReach {
    /** The hand over the rim at the top of a dunk. */
    static let HAND_OVER_RIM_M: Float = 0.15
    /** Speed along the floor at take-off (m/s), and the hand ahead of the body plus the front half of the rim. */
    static let TAKE_OFF_SPEED_MPS: Float = 3.2
    static let HAND_AHEAD_M: Float = 0.60
    /** Closer than this the hand would come up under the ring: no dunk. */
    static let MIN_TAKE_OFF_M: Float = 0.35
    static let G: Float = 9.8

    /** Furthest take-off (floor metres from the middle of the rim) from which the hand still gets over the rim. */
    static func maxTakeOffM(jumping: Int) -> Float {
        return TAKE_OFF_SPEED_MPS * ksqrt(2 * PlayerBody.verticalJumpM(jumping: jumping) / G) + HAND_AHEAD_M
    }

    /** True when a jump from [takeOffM] by a player [heightM] tall with [jumping] can end with the hand over the rim. */
    static func canDunk(takeOffM: Float, heightM: Float, jumping: Int) -> Bool {
        return PlayerBody.aboveRimM(heightM: heightM, jumping: jumping) >= HAND_OVER_RIM_M &&
            takeOffM >= MIN_TAKE_OFF_M && takeOffM <= maxTakeOffM(jumping: jumping)
    }

    // Kotlin positional call forms.
    static func maxTakeOffM(_ jumping: Int) -> Float { return maxTakeOffM(jumping: jumping) }
    static func canDunk(_ takeOffM: Float, _ heightM: Float, _ jumping: Int) -> Bool {
        return canDunk(takeOffM: takeOffM, heightM: heightM, jumping: jumping)
    }
}
