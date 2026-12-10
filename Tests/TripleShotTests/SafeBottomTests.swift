import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../ui/SafeBottomTest.kt (Android b0a04a9, 2951792): the same cases and
// numbers.

final class SafeBottomTests: XCTestCase {
    func testTheMenuStaysAboveTheThreeButtonBar() {
        // The emulator's 3-button bar is 126 px high (48 dp at 2.625).
        XCTAssertEqual(SafeBottom.menu(navigation: 126, cutout: 0, keyboard: 0), 126)
    }

    func testTheMenuStaysAboveTheGestureHandle() {
        XCTAssertEqual(SafeBottom.menu(navigation: 63, cutout: 0, keyboard: 0), 63)
    }

    func testTheOpenKeyboardWinsOverTheBarItCovers() {
        XCTAssertEqual(SafeBottom.menu(navigation: 126, cutout: 0, keyboard: 840), 840)
    }

    func testABottomCutoutCountsToo() {
        XCTAssertEqual(SafeBottom.menu(navigation: 0, cutout: 90, keyboard: 0), 90)
        XCTAssertEqual(SafeBottom.decorations(navigation: 63, cutout: 90), 90)
    }

    func testDecorationsIgnoreTheKeyboard() {
        XCTAssertEqual(SafeBottom.decorations(navigation: 126, cutout: 0), 126)
    }

    func testNoBarsNoRoom() {
        XCTAssertEqual(SafeBottom.menu(0, 0, 0), 0)
        XCTAssertEqual(SafeBottom.decorations(0, 0), 0)
    }

    func testAPaddedScreenOnlyAddsTheKeyboardBeyondItsBars() {
        XCTAssertEqual(SafeBottom.keyboardBeyond(bars: 126, keyboard: 840), 714)
        XCTAssertEqual(SafeBottom.keyboardBeyond(bars: 126, keyboard: 0), 0)
    }
}
