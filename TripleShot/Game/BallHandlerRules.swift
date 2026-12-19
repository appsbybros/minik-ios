import Foundation

// Port of game/BallHandlerRules.kt (Android fea74ed, new in bfd07e6), statement by statement.
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels (DESIGN 2.1), and
// every function also has its Kotlin positional call form. A Kotlin `FloatArray` result is `[Float]`, `Long` is
// `Int64`, `Float.MAX_VALUE` is `Float.greatestFiniteMagnitude`.
// Numbers: Float maths in the Kotlin operation order; kotlin.math.hypot on Float goes through khypot (computed in
// Double like the JVM); `cos(Math.toRadians(x.toDouble())).toFloat()` and `sin(...)` are computed in Double.

/**
 * A computer player dribbling the ball (owner, 2026-12-02, measured on the emulator): with a guard standing square in
 * front, the computer handler walked straight into him and was pushed back by the bodies, so it crawled up the floor
 * at a fifth of a metre a second and the shot clock ran out before any play could start. A real handler dribbles
 * around the guard: when the guard blocks the way, the handler's run turns aside, toward the side away from the guard.
 * Vectors are floor metres (x sideways, z depth).
 */
enum BallHandlerRules {
    /** A guard nearer than this (floor metres) can block the dribble. */
    static let BLOCK_M: Float = 1.4
    /** ... when he stands within this angle (degrees) of the way the handler wants to go. */
    static let BLOCK_ANGLE_DEG: Float = 40
    /** The handler's run turns this far (degrees) away from the guard. */
    static let TURN_DEG: Float = 55
    /**
     * Only this far from the basket or further (floor metres): bringing the ball up and working at the arc. Closer in,
     * a guard square in front stops the drive (no slipping past him to the rim); the handler passes or shoots instead.
     */
    static let STEER_MIN_FROM_RIM_M: Float = 6.0

    /**
     * Measured on the emulator with every defender played by the computer: the defenders reached in the instant a pass
     * was caught, so almost every computer possession ended in a steal a third of a second after the first pass. A ball
     * just caught cannot be stripped in the same moment: no computer defender reaches in for this long after a catch
     * (for both teams; the person still steals with a tap at any time).
     */
    static let CATCH_PROTECT_MS: Int64 = 700

    static func mayStrip(msSinceCatch: Int64) -> Bool { return msSinceCatch >= CATCH_PROTECT_MS }

    /**
     * The direction to dribble, given where the handler wants to go ([toTargetX], [toTargetZ]) and where his guard is
     * ([toGuardX], [toGuardZ]), both relative to the handler. Unchanged unless the guard blocks the way; then the same
     * length, turned [TURN_DEG] away from the guard.
     */
    static func steerAroundGuard(toTargetX: Float, toTargetZ: Float, toGuardX: Float, toGuardZ: Float,
                                 fromRimM: Float = Float.greatestFiniteMagnitude) -> [Float] {
        if fromRimM < STEER_MIN_FROM_RIM_M { return [toTargetX, toTargetZ] }
        let targetLen = khypot(toTargetX, toTargetZ)
        let guardLen = khypot(toGuardX, toGuardZ)
        if targetLen < 0.3 || guardLen > BLOCK_M || guardLen < 0.01 || guardLen > targetLen + 0.5 {
            return [toTargetX, toTargetZ]
        }
        let dot: Float = toTargetX * toGuardX + toTargetZ * toGuardZ
        let cosAngle: Float = dot / (targetLen * guardLen)
        if cosAngle < Float(cos(mathToRadians(BLOCK_ANGLE_DEG.toDouble()))) { return [toTargetX, toTargetZ] }
        // Turn away from the guard's side (the sign of the cross product); a guard dead ahead: turn to the right.
        let cross: Float = toTargetX * toGuardZ - toTargetZ * toGuardX
        let sign: Float = cross >= 0 ? -1 : 1
        let a = mathToRadians((TURN_DEG * sign).toDouble())
        let c = Float(cos(a))
        let s = Float(sin(a))
        return [toTargetX * c - toTargetZ * s, toTargetX * s + toTargetZ * c]
    }

    /// Kotlin positional call forms.
    static func mayStrip(_ msSinceCatch: Int64) -> Bool { return mayStrip(msSinceCatch: msSinceCatch) }
    static func steerAroundGuard(_ toTargetX: Float, _ toTargetZ: Float, _ toGuardX: Float, _ toGuardZ: Float,
                                 _ fromRimM: Float = Float.greatestFiniteMagnitude) -> [Float] {
        return steerAroundGuard(toTargetX: toTargetX, toTargetZ: toTargetZ, toGuardX: toGuardX, toGuardZ: toGuardZ,
                                fromRimM: fromRimM)
    }
}
