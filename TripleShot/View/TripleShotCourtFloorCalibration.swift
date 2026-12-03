import Foundation

// Port of view/TripleShotCourtFloorCalibration.kt (Android fea74ed, new in 1954eb9 / ba178d9 / 45f3262), statement by
// statement. Kotlin `object TripleShotCourtFloorCalibration` -> an enum with static members; the two data classes are
// Hashable structs (with the Kotlin positional initialiser too). A Kotlin `Pair<Float, Float>` result is a
// `(first: Float, second: Float)` tuple. Every function has the labelled form (the Kotlin parameter names) and the
// positional form. Float maths in the Kotlin operation order.
// fea74ed (1dd9986): each court picture's painted half court (TEAM_* tables, teamPaint, TEAM_MIN_T) and the 2x2 / 3x3
// floor lookup teamPictureUv, laid around the game's baskets by game/TeamCourtFloor. The TEAM_* values are built with
// the labelled TeamCourtFloor.PaintedHalfCourt initialiser and every one of its six values (Kotlin leaves
// sidelineXAtHalfLine at its default, sidelineX, except Fairy Falls).

/**
 * Where a court picture's far half lands on the GPU world floor (TripleShotPremiumRenderer, uFloorPhoto).
 *
 * The shader reads floor point (dx metres right of the basket, t) from the landscape picture at
 *   u = 0.5 + dx / 16 * baselineWidth / den,  v = (baselineV + (nearV * ratio - baselineV) * t) / den,
 *   ratio = baselineWidth / nearWidth,  den = 1 + (ratio - 1) * t,
 * where t = 0 is 1.5 m behind the basket and t = 1 is 12.3 m in front of that (see [floorT]).
 * baselineWidth / nearWidth: the part of the picture's width that 16 m of floor covers at t = 0 / t = 1.
 * baselineV / nearV: the picture row (0 = top, 1 = bottom) at t = 0 / t = 1.
 * nearLimitT: in 1-on-1, how far down the picture the floor reads. Up to 2026-12-02 every court stopped at t = 1
 * (the half-court line) and the last 1.2 m of floor repeated that one picture row, which drew long streaks. Every
 * landscape court picture has its court floor and centre circle below that row, so all of them now read on to
 * t = 1.1, the end of the floor (12 m in front of the basket). Team games still stop at t = 1 (mirrored floor).
 */
struct TripleShotFloorPhoto: Hashable {
    var baselineWidth: Float
    var nearWidth: Float
    var baselineV: Float
    var nearV: Float
    var nearLimitT: Float

    init(baselineWidth: Float, nearWidth: Float, baselineV: Float, nearV: Float,
         nearLimitT: Float = TripleShotCourtFloorCalibration.FLOOR_END_T) {
        self.baselineWidth = baselineWidth
        self.nearWidth = nearWidth
        self.baselineV = baselineV
        self.nearV = nearV
        self.nearLimitT = nearLimitT
    }

    /// Kotlin positional constructor `TripleShotFloorPhoto(baselineWidth, nearWidth, baselineV, nearV[, nearLimitT])`.
    init(_ baselineWidth: Float, _ nearWidth: Float, _ baselineV: Float, _ nearV: Float,
         _ nearLimitT: Float = TripleShotCourtFloorCalibration.FLOOR_END_T) {
        self.init(baselineWidth: baselineWidth, nearWidth: nearWidth, baselineV: baselineV, nearV: nearV,
                  nearLimitT: nearLimitT)
    }
}

/** Colour (0..1) of the open ground around a court's floor, chosen to continue the court picture's world. */
struct TripleShotGroundColor: Hashable {
    var red: Float
    var green: Float
    var blue: Float

    init(red: Float, green: Float, blue: Float) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Kotlin positional constructor `TripleShotGroundColor(red, green, blue)`.
    init(_ red: Float, _ green: Float, _ blue: Float) {
        self.init(red: red, green: green, blue: blue)
    }
}

enum TripleShotCourtFloorCalibration {
    /** The 1-on-1 floor ends 12 m in front of the basket: t = (12 + 1.5) / 12.3 = 1.098. */
    static let FLOOR_END_T: Float = 1.1

    /*
     * Original beach pictures (Phoenix Beach, Mermaid Lagoon, Wizards' Shore) and Fairy Falls. Below their half-court
     * row (t = 1.0 to 1.1, picture rows about 461 to 491 of 941; Fairy Falls 468 to 489) each has its own court
     * floor with the lower half of the centre circle, well above the near backboard.
     */
    static let BEACH = TripleShotFloorPhoto(0.325, 0.594, 0.326, 0.490)
    static let NEON_FALLS = TripleShotFloorPhoto(0.430, 0.658, 0.356, 0.497)

