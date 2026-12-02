import Foundation

// Port of game/DeviceTilt.kt (Android 8720cf8, new in 36bb507, the 60-degree limit from 7f44fd6), statement by
// statement. Kotlin `object DeviceTilt` -> an enum with static members; `data class Angles` -> a Hashable struct whose
// memberwise initialiser keeps the Kotlin parameter names. `FloatArray` is `[Float]` (ASensorEvent.values). The
// maths is Double, as in Kotlin: kotlin.math sqrt / atan2 / abs / cos on Double are java.lang.Math's (Foundation's
// here), `Math.toDegrees` / `Math.toRadians` are AndroidKit `mathToDegrees` / `mathToRadians`, `maxOf(Double, Double)`
// is `kmax` (Math.max), `coerceIn` / `coerceAtLeast` are AndroidKit's. Kotlin Float `%` is the JVM's frem, which keeps
// the sign of the dividend: `truncatingRemainder(dividingBy:)`. Every function has the labelled form (the Kotlin
// parameter names) and the positional form (Kotlin positional calls).
//
// The iOS sensor service already hands the controller Android's rotation-vector quaternion (x, y, z, w) for
// TYPE_GAME_ROTATION_VECTOR / TYPE_ROTATION_VECTOR (ASensorManager.Mapping, from CMDeviceMotion's attitude with its
// vertical pinned to gravity), so DeviceTilt reads exactly the numbers Android reads.

/**
 * The phone's tilt, for aiming and for walking in HORSE, from the rotation sensor (owner's bug of 2026-12-02: in
 * HORSE the player and the ball vanished for the whole game when the phone was held exactly upright).
 *
 * Android's SensorManager.getOrientation gave NaN there. Its pitch is asin(-R[7]), and a sensor quaternion a little
 * longer than 1 (the emulator sent (0.51, -0.49, -0.49, 0.51), length squared 1.0004) makes R[7] = 1.0004 when the
 * phone stands upright, outside the range of asin. The NaN went on into the player's position. Its roll,
 * atan2(-R[6], R[8]), also loses its meaning when the phone stands upright, because both numbers are then almost 0:
 * leaning one degree forward or back turns it by 180 degrees, and the player would run sideways at full speed.
 *
 * So the angles are worked out here, in plain maths that the iOS app can copy line by line:
 *  1. The quaternion is scaled to length 1, or refused when it is not a usable rotation.
 *  2. "Up" is found in the phone's own axes: x to the right of the portrait screen, y to its top, z out of the screen.
 *  3. While the phone leans less than [ANDROID_ANGLES_UP_TO_DEG] from lying flat, roll and pitch are exactly Android's
 *     (the feel the game was tuned with), only computed with atan2, which takes any two numbers and never fails.
 *  4. Leaning further, towards upright, Android's roll would turn ever faster and Android's pitch can no longer tell
 *     leaning forward from leaning back. There the roll's gain stops growing (it stays what it is at that lean), and
 *     the pitch fades to the lean around the screen's left-right edge (0 lying flat, -90 standing upright, below -90
 *     leaning back further). Both stay smooth and finite up to upright and past it.
 *
 * Every number handed on (angle differences, movement, aim) is checked: a value that is not a finite number becomes the
 * "no tilt" answer, so a sensor glitch can never move a player or the ball to NaN.
 */
enum DeviceTilt {
    /** Roll and pitch in degrees, as described in [DeviceTilt]. */
    struct Angles: Hashable {
        let rollDeg: Float
        let pitchDeg: Float
    }

    /** Shorter quaternions or "up" vectors than this have no direction. */
    private static let MIN_LENGTH: Double = 1e-6

    /** Up to this lean from lying flat (degrees), roll and pitch are Android's own. */
    static let ANDROID_ANGLES_UP_TO_DEG: Double = 60.0

    /** cos([ANDROID_ANGLES_UP_TO_DEG]): 0.5. */
    private static let ANDROID_ANGLES_COS: Double = cos(mathToRadians(ANDROID_ANGLES_UP_TO_DEG))

