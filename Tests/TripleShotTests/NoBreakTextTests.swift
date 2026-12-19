import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/NoBreakTextTest.kt (Android 35474fa, new in d1323d4): the same cases and texts.
// - Android reads the strings' raw XML text (strings_live_setup.xml, strings_characters.xml) and splits the stats line
//   at "  \u{2022}  "; here the strings are the synced tables AResources.hebrew / AResources.english, which hold what
//   Android's getString returns: aapt collapses the XML's runs of ordinary spaces, so the items are split at the
//   " \u{2022} " the screen really shows. The XML's U+00A0 between a label and its number is kept, as in the app.
// - `String.format` is AFormat.format; `HeightFormat.format(heightM, language, country)` the Swift port.
// - The screen check reads the Swift port of ui/TripleShotLiveSetupFragment.kt (found through #filePath, skipped where
//   the sources are not on disk). The non-breaking space, the isolate marks, the Hebrew words and the prime and double
//   prime of a height in feet are \u{...} escapes.

/**
 * Create Live room's stats line wraps only between its items (2026-12-05: "\u{2026} \u{2022} Speed" / "62"), in both
 * languages. A line breaks at an ordinary space, so no item may contain one.
 */
final class NoBreakTextTests: XCTestCase {
    private let nbsp = "\u{00A0}"

    private func string(_ table: AResources.StringTable, _ name: String) -> String {
        return table.strings[name] ?? ""
    }

    /** The stats line as the screen builds it (TripleShotLiveSetupFragment.renderSelectedCharacterInfo). */
    private func statsLine(_ table: AResources.StringTable, _ language: String, _ country: String, _ name: String,
                           _ heightM: Float) -> String {
        let height = AFormat.format(
            ALocale.US, string(table, "minik_swish_character_height_value"),
            [HeightFormat.format(heightM: heightM, language: language, country: country)]
        )
        return AFormat.format(
            ALocale.US, string(table, "triple_shot_live_setup_character_stats"),
            [PlayerNameText.isolate(NoBreakText.keepTogether(name)), 92, 72, 58, 62, NoBreakText.keepTogether(height)]
        )
    }

    func testSpacesBecomeNonBreaking() {
        XCTAssertEqual("Coach\(nbsp)67", NoBreakText.keepTogether("Coach 67"))
        // "Height 1.65 m" in Hebrew.
        XCTAssertEqual(
            "\u{05D2}\u{05D5}\u{05D1}\u{05D4}\(nbsp)1.65\(nbsp)\u{05DE}\u{05F3}",
            NoBreakText.keepTogether("\u{05D2}\u{05D5}\u{05D1}\u{05D4} 1.65 \u{05DE}\u{05F3}")
        )
        XCTAssertEqual("Dunkicorn", NoBreakText.keepTogether("Dunkicorn"))
    }

    func testTheStatsLineWrapsOnlyBetweenItems() {
        let cases: [(String, AResources.StringTable, String, String)] = [
            ("values-en", AResources.english, "en", "US"), ("values", AResources.hebrew, "he", "IL")
        ]
        for (folder, table, language, country) in cases {
            let line = statsLine(table, language, country, "Coach 67", 1.65)
            let items = line.components(separatedBy: " \u{2022} ")
            XCTAssertEqual(6, items.count, line)
            for item in items {
                XCTAssertFalse(item.contains(" "), "'\(item)' in \(folder) can break inside")
            }
            XCTAssertTrue(line.hasSuffix("62"), line)
        }
        XCTAssertTrue(statsLine(AResources.english, "en", "US", "Dunkicorn", 1.65).hasSuffix("Speed\(nbsp)62"))
        // "Speed 62" in Hebrew.
        XCTAssertTrue(statsLine(AResources.hebrew, "he", "IL", "Dunkicorn", 1.65)
            .hasSuffix("\u{05DE}\u{05D4}\u{05D9}\u{05E8}\u{05D5}\u{05EA}\(nbsp)62"))
    }

    func testTheScreenKeepsTheNameAndHeightTogether() throws {
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("TripleShot/UI/TripleShotLiveSetupFragment.swift")
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw XCTSkip("The Swift sources are not on this machine (\(url.path)).")
        }
        let source = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(source.contains("PlayerNameText.isolate(name: NoBreakText.keepTogether(text: profile.displayName))"))
        XCTAssertTrue(source.contains("NoBreakText.keepTogether(text: CharacterHeightText.label("))
    }
}
