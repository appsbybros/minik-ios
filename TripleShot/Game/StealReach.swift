import Foundation

// Port of game/StealReach.kt (Android b0a04a9; new in 30884dd; 7bcead3: the hand's reach in court metres, c8a39a6: no
// steal of a ball above the defender's head), statement by statement (Kotlin lines 1-106). Kotlin `object StealReach`
// -> an enum with static members (`const val` -> `static let`, `Long` -> `Int64`; the Kotlin-private `smooth` is
// internal). Every function has the labelled form (the Kotlin parameter names) and the positional form; a Kotlin call
// that mixes positional and named arguments (`handGetsThere(gap, heightM, aroundBody = false)`) is written with all
// labels. A Kotlin `Pair<Float, Float>` result is a `(first: Float, second: Float)` tuple. Float maths in the Kotlin
// operation order; kotlin.math hypot / min on Float are `khypot` / `kmin` (as the JVM).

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

    /**
     * How far a reach gets the hand (owner 2026-12-04: "I couldn't steal ... I tried to tap the ball"). Judged on the
     * floor in the court's world metres, so it is the same in portrait and landscape and on every court (the old 1-on-1
     * hand was measured on the screen, where landscape stretches the court sideways and squeezes its depth: a ball
     * 1.7 m away was once reached, while a ball right beside the defender in depth was missed).
     *
     * From the middle of the defender's feet to the ball: the arm and the lean, [ARM_PER_DRAWN_HEIGHT] of the height the
     * player is drawn (PlayerSize.PICTURE_M_PER_REAL_M per real metre, so a tall player reaches further, like the
     * picture), plus the lunge ([LUNGE_MAX_M]). Maya (1.74 m) 1.41 m, Buddy (1.28 m) 1.17 m, Flare (1.90 m) 1.49 m.
     */
    static let ARM_PER_DRAWN_HEIGHT: Float = 0.37

    /** Around the dribbler's body (the ball on his far side, the body between) the hand gets only this share as far. */
    static let AROUND_BODY_SHARE: Float = 0.7

    /** The hand's reach (world metres on the floor, from the middle of the feet) of a player [heightM] tall (real). */
    static func handReachM(heightM: Float) -> Float {
        return heightM * PlayerSize.PICTURE_M_PER_REAL_M * ARM_PER_DRAWN_HEIGHT + LUNGE_MAX_M
    }

    /** The reach for a ball on the dribbler's near side, or around his body ([aroundBody]). */
    static func reachM(heightM: Float, aroundBody: Bool) -> Float {
        let share: Float = aroundBody ? AROUND_BODY_SHARE : 1
        return handReachM(heightM: heightM) * share
    }

    /** Whether a reach gets the hand to a ball [feetToBallM] world metres from the defender's feet. */
    static func handGetsThere(feetToBallM: Float, heightM: Float, aroundBody: Bool) -> Bool {
        return feetToBallM <= reachM(heightM: heightM, aroundBody: aroundBody)
    }

    /**
     * A ball held higher than the top of the defender's head (as drawn) is not a steal: it is up for a shot or a dunk
     * (on 2026-12-04 a reach "got" a ball 3.1 m up). The live dribble is far below it.
     */
    static let MAX_BALL_PER_DRAWN_HEIGHT: Float = 1.0

    /** Whether a ball [ballHeightM] world metres above the floor is low enough for a player [heightM] tall to steal. */
    static func ballLowEnough(ballHeightM: Float, heightM: Float) -> Bool {
        return ballHeightM <= heightM * PlayerSize.PICTURE_M_PER_REAL_M * MAX_BALL_PER_DRAWN_HEIGHT
    }

    /** A ball more than this far behind the middle of the dribbler, seen from the defender, is around his body. */
    static let BEHIND_BODY_M: Float = 0.1

    /**
     * Whether the dribbler's body is between the defender and the ball: the ball is on the dribbler's far side.
     * Floor metres: defender ([defX], [defZ]), dribbler's feet ([handlerX], [handlerZ]), ball ([ballX], [ballZ]).
     */
    static func aroundBody(defX: Float, defZ: Float, handlerX: Float, handlerZ: Float, ballX: Float, ballZ: Float) -> Bool {
        let ux = defX - handlerX
        let uz = defZ - handlerZ
        let d = khypot(ux, uz)
        if d < 0.01 { return false }
        let towardDefender = ((ballX - handlerX) * ux + (ballZ - handlerZ) * uz) / d
        return towardDefender < -BEHIND_BODY_M
    }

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
    static func handReachM(_ heightM: Float) -> Float { return handReachM(heightM: heightM) }
    static func reachM(_ heightM: Float, _ aroundBody: Bool) -> Float {
        return reachM(heightM: heightM, aroundBody: aroundBody)
    }
    static func handGetsThere(_ feetToBallM: Float, _ heightM: Float, _ aroundBody: Bool) -> Bool {
        return handGetsThere(feetToBallM: feetToBallM, heightM: heightM, aroundBody: aroundBody)
    }
    static func ballLowEnough(_ ballHeightM: Float, _ heightM: Float) -> Bool {
        return ballLowEnough(ballHeightM: ballHeightM, heightM: heightM)
    }
    static func aroundBody(_ defX: Float, _ defZ: Float, _ handlerX: Float, _ handlerZ: Float, _ ballX: Float,
                           _ ballZ: Float) -> Bool {
        return aroundBody(defX: defX, defZ: defZ, handlerX: handlerX, handlerZ: handlerZ, ballX: ballX, ballZ: ballZ)
    }
    static func lunge01(_ t01: Float) -> Float { return lunge01(t01: t01) }
    static func lungeM(_ dx: Float, _ dz: Float, _ t01: Float) -> (first: Float, second: Float) {
        return lungeM(dx: dx, dz: dz, t01: t01)
    }
    static func mirrorToward(_ pictureSide: Int, _ ballDx: Float) -> Bool {
        return mirrorToward(pictureSide: pictureSide, ballDx: ballDx)
    }
}
