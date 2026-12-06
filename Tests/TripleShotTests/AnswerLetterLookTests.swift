import XCTest
@testable import MinikTripleShot

// Port of the Android unit test AnswerLetterLookTest.kt (Android 35474fa, new in 65d8661, app/src/test/.../game): the
// same cases and numbers. Kotlin `x in a..b` on Float is `a <= x && x <= b`; `shr` / `and` on the Int colour are `>>` /
// `&` on Swift `Int` (an arithmetic shift, like Kotlin's `shr`).

final class AnswerLetterLookTests: XCTestCase {
    func testTheLettersAreABitBiggerThanBefore() {
        // Owner 2026-12-05: "a bit bit bigger" - about 25-30 % larger than the old 14 dp letters.
        XCTAssertTrue(1.25 <= AnswerLetterLook.GROWTH && AnswerLetterLook.GROWTH <= 1.30)
        XCTAssertEqual(AnswerLetterLook.TEXT_DP / AnswerLetterLook.OLD_TEXT_DP, AnswerLetterLook.GROWTH, accuracy: 0)
    }

    func testSizesFollowTheScreenDensity() {
        XCTAssertEqual(18 * 2.625, AnswerLetterLook.textSizePx(2.625), accuracy: 1e-4)
        XCTAssertEqual(AnswerLetterLook.OUTLINE_DP * 3, AnswerLetterLook.outlineWidthPx(3), accuracy: 1e-4)
    }

    func testTheOutlineIsThinAndDarkAroundAWhiteLetter() {
        // Thin: the stroke is a small part of the letter's size, so the white letter stays the main shape.
        XCTAssertTrue(AnswerLetterLook.OUTLINE_DP / AnswerLetterLook.TEXT_DP < 0.15)
        let outline = AnswerLetterLook.OUTLINE_ARGB
        let r = (outline >> 16) & 0xFF; let g = (outline >> 8) & 0xFF; let b = outline & 0xFF
        XCTAssertTrue(r < 40 && g < 40 && b < 60)
        XCTAssertEqual(Int(Int32(bitPattern: 0xFFFFFFFF)), AnswerLetterLook.FILL_ARGB)
    }
}
