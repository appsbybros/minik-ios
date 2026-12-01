import Foundation

// Port of game/OneOnOneCourtLines.kt (Android f5bc7f9), statement by statement.
// Kotlin `object OneOnOneCourtLines` -> an enum with static members (`private val` tables -> `private static let`).
// Every function has the labelled form (the Kotlin parameter names) and the positional form. kotlin.math `hypot`
// and `atan2` on Float are computed in Double like the JVM (`khypot`, `katan2`); `Math.toDegrees` is
// `mathToDegrees`.

/**
 * The 1-on-1 court in real floor metres (owner, 2026-11-30: "3 points exactly beyond the painted line").
 *
 * The 1-on-1 floor is a photograph stretched over a 16 m x 14.4 m quad in the 3D world
 * (TripleShotPremiumRenderer), so the painted 3-point line is not a perfect circle around the rim and it
 * differs from court to court. Each table below was measured from the court art as it lands on the floor:
 * the distance from the middle of the basket (on the floor) to the painted line, every 5 degrees from
 * -100 (left along the baseline) through 0 (straight out toward the camera) to +100 (right along the baseline).
 * The measuring script and the overlay pictures are kept with the 2026-11-30 feedback evidence.
 *
 * Coordinates: dx = metres to the right of the basket, dz = metres from the basket toward the camera
 * (the same axes as the presentation world, TripleShotWorldCoordinates.solo).
 */
enum OneOnOneCourtLines {
    /** A shot from this close (floor metres) counts as an inside shot. */
    static let INSIDE_M: Float = 3.4

    private static let FIRST_ANGLE_DEG: Float = -100
    private static let STEP_DEG: Float = 5

    /** enchanted_forest, skyforge_peaks, frostline, rain_break, midnight_arena share the forest floor art. */
    private static let FOREST: [Float] = [
        7.03, 7.15, 7.22, 7.26, 7.25, 7.27, 7.25, 7.24, 7.15, 7.18, 7.20,
        7.17, 7.17, 7.18, 7.23, 7.29, 7.36, 7.45, 7.58, 7.76, 7.92,
        8.16, 8.40, 8.57, 8.70, 8.30, 7.90, 7.55, 7.19, 6.95, 6.78,
        6.62, 6.63, 6.61, 6.65, 6.80, 6.92, 7.14, 7.35, 7.55, 7.75
    ]
    private static let SUNSET_PULSE: [Float] = [
        7.21, 7.11, 7.01, 6.95, 6.87, 6.76, 6.70, 6.64, 6.59, 6.56, 6.52,
        6.51, 6.53, 6.51, 6.53, 6.57, 6.59, 6.64, 6.62, 6.66, 6.65,
        6.66, 6.72, 6.72, 6.80, 6.83, 6.89, 6.90, 6.97, 7.02, 7.09,
        7.19, 7.28, 7.40, 7.51, 7.60, 7.75, 7.87, 7.97, 8.07, 8.17
    ]
    private static let NEON_TIDE: [Float] = [
        7.26, 7.14, 7.06, 7.03, 7.03, 6.94, 6.83, 6.71, 6.66, 6.62, 6.57,
        6.53, 6.51, 6.51, 6.53, 6.50, 6.53, 6.57, 6.59, 6.59, 6.56,
        6.62, 6.66, 6.72, 6.75, 6.75, 6.80, 6.81, 6.86, 6.92, 6.96,
        7.04, 7.11, 7.18, 7.30, 7.41, 7.51, 7.56, 7.59, 7.67, 7.80
    ]
    private static let SUNSET_COVE: [Float] = [
        6.45, 6.45, 6.45, 6.47, 6.49, 6.61, 6.78, 6.97, 7.11, 7.23, 7.33,
        7.42, 7.53, 7.62, 7.74, 7.83, 7.90, 7.98, 7.99, 7.99, 7.96,
        7.97, 7.99, 7.98, 7.93, 7.86, 7.79, 7.72, 7.65, 7.57, 7.47,
        7.41, 7.30, 7.18, 6.99, 6.81, 6.71, 6.66, 6.60, 6.60, 6.60
    ]
    private static let NEON_FALLS: [Float] = [
        5.06, 5.13, 5.20, 5.27, 5.34, 5.41, 5.47, 5.54, 5.60, 5.66, 5.71,
        5.77, 5.81, 5.86, 5.89, 5.93, 5.95, 5.97, 5.99, 6.00, 6.00,
        6.00, 5.99, 5.97, 5.95, 5.93, 5.89, 5.86, 5.81, 5.77, 5.71,
        5.66, 5.60, 5.54, 5.47, 5.41, 5.34, 5.27, 5.20, 5.13, 5.06
    ]

    private static func tableFor(_ courtId: String) -> [Float] {
        switch courtId {
        case "sunset_pulse": return SUNSET_PULSE
        case "neon_tide": return NEON_TIDE
        case "sunset_cove": return SUNSET_COVE
        case "neon_falls": return NEON_FALLS
        default: return FOREST
        }
    }

    /** Floor distance from the middle of the basket. */
    static func distanceM(dx: Float, dz: Float) -> Float {
        return khypot(dx, dz)
    }

    /// Kotlin positional call form `OneOnOneCourtLines.distanceM(dx, dz)`.
    static func distanceM(_ dx: Float, _ dz: Float) -> Float {
        return distanceM(dx: dx, dz: dz)
    }

    /** Distance from the middle of the basket to the painted 3-point line in the direction of (dx, dz). */
    static func threeLineM(courtId: String, dx: Float, dz: Float) -> Float {
        let table = tableFor(courtId)
        if abs(dx) < 0.0001 && abs(dz) < 0.0001 { return table[table.count / 2] }
        let angle = mathToDegrees(Double(katan2(dx, dz))).toFloat()
        let position = ((angle - FIRST_ANGLE_DEG) / STEP_DEG).coerceIn(0, Float(table.count - 1))
        let index = position.toInt().coerceAtMost(table.count - 2)
        let t = position - Float(index)
        return table[index] + (table[index + 1] - table[index]) * t
    }

    /// Kotlin positional call form `OneOnOneCourtLines.threeLineM(courtId, dx, dz)`.
    static func threeLineM(_ courtId: String, _ dx: Float, _ dz: Float) -> Float {
        return threeLineM(courtId: courtId, dx: dx, dz: dz)
    }

    static func isThree(courtId: String, dx: Float, dz: Float) -> Bool {
        return AiShotPolicy.isThree(
            distanceM: distanceM(dx: dx, dz: dz),
            threeLineM: threeLineM(courtId: courtId, dx: dx, dz: dz)
        )
    }

    /// Kotlin positional call form `OneOnOneCourtLines.isThree(courtId, dx, dz)`.
    static func isThree(_ courtId: String, _ dx: Float, _ dz: Float) -> Bool {
        return isThree(courtId: courtId, dx: dx, dz: dz)
    }

    static func zone(courtId: String, dx: Float, dz: Float) -> ShotZone {
        if isThree(courtId: courtId, dx: dx, dz: dz) { return ShotZone.THREE_POINT }
        if distanceM(dx: dx, dz: dz) <= INSIDE_M { return ShotZone.INSIDE }
        return ShotZone.MID_RANGE
    }

    /// Kotlin positional call form `OneOnOneCourtLines.zone(courtId, dx, dz)`.
    static func zone(_ courtId: String, _ dx: Float, _ dz: Float) -> ShotZone {
        return zone(courtId: courtId, dx: dx, dz: dz)
    }
}
