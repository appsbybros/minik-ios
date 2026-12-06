import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test OneOnOneCourtLinesTest.kt (Android fea74ed, app/src/test/.../game): the same cases
// and numbers. `at(angle, metres)` computes `(sin(a) * metres).toFloat()` in Double like the JVM.

final class OneOnOneCourtLinesTests: XCTestCase {
    private static let ALL_COURTS = [
        "enchanted_forest", "sunset_pulse", "sunset_cove", "neon_tide", "neon_falls",
        "skyforge_peaks", "frostline", "rain_break", "midnight_arena"
    ]

    func testTheFourMagicalCourtsUseTheirOwnPaintedLine() {
        // Measured from each new picture on the floor: straight out and on both wings.
        let (sx, sz) = at(0, 1)
        let (lx, lz) = at(-60, 1)
        let (rx, rz) = at(60, 1)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "skyforge_peaks", dx: sx, dz: sz), 6.43, accuracy: 0.01)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "skyforge_peaks", dx: lx, dz: lz), 6.63, accuracy: 0.01)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "skyforge_peaks", dx: rx, dz: rz), 7.03, accuracy: 0.01)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "frostline", dx: sx, dz: sz), 6.16, accuracy: 0.01)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "rain_break", dx: sx, dz: sz), 6.28, accuracy: 0.01)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "midnight_arena", dx: sx, dz: sz), 6.28, accuracy: 0.01)
        // No longer the forest's line (7.92 m straight out).
        for court in ["skyforge_peaks", "frostline", "rain_break", "midnight_arena"] {
            XCTAssertTrue(OneOnOneCourtLines.threeLineM(courtId: court, dx: sx, dz: sz) < 7, court)
        }
    }

    private func at(_ angleDeg: Float, _ metres: Float) -> (Float, Float) {
        let a = mathToRadians(Double(angleDeg))
        return (Float(sin(a) * Double(metres)), Float(cos(a) * Double(metres)))
    }

    func testForestLineMatchesTheMeasuredPaintedArc() {
        // Measured from the forest floor art: about 7.2 m on the wings, 7.9 m straight out.
        let (sx, sz) = at(0, 1)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "enchanted_forest", dx: sx, dz: sz), 7.92, accuracy: 0.01)
        let (lx, lz) = at(-90, 1)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "enchanted_forest", dx: lx, dz: lz), 7.22, accuracy: 0.01)
        // Half way between two table entries interpolates.
        let (mx, mz) = at(-2.5, 1)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "enchanted_forest", dx: mx, dz: mz), (Float(7.76) + Float(7.92)) / 2,
                       accuracy: 0.02)
    }

    func testThreePointsExactlyBeyondThePaintedLine() {
        for court in OneOnOneCourtLinesTests.ALL_COURTS {
            for angle: Float in [-95, -60, -30, 0, 30, 60, 95] {
                let (ux, uz) = at(angle, 1)
                let line = OneOnOneCourtLines.threeLineM(courtId: court, dx: ux, dz: uz)
                let (ix, iz) = at(angle, line - 0.05)
                let (ox, oz) = at(angle, line + 0.05)
                XCTAssertFalse(OneOnOneCourtLines.isThree(courtId: court, dx: ix, dz: iz), "\(court) \(angle) inside")
                XCTAssertTrue(OneOnOneCourtLines.isThree(courtId: court, dx: ox, dz: oz), "\(court) \(angle) outside")
                XCTAssertEqual(OneOnOneCourtLines.zone(courtId: court, dx: ox, dz: oz), ShotZone.THREE_POINT)
                XCTAssertEqual(OneOnOneCourtLines.zone(courtId: court, dx: ix, dz: iz), ShotZone.MID_RANGE)
            }
        }
    }

    func testCloseShotsAreInsideAndBeyondTheTableUsesTheLastValue() {
        let (x, z) = at(20, 3.0)
        XCTAssertEqual(OneOnOneCourtLines.zone(courtId: "enchanted_forest", dx: x, dz: z), ShotZone.INSIDE)
        let (bx, bz) = at(-130, 1)
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "enchanted_forest", dx: bx, dz: bz), 7.03, accuracy: 0.01)
    }

    func testAnOldHalfCourtHeaveIsFarBeyondWhatTheComputerMayTake() {
        // The owner saw half-court shots. 11 m out is well past line + 1.25 m on every court.
        for court in OneOnOneCourtLinesTests.ALL_COURTS {
            let (x, z) = at(0, 11)
            let line = OneOnOneCourtLines.threeLineM(courtId: court, dx: x, dz: z)
            XCTAssertFalse(AiShotPolicy.maySettleForJumper(distanceM: 11, threeLineM: line, threePointRating: 99,
                                                           midRangeRating: 99, open01: 1, clockSecondsLeft: nil))
        }
    }

    /// iOS addition: the basket's own spot (no direction) reads the straight-out entry, like Kotlin.
    func testTheBasketSpotUsesTheMiddleOfTheTable() {
        XCTAssertEqual(OneOnOneCourtLines.threeLineM(courtId: "neon_falls", dx: 0, dz: 0), 6.00)
        XCTAssertEqual(OneOnOneCourtLines.distanceM(dx: 3, dz: 4), 5)
    }
}
