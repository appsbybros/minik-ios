import Foundation

// Port of game/StealReach.kt (Android 6b21d6b; new in 30884dd), statement by statement. Kotlin `object StealReach` -> an
// enum with static members (`const val` -> `static let`, `Long` -> `Int64`; the Kotlin-private `smooth` is internal).
// Every function has the labelled form (the Kotlin parameter names) and the positional form. A Kotlin
// `Pair<Float, Float>` result is a `(first: Float, second: Float)` tuple. Float maths in the Kotlin operation order;
// kotlin.math hypot / min on Float are `khypot` / `kmin` (as the JVM).

/**
 * How a steal attempt looks (owner 2026-12-03: "I remember tapping the ball, but I'm not sure I see my player trying to
 * grab the ball when I tap the ball when it's near enough. It doesn't have to succeed but has to try.").
 *
 * Presentation only: whether the steal succeeds, and when the hand is judged against the ball, are unchanged. The reach
 * picture now stays up long enough to be seen ([POSE_MS], was 310 ms in 1-on-1), the body lunges clearly toward the
 * ball (a third of the gap, at most [LUNGE_MAX_M]) and the reaching arm points at the ball's side.
 */
enum StealReach {
    /** The reach picture shows this long. */
    static let POSE_MS: Int64 = 520
    /** Share of the gap to the ball the body lunges, and the most it lunges (metres on the floor). */
    static let LUNGE_SHARE: Float = 0.35
    static let LUNGE_MAX_M: Float = 0.45
    /** Share of the pose spent lunging out; the body then holds and comes back. */
    static let OUT_SHARE: Float = 0.35
    static let HOLD_UNTIL: Float = 0.70

    /** 0..1 of the full lunge at [t01] of the pose: quickly out, held while the hand is at the ball, then back. */
    static func lunge01(t01: Float) -> Float {
        let t = t01.coerceIn(0, 1)
        if t < OUT_SHARE {
            return smooth(t / OUT_SHARE)
        } else if t < HOLD_UNTIL {
            return 1
        } else {
            return 1 - smooth((t - HOLD_UNTIL) / (1 - HOLD_UNTIL))
        }
    }

    /** The body's offset (floor metres) toward a ball [dx], [dz] away, at [t01] of the pose. */
    static func lungeM(dx: Float, dz: Float, t01: Float) -> (first: Float, second: Float) {
        let gap = khypot(dx, dz)
        if gap < 0.01 { return (first: 0, second: 0) }
        let reach = kmin(gap * LUNGE_SHARE, LUNGE_MAX_M) * lunge01(t01: t01)
        return (first: dx / gap * reach, second: dz / gap * reach)
    }

    /**
     * Whether to mirror a front or back reach picture whose reaching hand is on the screen side [pictureSide] (+1 right,
     * -1 left, 0 both or unknown) so it reaches toward a ball [ballDx] to the right of the defender (negative = left).
     */
    static func mirrorToward(pictureSide: Int, ballDx: Float) -> Bool {
        return pictureSide != 0 && ballDx != 0 && (pictureSide > 0) != (ballDx > 0)
    }

    static func smooth(_ x: Float) -> Float {
        let t = x.coerceIn(0, 1)
        return t * t * (3 - 2 * t)
    }

    // Kotlin positional call forms.
    static func lunge01(_ t01: Float) -> Float { return lunge01(t01: t01) }
    static func lungeM(_ dx: Float, _ dz: Float, _ t01: Float) -> (first: Float, second: Float) {
        return lungeM(dx: dx, dz: dz, t01: t01)
    }
    static func mirrorToward(_ pictureSide: Int, _ ballDx: Float) -> Bool {
        return mirrorToward(pictureSide: pictureSide, ballDx: ballDx)
    }
}
