import Foundation

// Port of game/DribbleBall.kt (Android 2ba5512, new in ac5edd6 / 856864a), statement by statement.
// Kotlin `object DribbleBall` -> an enum with static members. Every function has the labelled form (the Kotlin
// parameter names) and the positional form. Kotlin `Long` is Int64 (time differences wrap like Kotlin: `&-`, `&+`);
// kotlin.math on Float is computed in Double like the JVM (`floor`, `ksin`); `max` on Floats is Java Math.max
// (`kmax`); `Math.floorMod(Long, Long)` is AndroidKit `floorMod`.

/**
 * Where a dribbled ball is, relative to the player's feet, in world metres (owner 2026-12-02: "the ball never
 * touches their hands").
 *
 * One bounce is a phase 0..1: the ball is in the hand around phase 0 (= 1), is pushed down, hits the floor at
 * phase 0.5 and comes back up into the hand. Like a real dribble it leaves the floor fast and slows down into the
 * hand (a parabola), and the hand holds it for a moment at the top instead of the ball only flicking past it.
 * The hand point is the bottom of the dribbling hand in the current picture; the top of the ball meets it.
 */
enum DribbleBall {
    /** Ball radius drawn by the world renderer. */
    static let RADIUS_M: Float = 0.26
    /** Centre height at the floor bounce (the ball dips slightly into the floor, a squash). */
    static let FLOOR_CENTRE_M: Float = 0.24
    /** Part of each bounce the ball spends in the hand, half before and half after phase 0. */
    static let HAND_SHARE: Float = 0.24
    /** How much of the ball's top the fingers cover at the top of a bounce, as a part of the radius. */
    static let HAND_OVERLAP: Float = 0.25
    /** Toward-the-camera offset of the ball in the hand (just in front of the body picture) and at the floor. */
    static let HAND_DEPTH_M: Float = 0.06
    static let FLOOR_DEPTH_M: Float = 0.20
    /** Behind-the-back move: how far behind the body the ball passes at the middle of the move. */
    static let BEHIND_BACK_DEPTH_M: Float = 0.46
    /** Camera rise per metre (TripleShotCameraSpec.elevation): a point nearer the camera is seen lower. */
    static let CAMERA_RISE: Float = 0.43

    /** 1 = in the hand, 0 = on the floor, for a bounce phase (floor at 0.5). */
    static func height01(phase01: Float) -> Float {
        let p = phase01 - Float(floor(Double(phase01)))
        let towardHand = abs(2 * p - 1) // 0 at the floor, 1 at the hand
        let free = 1 - HAND_SHARE
        if towardHand >= free { return 1 }
        let v = towardHand / free
        return v * (2 - v)
    }

    static func inHand(phase01: Float) -> Bool {
        return height01(phase01: phase01) >= 1
    }

    /** Height of the ball's centre when the ball is touching a hand whose bottom is [handBottomM] above the feet. */
    static func centreInHandM(handBottomM: Float) -> Float {
        return kmax(FLOOR_CENTRE_M, handBottomM - RADIUS_M * (1 - HAND_OVERLAP))
    }

    /** Height of the ball's centre above the feet. */
    static func centreM(handBottomM: Float, height01: Float) -> Float {
        let top = centreInHandM(handBottomM: handBottomM)
        return FLOOR_CENTRE_M + (top - FLOOR_CENTRE_M) * height01.coerceIn(0, 1)
    }

    /**
     * Toward-the-camera offset: close to the body picture in the hand (so the ball is seen right at the hand) and
     * a little further in front at the floor. Negative for a player seen from behind (ball in front of their body,
     * which is away from the camera).
     */
    static func depthM(inFront: Bool, height01: Float) -> Float {
        let d = FLOOR_DEPTH_M + (HAND_DEPTH_M - FLOOR_DEPTH_M) * height01.coerceIn(0, 1)
        return inFront ? d : -d
    }

    /**
     * Height to add so a ball moved [depthM] toward the camera is still seen at the hand. Only near the hand: at the
     * floor the ball must touch the floor.
     */
    static func cameraLiftM(depthM: Float, height01: Float) -> Float {
        return depthM * CAMERA_RISE * height01.coerceIn(0, 1)
    }

