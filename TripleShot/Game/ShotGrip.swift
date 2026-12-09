import Foundation

// Port of game/ShotGrip.kt (Android 26e145b; new in 90c1a97), statement by statement. Kotlin `object ShotGrip` -> an
// enum with static members (`const val` -> `static let`). Every function has the labelled form (the Kotlin parameter
// names) and the positional form, with the Kotlin default arguments. A Kotlin `Pair<Float, Float>` result is a
// `(first: Float, second: Float)` tuple. Float maths in the Kotlin operation order; kotlin.math hypot and sqrt on Float
// are `khypot` and `ksqrt` (as the JVM: in Double, then rounded to Float).

/**
 * The ball stays in the hands from the start of a shot until the release (owner 2026-12-09, review S3: "in its middle
 * stages the ball seems to rest on, or be held by, the elbows").
 *
 * The cause was the ball point of the shot pictures before the release (low and mid): in the middle pictures made
 * later it was the middle of the picture (on the chest or the upper arm), and in some others it was on a forearm, the
 * face or the lower back while the hands were up. Now one rule places the ball in every one of these pictures, for
 * every character and every game, from the picture's two drawn palms (view/TripleShotHandSockets.shotPalms):
 *  - hands apart (front, back and three-quarter views: the ball is held between them): the middle of the ball is
 *    halfway between the palms;
 *  - hands close together behind the ball (side views): the ball sits just past them, away from the shoulders, its
 *    edge on the palms, pressed in as much as a palm under the ball in a set point ([ShotForm.PALM_HOLD]).
 */
enum ShotGrip {
    /** Distance from the middle of the ball to a palm that holds it, in ball radii. */
    static let TOUCH_RADII: Float = 1 - ShotForm.PALM_HOLD

    /** Height of the shoulders in a side picture, as a fraction of the picture from its top (the ball goes away from them). */
    static let SHOULDER_Y01: Float = 0.30

    /**
     * The middle of the ball held by the palms ([ax], [ay]) and ([bx], [by]) for a ball of [radius]. [awayX], [awayY]: the
     * direction from the body to the hands when both hands are behind the ball (a side view), or zero when the ball is
     * held between them. Any unit, the same for all arguments.
     */
    static func ballCentre(ax: Float, ay: Float, bx: Float, by: Float, radius: Float,
                           awayX: Float = 0, awayY: Float = 0) -> (first: Float, second: Float) {
        let mx: Float = (ax + bx) / 2
        let my: Float = (ay + by) / 2
        let half: Float = khypot(ax - bx, ay - by) / 2
        let touch: Float = radius * TOUCH_RADII
        let away: Float = khypot(awayX, awayY)
        if half >= touch || away < Float(1e-6) { return (first: mx, second: my) }
        let k: Float = ksqrt(touch * touch - half * half) / away
        return (first: mx + awayX * k, second: my + awayY * k)
    }

    // Kotlin positional call form.
    static func ballCentre(_ ax: Float, _ ay: Float, _ bx: Float, _ by: Float, _ radius: Float,
                           _ awayX: Float = 0, _ awayY: Float = 0) -> (first: Float, second: Float) {
        return ballCentre(ax: ax, ay: ay, bx: bx, by: by, radius: radius, awayX: awayX, awayY: awayY)
    }
}
