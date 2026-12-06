import Foundation

// Port of game/OneOnOneCourtLines.kt (Android fea74ed), statement by statement. 2ba5512 (1954eb9): the four magical
// courts (skyforge_peaks, frostline, rain_break, midnight_arena) have their own measured tables. fea74ed (1dd9986):
// those four and Phoenix Beach (SUNSET_PULSE) measured again after OneOnOneCourtFloor laid each picture's court
// around the basket.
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

    /** enchanted_forest (and any court without its own table). */
    private static let FOREST: [Float] = [
        7.03, 7.15, 7.22, 7.26, 7.25, 7.27, 7.25, 7.24, 7.15, 7.18, 7.20,
        7.17, 7.17, 7.18, 7.23, 7.29, 7.36, 7.45, 7.58, 7.76, 7.92,
        8.16, 8.40, 8.57, 8.70, 8.30, 7.90, 7.55, 7.19, 6.95, 6.78,
        6.62, 6.63, 6.61, 6.65, 6.80, 6.92, 7.14, 7.35, 7.55, 7.75
    ]
    private static let SUNSET_PULSE: [Float] = [
        7.30, 7.20, 7.13, 7.07, 6.98, 6.90, 6.83, 6.78, 6.73, 6.70, 6.68,
        6.66, 6.68, 6.67, 6.68, 6.71, 6.72, 6.76, 6.77, 6.77, 6.75,
        6.77, 6.78, 6.84, 6.87, 6.88, 6.93, 6.95, 7.00, 7.05, 7.12,
        7.19, 7.27, 7.36, 7.46, 7.58, 7.69, 7.80, 7.88, 7.88, 7.88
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

    /*
     * The four magical courts of 2026-12-02 (own pictures, floor in TripleShotCourtFloorCalibration). Measured the
     * same way from each picture as it lands on the floor; where a ray leaves the court behind the baseline
     * (the outer one or two angles) the nearest measured value is repeated. Measured again on 2026-12-03, with
     * Phoenix Beach (SUNSET_PULSE), after game/OneOnOneCourtFloor put each picture's basket spot under the ring and
     * its end line 1.63 m behind it.
     */
    private static let SKY_CASTLE: [Float] = [
        6.69, 6.61, 6.59, 6.65, 6.68, 6.70, 6.69, 6.67, 6.63, 6.61, 6.58,
        6.54, 6.53, 6.52, 6.51, 6.47, 6.45, 6.48, 6.43, 6.42, 6.43,
        6.42, 6.49, 6.55, 6.59, 6.64, 6.68, 6.75, 6.81, 6.86, 6.93,
        6.98, 7.03, 7.08, 7.14, 7.17, 7.19, 7.16, 7.12, 7.12, 7.21
    ]
    private static let ICE_PALACE: [Float] = [
        6.80, 6.72, 6.72, 6.75, 6.76, 6.74, 6.70, 6.66, 6.61, 6.56, 6.54,
        6.52, 6.45, 6.42, 6.38, 6.34, 6.33, 6.30, 6.25, 6.19, 6.16,
        6.18, 6.25, 6.30, 6.33, 6.41, 6.46, 6.48, 6.54, 6.63, 6.70,
        6.77, 6.84, 6.92, 7.00, 7.09, 7.15, 7.18, 7.15, 7.17, 7.23
    ]
    private static let RAINBOW_RAIN: [Float] = [
        6.75, 6.69, 6.68, 6.68, 6.66, 6.61, 6.56, 6.51, 6.46, 6.42, 6.39,
        6.36, 6.35, 6.32, 6.33, 6.29, 6.30, 6.35, 6.30, 6.30, 6.28,
        6.30, 6.37, 6.42, 6.45, 6.50, 6.53, 6.60, 6.66, 6.75, 6.82,
        6.90, 6.98, 7.07, 7.16, 7.23, 7.29, 7.35, 7.35, 7.38, 7.46
    ]
    private static let MOONLIGHT_ARENA: [Float] = [
        6.78, 6.72, 6.69, 6.70, 6.67, 6.61, 6.57, 6.51, 6.47, 6.41, 6.38,
        6.35, 6.33, 6.31, 6.29, 6.30, 6.30, 6.28, 6.30, 6.30, 6.28,
        6.30, 6.31, 6.36, 6.39, 6.46, 6.51, 6.59, 6.65, 6.72, 6.80,
        6.89, 6.99, 7.07, 7.16, 7.25, 7.31, 7.36, 7.38, 7.40, 7.49
    ]

    private static func tableFor(_ courtId: String) -> [Float] {
        switch courtId {
        case "sunset_pulse": return SUNSET_PULSE
        case "neon_tide": return NEON_TIDE
        case "sunset_cove": return SUNSET_COVE
        case "neon_falls": return NEON_FALLS
        case "skyforge_peaks": return SKY_CASTLE
        case "frostline": return ICE_PALACE
        case "rain_break": return RAINBOW_RAIN
        case "midnight_arena": return MOONLIGHT_ARENA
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