    /** Sideways position 0 (the hand it leaves) .. 1 (the hand it arrives in) during a crossover bounce [t] 0..1. */
    static func crossLateral01(t: Float) -> Float {
        let c = t.coerceIn(0, 1)
        let half = HAND_SHARE / 2
        if c <= half { return 0 }
        if c >= 1 - half { return 1 }
        let s = (c - half) / (1 - HAND_SHARE)
        return s * s * (3 - 2 * s)
    }

    /** Behind-the-back depth during the move (negative = behind the body). */
    static func behindBackDepthM(t: Float) -> Float {
        return -BEHIND_BACK_DEPTH_M * ksin(t.coerceIn(0, 1) * PI_F)
    }

    /**
     * Phase of the regular dribble [nowMs] after [zeroMs], the moment the ball was last in the hand at the top
     * (for example the end of a crossover), so the bounce after a move starts from the hand instead of jumping.
     */
    static func phase01(nowMs: Int64, zeroMs: Int64, periodMs: Int64) -> Float {
        let period = periodMs.coerceAtLeast(1)
        let t = floorMod(nowMs &- zeroMs, period)
        return t.toFloat() / period.toFloat()
    }

    /** 1-on-1 dribble rhythm: one bounce in this time, standing or running (the old idle bounce + pause). */
    static let SOLO_PERIOD_MS: Int64 = 600
    /** A crossover / behind-the-back / hand switch takes this long, from one hand to the other. */
    static let CROSSOVER_MS: Int64 = 420

    /**
     * 1-on-1 bounce phase: counted from the later of the last hand switch's end ([lastCrossAtMs] + [CROSSOVER_MS])
     * and the moment the player got the ball ([ballSinceMs]), so every bounce starts and ends in the hand.
     */
    static func soloPhase01(nowMs: Int64, lastCrossAtMs: Int64, ballSinceMs: Int64) -> Float {
        return phase01(nowMs: nowMs, zeroMs: Swift.max(lastCrossAtMs &+ CROSSOVER_MS, ballSinceMs), periodMs: SOLO_PERIOD_MS)
    }

    /** 0..1 progress of a hand switch that started at [crossAtMs] (1 = finished or none). */
    static func crossProgress01(nowMs: Int64, crossAtMs: Int64) -> Float {
        return ((nowMs &- crossAtMs).toFloat() / CROSSOVER_MS.toFloat()).coerceIn(0, 1)
    }

    /** Of two hands (sideways offsets on screen), the one on the [sign] side: +1 right, -1 left. */
    static func handOnSide(firstX: Float, secondX: Float, sign: Float) -> Int {
        let side: Float = sign < 0 ? -1 : 1
        return (firstX - secondX) * side >= 0 ? 0 : 1
    }

    /// Kotlin positional call forms.
    static func height01(_ phase01: Float) -> Float { return height01(phase01: phase01) }
    static func inHand(_ phase01: Float) -> Bool { return inHand(phase01: phase01) }
    static func centreInHandM(_ handBottomM: Float) -> Float { return centreInHandM(handBottomM: handBottomM) }
    static func centreM(_ handBottomM: Float, _ height01: Float) -> Float {
        return centreM(handBottomM: handBottomM, height01: height01)
    }
    static func depthM(_ inFront: Bool, _ height01: Float) -> Float { return depthM(inFront: inFront, height01: height01) }
    static func cameraLiftM(_ depthM: Float, _ height01: Float) -> Float {
        return cameraLiftM(depthM: depthM, height01: height01)
    }
    static func crossLateral01(_ t: Float) -> Float { return crossLateral01(t: t) }
    static func behindBackDepthM(_ t: Float) -> Float { return behindBackDepthM(t: t) }
    static func phase01(_ nowMs: Int64, _ zeroMs: Int64, _ periodMs: Int64) -> Float {
        return phase01(nowMs: nowMs, zeroMs: zeroMs, periodMs: periodMs)
    }
    static func soloPhase01(_ nowMs: Int64, _ lastCrossAtMs: Int64, _ ballSinceMs: Int64) -> Float {
        return soloPhase01(nowMs: nowMs, lastCrossAtMs: lastCrossAtMs, ballSinceMs: ballSinceMs)
    }
    static func crossProgress01(_ nowMs: Int64, _ crossAtMs: Int64) -> Float {
        return crossProgress01(nowMs: nowMs, crossAtMs: crossAtMs)
    }
    static func handOnSide(_ firstX: Float, _ secondX: Float, _ sign: Float) -> Int {
        return handOnSide(firstX: firstX, secondX: secondX, sign: sign)
    }
}
