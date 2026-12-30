import XCTest
@testable import MinikTripleShot

// Port of the Android unit test billing/PriceTextTest.kt (Android cc31da2), test by test.
// - Android reads res/values(-en)/strings_no_ads.xml; here the same strings are the synced Res/strings/he.json and
//   en.json (every no_ads_* string).
// - The store's price: Android's Google Play price for an Israeli account on a phone in Hebrew; StoreKit's
//   Product.displayPrice has the same form there (the right-to-left marks around the number and the sign).
// - The marks are written as \u{...} escapes (Scripts/audit-tripleshot.py: no raw bidi characters in Swift files).
/**
 * The store's price inside the No ads window's sentences, with Minik's direction rule: no direction marks on a
 * left-to-right screen, the store's marks kept on a right-to-left one, and the price never split from its sign.
 */
final class PriceTextTests: XCTestCase {
    private let rlm = "\u{200F}"
    private let nbsp = "\u{00A0}"
    /** What the store gives an Israeli account on a phone in Hebrew. */
    private var hebrewStoreMonthly: String { return "\(rlm)29.90 \(rlm)\u{20AA}" }
    private var hebrewStoreOnce: String { return "\(rlm)199.00 \(rlm)\u{20AA}" }

    private func strings(_ table: AResources.StringTable) -> [String: String] {
        return table.strings.filter { $0.key.hasPrefix("no_ads_") }
    }

    private let directionMarks: [Unicode.Scalar] = [
        "\u{200E}", "\u{200F}", "\u{061C}", "\u{202A}", "\u{202B}", "\u{202C}", "\u{202D}", "\u{202E}",
        "\u{2066}", "\u{2067}", "\u{2068}", "\u{2069}",
    ]

    func testAnEnglishScreenDropsTheStoresDirectionMarks() throws {
        let english = strings(AResources.english)
        let label = PriceText.label(try XCTUnwrap(english["no_ads_monthly_with_price"]), hebrewStoreMonthly, rtlScreen: false)
        XCTAssertEqual("29.90\(nbsp)\u{20AA} / month", label)
        XCTAssertFalse(label.unicodeScalars.contains { directionMarks.contains($0) })
        XCTAssertEqual("199.00\(nbsp)\u{20AA} once, yours forever",
                       PriceText.label(try XCTUnwrap(english["no_ads_once_with_price"]), hebrewStoreOnce, rtlScreen: false))
    }

    func testAnEnglishPhonesPriceStaysAsTheStoreWroteIt() {
        XCTAssertEqual("\u{20AA}29.90 / month", PriceText.label("%1$s / month", "\u{20AA}29.90", rtlScreen: false))
        XCTAssertEqual("US$2.99 / month", PriceText.label("%1$s / month", "US$2.99", rtlScreen: false))
    }

    func testAHebrewScreenKeepsTheStoresMarks() throws {
        let hebrew = strings(AResources.hebrew)
        let label = PriceText.label(try XCTUnwrap(hebrew["no_ads_monthly_with_price"]), hebrewStoreMonthly, rtlScreen: true)
        XCTAssertEqual("\(rlm)29.90\(nbsp)\(rlm)\u{20AA} לחודש", label)
        XCTAssertEqual("\(rlm)199.00\(nbsp)\(rlm)\u{20AA} בתשלום אחד, שלכם לתמיד",
                       PriceText.label(try XCTUnwrap(hebrew["no_ads_once_with_price"]), hebrewStoreOnce, rtlScreen: true))
    }

    func testThePriceNeverSplitsFromItsSign() {
        XCTAssertEqual("29.90\(nbsp)\u{20AA}", PriceText.inSentence("  29.90 \u{20AA} ", rtlScreen: false))
        XCTAssertFalse(PriceText.inSentence(hebrewStoreOnce, rtlScreen: true).contains(" "))
    }

    func testEveryNoAdsTextIsInBothLanguagesWithoutNumbers() {
        let hebrew = strings(AResources.hebrew)
        let english = strings(AResources.english)
        XCTAssertEqual(Set(hebrew.keys), Set(english.keys))
        // Android cc31da2: 44 no_ads_* strings in each language.
        XCTAssertEqual(hebrew.count, 44)
        // Prices only from the store: the texts carry a placeholder, never a price or a number (app-qa 5).
        for (key, text) in hebrew.map({ ($0.key, $0.value) }) + english.map({ ("en:" + $0.key, $0.value) }) {
            XCTAssertFalse(text.replacingOccurrences(of: "%1$s", with: "").contains { $0.isNumber }, "\(key) has a number: \(text)")
        }
        for name in ["no_ads_monthly_with_price", "no_ads_once_with_price"] {
            XCTAssertTrue((hebrew[name] ?? "").contains("%1$s"), name)
            XCTAssertTrue((english[name] ?? "").contains("%1$s"), name)
        }
    }
}
