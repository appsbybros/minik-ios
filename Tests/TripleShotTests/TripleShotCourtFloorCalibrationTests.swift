import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../view/TripleShotCourtFloorCalibrationTest.kt (Android fea74ed, new in
// 1954eb9 / ba178d9 / 45f3262; the team floor tests since 77106e2 / 1dd9986): the same cases, numbers and tolerances.
// `assertSame` on the data class is equality here (structs); the Kotlin `mapOf` of measured corners is an ordered
// array; a destructured Pair is a Swift tuple. `photo.copy(nearLimitT = 2f)` is a mutated copy. Kotlin's
// `paint !== cal.TEAM_PHOENIX_BEACH` (not the same object) is "not the same six values" here (structs have no identity).
// TripleShotCourtCatalog.teamCourtIds / TEAM_DEFAULT_ID and game/TeamCourtFloor are the team-court port's.

final class TripleShotCourtFloorCalibrationTest: XCTestCase {
    private typealias Cal = TripleShotCourtFloorCalibration

    func testTheOriginalCourtsKeepTheirFloor() {
        for id in ["sunset_pulse", "sunset_cove", "neon_tide", "unknown_court"] {
            XCTAssertEqual(Cal.BEACH, Cal.floorPhoto(id), id)
        }
        XCTAssertEqual(TripleShotFloorPhoto(0.325, 0.594, 0.326, 0.490, 1.1), Cal.BEACH)
        XCTAssertEqual(TripleShotFloorPhoto(0.430, 0.658, 0.356, 0.497, 1.1), Cal.floorPhoto("neon_falls"))
        for id in ["sunset_pulse", "neon_falls", "enchanted_forest"] { XCTAssertNil(Cal.ground(id), id) }
        XCTAssertTrue(Cal.usesForestArt("enchanted_forest"))
    }

    func testTheFourMagicalCourtsUseTheirOwnPictureNotTheForest() {
        let ids = ["skyforge_peaks", "frostline", "rain_break", "midnight_arena"]
        for id in ids {
            XCTAssertFalse(Cal.usesForestArt(id), id)
            XCTAssertFalse(Cal.floorPhoto(id) == Cal.BEACH, id)
        }
        XCTAssertEqual(4, Set(ids.map { Cal.floorPhoto($0) }).count)
    }

    func testTheShaderFormulaIsUnchangedForTheBeach() {
        // Baseline row at t = 0 and the 16 m floor covering 0.325 of the picture there.
        let (u0, v0) = Cal.pictureUv(Cal.BEACH, 8, -1.5)
        XCTAssertEqual(Float(0.5) + Float(0.325) / 2, u0, accuracy: 1e-5)
        XCTAssertEqual(0.326, v0, accuracy: 1e-5)
        // t = 1 (12.3 m further): 16 m covers 0.594 of the picture, row 0.490.
        let (u1, v1) = Cal.pictureUv(Cal.BEACH, -8, 10.8)
        XCTAssertEqual(Float(0.5) - Float(0.594) / 2, u1, accuracy: 1e-5)
        XCTAssertEqual(0.490, v1, accuracy: 1e-5)
        // Behind the baseline and past the end of the floor (t = 1.1, 12.03 m) the picture row is held,
        // as in the shader's clamp.
        XCTAssertEqual(v0, Cal.pictureUv(Cal.BEACH, 0, -2.4).second, accuracy: 1e-6)
        let end = Cal.pictureUv(Cal.BEACH, 0, 12.03).second
        XCTAssertEqual(end, Cal.pictureUv(Cal.BEACH, 0, 14).second, accuracy: 1e-6)
        XCTAssertTrue(end > v1)
    }

    /**
     * Painted court corners measured in each 1672 x 941 picture (fitted far baseline, half-court line and
     * sidelines; crossings in pixels): far-left, far-right, half-left, half-right.
     */
    private let measured: [(id: String, corners: [(Float, Float)])] = [
        (id: "skyforge_peaks", corners: [(544.37, 298.10), (1132.70, 298.14), (380.57, 458.51), (1294.11, 458.50)]),
        (id: "frostline", corners: [(550.68, 303.75), (1130.25, 301.49), (384.30, 459.25), (1294.31, 459.64)]),
        (id: "rain_break", corners: [(547.35, 305.02), (1136.21, 304.99), (381.91, 459.46), (1296.13, 459.74)]),
        (id: "midnight_arena", corners: [(549.66, 304.13), (1133.10, 304.22), (385.27, 459.00), (1292.37, 459.00)])
    ]

    func testThePaintedCourtLandsOnAStraightRectangleAroundTheBasket() {
        let x = Cal.MAGIC_COURT_HALF_WIDTH_M
        let back = -Cal.MAGIC_COURT_BASELINE_BEHIND_M
        let half = Cal.MAGIC_COURT_HALF_LINE_M
        for (id, corners) in measured {
            let photo = Cal.floorPhoto(id)
            let world: [(Float, Float)] = [(-x, back), (x, back), (-x, half), (x, half)]
            for (w, px) in zip(world, corners) {
                let (u, v) = Cal.pictureUv(photo, w.0, w.1)
                // Within 6 px across (a picture's court may sit up to 5 px off centre) and 2 px down.
                XCTAssertEqual(px.0, u * 1672, accuracy: 6, "\(id) x at \(w)")
                XCTAssertEqual(px.1, v * 941, accuracy: 2, "\(id) y at \(w)")
            }
        }
    }

    func testEveryLandscapeCourtShowsItsOwnFloorToTheNearEndInsteadOfRepeatingARow() {
        let ids = measured.map { $0.id } + ["sunset_pulse", "sunset_cove", "neon_tide", "neon_falls"]
        for id in ids {
            let photo = Cal.floorPhoto(id)
            let halfLineRow = Cal.pictureUv(photo, 0, 10.8).second
            let nearEnd = Cal.pictureUv(photo, 0, 12).second
            // The floor's last 1.2 m reads the picture below the half-court line (20-30 px further down),
            // still the court floor with the centre circle, well above the near backboard (row 0.58 or lower).
            XCTAssertTrue(nearEnd * 941 > halfLineRow * 941 + 20, id)
            XCTAssertTrue(nearEnd < 0.53, id)
            XCTAssertEqual(1.1, photo.nearLimitT, accuracy: 0, id)
        }
    }

    func testTheFourMagicalCourtsArePlayableInTeamGames() {
        let team = TripleShotCourtCatalog.teamCourtIds
        for (id, _) in measured { XCTAssertTrue(team.contains(id), id) }
        // Every team court is a two-basket landscape picture in the catalogue, never the forest portrait.
        for id in team {
            XCTAssertEqual(id, TripleShotCourtCatalog.find(id).id)
            XCTAssertFalse(Cal.usesForestArt(id), id)
        }
        XCTAssertFalse(team.contains("enchanted_forest"))
        XCTAssertTrue(team.contains(TripleShotCourtCatalog.TEAM_DEFAULT_ID))
    }

    private func sameCourt(_ a: TeamCourtFloor.PaintedHalfCourt, _ b: TeamCourtFloor.PaintedHalfCourt) -> Bool {
        return a.endLineDz == b.endLineDz && a.ringDz == b.ringDz && a.halfLineDz == b.halfLineDz && a.ringX == b.ringX
            && a.sidelineX == b.sidelineX && a.sidelineXAtHalfLine == b.sidelineXAtHalfLine
    }

    /**
     * 2x2 / 3x3 (owner 2026-12-03, baskets inside the court): every team court's painted end line lies on the
     * out-of-bounds line 1.63 m behind the ring, its basket spot under the ring and its half-court line on the
     * middle, the same at both ends.
     */
    func testTheTeamFloorLaysEachPaintedCourtAroundTheBaskets() {
        for id in TripleShotCourtCatalog.teamCourtIds {
            let paint = Cal.teamPaint(id)
            let photo = Cal.floorPhoto(id)
            var deep = photo
            deep.nearLimitT = 2
            func row(_ dz: Float) -> Float { return Cal.pictureUv(deep, 0, dz).second }
            for end: Float in [-1, 1] {
                let line = TeamCourtFloor.END_LINE_M - TeamCourtFloor.LINE_KEEP_M
                XCTAssertEqual(row(paint.endLineDz + TeamCourtFloor.LINE_KEEP_M), Cal.teamPictureUv(id, 0, end * line).second,
                               accuracy: 1e-4, id)
                XCTAssertEqual(row(paint.ringDz), Cal.teamPictureUv(id, 0, end * TeamCourtFloor.RING_M).second, accuracy: 1e-4, id)
                XCTAssertEqual(row(paint.halfLineDz), Cal.teamPictureUv(id, 0, 0).second, accuracy: 1e-4, id)
                // Sideways the basket spot is under the ring and the painted sidelines on the out-of-bounds lines.
                let (u, _) = Cal.teamPictureUv(id, 0, end * TeamCourtFloor.RING_M)
                XCTAssertEqual(Cal.pictureUv(photo, paint.ringX, paint.ringDz).first, u, accuracy: 1e-4, id)
            }
            let near = Cal.teamPictureUv(id, 2, -7.0)
            let far = Cal.teamPictureUv(id, 2, 7.0)
            XCTAssertEqual(near.first, far.first, id)
            XCTAssertEqual(near.second, far.second, id)
            // Every picture has its own court (the default is Phoenix Beach).
            if id != TripleShotCourtCatalog.TEAM_DEFAULT_ID { XCTAssertTrue(!sameCourt(paint, Cal.TEAM_PHOENIX_BEACH), id) }
        }
    }

    func testSkyCastlesPaintedEndLineLandsOnTheOutOfBoundsLine() {
        // Found in the picture's own pixels: the far end line is the white row 304 (rows 301-303 are the blue court
        // edge, the marble starts above row 300).
        let (_, v) = Cal.teamPictureUv("skyforge_peaks", 0, TeamCourtFloor.END_LINE_M)
        XCTAssertEqual(304, v * 941, accuracy: 1.5)
        let (_, back) = Cal.teamPictureUv("skyforge_peaks", 0, -TeamCourtFloor.END_LINE_M)
        XCTAssertEqual(304, back * 941, accuracy: 1.5)
    }

    func testTheBasketStandsOnTheMiddleOfThePaintedKey() {
        for (id, corners) in measured {
            let (u, _) = Cal.pictureUv(Cal.floorPhoto(id), 0, 0)
            let middle = (corners[0].0 + corners[1].0) / 2 / 1672
            // 7 px is about 0.2 m on the floor at the baseline.
            XCTAssertEqual(middle, u, accuracy: Float(7) / 1672, id)
        }
    }
}
