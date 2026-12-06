import XCTest
@testable import MinikTripleShot

// Port of the Android unit test RatingStarsTest.kt (Android 6b21d6b, new in 9a6e3a4, app/src/test/.../model): the
// same cases and texts. The stars are \u{...} escapes; Kotlin's `assert` (enabled in Gradle's unit tests) is
// XCTAssertTrue.

final class RatingStarsTests: XCTestCase {
    private let full = "\u{2605}"
    private let empty = "\u{2606}"

    func testEightyFiveAndNinetyFiveLookDifferent() {
        XCTAssertEqual("\(full)\(full)\(full)\(full)\(empty) 85", RatingStars.text(85))
        XCTAssertEqual("\(full)\(full)\(full)\(full)\(full) 95", RatingStars.text(95))
        XCTAssertNotEqual(RatingStars.text(85), RatingStars.text(95))
    }

    func testOneStarPerTenPointsAboveFifty() {
        XCTAssertEqual(0, RatingStars.filled(35))
        XCTAssertEqual(0, RatingStars.filled(50))
        XCTAssertEqual(1, RatingStars.filled(51))
        XCTAssertEqual(1, RatingStars.filled(60))
        XCTAssertEqual(2, RatingStars.filled(64))
        XCTAssertEqual(3, RatingStars.filled(80))
        XCTAssertEqual(4, RatingStars.filled(81))
        XCTAssertEqual(4, RatingStars.filled(90))
        XCTAssertEqual(5, RatingStars.filled(91))
        XCTAssertEqual(5, RatingStars.filled(100))
        XCTAssertEqual("\(empty)\(empty)\(empty)\(empty)\(empty) 35", RatingStars.text(35))
        // Never more stars for a lower value.
        for v in 1...100 { XCTAssertTrue(RatingStars.filled(v) >= RatingStars.filled(v - 1), "\(v)") }
    }
}
