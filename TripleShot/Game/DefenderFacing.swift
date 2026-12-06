import Foundation

// Port of game/DefenderFacing.kt (Android 6b21d6b; new in 30884dd, BoxOut in 2720e9a), statement by statement.
// Kotlin `object DefenderFacing` and `object BoxOut` -> enums with static members (`const val` -> `static let`); the
// `enum class Phase` is a KotlinEnum. Every function has the labelled form (the Kotlin parameter names) and the
// positional form. A Kotlin `Pair<Float, Float>` is a `(first: Float, second: Float)` tuple (nullable: an Optional
// tuple). Float maths in the Kotlin operation order; kotlin.math hypot on Float is `khypot`, `minOf(Float, Float)` is
// `kmin` (as the JVM).

/**
 * Which way a defender faces (owner 2026-12-03, video bb_1_on_1: "When Maya defends you can see she's not facing Sonic
 * though I try to guard him. She's facing backwards towards the camera. The defender should always face the player he
 * guards (also in 2 on 2 and 3 on 3), until there's a throw to the basket; then the defender should turn around to the
 * basket ... and go try to catch the rebound").
 *
 * Before, a defender level with the player he guarded showed the front picture (facing the camera), and in 2x2/3x3 every
 * defender faced the ball handler instead of his own man, with only the front and back pictures. Now the defender faces
 * his man at the real angle (the nearest picture, so a man beside him gives the side picture), the basket while a shot
 * is in the air, and the loose ball while it is being fought for.
 *
 * Directions are floor offsets as the camera sees them: (to the screen's right, toward the camera), any unit.
 */
enum DefenderFacing {
    enum Phase: String, KotlinEnum {
        /** The other team has the ball: face the man you guard. */
        case GUARDING
        /** A shot is in the air: face the basket (box out, then go for the ball). */
        case SHOT_UP
        /** The ball is loose: face the ball. */
        case LOOSE_BALL
    }

    /** Closer than this (metres on the floor) the direction is too unsteady to turn for: keep the current view. */
    static let MIN_DISTANCE_M: Float = 0.30

    /** The point to face, from the man's, the basket's and the ball's offsets from the defender. */
    static func target(
        phase: Phase,
        man: (first: Float, second: Float),
        basket: (first: Float, second: Float),
        ball: (first: Float, second: Float)
    ) -> (first: Float, second: Float) {
        switch phase {
        case .GUARDING: return man
        case .SHOT_UP: return basket
        case .LOOSE_BALL: return ball
        }
    }

    /**
     * The view to show for a target offset ([rightM], [towardM], metres as the camera sees the floor), keeping
     * [current] until the direction is clearly in another view's quarter (SpriteFacing's hysteresis) or when the target
     * is right on top of the defender.
     */
    static func view(rightM: Float, towardM: Float, current: SpriteFacing.View) -> SpriteFacing.View {
        if khypot(rightM, towardM) < MIN_DISTANCE_M { return current }
        return SpriteFacing.nearestWithHysteresis(
            angleDeg: SpriteFacing.angleDeg(right: rightM, toward: towardM), current: current)
    }

    // Kotlin positional call forms.
    static func target(
        _ phase: Phase,
        _ man: (first: Float, second: Float),
        _ basket: (first: Float, second: Float),
        _ ball: (first: Float, second: Float)
    ) -> (first: Float, second: Float) {
        return target(phase: phase, man: man, basket: basket, ball: ball)
    }
    static func view(_ rightM: Float, _ towardM: Float, _ current: SpriteFacing.View) -> SpriteFacing.View {
        return view(rightM: rightM, towardM: towardM, current: current)
    }
}

/**
 * Boxing out while a shot is in the air (owner 2026-12-03: "then the defender should turn around to the basket, block his
 * player from going to the rebound and go try to catch the rebound"): the defender steps in between his man and the
 * basket, [GAP_M] in front of the man, his back to him. Floor metres, any origin.
 */
enum BoxOut {
    /** The defender's spot this far from his man, toward the basket. */
    static let GAP_M: Float = 0.7
    /** Never closer to the basket than this (under the rim nobody can catch a rebound). */
    static let MIN_FROM_BASKET_M: Float = 1.0
    /** A man further than this from the basket is not boxed out (the defender goes for the ball). */
    static let MAX_MAN_FROM_BASKET_M: Float = 6.5

    /** The box-out spot for a man at ([manX], [manZ]) and the basket at ([basketX], [basketZ]), or null. */
    static func spot(manX: Float, manZ: Float, basketX: Float, basketZ: Float) -> (first: Float, second: Float)? {
        let dx = basketX - manX
        let dz = basketZ - manZ
        let d = khypot(dx, dz)
        if d > MAX_MAN_FROM_BASKET_M || d < 0.01 { return nil }
        let along = kmin(GAP_M, (d - MIN_FROM_BASKET_M).coerceAtLeast(0))
        return (first: manX + dx / d * along, second: manZ + dz / d * along)
    }

    // Kotlin positional call form.
    static func spot(_ manX: Float, _ manZ: Float, _ basketX: Float, _ basketZ: Float) -> (first: Float, second: Float)? {
        return spot(manX: manX, manZ: manZ, basketX: basketX, basketZ: basketZ)
    }
}
