import XCTest
@testable import MinikPlus

/// The public leaderboard name the child types in the "New record!" dialog, as on Android
/// (LeaderboardTest.kt: publicNameIsRequiredAndAtMostFiveCharacters, enteredPublicNamePersistsAcrossRestart;
/// dialog_record_name.xml: android:maxLength="5").
final class PublicLeaderboardNameTests: XCTestCase {
    private let scope = RewardScope(ownerID: .localDefault, product: .minikPlus)
    /// "דָּנִי": three letters and three niqqud marks, six UTF-16 units.
    private let pointedDani = "\u{05D3}\u{05B8}\u{05BC}\u{05E0}\u{05B4}\u{05D9}"

    func testPublicNameIsRequiredAndAtMostFiveCharacters() {
        XCTAssertEqual(PublicLeaderboardName.maximumLength, 5)
        for name in ["", "   ", "Sixsix", " Dan", "Dan ", "Brave Otter 123"] {
            XCTAssertFalse(PublicLeaderboardName.isValid(name), name)
        }
        for name in ["D", "Dani", "ABCDE", "\u{05D3}\u{05E0}\u{05D9}", "Dan 1"] {
            XCTAssertTrue(PublicLeaderboardName.isValid(name), name)
        }
        XCTAssertEqual(PublicLeaderboardName.normalize("  Dan "), "Dan")
    }

    func testRightToLeftNamesKeepTheSameRules() {
        XCTAssertTrue(PublicLeaderboardName.isValid("\u{05E0}\u{05D5}\u{05E2}\u{05D4}"))
        XCTAssertTrue(PublicLeaderboardName.isValid("\u{0633}\u{0627}\u{0631}\u{0629}"))
        XCTAssertTrue(PublicLeaderboardName.isValid("\u{05D0}\u{05D1}\u{05D9}\u{05D2}\u{05DC}"))
        XCTAssertFalse(PublicLeaderboardName.isValid("\u{05D0}\u{05D1}\u{05D9}\u{05D2}\u{05D9}\u{05DC}"))
        // Android counts UTF-16 units, so niqqud marks count as characters too.
        XCTAssertFalse(PublicLeaderboardName.isValid(pointedDani))
        XCTAssertEqual(PublicLeaderboardName.normalize(" \u{05D3}\u{05E0}\u{05D9} "), "\u{05D3}\u{05E0}\u{05D9}")
        // A name the Top 20 would not show (a direction override or isolate, a line break) is never published.
        XCTAssertFalse(PublicLeaderboardName.isValid("Da\u{202E}ni"))
        XCTAssertFalse(PublicLeaderboardName.isValid("\u{2067}\u{05D3}\u{05E0}\u{05D9}"))
        XCTAssertFalse(PublicLeaderboardName.isValid("Da\nni"))
    }

    func testTypingStopsAtFiveCharactersWithoutCuttingALetter() {
        XCTAssertEqual(PublicLeaderboardName.limitedInput("Dani"), "Dani")
        XCTAssertEqual(PublicLeaderboardName.limitedInput("Sixsix"), "Sixsi")
        XCTAssertEqual(PublicLeaderboardName.limitedInput("Brave Otter 123"), "Brave")
        XCTAssertEqual(
            PublicLeaderboardName.limitedInput("\u{05D0}\u{05D1}\u{05D9}\u{05D2}\u{05D9}\u{05DC}"),
            "\u{05D0}\u{05D1}\u{05D9}\u{05D2}\u{05D9}"
        )
        // A letter with its niqqud, or an emoji (two UTF-16 units), is kept or dropped whole.
        XCTAssertEqual(PublicLeaderboardName.limitedInput(pointedDani), "\u{05D3}\u{05B8}\u{05BC}\u{05E0}\u{05B4}")
        XCTAssertEqual(PublicLeaderboardName.limitedInput("\u{1F600}\u{1F600}\u{1F600}"), "\u{1F600}\u{1F600}")
        XCTAssertEqual(PublicLeaderboardName.limitedInput("Ab\u{1F600}\u{1F600}"), "Ab\u{1F600}")
        for input in ["Sixsix", "Brave Otter 123", pointedDani, "\u{1F600}\u{1F600}\u{1F600}"] {
            XCTAssertLessThanOrEqual(
                PublicLeaderboardName.limitedInput(input).utf16.count,
                PublicLeaderboardName.maximumLength,
                input
            )
        }
    }

