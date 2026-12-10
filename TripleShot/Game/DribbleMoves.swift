import Foundation

// Port of game/DribbleMoves.kt (Android 01d5c69; new in 30884dd, the three-quarter body in 5ad176d), statement by
// statement: DribbleMoves, DribbleRhythm, DribbleClock and DribbleHand. 01d5c69 (595e3d5): a hand switch carries the
// ball from hand to hand at knee-to-hip height, not down to the floor (SWITCH_LOW_SHARE, switchDip01, switchCentreM).
// - Kotlin `object`s -> enums with static members (`const val` -> `static let`); `class DribbleClock` -> a final class
//   (its companion's private constants are internal `static let`s, `Long` -> `Int64`, `Long.MIN_VALUE` -> `Int64.min`).
// - Every function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin default
//   arguments. A Kotlin `Pair<Float, Float>` result is a `(first: Float, second: Float)` tuple.
// - Float maths in the Kotlin operation order: kotlin.math sin / cos on Double are Foundation's, on Float `ksin`
//   (computed in Double like the JVM); hypot on Float is `khypot`; floor on Float is computed in Double (as
//   DribbleBall); `minOf(Float, Float)` is `kmin`; `PI.toFloat()` is `Float(Double.pi)`; `Math.toRadians` is
//   `mathToRadians`; `Long.toFloat()` / `Long / Float` convert the Long first.

/**
 * How a dribbled ball moves around the body (owner 2026-12-03, video bb_1_on_1: "the ball moves strangely. It should go
 * like right hand dribbling the ball behind the back to the left hand, then again to the right hand, sometimes behind
 * the back, sometimes in front of the body. In the game it's like moving kind of through his body").
 *
 * Directions are as the camera sees the floor: "right" = to the screen's right, "toward" = toward the camera. A body
 * facing [facingDeg] (0 = back to the camera, 90 = to the screen's right, 180 = facing the camera, 270 = to the left,
 * diagonals in between) has its front along [forward]. The ball is drawn on a flat picture of the body, so "in front of
 * the body" for a player seen from behind is AWAY from the camera (the body hides it) and "behind the back" is toward
 * the camera (seen over the back).
 *
 * A crossover goes from one hand to the other through one low bounce in front of the body; a behind-the-back goes
 * behind it. At the middle of the move the ball is [CLEAR_M] in front of (or behind) the body, which is more than half
 * the body's depth plus the ball's radius, so it never passes through the body.
 */
enum DribbleMoves {
    /** Ball centre in front of / behind the body's middle at the middle of a hand switch (metres). */
    static let CLEAR_M: Float = 0.50

    /** Unit floor direction (right, toward) the body faces. */
    static func forward(facingDeg: Float) -> (first: Float, second: Float) {
        let a = mathToRadians(facingDeg.toDouble())
        return (first: Float(sin(a)), second: -Float(cos(a)))
    }

    /**
     * How far in front of the body the ball is during a hand switch at [t01] (0 = in the first hand, 1 = in the other):
     * the dribble's own small offset [aheadM] at both ends, [CLEAR_M] in front (crossover) or behind ([behind]) at the
     * middle. Negative = behind the body.
     */
    static func switchAheadM(t01: Float, behind: Bool, aheadM: Float) -> Float {
        let b = ksin(t01.coerceIn(0, 1) * Float(Double.pi))
        let middle = behind ? -CLEAR_M : CLEAR_M
        return aheadM * (1 - b) + middle * b
    }

    /**
     * Where a ball [aheadM] in front of the body ends up as the camera sees it: (extra to the screen's right, toward
     * the camera). A sideways body pushes it along the screen; a body seen from behind pushes it away from the camera.
     * [nearM] keeps a ball held at the side of a sideways body on the camera's side of the picture (the near hand), so
     * it is not hidden behind the body.
     */
    static func cameraOffset(facingDeg: Float, aheadM: Float, nearM: Float) -> (first: Float, second: Float) {
        let (fx, fz) = forward(facingDeg: facingDeg)
        // Squared: full for a sideways body, half for a three-quarter one (so a back three-quarter dribble stays a little
        // in front of the body, away from the camera, and a front three-quarter one toward it).
        return (first: fx * aheadM, second: fz * aheadM + fx * fx * nearM)
    }

    /**
     * Owner 2026-12-10 (video of 2026-12-09 at 0:52.4, Mia seen from behind): a hand switch took the ball down to the
     * floor halfway between the hands, so a crossover behind the body was drawn low, between the legs. Now the ball
     * goes from one hand to the other at a natural height, without touching the floor: in the hand at both ends, and at
     * the middle of the move its centre is this share of its height in the hands. The dribbling hands of the pictures
     * hang at the thighs, so the ball then fills the space from the knees to the hips.
     */
    static let SWITCH_LOW_SHARE: Float = 0.90

