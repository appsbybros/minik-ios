import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../ui/InkCentreTest.kt (Android b0a04a9, 741624a and f971eaa): the same
// cases and numbers. Kotlin `assertEquals(expected, actual, .01f)` is XCTAssertEqual(actual, expected, accuracy: 0.01);
// a Kotlin `Pair` is compared by its two parts.

final class InkCentreTests: XCTestCase {
    private func assertPair(_ expected: (Float, Float), _ actual: (first: Float, second: Float),
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(actual.first, expected.0, file: file, line: line)
        XCTAssertEqual(actual.second, expected.1, file: file, line: line)
    }

    private func assertPair(_ expected: (Int, Int), _ actual: (first: Int, second: Int),
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(actual.first, expected.0, file: file, line: line)
        XCTAssertEqual(actual.second, expected.1, file: file, line: line)
    }

    func testInkThatSitsLowMovesUp() {
        // "Results & standings" on the owner's phone (2026-12-04): face 1175..1262, letters' middle at 1230.
        XCTAssertEqual(InkCentre.shift(1175, 1262, 1230), -11.5, accuracy: 0.01)
    }

    func testCentredInkStaysPut() {
        XCTAssertEqual(InkCentre.shift(100, 200, 150), 0, accuracy: 0.01)
    }

    func testAFoldedSectionCentresOnItsWholeFace() {
        assertPair((4, 150), InkCentre.headingBand(4, 150, 160, true))
    }

    func testAnOpenSectionCentresOnItsTitleRow() {
        assertPair((4, 152), InkCentre.headingBand(4, 900, 152, false))
        // A title row can never reach past the face.
        assertPair((4, 140), InkCentre.headingBand(4, 140, 152, false))
    }

    func testABouncingArrowIsLiftedHalfItsBounceAboveTheText() {
        // Arrow's ink middle 20 px below the text's, bouncing 11 px: lift it 25.5 px, so it moves between
        // 5.5 px above and 5.5 px below the text's middle.
        XCTAssertEqual(InkCentre.arrowLift(120, 100, 11, true), 25.5, accuracy: 0.01)
    }

    func testAFieldsPaddingPutsTheLettersInTheMiddle() {
        // A 62 px line with its baseline 48 px down and 34 px tall letters: the letters' middle is 31 px down the line,
        // the line's own middle, so both paddings are equal.
        assertPair((40, 40), InkCentre.fieldPadding(80, 62, 48, 34, 21))
        // Letters' middle 4 px below the line's middle: the line goes 4 px up, 8 px more padding below than above.
        assertPair((36, 44), InkCentre.fieldPadding(80, 62, 52, 34, 21))
        // Whatever the paddings, the field keeps its height.
        let (top, bottom) = InkCentre.fieldPadding(91, 62, 49, 31, 21)
        XCTAssertEqual(top + bottom, 91)
        // Line top = top + (field - top - bottom - line) / 2 = top; letters' middle = top + 49 - 15.5 = (91 + 62) / 2.
        XCTAssertEqual(Float(top) + 49 - 15.5, Float(91 + 62) / 2, accuracy: 0.5)
    }

    func testAFieldsPaddingNeverGoesBelowTheMinimum() {
        assertPair((59, 21), InkCentre.fieldPadding(80, 62, 20, 34, 21))
        assertPair((21, 59), InkCentre.fieldPadding(80, 62, 90, 34, 21))
        assertPair((21, 21), InkCentre.fieldPadding(10, 62, 48, 34, 21))
    }

    func testAStillArrowRestsOnTheTextsMiddle() {
        XCTAssertEqual(InkCentre.arrowLift(120, 100, 11, false), 20, accuracy: 0.01)
        XCTAssertEqual(InkCentre.arrowLift(97, 100, 11, false), -3, accuracy: 0.01)
    }
}