    func testSavingTrimsTheNameAndKeepsItForLaterRecords() async {
        let stateStore = NameTestStateStore()
        let service = RewardRecordSubmissionService(scope: scope, repository: nil, localStateStore: stateStore)
        _ = await service.submit(
            state: RewardState(points: 20, bestStreak: 4),
            scope: scope,
            achievedAt: Date(timeIntervalSince1970: 1_710_000_000)
        )

        let result = await service.selectPublicAliasAndRetry("  Dani ")

        XCTAssertEqual(result, .notConfigured)
        let state = await service.localState()
        XCTAssertEqual(state.selectedAlias, "Dani")
        XCTAssertEqual(state.pendingCandidate?.points, 20)
    }

    func testABlankOrTooLongNameIsNeverSaved() async {
        let stateStore = NameTestStateStore()
        let service = RewardRecordSubmissionService(scope: scope, repository: nil, localStateStore: stateStore)
        for name in ["", "   ", "Sixsix", "Brave Otter 27"] {
            let result = await service.selectPublicAliasAndRetry(name)
            XCTAssertEqual(result, .publicAliasRequired, name)
        }
        let state = await service.localState()
        XCTAssertNil(state.selectedAlias)
    }

    func testTheNamePersistsAcrossRestartAndABrokenOneCountsAsNone() async throws {
        let suiteName = "PublicLeaderboardNameTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = UserDefaultsPublicLeaderboardStateStore(scope: scope, userDefaults: defaults)
        try await store.saveState(PublicLeaderboardLocalState(selectedAlias: "Dani"))

        let reopened = UserDefaultsPublicLeaderboardStateStore(scope: scope, userDefaults: defaults)
        let savedName = await reopened.selectedPublicAlias()
        XCTAssertEqual(savedName, "Dani")

        // As Android's LeaderboardState.read: a saved name that breaks the rules is no name.
        try await store.saveState(PublicLeaderboardLocalState(selectedAlias: "Brave Otter 27"))
        let brokenName = await reopened.selectedPublicAlias()
        XCTAssertNil(brokenName)
    }

