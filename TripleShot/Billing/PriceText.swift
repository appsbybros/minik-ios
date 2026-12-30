import Foundation

// Port of billing/PriceText.kt (Android cc31da2), statement by statement.
//
// An App Store price inside one of the No ads window's sentences ("199.00 ₪ once, yours forever"), with Minik's
// direction rule. StoreKit formats the price (Product.displayPrice) for the App Store's storefront; on a device in
// Hebrew it may hold right-to-left marks ("\u{200F}199.00 \u{200F}₪"). Inside an English sentence those marks made
// Minik's whole button read right to left ("once, yours ₪ 64.00 forever", the owner's backwards.jpeg, 29 Dec 2026). A
// left-to-right screen therefore drops every direction mark from the price; a right-to-left screen (Hebrew) keeps the
// price as the store gave it. The price and its sign never split over two lines (non-breaking spaces: no lone "₪").
// Minik Plus does the same (MinikPlusPaywallView.priceInSentence).
enum PriceText {
    /** LRM, RLM, the Arabic letter mark, the embeddings and overrides, and the isolates. */
    static func isDirectionMark(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x200E, 0x200F, 0x061C, 0x202A...0x202E, 0x2066...0x2069: return true
        default: return false
        }
    }

    static func inSentence(_ formattedPrice: String, rtlScreen: Bool) -> String {
        var kept = String.UnicodeScalarView()
        for scalar in formattedPrice.unicodeScalars where rtlScreen || !isDirectionMark(scalar) { kept.append(scalar) }
        return String(kept).ktrim().replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    /** [template] ("%1$s / month") with the price placed by [inSentence]. */
    static func label(_ template: String, _ formattedPrice: String, rtlScreen: Bool) -> String {
        return AFormat.format(template, inSentence(formattedPrice, rtlScreen: rtlScreen))
    }
}
