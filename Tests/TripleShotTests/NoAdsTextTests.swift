import XCTest
@testable import MinikTripleShot

/// iOS only: the No ads texts that name the store (NoAdsText). Android's name Google Play, a Google account or the Play
/// Store; on iOS each one is in Hebrew and English and names the App Store, the Apple Account or the device's Settings
/// (App Review 2.3.10), and the monthly plan's line says what Apple 3.1.2 asks for.
final class NoAdsTextTests: XCTestCase {
    private let googleWords = ["Google", "Play", "\u{05D2}\u{05D5}\u{05D2}\u{05DC}"]  // ... and Hebrew "gugl"

    func testEverySyncedTextThatNamesGoogleHasIosWords() {
        for table in [AResources.hebrew, AResources.english] {
            for (key, text) in table.strings where key.hasPrefix("no_ads_") {
                if googleWords.contains(where: { text.contains($0) }) {
                    XCTAssertNotNil(NoAdsText.overrides[key], "\(table.language) \(key) names Google but has no iOS words: \(text)")
                }
            }
        }
    }

    func testTheIosWordsAreInBothLanguagesAndNameApple() {
        XCTAssertEqual(NoAdsText.overrides.count, 11)
        for (key, words) in NoAdsText.overrides {
            XCTAssertNotNil(AResources.english.strings[key], "\(key) is not an Android string")
            for text in [words.en, words.he] {
                XCTAssertFalse(text.kotlinIsBlank, key)
                XCTAssertFalse(googleWords.contains { text.contains($0) }, "\(key) still names Google: \(text)")
            }
            XCTAssertTrue(words.he.unicodeScalars.contains { (0x05D0...0x05EA).contains($0.value) }, "\(key): no Hebrew")
            XCTAssertFalse(words.en.unicodeScalars.contains { (0x05D0...0x05EA).contains($0.value) }, "\(key): Hebrew in English")
        }
        for words in [NoAdsText.termsOfUse, NoAdsText.privacyPolicy] {
            XCTAssertFalse(words.en.kotlinIsBlank)
            XCTAssertFalse(words.he.kotlinIsBlank)
        }
    }

    func testNoNumbersExceptApplesTwentyFourHours() {
        // Prices only from the App Store (app-qa 5); the renewal rule's 24 hours is Apple's own wording (3.1.2).
        for (key, words) in NoAdsText.overrides {
            for text in [words.en, words.he] {
                let rest = key == R.string.no_ads_monthly_terms ? text.replacingOccurrences(of: "24", with: "") : text
                XCTAssertFalse(rest.contains { $0.isNumber }, "\(key) has a number: \(text)")
            }
        }
    }

    func testTheMonthlyPlanSaysWhatAppleAsks() throws {
        let terms = try XCTUnwrap(NoAdsText.overrides[R.string.no_ads_monthly_terms])
        for needed in ["Monthly plan", "renews automatically", "Apple Account", "Settings", "24 hours"] {
            XCTAssertTrue(terms.en.contains(needed), needed)
        }
        for needed in ["\u{05DE}\u{05E0}\u{05D5}\u{05D9} \u{05D7}\u{05D5}\u{05D3}\u{05E9}\u{05D9}", "Apple", "24"] {
            XCTAssertTrue(terms.he.contains(needed), needed)
        }
        XCTAssertEqual(TripleShotStoreConfig.TERMS_OF_USE_URL, "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
        XCTAssertTrue((AResources.english.strings["minik_swish_privacy_policy_url_ios"] ?? "").hasPrefix("https://"))
    }

    func testTheIosPrivacyTextNamesTheAppStore() throws {
        for table in [AResources.english, AResources.hebrew] {
            let android = try XCTUnwrap(table.strings["minik_swish_info_privacy_body"])
            let ios = NoAdsText.iosPrivacyBody(android)
            XCTAssertNotEqual(ios, android, "\(table.language): the payment sentence was not found")
            XCTAssertFalse(ios.contains("Google Play"), "\(table.language): \(ios)")
            XCTAssertTrue(ios.contains("App Store"), table.language)
            XCTAssertEqual(ios.components(separatedBy: "\n\n").count, android.components(separatedBy: "\n\n").count)
        }
    }
}
