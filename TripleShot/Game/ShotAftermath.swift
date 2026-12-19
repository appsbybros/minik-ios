import Foundation

// Port of game/ShotAftermath.kt (Android b0a04a9; new in 5c4a67e, bc12c16: the basket's ball goes on as it leaves the
// net), statement by statement (Kotlin lines 1-119).
// - Kotlin `object ShotAftermath` -> an enum with static members (`const val` -> `static let`); `class
//   ShotAftermathClock` -> a final class (`var ageS ... private set` is `private(set) var`, the `val ... get()`
//   properties are computed properties).
// - Every function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin
//   defaults (`settled`'s `ballRadius = ReboundPhysics.BALL_RADIUS`); a Kotlin call that mixes positional and named
//   arguments is written with all labels. A Kotlin `FloatArray` result is `[Float]`.
// - Numbers: Float maths in the Kotlin operation order; kotlin.math max/min on Float are kmax/kmin (java.lang.Math),
//   `abs` on Float is Swift `abs`.

/**
 * The ball after a shot in the shooting games: practice, the Shooting Challenge, HORSE and the live rooms (owner
 * 2026-12-04, item 9: "when the ball flies in the air after it gets to the basket, whether we scored or not, it
 * disappears too fast. It should continue more, naturally, according to physics laws, bounce maybe ... It's like it
 * disappears when it goes through the net").
 *
 * The shot itself is still the flat side-section flight of TripleShotPhysics, which decides the result. When that
 * flight is over (a basket once the ball has left the net, a miss once it falls away below the rim), the ball goes on
 * in the 3D world with [ReboundPhysics]: down to the floor, bouncing with energy loss, rolling, off the rim, the glass
 * or the pole. The result is reported at the hand-over, so the answer review does not wait for the ball; the ball
 * fades out once it has settled, or by [LATEST_FADE_START_S] at the latest, and the player then holds a ball again.
 * Plain Kotlin, so the iOS app can copy it line by line.
 */
enum ShotAftermath {
    /** A miss that touched the rim or the glass is handed over at the earliest this long after the release. */
    static let RIM_MISS_MIN_S: Float = 0.48
    /** An air ball (it touched nothing) is handed over at the earliest this long after the release. */
    static let AIR_BALL_MIN_S: Float = 0.82
    /** ...and once its middle is this many ball radii below the rim (one that touched the rim or the glass). */
    static let RIM_MISS_BELOW_RIM_RADII: Float = 2.2

    /**
     * Whether a missed side-section flight is over and the ball can go on with the floor physics: it is falling
     * ([fallingDown]), and after touching the basket it is [RIM_MISS_BELOW_RIM_RADII] radii below the rim, or, as an
     * air ball, [airBallBelowNet] below the bottom of the net. Below the rim and falling, it can no longer score.
     * Screen y grows downward, like the flight's own coordinates.
     */
    static func missIsOver(
        made: Bool,
        fallingDown: Bool,
        touchedBasket: Bool,
        elapsedS: Float,
        ballY: Float,
        hoopY: Float,
        netBottomY: Float,
        ballRadius: Float,
        airBallBelowNet: Float
    ) -> Bool {
        if made || !fallingDown { return false }
        if touchedBasket {
            return elapsedS >= RIM_MISS_MIN_S && ballY >= hoopY + ballRadius * RIM_MISS_BELOW_RIM_RADII
        } else {
            return elapsedS >= AIR_BALL_MIN_S && ballY >= netBottomY + airBallBelowNet
        }
    }

    /** The net slows a ball that drops through it: it keeps this share of its downward speed... */
    static let NET_KEEP_DOWN: Float = 0.45
    /** ...but leaves at no less than this (m/s), as in NetReaction.ballDropM. The flat flight drops faster than the 3D
     * world (its gravity is about 13 m/s²), so the net keeps a little less than NetReaction's 0.6... */
    static let NET_MIN_DROP_MPS: Float = 1.8
    /** ...and keeps this share of its speed along the floor. */
    static let NET_KEEP_ALONG_FLOOR: Float = 0.5

    /**
     * The velocity (x, y up, z) of a basket's ball as it leaves the net, from its velocity ([vx], [vy], [vz]) in the
     * flight, which has no net drag downward.
     */
    static func leavingNet(vx: Float, vy: Float, vz: Float) -> [Float] {
        let down = kmax(kmax(-vy, 0) * NET_KEEP_DOWN, NET_MIN_DROP_MPS)
        return [vx * NET_KEEP_ALONG_FLOOR, -down, vz * NET_KEEP_ALONG_FLOOR]
    }

