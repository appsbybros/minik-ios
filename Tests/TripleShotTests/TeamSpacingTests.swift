import XCTest
@testable import MinikTripleShot

// Port of the Android unit test file TeamSpacingTest.kt (Android b0a04a9, new in 7bcead3, 66bd3b9: the ring round the
// basket, app/src/test/.../game): its two test classes, the same cases and numbers. JUnit `assertEquals(expected,
// actual, delta)` is XCTAssertEqual with that accuracy; `floatArrayOf(...)` / `FloatArray(0)` are `[Float]` literals;
// kotlin.math.hypot on Float is khypot.

final class TeamSpacingTests: XCTestCase {
    func testCrowdedMeansCloserThanTheGap() {
        XCTAssertTrue(TeamSpacing.crowded(0, 0, [2, 2]))
        XCTAssertFalse(TeamSpacing.crowded(0, 0, [3, 3]))
        XCTAssertFalse(TeamSpacing.crowded(0, 0, []))
    }
}

final class TeamSpacingAroundBasketTests: XCTestCase {
    private func d(_ x: Float, _ z: Float, _ x2: Float, _ z2: Float) -> Float { return khypot(x - x2, z - z2) }

    func testACrowdedSpotSlidesAlongItsRingNotIntoThePaint() {
        // Basket at the origin, the court toward +z. Wing spot 5 m out; the ball handler 1.5 m from it.
        let (x, z) = TeamSpacing.spreadAroundBasket(3.5, 3.57, [2.5, 4.7], 0, 0, -8, 8, -1, 12)
        XCTAssertEqual(d(3.5, 3.57, 0, 0), d(x, z, 0, 0), accuracy: 0.05)          // same distance from the basket
        XCTAssertTrue(d(x, z, 2.5, 4.7) >= TeamSpacing.GAP_M)
    }

    func testAFreeSpotStaysAndTheCourtEdgeCounts() {
        let (fx, fz) = TeamSpacing.spreadAroundBasket(5, 1, [-5, 1], 0, 0, -8, 8, -1, 12)
        XCTAssertEqual(5, fx, accuracy: 0)
        XCTAssertEqual(1, fz, accuracy: 0)
        let (x, z) = TeamSpacing.spreadAroundBasket(6, 0.5, [5, 2], 0, 0, -6.5, 6.5, -1, 12)
        XCTAssertTrue(x >= -6.5 && x <= 6.5 && z >= -1 && z <= 12)
        XCTAssertTrue(TeamSpacing.room(x, z, [5, 2]) > TeamSpacing.room(6, 0.5, [5, 2]))
    }
}
