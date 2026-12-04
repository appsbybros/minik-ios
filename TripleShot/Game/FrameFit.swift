import Foundation

// Port of game/FrameFit.kt (Android b0a04a9; new in f7aaf84), statement by statement (Kotlin lines 1-49).
// Kotlin `object FrameFit` -> an enum with static members (`const val` -> `static let`). Every function has the
// labelled form (the Kotlin parameter names) and the positional form; a Kotlin call that mixes positional and named
// arguments is written with all labels. Float maths in the Kotlin operation order; `maxOf` on Float is `kmax`
// (java.lang.Math.max), `abs` on Float is Swift `abs`.

/**
 * How far the shooting games' camera must stand back so that a point shows inside a band of the screen (owner
 * 2026-12-04: "Answer spots must always be fully on screen and readable"; on the emulator spot D was off the left edge
 * and spots can fall under the question card or the exit button).
 *
 * The camera (view/TripleShotWorldCamera) looks at a target from a fixed direction: [length] = sqrt(1 + elevation²),
 * cp = 1 / length, sp = elevation / length. For a point the camera knows, relative to the target, how far it is to the
 * right of the screen's middle ([lateral], metres), how far up the screen ([up], metres, in the camera's own up axis) and
 * how much nearer the lens it is along the view ([toward], metres). A frame [tangent] = tan(fovY / 2) high per metre
 * of depth and [aspect] (width / height) wide shows it when its depth is big enough. The band is given as shares of the
 * half-screen: [sideShare] to the left and right of the middle, [upShare] above it and [downShare] below it.
 *
 * Plain Kotlin, so the iOS app can copy it line by line.
 */
enum FrameFit {
    /** The camera distance (the camera's own `distance`, not the eye's) that shows the point inside the band. */
    static func distance(
        lateral: Float,
        up: Float,
        toward: Float,
        padding: Float,
        tangent: Float,
        aspect: Float,
        sideShare: Float,
        upShare: Float,
        downShare: Float,
        length: Float
    ) -> Float {
        let share = up >= 0 ? upShare : downShare
        let sideDepth = (abs(lateral) + padding) / (tangent * aspect * sideShare.coerceAtLeast(MIN_SHARE))
        let upDepth = (abs(up) + padding) / (tangent * share.coerceAtLeast(MIN_SHARE))
        let depth = kmax(sideDepth, upDepth)
        return (depth + toward) / length
    }

    /** The share of the upper half-screen left below a band that starts [top] from the top (0..1 of the height). */
    static func upShare(top: Float) -> Float { return ((0.5 - top) / 0.5).coerceIn(MIN_SHARE, 1) }

    /** The share of the lower half-screen above a band that ends [bottom] from the top (0..1 of the height). */
    static func downShare(bottom: Float) -> Float { return ((bottom - 0.5) / 0.5).coerceIn(MIN_SHARE, 1) }

    /** A band that leaves almost nothing is still given a sliver, so the camera only steps back further. */
    static let MIN_SHARE: Float = 0.08

    // Kotlin positional call forms.
    static func distance(_ lateral: Float, _ up: Float, _ toward: Float, _ padding: Float, _ tangent: Float,
                         _ aspect: Float, _ sideShare: Float, _ upShare: Float, _ downShare: Float,
                         _ length: Float) -> Float {
        return distance(lateral: lateral, up: up, toward: toward, padding: padding, tangent: tangent, aspect: aspect,
                        sideShare: sideShare, upShare: upShare, downShare: downShare, length: length)
    }
    static func upShare(_ top: Float) -> Float { return upShare(top: top) }
    static func downShare(_ bottom: Float) -> Float { return downShare(bottom: bottom) }
}