    /**
     * Angles from a rotation-vector event (TYPE_GAME_ROTATION_VECTOR or TYPE_ROTATION_VECTOR): x, y, z and, when
     * present, w of the quaternion. Null when the values cannot describe a rotation (fewer than three, not finite, or
     * length 0); the caller then keeps its previous angles.
     */
    static func fromRotationVector(values: [Float]) -> Angles? {
        if values.count < 3 { return nil }
        let x = values[0].toDouble()
        let y = values[1].toDouble()
        let z = values[2].toDouble()
        // Some devices leave w out: it is the part that makes the length 1 (as in SensorManager).
        let w: Double =
            values.count >= 4 ? values[3].toDouble()
            : sqrt((1.0 - x * x - y * y - z * z).coerceAtLeast(0.0))
        let length = sqrt(x * x + y * y + z * z + w * w)
        if !length.isFinite || length < MIN_LENGTH { return nil }
        let qx = x / length
        let qy = y / length
        let qz = z / length
        let qw = w / length
        // The third row of the rotation matrix: the world's "up" in the phone's axes.
        let upX = 2.0 * (qx * qz - qy * qw)
        let upY = 2.0 * (qy * qz + qx * qw)
        let upZ = 1.0 - 2.0 * (qx * qx + qy * qy)
        return fromUp(upX: upX, upY: upY, upZ: upZ)
    }

    static func fromRotationVector(_ values: [Float]) -> Angles? {
        return fromRotationVector(values: values)
    }

    /** Angles from the world's "up" in the phone's axes (any length). Null when it is not finite or has no length. */
    static func fromUp(upX: Double, upY: Double, upZ: Double) -> Angles? {
        if !upX.isFinite || !upY.isFinite || !upZ.isFinite { return nil }
        // "Up" seen in the phone's top-to-bottom plane; its z share is the cosine of the lean from lying flat.
        let across = sqrt(upY * upY + upZ * upZ)
        if across + abs(upX) < MIN_LENGTH { return nil }
        let leanCos: Double = across > MIN_LENGTH ? upZ / across : 0.0
        // Android's roll is atan2(-x, z). Past the lean limit z is held at cos(limit) of the plane's length, so the
        // roll keeps the gain it has there instead of growing without end towards upright.
        let roll = atan2(-upX, kmax(upZ, ANDROID_ANGLES_COS * across))
        // Android's pitch is asin(-y) = atan2(-y, hypot(x, z)). Past the lean limit the x part fades out, down to
        // atan2(-y, z) at upright, which keeps the sign of z and so tells leaning forward from leaning back. The fade
        // is squared so that it ends as gently as z reaches 0 (a plain fade made the pitch jump near upright).
        let fade = (leanCos / ANDROID_ANGLES_COS).coerceIn(0.0, 1.0)
        let share = fade * fade
        let flat: Double = upZ > 0.0 ? sqrt(upZ * upZ + share * upX * upX) : upZ
        let pitch = atan2(-upY, flat)
        return Angles(rollDeg: mathToDegrees(roll).toFloat(), pitchDeg: mathToDegrees(pitch).toFloat())
    }

    static func fromUp(_ upX: Double, _ upY: Double, _ upZ: Double) -> Angles? {
        return fromUp(upX: upX, upY: upY, upZ: upZ)
    }

    /** [current] minus [base] in degrees, as the shorter turn (-180..180); 0 when either is not a finite number. */
    static func differenceDeg(current: Float, base: Float) -> Float {
        let difference = current - base
        if !difference.isFinite { return 0 }
        var turn = difference.truncatingRemainder(dividingBy: 360)
        if turn > 180 { turn -= 360 }
        if turn < -180 { turn += 360 }
        return turn
    }

    static func differenceDeg(_ current: Float, _ base: Float) -> Float {
        return differenceDeg(current: current, base: base)
    }

    /**
     * One joystick axis from a tilt. [raw] is the tilt divided by the tilt for full speed. A tilt inside [deadZone]
     * (a fraction of full speed) is no movement; the rest is scaled to 0..1 and keeps the tilt's sign. A value that is
     * not a finite number is no movement.
     */
    static func movementAxis(raw: Float, deadZone: Float) -> Float {
        if !raw.isFinite { return 0 }
        let clamped = raw.coerceIn(-1, 1)
        let magnitude = abs(clamped)
        if magnitude <= deadZone { return 0 }
        let scaled = ((magnitude - deadZone) / (1 - deadZone)).coerceIn(0, 1)
        return clamped < 0 ? -scaled : scaled
    }

    static func movementAxis(_ raw: Float, _ deadZone: Float) -> Float {
        return movementAxis(raw: raw, deadZone: deadZone)
    }

    /** [value] when it is a finite number, else [fallback]. */
    static func finiteOr(value: Float, fallback: Float) -> Float {
        return value.isFinite ? value : fallback
    }

    static func finiteOr(_ value: Float, _ fallback: Float) -> Float {
        return finiteOr(value: value, fallback: fallback)
    }
}
