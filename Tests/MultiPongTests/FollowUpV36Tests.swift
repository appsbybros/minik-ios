import XCTest
import SwiftUI
@testable import MinikMultiPingPong

// Android FollowUpV36Test.kt and HebrewLetterBodyTest (MinikCrossPong 0a88c47).
// Name map: Kotlin `PongContrast` -> `MPContrast`, `TEAM_LINK` / `TEAM_LINK_CHIP` -> `MPContrast.teamLink` / `teamLinkChip`
// (UInt32 ARGB), `PongCodeField.horizontalGravity` -> `MPCodeField.alignment` / `right` (Gravity.RIGHT -> `.trailing` / true),
// a Kotlin `Pair` -> a Swift tuple, `PongTextInk.bodyMiddle` -> `MPTextInk.bodyMiddle`.

/// Lead follow-ups to the v36 report: readable team links and the room-code field.
final class FollowUpV36Tests: XCTestCase {
    // Kotlin: teamLinksReachWcagAaOverAnyPartOfThePhoto
    func testTeamLinksReachWcagAaOverAnyPartOfThePhoto() {
        // Darkest tiles, the brightest sunset reflection, and an orange glow in between.
        for photo: UInt32 in [0xff00_0000, 0xffff_ffff, 0xffff_c878, 0xff2a_3550] {
            let behind = MPContrast.over(MPContrast.teamLinkChip, photo)
            let ratio = MPContrast.ratio(MPContrast.teamLink, behind)
            XCTAssertGreaterThanOrEqual(ratio, 4.5, "link on chip over \(String(photo, radix: 16)): \(ratio)")
        }
        // Without the chip the same blue on the dark tiles was far below AA (the reported problem).
        XCTAssertLessThan(MPContrast.ratio(MPContrast.teamLink, 0xff2a_3550), 2.0)
    }

    // Kotlin: contrastMatchesKnownValues
    func testContrastMatchesKnownValues() {
        XCTAssertEqual(21.0, MPContrast.ratio(0xff00_0000, 0xffff_ffff), accuracy: 1e-9)
        XCTAssertEqual(1.0, MPContrast.ratio(0xff77_7777, 0xff77_7777), accuracy: 1e-9)
        XCTAssertEqual(UInt32(0xff80_8080) & 0xfffe_fefe, MPContrast.over(0x80ff_ffff, 0xff00_0000) & 0xfffe_fefe)
    }

    // Kotlin: codeFieldHintStartsOnTheRightOnlyWhileEmptyInRightToLeft
    func testCodeFieldHintStartsOnTheRightOnlyWhileEmptyInRightToLeft() {
        XCTAssertEqual(TextAlignment.trailing, MPCodeField.alignment(empty: true, rtl: true))
        XCTAssertEqual(TextAlignment.leading, MPCodeField.alignment(empty: false, rtl: true))
        XCTAssertEqual(TextAlignment.leading, MPCodeField.alignment(empty: true, rtl: false))
        XCTAssertEqual(TextAlignment.leading, MPCodeField.alignment(empty: false, rtl: false))
        XCTAssertTrue(MPCodeField.right(empty: true, rtl: true))
        XCTAssertFalse(MPCodeField.right(empty: false, rtl: true))
        XCTAssertFalse(MPCodeField.right(empty: true, rtl: false))
        XCTAssertFalse(MPCodeField.right(empty: false, rtl: false))
    }

    // Kotlin: codeFieldPaddingMovesTheInkOntoTheMiddleAndKeepsTheTotal
    func testCodeFieldPaddingMovesTheInkOntoTheMiddleAndKeepsTheTotal() throws {
        let up = try XCTUnwrap(MPCodeField.padding(target: 50, ink: 53, top: 20, bottom: 20))
        XCTAssertEqual(17, up.0); XCTAssertEqual(23, up.1)
        let down = try XCTUnwrap(MPCodeField.padding(target: 50, ink: 46, top: 20, bottom: 20))
        XCTAssertEqual(24, down.0); XCTAssertEqual(16, down.1)
        XCTAssertNil(MPCodeField.padding(target: 50, ink: 50.6, top: 20, bottom: 20))
        let clamped = try XCTUnwrap(MPCodeField.padding(target: 10, ink: 60, top: 20, bottom: 20))
        XCTAssertEqual(0, clamped.0); XCTAssertEqual(40, clamped.1)
        XCTAssertNil(MPCodeField.padding(target: .nan, ink: 3, top: 20, bottom: 20))
    }

    // Kotlin: aSidewaysScrollingFieldIsMeasuredOnItsTextNotOnAMillionPixels
    func testASidewaysScrollingFieldIsMeasuredOnItsTextNotOnAMillionPixels() {
        // A one-line EditText's layout is 1024*1024 px wide: measuring on it found no ink, so nothing was centred.
        XCTAssertEqual(237, MPCodeField.measureWidth(layoutWidth: 1024 * 1024, textWidth: 234.2))
        XCTAssertEqual(500, MPCodeField.measureWidth(layoutWidth: 500, textWidth: 234.2))
        XCTAssertEqual(2, MPCodeField.measureWidth(layoutWidth: 0, textWidth: 0))
    }
}

final class HebrewLetterBodyTests: XCTestCase {
    // Kotlin: aLoneLamedOrFinalTailDoesNotMoveTheMiddle
    func testALoneLamedOrFinalTailDoesNotMoveTheMiddle() {
        // rows 0-3: a lamed's stem (thin), rows 4-13: the letters, rows 14-17: a final letter's tail (thin)
        let rows: [Int64] = (0..<18).map { (4...13).contains($0) ? 900 : 60 }
        XCTAssertEqual(9, MPTextInk.bodyMiddle(rows), accuracy: 1e-6)
        XCTAssertTrue(MPTextInk.bodyMiddle([Int64](repeating: 0, count: 5)).isNaN)
    }
}