    /**
     * How far the ball has gone down from the hands' height during a hand switch at [t01] (0 = in the first hand, 1 = in
     * the other): 0 while a hand still holds it (the first and the last [DribbleBall.HAND_SHARE] / 2 of the move, as the
     * sideways path [DribbleBall.crossLateral01]), 1 at the middle, a smooth arc in between.
     */
    static func switchDip01(t01: Float) -> Float {
        let t = t01.coerceIn(0, 1)
        let half = DribbleBall.HAND_SHARE / 2
        if t <= half || t >= 1 - half { return 0 }
        return ksin((t - half) / (1 - DribbleBall.HAND_SHARE) * Float(Double.pi))
    }

    /**
     * Height of the ball's centre above the feet during a hand switch at [t01], for a ball whose centre is [fromCentreM]
     * high in the hand it leaves and [toCentreM] in the hand it goes to (DribbleBall.centreInHandM of each hand): the
     * hands' height, from one to the other as the ball crosses, lowered by up to (1 - [SWITCH_LOW_SHARE]) at the middle.
     */
    static func switchCentreM(t01: Float, fromCentreM: Float, toCentreM: Float) -> Float {
        let level = fromCentreM + (toCentreM - fromCentreM) * DribbleBall.crossLateral01(t: t01)
        return kmax(DribbleBall.FLOOR_CENTRE_M, level * (1 - (1 - SWITCH_LOW_SHARE) * switchDip01(t01: t01)))
    }

    // Kotlin positional call forms.
    static func forward(_ facingDeg: Float) -> (first: Float, second: Float) { return forward(facingDeg: facingDeg) }
    static func switchAheadM(_ t01: Float, _ behind: Bool, _ aheadM: Float) -> Float {
        return switchAheadM(t01: t01, behind: behind, aheadM: aheadM)
    }
    static func cameraOffset(_ facingDeg: Float, _ aheadM: Float, _ nearM: Float) -> (first: Float, second: Float) {
        return cameraOffset(facingDeg: facingDeg, aheadM: aheadM, nearM: nearM)
    }
    static func switchDip01(_ t01: Float) -> Float { return switchDip01(t01: t01) }
    static func switchCentreM(_ t01: Float, _ fromCentreM: Float, _ toCentreM: Float) -> Float {
        return switchCentreM(t01: t01, fromCentreM: fromCentreM, toCentreM: toCentreM)
    }
}

/**
 * Bounce rhythm matched to the speed (owner 2026-12-03: "he's just running with the ball and there's no real dribbling
 * until he gets to the basket"). A standing dribble is about 1.7 bounces a second, a sprinting one about 2.3 (the ball is
 * pushed harder so it comes back sooner), and the bounce lands further ahead the faster the player runs.
 */
enum DribbleRhythm {
    static let STANDING_PERIOD_MS: Float = 600
    static let SPRINT_PERIOD_MS: Float = 430
    /** Speed (m/s) at which the sprint rhythm is reached. */
    static let SPRINT_MPS: Float = 6
    /** At a sprint the ball meets the floor this far ahead of the body (metres). */
    static let SPRINT_LEAD_M: Float = 0.34

    static func periodMs(speedMps: Float) -> Float {
        let s = (speedMps / SPRINT_MPS).coerceIn(0, 1)
        return STANDING_PERIOD_MS + (SPRINT_PERIOD_MS - STANDING_PERIOD_MS) * s
    }

    /** Extra distance ahead of the body at the floor for [speedMps]; none in the hand ([height01] = 1). */
    static func leadM(speedMps: Float, height01: Float) -> Float {
        return SPRINT_LEAD_M * (speedMps / SPRINT_MPS).coerceIn(0, 1) * (1 - height01.coerceIn(0, 1))
    }

    // Kotlin positional call forms.
    static func periodMs(_ speedMps: Float) -> Float { return periodMs(speedMps: speedMps) }
    static func leadM(_ speedMps: Float, _ height01: Float) -> Float { return leadM(speedMps: speedMps, height01: height01) }
}

/**
 * One player's dribble clock: the bounce phase (0 = in the hand at the top, 0.5 = the floor) advances at the rhythm of
 * the player's own speed, so a runner bounces faster than a walker. After a hand switch the phase restarts in the hand.
 * Positions are floor metres; times milliseconds.
 */
final class DribbleClock {
    private(set) var phase01: Float = 0
    /** Smoothed speed (m/s). */
    private(set) var speedMps: Float = 0
    private var lastMs: Int64 = Int64.min
    private var lastX: Float = 0
    private var lastZ: Float = 0
    private var restartedAt: Int64 = Int64.min

    init() {}

