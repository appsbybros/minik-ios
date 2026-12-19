import XCTest
@testable import MinikMultiPingPong

// Android FootworkDragTest.kt (MinikCrossPong 0a88c47). Name map: Kotlin `FootworkDrag` -> `MPFootworkDrag`, `MAX_GAIN` ->
// `maxGain`; Kotlin's Float pixels are Double points here.

/// v36 QA (classic game): one drag must reach the whole footwork range without making normal control jumpy.
final class FootworkDragTests: XCTestCase {
    /// Pixels per footwork unit (the classic table on a 1080 px portrait phone).
    private let unit = 735.0
    private let left = 44.0, right = 1036.0

    // Kotlin: withRoomTheFingerMovesThePlayerOneToOne
    func testWithRoomTheFingerMovesThePlayerOneToOne() {
        let d = MPFootworkDrag()
        d.start(0.5, 540, unit, left, right, 0.02, 0.98)
        XCTAssertEqual(1.0, d.gains.0)
        XCTAssertEqual(1.0, d.gains.1)
        XCTAssertEqual(0.5, d.at(540), accuracy: 1e-9)
        XCTAssertEqual(0.5 - 100 / 735.0, d.at(440), accuracy: 1e-9)
        XCTAssertEqual(0.5 + 100 / 735.0, d.at(640), accuracy: 1e-9)
    }

    /// The reported case: from the far right, the finger on the body (left of the racket) reached only .12.
    // Kotlin: fromTheFarRightOneDragReachesTheFarLeft
    func testFromTheFarRightOneDragReachesTheFarLeft() {
        let d = MPFootworkDrag()
        d.start(0.98, 665, unit, left, right, 0.02, 0.98)
        XCTAssertTrue(d.gains.0 > 1.0)
        XCTAssertEqual(0.02, d.at(left), accuracy: 1e-9)
        // Toward the room-rich side, nothing changes.
        XCTAssertEqual(1.0, d.gains.1, accuracy: 1e-9)
    }

    // Kotlin: neverAJumpEvenAcrossTheStart
    func testNeverAJumpEvenAcrossTheStart() {
        let d = MPFootworkDrag()
        d.start(0.6, 200, unit, left, right, 0.02, 0.98)
        var previous = d.at(right)
        var x = right
        while x > left {
            x -= 2
            let u = d.at(x)
            // Two pixels of finger never move the player more than maxGain times as far.
            XCTAssertTrue(previous - u <= MPFootworkDrag.maxGain * 2 / 735.0 + 1e-9)
            XCTAssertTrue(u <= previous)
            previous = u
        }
        XCTAssertEqual(0.6, d.at(200), accuracy: 1e-9)
    }

    // Kotlin: theGainIsCapped
    func testTheGainIsCapped() {
        let d = MPFootworkDrag()
        d.start(0.9, 50, unit, left, right, 0.02, 0.98)
        XCTAssertEqual(MPFootworkDrag.maxGain, d.gains.0, accuracy: 1e-9)
        XCTAssertEqual(0.02, d.at(-5000), accuracy: 1e-9)
        XCTAssertEqual(0.98, d.at(5000), accuracy: 1e-9)
    }

    // Kotlin: crossRangeWorksTheSame
    func testCrossRangeWorksTheSame() {
        let d = MPFootworkDrag()
        d.start(0.82, 900, 600, left, right, -0.64, 0.82)
        XCTAssertEqual(-0.64, d.at(left), accuracy: 1e-9)
        XCTAssertEqual(0.82, d.at(right), accuracy: 1e-9)
    }
}