    /*
     * The four magical courts of 2026-12-02 share the beach camera. Each was measured from its own picture:
     * the painted far baseline, half-court line and both sidelines (fitted lines, corners at their crossings)
     * land on a straight 15.9 m x 11.6 m rectangle: sidelines 7.95 m either side of the basket (just inside
     * the lit edge at 8.13 m and the out-of-bounds line at 8.4 m), the far baseline 0.873 m behind the basket
     * and the half-court line 10.735 m in front of it (the same rows as Phoenix Beach).
     */
    static let SKY_CASTLE = TripleShotFloorPhoto(0.3474, 0.5515, 0.3110, 0.4887)
    static let ICE_PALACE = TripleShotFloorPhoto(0.3421, 0.5494, 0.3160, 0.4897)
    static let RAINBOW_RAIN = TripleShotFloorPhoto(0.3477, 0.5519, 0.3185, 0.4898)
    static let MOONLIGHT_ARENA = TripleShotFloorPhoto(0.3445, 0.5476, 0.3176, 0.4892)

    /** Half the width of the four magical courts' painted court on the floor, in metres. */
    static let MAGIC_COURT_HALF_WIDTH_M: Float = 7.95
    /** Their painted far baseline, metres behind the basket. */
    static let MAGIC_COURT_BASELINE_BEHIND_M: Float = 0.873
    /** Their painted half-court line, metres in front of the basket. */
    static let MAGIC_COURT_HALF_LINE_M: Float = 10.735

    static func floorPhoto(courtId: String) -> TripleShotFloorPhoto {
        switch courtId {
        case "neon_falls": return NEON_FALLS
        case "skyforge_peaks": return SKY_CASTLE
        case "frostline": return ICE_PALACE
        case "rain_break": return RAINBOW_RAIN
        case "midnight_arena": return MOONLIGHT_ARENA
        default: return BEACH
        }
    }

    /**
     * The ground around the four magical courts: clouds, snow, wet grass, night. It fades into the picture's
     * sky colour beyond the scenery. Null keeps the original ground: the sea (beach courts) or grass (forest).
     */
    static func ground(courtId: String) -> TripleShotGroundColor? {
        switch courtId {
        case "skyforge_peaks": return TripleShotGroundColor(0.80, 0.87, 0.97)
        case "frostline": return TripleShotGroundColor(0.70, 0.78, 0.93)
        case "rain_break": return TripleShotGroundColor(0.34, 0.50, 0.36)
        case "midnight_arena": return TripleShotGroundColor(0.09, 0.11, 0.26)
        default: return nil
        }
    }

    /**
     * The forest picture is a 1024 x 1536 portrait with its own floor crop and repeated side scenery.
     * Every other court is a 1672 x 941 landscape read through [floorPhoto].
     */
    static func usesForestArt(courtId: String) -> Bool {
        return courtId == "enchanted_forest"
    }

    /** The 1-on-1 shader's t for a floor point [dzM] metres in front of the basket (negative: behind it). */
    static func floorT(dzM: Float, nearLimitT: Float = 1) -> Float {
        return ((dzM + 1.5) / 12.3).coerceIn(0, nearLimitT)
    }

    /** Picture position (u, v), 0..1, that the 1-on-1 floor shows at (dx, dz) metres from the basket. */
    static func pictureUv(photo: TripleShotFloorPhoto, dxM: Float, dzM: Float) -> (first: Float, second: Float) {
        let t = floorT(dzM: dzM, nearLimitT: photo.nearLimitT)
        let ratio = photo.baselineWidth / photo.nearWidth
        let den = 1 + (ratio - 1) * t
        let u = 0.5 + dxM / 16 * photo.baselineWidth / den
        let v = (photo.baselineV + (photo.nearV * ratio - photo.baselineV) * t) / den
        return (first: u, second: v)
    }

