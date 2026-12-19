import XCTest
@testable import MinikTripleShot

// Port of the Android unit test FrameFitTest.kt (Android b0a04a9, new in f7aaf84, app/src/test/.../game): the same
// cases and numbers. JUnit `assertEquals(expected, actual, delta)` is XCTAssertEqual with that accuracy; Kotlin
// `tan(Double).toFloat()` is computed in Double, `sqrt(Float)` is ksqrt; the Kotlin helper's default arguments keep
// their order, so the Swift calls name them in that order.

final class FrameFitTests: XCTestCase {
    private let tangent = Float(tan(22.0 * Double.pi / 180.0))
    private let length = ksqrt(1 + Float(0.43) * Float(0.43))

    private func distance(lateral: Float = 0, up: Float = 0, toward: Float = 0, upShare: Float = 0.6,
                          downShare: Float = 0.7, aspect: Float = 0.45) -> Float {
        return FrameFit.distance(lateral: lateral, up: up, toward: toward, padding: 0.45, tangent: tangent, aspect: aspect,
                                 sideShare: 0.88, upShare: upShare, downShare: downShare, length: length)
    }

    func testTheBandIsGivenAsSharesOfTheHalfScreen() {
        XCTAssertEqual(0.28, FrameFit.upShare(0.36), accuracy: 1e-4)
        XCTAssertEqual(0.74, FrameFit.downShare(0.87), accuracy: 1e-4)
        XCTAssertEqual(1, FrameFit.upShare(0), accuracy: 0)
        XCTAssertEqual(FrameFit.MIN_SHARE, FrameFit.upShare(0.7), accuracy: 0) // a card past the middle still leaves a sliver
        XCTAssertEqual(FrameFit.MIN_SHARE, FrameFit.downShare(0.3), accuracy: 0)
    }

    func testAPointFurtherSidewaysOrUpNeedsTheCameraFurtherBack() {
        XCTAssertTrue(distance(lateral: 4) > distance(lateral: 2))
        XCTAssertTrue(distance(up: 3) > distance(up: 1))
        // A low question card (little room above the middle) pushes the camera back for a point above the middle.
        XCTAssertTrue(distance(up: 1, upShare: 0.2) > distance(up: 1, upShare: 0.6))
        // A point nearer the lens needs more room behind it.
        XCTAssertTrue(distance(lateral: 3, toward: 2) > distance(lateral: 3, toward: 0))
    }

    func testTheDistanceShowsThePointExactlyAtTheEdgeOfItsShare() {
        // At the returned distance, the point's depth from the lens is distance * length - toward.
        let lateral: Float = 3
        let toward: Float = 1.2
        let aspect: Float = 0.45
        let d = distance(lateral: lateral, toward: toward, aspect: aspect)
        let depth = d * length - toward
        let screenShare = (lateral + 0.45) / (depth * tangent * aspect)
        XCTAssertEqual(0.88, screenShare, accuracy: 1e-3)
    }
}
