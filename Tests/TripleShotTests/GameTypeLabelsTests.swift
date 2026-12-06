import Foundation
import XCTest
@testable import MinikTripleShot

// Port of the Android unit test GameTypeLabelsTest.kt (Android 2ba5512, app/src/test/.../ui): My progress names the
// game of every saved answer in the screen's language (owner, 2026-12-02). The Kotlin test reads
// res/values(-en)/strings_progress.xml and the fragment's source text; here the synced string tables are read and the
// fragment's `gameTypeLabel` is called for every GameType in both languages.

final class GameTypeLabelsTests: XCTestCase {
    private static let PREFIX = "minik_swish_progress_game_"
    private var savedLanguageOverride: String?

    override func setUp() {
        super.setUp()
        savedLanguageOverride = AResources.languageOverride
    }

    override func tearDown() {
        AResources.languageOverride = savedLanguageOverride
        super.tearDown()
    }

    private func labels(_ table: AResources.StringTable) -> [String: String] {
        return table.strings.filter { $0.key.hasPrefix(GameTypeLabelsTests.PREFIX) }
    }

    func testEveryGameTypeHasAHebrewAndAnEnglishLabel() {
        let hebrew = labels(AResources.hebrew)
        let english = labels(AResources.english)
        let keys = Set(GameType.allCases.map { GameTypeLabelsTests.PREFIX + $0.name.lowercased() })
        XCTAssertEqual(keys, Set(hebrew.keys))
        XCTAssertEqual(keys, Set(english.keys))
        XCTAssertEqual("חיובים", hebrew["minik_swish_progress_game_horse"])
        // Hebrew labels have no Latin letters ("TEAM MATCH" and "HORSE" showed in the Hebrew history).
        for (key, label) in hebrew {
            XCTAssertFalse(label.unicodeScalars.contains { ("A"..."Z").contains($0) || ("a"..."z").contains($0) }, key)
        }
    }

    func testTheProgressScreenUsesALabelForEveryGameType() {
        let fragment = TripleShotProgressFragment()
        fragment.mHost = AActivity()
        for language in ["he", "en"] {
            AResources.languageOverride = language
            for type in GameType.allCases {
                XCTAssertEqual(
                    fragment.gameTypeLabel(saved: type.name),
                    AResources.text(GameTypeLabelsTests.PREFIX + type.name.lowercased(), language: language),
                    "\(language) \(type.name)"
                )
            }
            // A saved name this version does not know is shown as saved (the saved GameType name, `_` as spaces).
            XCTAssertEqual(fragment.gameTypeLabel(saved: "FUTURE_GAME_TYPE"), "FUTURE GAME TYPE")
        }
    }
}
