import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test HorseMarksTest.kt (Android 2ba5512, app/src/test/.../game): the same cases and
// texts. The dots are written as escapes: U+25CF ● filled, U+25CB ○ empty.

final class HorseMarksTests: XCTestCase {
    private let filled = "\u{25CF}"
    private let empty = "\u{25CB}"

    private func dots(_ filledCount: Int) -> String {
        return String(repeating: filled, count: filledCount) + String(repeating: empty, count: 5 - filledCount)
    }

    func testHebrewShowsFiveDotsThatFillOneByOne() {
        XCTAssertEqual(dots(0), HorseMarks.dots(0))
        XCTAssertEqual(dots(2), HorseMarks.dots(2))
        XCTAssertEqual(dots(5), HorseMarks.dots(5))
        XCTAssertEqual(dots(5), HorseMarks.dots(9))
        XCTAssertEqual(dots(0), HorseMarks.dots(-1))
        XCTAssertEqual(dots(1), HorseMarks.bar(1, hebrew: true))
    }

    func testEnglishKeepsTheLettersOfHorse() {
        XCTAssertEqual("HORSE", HorseMarks.bar(0, hebrew: false))
        XCTAssertEqual("HORSE", HorseMarks.bar(3, hebrew: false))
        XCTAssertEqual("", HorseMarks.letters(0))
        XCTAssertEqual("HOR", HorseMarks.letters(3))
        XCTAssertEqual("HORSE", HorseMarks.letters(7))
    }

    func testResultsAndCountsUseTheSameMarks() {
        XCTAssertEqual("\u{2014}", HorseMarks.result(0, hebrew: false))
        XCTAssertEqual("HO", HorseMarks.result(2, hebrew: false))
        XCTAssertEqual(dots(2), HorseMarks.result(2, hebrew: true))
        XCTAssertEqual(dots(0), HorseMarks.result(0, hebrew: true))
        XCTAssertEqual("2/5", HorseMarks.count(2))
        XCTAssertEqual("5/5", HorseMarks.count(6))
    }
}
