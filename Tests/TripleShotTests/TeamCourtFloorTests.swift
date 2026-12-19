import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/TeamCourtFloorTest.kt (Android fea74ed): the same cases,
// numbers and tolerances. The Kotlin alias `private val f = TeamCourtFloor` is written out as `TeamCourtFloor.`;
// `(a - b).let { 1f / it }` is `1 / (a - b)`; the `while (z < 11f)` walk steps a Float by 0.01 exactly like Kotlin.
// The constant sums of the first test are Float sums in the Kotlin order.

final class TeamCourtFloorTest: XCTestCase {
    /** Sky Castle's painted half court (TripleShotCourtFloorCalibration.TEAM_SKY_CASTLE). */
    private let sky = TeamCourtFloor.PaintedHalfCourt(-0.17, 0.28, 10.78, 0.01, 7.935)

    func testTheBasketsSitLikeOnARealCourt() {
        // Owner 2026-12-03: ring centre about 1.6 m from the end line (a real court: 1.575 m).
        XCTAssertEqual(1.63, TeamCourtFloor.RING_TO_END_LINE_M, accuracy: 0.01)
        // The ring and the end line are where the game's baskets and out-of-bounds line already were:
        // source y 304 / 758 and 255 / 805 at 0.034 m per unit around the middle (source y 531).
        let ringSource: Float = 531 - 304
        XCTAssertEqual(ringSource * 0.034, TeamCourtFloor.RING_M, accuracy: 0.001)
        let nearEnd: Float = 531 - 255
        let farEnd: Float = 805 - 531
        XCTAssertEqual((nearEnd + farEnd) / 2 * 0.034, TeamCourtFloor.END_LINE_M, accuracy: 0.01)
        let sideSource: Float = 1359 - 834
        XCTAssertEqual(sideSource * 0.014, TeamCourtFloor.SIDELINE_M, accuracy: 0.001)
        // The pole and its 1.2 m deep base stand behind the end line; the board face is about 1 m inside it.
        let baseFront = ReboundPhysics.POLE_BEHIND_RIM - ReboundPhysics.BASE_HALF_DEPTH
        XCTAssertTrue(baseFront > TeamCourtFloor.RING_TO_END_LINE_M + 0.3)
        let boardFace = ReboundPhysics.BOARD_BEHIND_RIM - ReboundPhysics.BOARD_HALF_THICKNESS
        XCTAssertEqual(1.0, TeamCourtFloor.RING_TO_END_LINE_M - boardFace, accuracy: 0.05)
    }

    func testThePaintedLinesLandOnTheGameLines() {
        // The painted basket spot under the ring, the half-court line on the middle, at both ends.
        for end: Float in [-1, 1] {
            XCTAssertEqual(sky.ringDz, TeamCourtFloor.pictureDz(sky, end * TeamCourtFloor.RING_M), accuracy: 1e-5)
            XCTAssertEqual(sky.halfLineDz, TeamCourtFloor.pictureDz(sky, 0), accuracy: 1e-5)
            // The painted end line on the out-of-bounds line.
            XCTAssertEqual(sky.endLineDz, TeamCourtFloor.pictureDz(sky, end * TeamCourtFloor.END_LINE_M),
                           accuracy: 1e-5)
        }
        // Sideways: the basket spot under the ring and the painted sidelines on the out-of-bounds lines.
        XCTAssertEqual(sky.ringX, TeamCourtFloor.pictureX(sky, 0, 3), accuracy: 1e-6)
        XCTAssertEqual(sky.ringX + sky.sidelineX, TeamCourtFloor.pictureX(sky, TeamCourtFloor.SIDELINE_M, 3),
                       accuracy: 1e-5)
        XCTAssertEqual(sky.ringX - sky.sidelineX, TeamCourtFloor.pictureX(sky, -TeamCourtFloor.SIDELINE_M, 3),
                       accuracy: 1e-5)
    }