    /** A ball slower than this (m/s) on the floor has settled. */
    static let SETTLED_SPEED_MPS: Float = 0.06
    /** A settled ball stays this long before it fades. */
    static let REST_HOLD_S: Float = 0.3
    /** A ball still bouncing or rolling starts to fade at this age (seconds after the hand-over)... */
    static let LATEST_FADE_START_S: Float = 2.0
    /** ...and fades out over this long. */
    static let FADE_S: Float = 0.5
    /** A ball that is collected early (a new question, the next shot) fades this quickly. */
    static let QUICK_FADE_S: Float = 0.25

    /** Whether a ball at height [heightM] (its middle) moving at ([vx], [vy], [vz]) has settled on the floor. */
    static func settled(heightM: Float, vx: Float, vy: Float, vz: Float,
                        ballRadius: Float = ReboundPhysics.BALL_RADIUS) -> Bool {
        return heightM <= ballRadius + 0.01 && abs(vy) < SETTLED_SPEED_MPS &&
            vx * vx + vz * vz < SETTLED_SPEED_MPS * SETTLED_SPEED_MPS
    }

    /** 1 until [fadeStartS], then down to 0 over [fadeS] (smoothly), at [ageS]. */
    static func alpha(ageS: Float, fadeStartS: Float, fadeS: Float) -> Float {
        if ageS <= fadeStartS { return 1 }
        if fadeS <= 0 { return 0 }
        let x = ((ageS - fadeStartS) / fadeS).coerceIn(0, 1)
        return 1 - x * x * (3 - 2 * x)
    }

    // Kotlin positional call forms.
    static func missIsOver(_ made: Bool, _ fallingDown: Bool, _ touchedBasket: Bool, _ elapsedS: Float, _ ballY: Float,
                           _ hoopY: Float, _ netBottomY: Float, _ ballRadius: Float, _ airBallBelowNet: Float) -> Bool {
        return missIsOver(made: made, fallingDown: fallingDown, touchedBasket: touchedBasket, elapsedS: elapsedS,
                          ballY: ballY, hoopY: hoopY, netBottomY: netBottomY, ballRadius: ballRadius,
                          airBallBelowNet: airBallBelowNet)
    }
    static func leavingNet(_ vx: Float, _ vy: Float, _ vz: Float) -> [Float] { return leavingNet(vx: vx, vy: vy, vz: vz) }
    static func settled(_ heightM: Float, _ vx: Float, _ vy: Float, _ vz: Float,
                        _ ballRadius: Float = ReboundPhysics.BALL_RADIUS) -> Bool {
        return settled(heightM: heightM, vx: vx, vy: vy, vz: vz, ballRadius: ballRadius)
    }
    static func alpha(_ ageS: Float, _ fadeStartS: Float, _ fadeS: Float) -> Float {
        return alpha(ageS: ageS, fadeStartS: fadeStartS, fadeS: fadeS)
    }
}

/** One ball's time after the hand-over: when it fades and how much of it is still drawn. */
final class ShotAftermathClock {
    private(set) var ageS: Float = 0
    private var fadeStartS: Float = ShotAftermath.LATEST_FADE_START_S
    private var fadeS: Float = ShotAftermath.FADE_S

    init() {}

    /** [seconds] later; [settled] when the ball now lies still (ShotAftermath.settled). */
    func advance(seconds: Float, settled: Bool) {
        ageS += kmax(0, seconds)
        if settled { fadeStartS = kmin(fadeStartS, ageS + ShotAftermath.REST_HOLD_S) }
    }

    /** The game needs the ball again: it fades now, quickly, unless it is already fading. */
    func collectSoon() {
        if ageS < fadeStartS {
            fadeStartS = ageS
            fadeS = ShotAftermath.QUICK_FADE_S
        }
    }

    var alpha: Float { return ShotAftermath.alpha(ageS: ageS, fadeStartS: fadeStartS, fadeS: fadeS) }

    var finished: Bool { return ageS >= fadeStartS + fadeS }

    /// Kotlin positional call form `clock.advance(dt, settled)`.
    func advance(_ seconds: Float, _ settled: Bool) { advance(seconds: seconds, settled: settled) }
}
