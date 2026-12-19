import XCTest
@testable import MinikTripleShot

// Port of the Android unit test HeightFormatTest.kt (Android 6b21d6b, new in d01feaf, app/src/test/.../model): the same
// cases and texts. The Hebrew metre abbreviation and the primes are written as \u{...} escapes; a Kotlin
// `Pair(feet, inches)` is compared field by field.

final class HeightFormatTests: XCTestCase {
    private let metre = "\u{05DE}\u{05F3}"

    private func assertFeetInches(_ heightM: Float, _ feet: Int, _ inches: Int, line: UInt = #line) {
        let value = HeightFormat.feetInches(heightM)
        XCTAssertEqual(feet, value.first, "\(heightM)", line: line)
        XCTAssertEqual(inches, value.second, "\(heightM)", line: line)
    }

    func testHebrewIsMetresWithTheHebrewAbbreviation() {
        XCTAssertEqual("1.78 \(metre)", HeightFormat.format(1.78, "he", "IL"))
        // Old Android code for Hebrew, and no country.
        XCTAssertEqual("1.78 \(metre)", HeightFormat.format(1.78, "iw", ""))
        XCTAssertEqual("1.28 \(metre)", HeightFormat.format(1.28, "he", "US"))
        XCTAssertEqual("1.90 \(metre)", HeightFormat.format(1.9, "he", "IL"))
    }

    func testEnglishInFeetCountriesAndWithNoCountryIsFeetAndInches() {
        XCTAssertEqual("5\u{2032}10\u{2033}", HeightFormat.format(1.78, "en", "US"))
        XCTAssertEqual("6\u{2032}3\u{2033}", HeightFormat.format(1.90, "en", "GB"))
        XCTAssertEqual("4\u{2032}2\u{2033}", HeightFormat.format(1.28, "en", "CA"))
        XCTAssertEqual("4\u{2032}5\u{2033}", HeightFormat.format(1.34, "en", "LR"))
        XCTAssertEqual("5\u{2032}9\u{2033}", HeightFormat.format(1.74, "en", "MM"))
        XCTAssertEqual("5\u{2032}8\u{2033}", HeightFormat.format(1.72, "en", ""))
        XCTAssertEqual("5\u{2032}6\u{2033}", HeightFormat.format(1.68, "EN", "us"))
    }

    func testEnglishElsewhereIsMetres() {
        XCTAssertEqual("1.78 m", HeightFormat.format(1.78, "en", "IN"))
        XCTAssertEqual("1.84 m", HeightFormat.format(1.84, "en", "AU"))
        XCTAssertEqual("1.66 m", HeightFormat.format(1.66, "en", "IL"))
        XCTAssertEqual("1.77 m", HeightFormat.format(1.77, "fr", "FR"))
    }

    func testRoundingToTheNearestInchCarriesIntoTheNextFoot() {
        // 1.8288 m is exactly 6 feet; 71.5 in rounds up to 6'0".
        assertFeetInches(1.8288, 6, 0)
        assertFeetInches(Float(71.6) * Float(0.0254), 6, 0)
        assertFeetInches(Float(71.4) * Float(0.0254), 5, 11)
        XCTAssertEqual("1.05", HeightFormat.metres(1.05))
        XCTAssertEqual("2.00", HeightFormat.metres(1.999))
    }

    func testUnitsByLanguageAndCountry() {
        XCTAssertEqual(HeightFormat.Unit.FEET_INCHES, HeightFormat.unitFor("en", "US"))
        XCTAssertEqual(HeightFormat.Unit.FEET_INCHES, HeightFormat.unitFor("en", ""))
        XCTAssertEqual(HeightFormat.Unit.METRES, HeightFormat.unitFor("en", "NZ"))
        XCTAssertEqual(HeightFormat.Unit.METRES, HeightFormat.unitFor("he", "IL"))
    }
}
