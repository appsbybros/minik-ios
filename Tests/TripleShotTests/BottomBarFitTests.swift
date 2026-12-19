import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/BottomBarFitTest.kt (Android 26e145b, new in aada212): every case, with the
// same numbers. Kotlin `assertEquals(a, b, 0.01f)` is XCTAssertEqual(_:_:accuracy:).

/** "How to shoot" beside "Exit game" (owner 2026-12-09, item 1.2): both whole on every screen, padding goes first. */
final class BottomBarFitTests: XCTestCase {
    private func spec(_ available: Float) -> BottomBarFit.Spec {
        return BottomBarFit.Spec(
            texts: [120, 100], fixed: [28, 0], padding: 24, minPadding: 10, gaps: 12, available: available
        )
    }

    private func width(_ spec: BottomBarFit.Spec, _ fit: BottomBarFit.Fit) -> Float {
        return spec.texts.reduce(0, +) * fit.textScale + spec.fixed.reduce(0, +) + 4 * fit.padding + spec.gaps
    }

    func testRoomyScreenKeepsTheNormalLook() {
        XCTAssertEqual(BottomBarFit.Fit(24, 1), BottomBarFit.fit(spec(500)))
    }

    func testNarrowerScreenShrinksThePaddingFirst() {
        let s = spec(330)
        let fit = BottomBarFit.fit(s)
        XCTAssertEqual(1, fit.textScale)
        XCTAssertTrue((Float(10)...Float(24)).contains(fit.padding))
        XCTAssertEqual(330, width(s, fit), accuracy: 0.01)
    }

    func testVeryNarrowScreenThenShrinksTheLettersAndStillFits() {
        let s = spec(280)
        let fit = BottomBarFit.fit(s)
        XCTAssertEqual(10, fit.padding)
        XCTAssertTrue(fit.textScale < 1)
        XCTAssertTrue(width(s, fit) <= 280.01)
    }

    func testLettersNeverGetSmallerThanTheFloor() {
        XCTAssertEqual(0.8, BottomBarFit.fit(spec(100)).textScale)
    }

    func testOneButtonOrNothingToMeasure() {
        let alone = BottomBarFit.Spec([120], [28], 24, 10, 0, 400)
        XCTAssertEqual(BottomBarFit.Fit(24, 1), BottomBarFit.fit(alone))
        XCTAssertEqual(BottomBarFit.Fit(24, 1), BottomBarFit.fit(alone.copy(texts: [], fixed: [])))
    }
}
