import UIKit
import XCTest
@testable import MinikAmudu

/// The sample words that centre Spud's Hebrew, Arabic and Hindi button labels on their letters' bodies
/// (`FamilyKit.Lettering.bodySample`, 2026-12-19: those labels sat 2 to 3 points low).
final class LetteringSampleTests: XCTestCase {
    /// Android's body rule on capitals keeps the whole capital height, so the sample measure agrees with `capitalRows`.
    @MainActor func testCapitalsMeasureFromTheCapitalHeightToTheBaseline() throws {
        let font = UIFont.systemFont(ofSize: 100, weight: .bold)
        let body = try XCTUnwrap(FamilyKit.Lettering.sampleBody("HEH"))
        XCTAssertEqual(body.above, font.capHeight / font.ascender, accuracy: 0.03)
        XCTAssertEqual(body.below, 0, accuracy: 0.03)
    }

    @MainActor func testEveryNonLatinLanguageHasABodyOnItsBaseline() throws {
        XCTAssertEqual(Set(AppModel.letteringSamples.keys), ["he", "ar", "hi"])
        for (language, sample) in AppModel.letteringSamples.sorted(by: { $0.key < $1.key }) {
            let body = try XCTUnwrap(FamilyKit.Lettering.sampleBody(sample), language)
            print("Lettering sample body \(language): above \(body.above), below \(body.below) of the ascent")
            XCTAssertGreaterThan(body.above, 0.1, language)
            XCTAssertLessThan(body.above, 1.0, language)
            XCTAssertGreaterThan(body.below, -0.2, language)
            XCTAssertLessThan(body.below, 0.3, language)
            XCTAssertGreaterThan(body.above + body.below, 0.15, language)
        }
    }

    /// Latin languages keep the capital rule; the others use their sample; other apps (no sample) keep the mask.
    @MainActor func testOnlyTheNonLatinLanguagesHaveASample() {
        for language in ["en", "es", "nl"] {
            XCTAssertNil(AppModel.letteringSamples[language], language)
        }
    }
}