    /*
     * Each picture's painted half court in its own picture metres (the 1-on-1 metric above), measured on
     * 2026-12-03 from the pictures: the end line (the painted line itself), the middle of the restricted arc under
     * the far basket, the half-court line, that arc's x and half the distance between the painted sidelines.
     * The AI-painted courts differ: the basket spot is 0.45 m (Sky Castle) to 1.8 m (Fairy Falls) in front of the
     * end line, and Mermaid Lagoon's and Fairy Falls' courts are narrower. game/TeamCourtFloor lays each one on the
     * same real-looking team court.
     */
    static let TEAM_PHOENIX_BEACH = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: -1.40, ringDz: -0.11, halfLineDz: 10.73, ringX: 0.10, sidelineX: 7.955, sidelineXAtHalfLine: 7.955)
    static let TEAM_WIZARDS_SHORE = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: -1.54, ringDz: -0.21, halfLineDz: 10.73, ringX: 0.04, sidelineX: 8.14, sidelineXAtHalfLine: 8.14)
    static let TEAM_MERMAID_LAGOON = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: 0.63, ringDz: 1.94, halfLineDz: 11.45, ringX: -0.03, sidelineX: 6.90, sidelineXAtHalfLine: 6.90)
    /** Fairy Falls' painted court is narrower at the far end than at the half-court line in picture metres. */
    static let TEAM_FAIRY_FALLS = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: -0.96, ringDz: 0.86, halfLineDz: 10.22, ringX: 0.02, sidelineX: 5.06, sidelineXAtHalfLine: 5.78)
    static let TEAM_SKY_CASTLE = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: -0.17, ringDz: 0.28, halfLineDz: 10.78, ringX: 0.01, sidelineX: 7.935, sidelineXAtHalfLine: 7.935)
    static let TEAM_ICE_PALACE = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: -0.43, ringDz: 0.37, halfLineDz: 10.705, ringX: 0.06, sidelineX: 7.97, sidelineXAtHalfLine: 7.97)
    static let TEAM_RAINBOW_RAIN = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: -0.81, ringDz: 0.14, halfLineDz: 10.73, ringX: 0.07, sidelineX: 7.94, sidelineXAtHalfLine: 7.94)
    static let TEAM_MOONLIGHT_ARENA = TeamCourtFloor.PaintedHalfCourt(
        endLineDz: -0.83, ringDz: 0.26, halfLineDz: 10.76, ringX: 0.08, sidelineX: 7.94, sidelineXAtHalfLine: 7.94)

    static func teamPaint(courtId: String) -> TeamCourtFloor.PaintedHalfCourt {
        switch courtId {
        case "neon_tide": return TEAM_WIZARDS_SHORE
        case "sunset_cove": return TEAM_MERMAID_LAGOON
        case "neon_falls": return TEAM_FAIRY_FALLS
        case "skyforge_peaks": return TEAM_SKY_CASTLE
        case "frostline": return TEAM_ICE_PALACE
        case "rain_break": return TEAM_RAINBOW_RAIN
        case "midnight_arena": return TEAM_MOONLIGHT_ARENA
        default: return TEAM_PHOENIX_BEACH
        }
    }

    /** The team floor reads at most this far above the picture's t = 0 row (behind its end line). */
    static let TEAM_MIN_T: Float = -0.2

    /**
     * Picture position (u, v), 0..1, that the 2x2 / 3x3 floor shows at (x, z) metres from the middle of the court
     * (TeamCourtFloor: the painted court laid around the game's baskets, the same at both ends).
     */
    static func teamPictureUv(courtId: String, xM: Float, zM: Float) -> (first: Float, second: Float) {
        let photo = floorPhoto(courtId: courtId)
        let paint = teamPaint(courtId: courtId)
        let dz = TeamCourtFloor.pictureDz(p: paint, zM: zM)
        let t = ((dz + 1.5) / 12.3).coerceIn(TEAM_MIN_T, 1.1)
        let ratio = photo.baselineWidth / photo.nearWidth
        let den: Float = 1 + (ratio - 1) * t
        let u: Float = 0.5 + TeamCourtFloor.pictureX(p: paint, xM: xM, dz: dz) / 16 * photo.baselineWidth / den
        let v = (photo.baselineV + (photo.nearV * ratio - photo.baselineV) * t) / den
        return (first: u, second: v)
    }

    /// Kotlin positional call forms.
    static func floorPhoto(_ courtId: String) -> TripleShotFloorPhoto { return floorPhoto(courtId: courtId) }
    static func ground(_ courtId: String) -> TripleShotGroundColor? { return ground(courtId: courtId) }
    static func usesForestArt(_ courtId: String) -> Bool { return usesForestArt(courtId: courtId) }
    static func floorT(_ dzM: Float, _ nearLimitT: Float = 1) -> Float { return floorT(dzM: dzM, nearLimitT: nearLimitT) }
    static func pictureUv(_ photo: TripleShotFloorPhoto, _ dxM: Float, _ dzM: Float) -> (first: Float, second: Float) {
        return pictureUv(photo: photo, dxM: dxM, dzM: dzM)
    }
    static func teamPaint(_ courtId: String) -> TeamCourtFloor.PaintedHalfCourt { return teamPaint(courtId: courtId) }
    static func teamPictureUv(_ courtId: String, _ xM: Float, _ zM: Float) -> (first: Float, second: Float) {
        return teamPictureUv(courtId: courtId, xM: xM, zM: zM)
    }
}
