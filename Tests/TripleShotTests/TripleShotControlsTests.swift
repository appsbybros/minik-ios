import XCTest
@testable import MinikTripleShot

// iOS checks of the Android 6b21d6b screens port that need no window:
// - TripleShotControls.centreLetters (3c89b7f): a plain (framework) button's raised family face is wrapped in an
//   InsetDrawable with inset 0 in this app only, so the shared family aligner leaves it to the game's letter rule;
//   faceOf sees through the wrap; a MaterialButton keeps its own face; a second call changes nothing.
// - TripleShotControls.keepInCorner marks the X (closeKind) once.
// - ProgressTrendChart (8ff9833): its measured height is the value room, the 84 dp plot, the date and count rows and
//   4 dp, whatever its columns (`onMeasure`).

final class TripleShotControlsTests: XCTestCase {

    func testCentreLettersWrapsAPlainButtonsRaisedFaceOnly() {
        let plain = AButton(style: AButton.Style.FRAMEWORK)
        let face = FamilySkyDrawable()
        plain.background = face
        XCTAssertTrue(TripleShotControls.faceOf(view: plain) === face)
        TripleShotControls.centreLetters(button: plain)
        let wrapped = plain.background as? AInsetDrawable
        XCTAssertNotNil(wrapped)
        XCTAssertTrue(wrapped?.getDrawable() === face)
        XCTAssertTrue(TripleShotControls.faceOf(view: plain) === face)
        // Once per button: a second call does not wrap the wrap.
        TripleShotControls.centreLetters(button: plain)
        XCTAssertTrue(plain.background === wrapped)

        let panel = AButton(style: AButton.Style.FRAMEWORK)
        let panelFace = FamilySkyDrawable(panel: true)
        panel.background = panelFace
        TripleShotControls.centreLetters(button: panel)
        XCTAssertTrue(panel.background === panelFace)
        XCTAssertNil(TripleShotControls.windowLetterTarget(button: panel))
    }

    func testKeepInCornerMarksTheXOnce() {
        let x = AButton(style: AButton.Style.FRAMEWORK)
        XCTAssertFalse(TripleShotControls.closeKind(button: x))
        TripleShotControls.keepInCorner(button: x)
        XCTAssertTrue(TripleShotControls.closeKind(button: x))
        TripleShotControls.keepInCorner(button: x)
        XCTAssertTrue(TripleShotControls.closeKind(button: x))
    }

    func testProgressTrendChartMeasuredHeight() {
        let chart = ProgressTrendChart()
        chart.measure(AMeasureSpec.makeMeasureSpec(1000, AMeasureSpec.EXACTLY),
                      AMeasureSpec.makeMeasureSpec(0, AMeasureSpec.UNSPECIFIED))
        let d = AResources.displayMetrics.density
        let sp = { (v: Float) -> Float in ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_SP, v, AResources.displayMetrics) }
        let valueRoom = sp(12) + 8 * d
        let labelRow = sp(12) + 8 * d
        let countRow = sp(11) + 4 * d
        let expected = (valueRoom + 84 * d + labelRow + countRow + 4 * d).toInt()
        XCTAssertEqual(chart.measuredHeight, expected)
        XCTAssertEqual(chart.measuredWidth, 1000)
        XCTAssertTrue(chart.columns.isEmpty)
        XCTAssertFalse(chart.rightToLeftLabels)
    }
}
