import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/CountTextTest.kt (Android 35474fa, new in fee4748): the same cases and texts.
// - Android reads the <string>s of res/values (Hebrew) and res/values-en (English); here the same strings are the synced
//   tables AResources.hebrew / AResources.english (Res/strings/he.json and en.json). Resource names are unique across
//   the XML files, so a name is looked up in its language's table whatever file Android keeps it in.
// - `noTextPutsOneBeforeAPlural` scans every plain string of both tables (Android: of every XML file in both folders).
// - `theScreensUseTheOneTexts` reads the Swift ports of the screens (TripleShot/UI, found next to this test file through
//   #filePath, as HebrewPlayerWordingTests does); where the sources are not on disk the check is skipped.
// - Hebrew words are \u{...} escapes.

/** Owner, 2026-12-05: My progress said "1 answers". Exactly 1 has its own text, in English and in Hebrew. */
final class CountTextTests: XCTestCase {
    /** "\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4} \u{05D0}\u{05D7}\u{05EA}" ("one answer"). */
    private let oneAnswer = "\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D4} \u{05D0}\u{05D7}\u{05EA}"

    private func matches(_ pattern: String, _ text: String) -> Bool {
        let regex = try! NSRegularExpression(pattern: pattern)
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    func testOnlyExactlyOneTakesTheOneText() {
        XCTAssertEqual(CountText.Form.ONE, CountText.form(1))
        for count in [0, 2, 3, 10, 11, 20, 21, 101, 1000] {
            XCTAssertEqual(CountText.Form.OTHER, CountText.form(count), "\(count)")
        }
    }

    /** Every "_one" text sits beside its plural in both languages; English says "1 answer", Hebrew "one answer". */
    func testEveryOneTextExistsInBothLanguages() {
        let pairs: [(String, [(String, String)])] = [
            ("strings_progress.xml", [
                ("minik_swish_progress_answers_one", "minik_swish_progress_answers_format"),
                ("minik_swish_progress_correct_one", "minik_swish_progress_correct_format"),
                ("minik_swish_progress_trend_point_one", "minik_swish_progress_trend_point")
            ]),
            ("strings_live_setup.xml", [("triple_shot_live_setup_rules_one", "triple_shot_live_setup_rules")])
        ]
        let english = AResources.english.strings
        let hebrew = AResources.hebrew.strings
        for (_, keys) in pairs {
            for (one, other) in keys {
                for (language, texts) in [("en", english), ("he", hebrew)] {
                    XCTAssertNotNil(texts[one], "\(language) \(one)")
                    XCTAssertNotNil(texts[other], "\(language) \(other)")
                }
                // The one-text has no count to fill in (only the other values the plural text has, like a date).
                let englishOne = english[one] ?? ""
                XCTAssertTrue(englishOne.contains("1 "), englishOne)
                let hebrewOne = hebrew[one] ?? ""
                XCTAssertTrue(hebrewOne.contains("\u{05D0}\u{05D7}\u{05EA}") || hebrewOne.contains("\u{05D0}\u{05D7}\u{05D3}"),
                              hebrewOne)
                // Kotlin `hebrewOne.replace(Regex("%\\d\\$[sd]"), "")`.
                let withoutArguments = hebrewOne.replacingOccurrences(of: "%\\d\\$[sd]", with: "", options: .regularExpression)
                XCTAssertFalse(withoutArguments.contains("1"), hebrewOne)
            }
        }
        XCTAssertEqual("1 answer", english["minik_swish_progress_answers_one"])
        XCTAssertEqual(oneAnswer, hebrew["minik_swish_progress_answers_one"])
        XCTAssertEqual("\u{05E0}\u{05DB}\u{05D5}\u{05E0}\u{05D4} \u{05D0}\u{05D7}\u{05EA}", hebrew["minik_swish_progress_correct_one"])
    }

    /** No English text says "1 answers", "1 points", "1 topics"..., and no Hebrew text "1" before a plural noun. */
    func testNoTextPutsOneBeforeAPlural() {
        let englishPlural =
            "(^|[^0-9%])1 (answers|points|pts|topics|questions|games|seconds|minutes|players|shots|baskets|wins)\\b"
        // answers, points, topics, questions, games, seconds, minutes, players, shots, baskets, wins, correct (plural).
        let hebrewPlural = "(^|[^0-9%])1 (" + [
            "\u{05EA}\u{05E9}\u{05D5}\u{05D1}\u{05D5}\u{05EA}",
            "\u{05E0}\u{05E7}\u{05D5}\u{05D3}\u{05D5}\u{05EA}",
            "\u{05E0}\u{05D5}\u{05E9}\u{05D0}\u{05D9}\u{05DD}",
            "\u{05E9}\u{05D0}\u{05DC}\u{05D5}\u{05EA}",
            "\u{05DE}\u{05E9}\u{05D7}\u{05E7}\u{05D9}\u{05DD}",
            "\u{05E9}\u{05E0}\u{05D9}\u{05D5}\u{05EA}",
            "\u{05D3}\u{05E7}\u{05D5}\u{05EA}",
            "\u{05E9}\u{05D7}\u{05E7}\u{05E0}\u{05D9}\u{05DD}",
            "\u{05D6}\u{05E8}\u{05D9}\u{05E7}\u{05D5}\u{05EA}",
            "\u{05E1}\u{05DC}\u{05D9}\u{05DD}",
            "\u{05E0}\u{05D9}\u{05E6}\u{05D7}\u{05D5}\u{05E0}\u{05D5}\u{05EA}",
            "\u{05E0}\u{05DB}\u{05D5}\u{05E0}\u{05D5}\u{05EA}"
        ].joined(separator: "|") + ")"
        for (folder, table) in [("values", AResources.hebrew), ("values-en", AResources.english)] {
            XCTAssertTrue(table.strings.count > 100, folder)
            for (name, text) in table.strings.sorted(by: { $0.key < $1.key }) {
                XCTAssertFalse(matches(englishPlural, text) || matches(hebrewPlural, text), "\(folder)/\(name): \(text)")
            }
        }
    }

    /** The screens choose the text by [CountText] for every count a player can see as 1. */
    func testTheScreensUseTheOneTexts() throws {
        // Tests/TripleShotTests/<this file> -> the repository root -> TripleShot/UI.
        let ui = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("TripleShot/UI", isDirectory: true)
        func source(_ name: String) throws -> String {
            let url = ui.appendingPathComponent(name)
            guard FileManager.default.fileExists(atPath: url.path) else {
                throw XCTSkip("The Swift sources are not on this machine (\(url.path)).")
            }
            return try String(contentsOf: url, encoding: .utf8)
        }
        let progress = try source("TripleShotProgressFragment.swift")
        for key in ["minik_swish_progress_answers_one", "minik_swish_progress_correct_one", "minik_swish_progress_trend_point_one"] {
            XCTAssertTrue(progress.contains("R.string.\(key)"), key)
        }
        // Every answers/correct count on the screen goes through the helpers that choose.
        XCTAssertEqual(1, progress.components(separatedBy: "R.string.minik_swish_progress_answers_format").count - 1)
        XCTAssertEqual(1, progress.components(separatedBy: "R.string.minik_swish_progress_correct_format").count - 1)
        let liveSetup = try source("TripleShotLiveSetupFragment.swift")
        XCTAssertTrue(liveSetup.contains("R.string.triple_shot_live_setup_rules_one"))
        let leaderboard = try source("TripleShotLeaderboardAdapter.swift")
        XCTAssertTrue(leaderboard.contains("CountText.form(item.bestScore)") && leaderboard.contains("\"pt\""), leaderboard)
    }
}
