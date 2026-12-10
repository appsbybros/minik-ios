import XCTest
@testable import MinikMultiPingPong

// Android cross/TableOcclusionTest.kt (MinikCrossPong 7a00c49, landscape frame pacing).

final class TableOcclusionTests: XCTestCase {
    private let square: [Double] = [0, 0, 10, 0, 10, 10, 0, 10]

    private func assertArray(_ expected: [Double], _ actual: [Double], _ accuracy: Double, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(expected.count, actual.count, "\(actual)", file: file, line: line)
        for (e, a) in zip(expected, actual) { XCTAssertEqual(e, a, accuracy: accuracy, "\(actual)", file: file, line: line) }
    }

    // Kotlin: aSquareGrowsEvenlyOnEverySideWhicheverWayItIsWound
    func testASquareGrowsEvenlyOnEverySideWhicheverWayItIsWound() {
        let grown: [Double] = [-2, -2, 12, -2, 12, 12, -2, 12]
        assertArray(grown, TableOcclusion.outset(square, 2), 1e-4)
        let reversed: [Double] = [0, 10, 10, 10, 10, 0, 0, 0]
        assertArray([-2, 12, 12, 12, 12, -2, -2, -2], TableOcclusion.outset(reversed, 2), 1e-4)
    }

    // Kotlin: aSlantedArmGrowsByTheRimOnEachEdge
    func testASlantedArmGrowsByTheRimOnEachEdge() {
        // An arm in perspective: a trapezoid. Every edge of the grown one lies the rim's width away from the old edge.
        let arm: [Double] = [100, 50, 140, 50, 160, 120, 80, 120]
        let grown = TableOcclusion.outset(arm, 3)
        for i in 0..<4 {
            let j = (i + 1) % 4
            let ax = arm[2 * i], ay = arm[2 * i + 1], bx = arm[2 * j], by = arm[2 * j + 1]
            let len = hypot(bx - ax, by - ay)
            func distance(_ x: Double, _ y: Double) -> Double { abs((bx - ax) * (ay - y) - (ax - x) * (by - ay)) / len }
            XCTAssertEqual(3, distance(grown[2 * i], grown[2 * i + 1]), accuracy: 1e-3)
            XCTAssertEqual(3, distance(grown[2 * j], grown[2 * j + 1]), accuracy: 1e-3)
        }
    }

    // Kotlin: theCutKeepsOnlyWhatIsBelowTheLine
    func testTheCutKeepsOnlyWhatIsBelowTheLine() {
        let cut = TableOcclusion.below(square, 4)
        let box = TableOcclusion.bounds(cut)
        assertArray([0, 4, 10, 10], box, 1e-4)
        XCTAssertEqual(0, TableOcclusion.below(square, 11).count)
        assertArray(square, TableOcclusion.below(square, -1), 1e-4)
    }

    // Kotlin: aSlantedEdgeIsCutWhereItCrossesTheLine
    func testASlantedEdgeIsCutWhereItCrossesTheLine() {
        let triangle: [Double] = [0, 0, 10, 10, -10, 10]
        // The two slanted edges cross y = 5 halfway; the base stays whole.
        assertArray([5, 5, 10, 10, -10, 10, -5, 5], TableOcclusion.below(triangle, 5), 1e-4)
    }

    // Kotlin: onlyPiecesNearTheBoxAreUsed
    func testOnlyPiecesNearTheBoxAreUsed() {
        XCTAssertTrue(TableOcclusion.reaches(square, 5, 5, 20, 20))
        XCTAssertFalse(TableOcclusion.reaches(square, 11, 0, 20, 10))
        XCTAssertFalse(TableOcclusion.reaches([], 0, 0, 10, 10))
    }

    /// iOS: `above` is `below` mirrored: the part of the piece at or above the line (the table in front of an upper body).
    func testAboveKeepsOnlyWhatIsAboveTheLine() {
        assertArray([0, 0, 10, 6], TableOcclusion.bounds(TableOcclusion.above(square, 6)), 1e-4)
        XCTAssertEqual(0, TableOcclusion.above(square, -1).count)
        assertArray(square, TableOcclusion.above(square, 11), 1e-4)
    }
}