    func testTheFloorIsContinuousAndReadsThePictureInOrder() {
        var previous = TeamCourtFloor.pictureDz(sky, 0)
        var z: Float = 0.01
        while z < 11 {
            let dz = TeamCourtFloor.pictureDz(sky, z)
            // Further from the middle always reads further back in the picture, with no jump.
            XCTAssertTrue(dz < previous, "z=\(z)")
            XCTAssertTrue(previous - dz < 0.06, "z=\(z)")
            previous = dz
            z += 0.01
        }
    }

    func testTheCourtKeepsOneScaleAndTheEndLineKeepsItsWidth() {
        // Between the ring and the middle one depth scale (about 0.7 floor metres per picture metre).
        let scale = TeamCourtFloor.courtScale(sky)
        XCTAssertEqual(TeamCourtFloor.RING_M / (sky.halfLineDz - sky.ringDz), scale, accuracy: 1e-6)
        XCTAssertEqual(scale, 1 / (TeamCourtFloor.pictureDz(sky, 1) - TeamCourtFloor.pictureDz(sky, 2)), accuracy: 1e-3)
        XCTAssertEqual(scale, 1 / (TeamCourtFloor.pictureDz(sky, 5) - TeamCourtFloor.pictureDz(sky, 6)), accuracy: 1e-3)
        // The narrow strip from the basket spot to the end line is stretched to 1.63 m...
        let behind = (TeamCourtFloor.pictureDz(sky, TeamCourtFloor.RING_M) -
                      TeamCourtFloor.pictureDz(sky, TeamCourtFloor.RING_M + 1))
        XCTAssertTrue(behind < 0.3)
        // ...but the last 0.15 m before the end line and beyond keeps the picture's own scale (the line's width).
        XCTAssertEqual(0.1, TeamCourtFloor.pictureDz(sky, TeamCourtFloor.END_LINE_M - 0.1) -
                       TeamCourtFloor.pictureDz(sky, TeamCourtFloor.END_LINE_M), accuracy: 1e-5)
        XCTAssertEqual(0.3, TeamCourtFloor.pictureDz(sky, TeamCourtFloor.END_LINE_M) -
                       TeamCourtFloor.pictureDz(sky, TeamCourtFloor.END_LINE_M + 0.3), accuracy: 1e-5)
    }

    func testBeyondTheEndLineTheFloorFadesToThePlainColour() {
        XCTAssertEqual(0, TeamCourtFloor.apron01(0), accuracy: 0)
        XCTAssertEqual(0, TeamCourtFloor.apron01(TeamCourtFloor.END_LINE_M), accuracy: 0)
        XCTAssertEqual(0, TeamCourtFloor.apron01(-(TeamCourtFloor.END_LINE_M + TeamCourtFloor.APRON_START_M)),
                       accuracy: 0)
        XCTAssertEqual(0.5, TeamCourtFloor.apron01(TeamCourtFloor.END_LINE_M + TeamCourtFloor.APRON_START_M +
                                                   TeamCourtFloor.APRON_FADE_M / 2), accuracy: 1e-5)
        XCTAssertEqual(1, TeamCourtFloor.apron01(-11), accuracy: 0)
    }

    func testACourtNarrowerAtTheFarEndStillMeetsTheSidelines() {
        // Fairy Falls: 5.06 m at its end line, 5.78 m at its half-court line (picture metres).
        let falls = TeamCourtFloor.PaintedHalfCourt(-0.96, 0.86, 10.22, 0.02, 5.06, 5.78)
        XCTAssertEqual(5.06, TeamCourtFloor.sidelineXAt(falls, falls.endLineDz), accuracy: 1e-5)
        XCTAssertEqual(5.78, TeamCourtFloor.sidelineXAt(falls, falls.halfLineDz), accuracy: 1e-5)
        for z: Float in [0, 3, 7.7, 9.35] {
            let dz = TeamCourtFloor.pictureDz(falls, z)
            XCTAssertEqual(falls.ringX + TeamCourtFloor.sidelineXAt(falls, dz),
                           TeamCourtFloor.pictureX(falls, TeamCourtFloor.SIDELINE_M, dz), accuracy: 1e-5)
        }
        // A rectangle keeps one width.
        XCTAssertEqual(sky.sidelineX, TeamCourtFloor.sidelineXAt(sky, 5), accuracy: 0)
    }
}
