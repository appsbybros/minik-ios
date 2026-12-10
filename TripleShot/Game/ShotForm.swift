import Foundation

// Port of game/ShotForm.kt (Android 6b21d6b; new in 30884dd, the palm hold and the three-quarter shot pictures in
// 5ad176d), statement by statement. Kotlin `object ShotForm` -> an enum with static members (`const val` ->
// `static let`). Every function has the labelled form (the Kotlin parameter names) and the positional form, with the
// Kotlin default arguments. A Kotlin `Pair<Float, Float>` result is a `(first: Float, second: Float)` tuple. Float
// maths in the Kotlin operation order; kotlin.math hypot on Float is `khypot` (as the JVM); `Float * Int` converts the
// Int first.

/**
 * The shooting arm follows the real shot (owner 2026-12-03, video bb_1_on_1: "When he throws, his right hand goes to the
 * right, but he's throwing forward.").
 *
 * Every back-view follow-through picture today raises the shooting arm out to the screen's right, and every front-view
 * one to the screen's left, whatever the direction of the basket. Those pictures may not be mirrored (shirt numbers and
 * writing). So a back or front release picture is shown only when the ball really flies to the side its arm points;
 * otherwise the set picture (both arms straight up over the head) stays on through the release, which reads as a
 * follow-through toward a basket straight ahead. Side pictures are mirrored toward the basket and always fit.
 */
enum ShotForm {
    /** Screen side the follow-through arm points in today's back (+1, right) and front (-1, left) release pictures. */
    static let BACK_RELEASE_ARM: Int = 1
    static let FRONT_RELEASE_ARM: Int = -1
    /** The ball's way across the screen (share of its floor direction) from which a shot clearly goes to one side. */
    static let SIDEWAYS_MIN: Float = 0.35

    /** Share of the ball's radius the palm and fingers press into it in a shooting set point. */
    static let PALM_HOLD: Float = 0.15

    /**
     * The ball's middle resting on the shooting palm (owner 2026-12-03: "the ball looks like it's on his hand like he
     * doesn't have a palm; part of the palm should be seen"): from the palm toward the picture's ball point, one ball
     * radius less [PALM_HOLD]. The game ball keeps its size while players are drawn at their real heights, so the
     * picture's own ball point is only the direction. Any unit, the same for all arguments.
     */
    static func ballOnPalm(palmX: Float, palmY: Float, ballX: Float, ballY: Float,
                           radius: Float) -> (first: Float, second: Float) {
        let dx = ballX - palmX
        let dy = ballY - palmY
        let d = khypot(dx, dy)
        if d < 1e-4 { return (first: palmX, second: palmY + radius * (1 - PALM_HOLD)) }
        let k = radius * (1 - PALM_HOLD) / d
        return (first: palmX + dx * k, second: palmY + dy * k)
    }

    /**
     * True when a release picture whose arm points to [armSide] (+1 right, -1 left, 0 straight/unknown = always fits)
     * matches a shot whose floor direction as the camera sees it is ([rightM], [towardM]). [diagonalPictures]: the
     * shooter has three-quarter shot pictures (view/BasketballDiagonalArt); a diagonal shot then shows its own
     * three-quarter follow-through, drawn toward the basket, so it always fits.
     */
    static func releasePictureFits(armSide: Int, rightM: Float, towardM: Float, diagonalPictures: Bool = false) -> Bool {
        if armSide == 0 { return true }
        let length = khypot(rightM, towardM)
        if length < 1e-4 { return false }
        if diagonalPictures {
            let eighth = SpriteFacing.nearest8(angleDeg: SpriteFacing.angleDeg(right: rightM, toward: towardM))
            if SpriteFacing.isDiagonal(view: eighth) { return true }
        }
        return rightM / length * Float(armSide) >= SIDEWAYS_MIN
    }

    // Kotlin positional call forms.
    static func ballOnPalm(_ palmX: Float, _ palmY: Float, _ ballX: Float, _ ballY: Float,
                           _ radius: Float) -> (first: Float, second: Float) {
        return ballOnPalm(palmX: palmX, palmY: palmY, ballX: ballX, ballY: ballY, radius: radius)
    }
    static func releasePictureFits(_ armSide: Int, _ rightM: Float, _ towardM: Float,
                                   _ diagonalPictures: Bool = false) -> Bool {
        return releasePictureFits(armSide: armSide, rightM: rightM, towardM: towardM, diagonalPictures: diagonalPictures)
    }
}