    /**
     * Advances to [nowMs] for a player at ([xM], [zM]). [restartAtMs]: the moment the ball was last caught at the top
     * after a hand switch (the phase counts again from there), or [Long.MIN_VALUE] for none.
     */
    @discardableResult
    func update(nowMs: Int64, xM: Float, zM: Float, restartAtMs: Int64 = Int64.min) -> Float {
        if lastMs == Int64.min || nowMs < lastMs || nowMs - lastMs > DribbleClock.MAX_GAP_MS {
            lastMs = nowMs; lastX = xM; lastZ = zM; speedMps = 0
            if restartAtMs != Int64.min && restartAtMs != restartedAt && nowMs >= restartAtMs {
                restart(atMs: restartAtMs, nowMs: nowMs)
            }
            return phase01
        }
        let dt = (nowMs - lastMs).toFloat()
        if dt > 0 {
            let step = khypot(xM - lastX, zM - lastZ)
            // A jump in position (a reset, a new possession) is not a run.
            let instant = step > DribbleClock.MAX_STEP_M ? speedMps : step / (dt / 1000)
            speedMps += (instant - speedMps) * (dt / (dt + DribbleClock.SMOOTH_MS))
            phase01 = wrap(phase01 + dt / DribbleRhythm.periodMs(speedMps: speedMps))
        }
        lastMs = nowMs; lastX = xM; lastZ = zM
        if restartAtMs != Int64.min && restartAtMs != restartedAt && nowMs >= restartAtMs {
            restart(atMs: restartAtMs, nowMs: nowMs)
        }
        return phase01
    }

    /// Kotlin positional call form `clock.update(now, x, z[, restartAtMs])`.
    @discardableResult
    func update(_ nowMs: Int64, _ xM: Float, _ zM: Float, _ restartAtMs: Int64 = Int64.min) -> Float {
        return update(nowMs: nowMs, xM: xM, zM: zM, restartAtMs: restartAtMs)
    }

    /** The ball is back in the hand at the top now (a new possession, the end of a move). */
    func restart(atMs: Int64, nowMs: Int64? = nil) {
        let now = nowMs ?? atMs
        restartedAt = atMs
        phase01 = wrap((now - atMs).coerceAtLeast(0).toFloat() / DribbleRhythm.periodMs(speedMps: speedMps))
    }

    /// Kotlin positional call form `clock.restart(at[, now])`.
    func restart(_ atMs: Int64, _ nowMs: Int64? = nil) { restart(atMs: atMs, nowMs: nowMs) }

    private func wrap(_ p: Float) -> Float { return p - Float(floor(Double(p))) }

    static let MAX_GAP_MS: Int64 = 250
    static let MAX_STEP_M: Float = 0.9
    static let SMOOTH_MS: Float = 140
}

/**
 * The dribbling hand rides the ball (owner 2026-12-03: "the hand and especially the palm should move a bit with the
 * dribbling and the ball should touch the hand"): it goes down with the ball while pushing it, comes back up while the
 * ball is away, and reaches down again to meet it. Phases as in [DribbleBall] (0 = top, 0.5 = floor).
 */
enum DribbleHand {
    /** How far the hand follows the ball down (metres). */
    static let FOLLOW_M: Float = 0.07
    /** The hand is back at rest this far (in phase) from the top. */
    static let REST_AT: Float = 0.30

    /** How far below its picture position the hand is at [phase01]. */
    static func dropM(phase01: Float) -> Float {
        let p = phase01 - Float(floor(Double(phase01)))
        let d = kmin(p, 1 - p) // 0 at the top, 0.5 at the floor
        let half = DribbleBall.HAND_SHARE / 2
        if d <= half {
            return FOLLOW_M * d / half
        } else {
            return FOLLOW_M * (1 - ((d - half) / (REST_AT - half)).coerceIn(0, 1))
        }
    }

    /**
     * Height of the ball's centre above the feet for a hand whose picture bottom is [handBottomM]: in the hand it moves
     * down with it; free, it goes from the hand's lowest point to the floor and back (DribbleBall's parabola).
     */
    static func ballCentreM(handBottomM: Float, phase01: Float) -> Float {
        let top = DribbleBall.centreInHandM(handBottomM: handBottomM)
        let h = DribbleBall.height01(phase01: phase01)
        if h >= 1 { return top - dropM(phase01: phase01) }
        let low = top - FOLLOW_M
        return DribbleBall.FLOOR_CENTRE_M + (low - DribbleBall.FLOOR_CENTRE_M) * h
    }

    // Kotlin positional call forms.
    static func dropM(_ phase01: Float) -> Float { return dropM(phase01: phase01) }
    static func ballCentreM(_ handBottomM: Float, _ phase01: Float) -> Float {
        return ballCentreM(handBottomM: handBottomM, phase01: phase01)
    }
}
