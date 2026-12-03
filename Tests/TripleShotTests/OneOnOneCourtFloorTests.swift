import XCTest
@testable import MinikTripleShot

// Port of the Android unit test OneOnOneCourtFloorTest.kt (Android fea74ed, new in 1dd9986, app/src/test/.../game): the
// same cases, numbers and tolerances. The Kotlin `PaintedHalfCourt(-0.17f, 0.28f, 10.78f, 0.01f, 7.935f)` (its last
// value at the default, sidelineX) is built with the labelled TeamCourtFloor.PaintedHalfCourt initialiser and all six
// values.

final class OneOnOneCourtFloorTests: XCTestCase {
    private typealias F = OneOnOneCourtFloor
    /** Sky Castle (TripleShotCourtFloorCalibration.TEAM_SKY_CASTLE): its end line only 0.45 m behind its basket spot. */
    private let sky = TeamCourtFloor.PaintedHalfCourt(endLineDz: -0.17, ringDz: 0.28, halfLineDz: 10.78, ringX: 0.01,
                                                      sidelineX: 7.935, sidelineXAtHalfLine: 7.935)

    func testTheOneOnOneBasketSitsLikeOnARealCourt() {
        // The basket spot under the ring, the end line 1.63 m behind it.
        XCTAssertEqual(sky.ringDz, F.pictureDz(sky, 0), accuracy: 1e-6)
        XCTAssertEqual(sky.endLineDz, F.pictureDz(sky, -TeamCourtFloor.RING_TO_END_LINE_M), accuracy: 1e-5)
        XCTAssertEqual(sky.ringX, F.pictureX(sky, 0), accuracy: 0)
        // In front of the ring the picture keeps its real-metre scale.
        XCTAssertEqual(6.0, F.pictureDz(sky, 6.5) - F.pictureDz(sky, 0.5), accuracy: 1e-4)
        XCTAssertEqual(sky.ringX + 3, F.pictureX(sky, 3), accuracy: 1e-6)
        // The end line keeps its width: the last 0.15 m and beyond at the picture's own scale.
        let e = -TeamCourtFloor.RING_TO_END_LINE_M
        XCTAssertEqual(0.1, F.pictureDz(sky, e + 0.1) - F.pictureDz(sky, e), accuracy: 1e-5)
        XCTAssertEqual(0.4, F.pictureDz(sky, e) - F.pictureDz(sky, e - 0.4), accuracy: 1e-5)
    }

    func testTheFloorIsContinuousAndInOrder() {
        var previous = F.pictureDz(sky, -2.4)
        var dz: Float = -2.39
        while dz < 12 {
            let now = F.pictureDz(sky, dz)
            XCTAssertTrue(now > previous && now - previous < 0.02, "dz=\(dz)")
            previous = now
            dz += 0.01
        }
    }

    func testBehindTheEndLineTheFloorFadesToThePlainColour() {
        XCTAssertEqual(0, F.apron01(0), accuracy: 0)
        XCTAssertEqual(0, F.apron01(-TeamCourtFloor.RING_TO_END_LINE_M), accuracy: 0)
        XCTAssertEqual(1, F.apron01(-2.4), accuracy: 0)
    }
}
