import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../view/TripleShotCourtFloorCalibrationTest.kt (Android 2ba5512, new in
// 1954eb9 / ba178d9 / 45f3262): the same cases, numbers and tolerances. `assertSame` on the data class is equality
// here (structs); the Kotlin `mapOf` of measured corners is an ordered array; a destructured Pair is a Swift tuple.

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

    func testTheBasketStandsOnTheMiddleOfThePaintedKey() {
        for (id, corners) in measured {
            let (u, _) = Cal.pictureUv(Cal.floorPhoto(id), 0, 0)
            let middle = (corners[0].0 + corners[1].0) / 2 / 1672
            // 7 px is about 0.2 m on the floor at the baseline.
            XCTAssertEqual(middle, u, accuracy: Float(7) / 1672, id)
        }
    }
}