    /// An earlier version saved a generated alias (an object) under "selectedAlias". It is not read, so the
    /// child types a public name with the next record that reaches the Top 20; the parent's opt-out and the
    /// waiting best are kept.
    func testAnEarlierGeneratedAliasIsNotReadButTheParentsChoiceAndTheWaitingBestStay() async throws {
        let suiteName = "PublicLeaderboardNameTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let candidate = RewardRecordCandidate(
            scope: scope,
            points: 31,
            bestStreak: 5,
            achievedAt: Date(timeIntervalSince1970: 1_710_000_000)
        )
        let current = PublicLeaderboardLocalState(participationEnabled: false, pendingCandidate: candidate)
        var state = try XCTUnwrap(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(current)) as? [String: Any]
        )
        XCTAssertNil(state["selectedAlias"])
        state["selectedAlias"] = ["adjective": "Bright", "noun": "Otter", "number": 27, "avatar": "star"] as [String: Any]
        let envelope: [String: Any] = ["schemaVersion": 1, "state": state]
        defaults.set(
            try JSONSerialization.data(withJSONObject: envelope),
            forKey: "minik.public-leaderboard.v1.\(scope.product.rawValue).\(scope.ownerID.rawValue)"
        )

        let loaded = await UserDefaultsPublicLeaderboardStateStore(scope: scope, userDefaults: defaults).loadState()

        XCTAssertNil(loaded.selectedAlias)
        XCTAssertFalse(loaded.participationEnabled)
        XCTAssertEqual(loaded.pendingCandidate?.points, 31)
        XCTAssertEqual(loaded.pendingCandidate?.bestStreak, 5)
    }

    func testTheQAScenesSampleNamesKeepTheRules() {
        for locale in InterfaceLocaleID.allCases {
            for scene in PublicLeaderboardNameQAScene.allCases {
                let draft = scene.draft(for: locale)
                XCTAssertTrue(draft.isEmpty || PublicLeaderboardName.isValid(draft), "\(scene) \(locale.rawValue)")
            }
            XCTAssertTrue(PublicLeaderboardName.isValid(PublicLeaderboardNameQAScene.sampleName(for: locale)))
        }
        XCTAssertEqual(PublicLeaderboardNameQAScene.full.draft(for: .english).utf16.count, PublicLeaderboardName.maximumLength)
    }

    /// Android's texts (records_name_*, leaderboard_*) in every language of both catalogs; Minik Plus
    /// English's catalog has no Hebrew in them.
    func testTheNameTextsAreTranslatedAndTheEnglishOnlyCatalogHasNoHebrew() throws {
        let keys = [
            "New record!",
            "Great job! You reached a new place on the leaderboard. Enter a public name to save the record.",
            "Public name",
            "Save record",
            "Enter a name to save the record.",
            "Public name: %@",
            "No public name yet",
            "Share best records",
            "Only the public name and best records are shared. The child’s profile name stays in this app.",
            "Only an opaque participant identifier, public name, score or streak, product identifier, and timestamp are sent."
        ]
        let all = try catalogStrings(variant: "All")
        let englishOnly = try catalogStrings(variant: "EnglishOnly")
        for key in keys {
            let full = try localizations(all, key)
            XCTAssertEqual(Set(full.keys), Set(InterfaceLocaleID.allCases.map(\.rawValue)), key)
            let english = try value(full, "en", key)
            XCTAssertEqual(english, key)
            for (language, _) in full where language != "en" {
                let text = try value(full, language, key)
                XCTAssertFalse(text.isEmpty, "\(language): \(key)")
                XCTAssertNotEqual(text, english, "\(language): \(key)")
            }
            let reduced = try localizations(englishOnly, key)
            XCTAssertNil(reduced["he"], key)
            XCTAssertEqual(Set(reduced.keys), Set(InterfaceLocaleID.allCases.map(\.rawValue)).subtracting(["he"]), key)
            let entry = try XCTUnwrap(englishOnly[key] as? [String: Any], key)
            let text = String(data: try JSONSerialization.data(withJSONObject: entry), encoding: .utf8) ?? ""
            XCTAssertFalse(text.unicodeScalars.contains { (0x0590...0x05FF).contains($0.value) }, key)
        }
        // The texts of the generated aliases are gone from both catalogs.
        for key in ["Choose a fun public alias for the online leaderboard.", "Show different aliases", "Public alias"] {
            XCTAssertNil(all[key], key)
            XCTAssertNil(englishOnly[key], key)
        }
    }

    private func localizations(_ strings: [String: Any], _ key: String) throws -> [String: Any] {
        try XCTUnwrap((strings[key] as? [String: Any])?["localizations"] as? [String: Any], key)
    }

    private func value(_ localizations: [String: Any], _ language: String, _ key: String) throws -> String {
        let unit = (localizations[language] as? [String: Any])?["stringUnit"] as? [String: Any]
        return try XCTUnwrap(unit?["value"] as? String, "\(language): \(key)")
    }

    private func catalogStrings(variant: String, file: StaticString = #filePath) throws -> [String: Any] {
        let repoRoot = URL(fileURLWithPath: "\(file)")
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = repoRoot
            .appendingPathComponent("Resources")
            .appendingPathComponent("Localization")
            .appendingPathComponent(variant)
            .appendingPathComponent("Localizable.xcstrings")
        let data = try Data(contentsOf: url)
        let catalog = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(catalog["strings"] as? [String: Any])
    }
}

private actor NameTestStateStore: PublicLeaderboardStateStoring {
    private var state = PublicLeaderboardLocalState()

    func loadState() async -> PublicLeaderboardLocalState { state }
    func saveState(_ state: PublicLeaderboardLocalState) async throws { self.state = state }
    func selectedPublicAlias() async -> String? { state.selectedAlias }
    func isLeaderboardParticipationEnabled() async -> Bool { state.participationEnabled }
}
