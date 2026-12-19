import XCTest
@testable import MinikPlus

/// What the hub gets from Clap the Syllables: the saved progress (per learning language), the attempts and their
/// rewards, the menu card's parts, the QA scenes and the strings.
final class SyllablesHubTests: XCTestCase {
    func testProgressAndRecentPicturesAreSavedPerLearningLanguage() throws {
        let suiteName = "SyllablesHubTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let hebrew = SyllablesUserDefaultsStore(language: .hebrew, defaults: defaults)
        let english = SyllablesUserDefaultsStore(language: .english, defaults: defaults)

        XCTAssertEqual(hebrew.loadProgress(), SyllablesProgress())
        XCTAssertEqual(hebrew.loadRecent(), [])
        hebrew.saveProgress(SyllablesProgress(level: 3, stars: 1, finished: true))
        hebrew.saveRecent(["dog", "balloon"])
        XCTAssertEqual(defaults.string(forKey: "minik.syllables.progress.v1.he"), "3,1,1")
        XCTAssertEqual(defaults.string(forKey: "minik.syllables.recent.v1.he"), "dog,balloon")
        XCTAssertEqual(hebrew.loadProgress(), SyllablesProgress(level: 3, stars: 1, finished: true))
        XCTAssertEqual(hebrew.loadRecent(), ["dog", "balloon"])
        // English has its own level (Android a9a3f88).
        XCTAssertEqual(english.loadProgress(), SyllablesProgress())
        english.saveProgress(SyllablesProgress(level: 2, stars: 4))
        XCTAssertEqual(defaults.string(forKey: "minik.syllables.progress.v1.en"), "2,4,0")
        XCTAssertEqual(hebrew.loadProgress().level, 3)

        XCTAssertEqual(SyllablesStoredKeys.parseRecent(nil), [])
        XCTAssertEqual(SyllablesStoredKeys.parseRecent(""), [])
        XCTAssertEqual(SyllablesStoredKeys.parseRecent("a,, ,b"), ["a", "b"])
        XCTAssertEqual(
            Set(SyllablesStoredKeys.learnerKeys.map(\.name)),
            [
                "minik.syllables.progress.v1.he", "minik.syllables.progress.v1.en",
                "minik.syllables.recent.v1.he", "minik.syllables.recent.v1.en"
            ]
        )
    }

    /// Each child has its own level: ChildProfileStore swaps these keys with the learner (the hub's wiring adds them
    /// to ChildProfileStoredKey.learnerKeys).
    func testTheKeysBelongToTheChild() {
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let keys = Set(ChildProfileStoredKey.learnerKeys(for: product))
            XCTAssertTrue(keys.isSuperset(of: SyllablesStoredKeys.learnerKeys), "\(product)")
        }
    }

    func testAnswersAreGradedAttemptsAndRewards() throws {
        let word = try XCTUnwrap(SyllablesWords.hebrew.first { $0.picture == "dog" })
        let right = SyllablesAttempt(word: word, chosen: 2, isCorrect: true, attemptIndex: 2, level: 1, guided: true)
        let wrong = SyllablesAttempt(word: word, chosen: 3, isCorrect: false, attemptIndex: 1, level: 1, guided: true)

        let data = try XCTUnwrap(SyllablesProgressReporting.attemptData(for: right))
        XCTAssertEqual(data.itemID, ActivityItemID(rawValue: "syllables.he.dog"))
        XCTAssertEqual(data.result, .correct)
        XCTAssertEqual(data.attemptIndex, 2)
        XCTAssertEqual(data.activityFamily, .multipleChoice)
        XCTAssertEqual(data.skillID, SyllablesProgressReporting.skillID)
        XCTAssertNil(data.languageContentItemID)

        let policy = RewardPolicy.androidSyllablesReference
        XCTAssertEqual(policy.rules[.correctAnswer], RewardRule(pointsDelta: 1, streakEffect: .increment))
        XCTAssertEqual(policy.rules[.incorrectAnswer], RewardRule(pointsDelta: 0, streakEffect: .reset))

        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let correctEvent = try XCTUnwrap(
                SyllablesProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(correctEvent.context.activityID, ProgressActivityID(rawValue: "language.syllables"))
            XCTAssertEqual(SyllablesRewardMapper.rewardEvent(for: correctEvent)?.reason, .correctAnswer)
            // No other mapper counts it a second time.
            XCTAssertNil(LanguageChoiceRewardMapper.rewardEvent(for: correctEvent))
            XCTAssertNil(LetterBridgeRewardMapper.rewardEvent(for: correctEvent))
            let wrongEvent = try XCTUnwrap(
                SyllablesProgressReporting.activityEvent(for: wrong, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(SyllablesRewardMapper.rewardEvent(for: wrongEvent)?.reason, .incorrectAnswer)
        }
        for product in [ProductVariant.minikMath, .minikPingPong] {
            let event = try XCTUnwrap(
                SyllablesProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertNil(SyllablesRewardMapper.rewardEvent(for: event))
        }
    }

    func testMenuCardParts() {
        XCTAssertEqual(SyllablesCardArt.parts(hebrew: true).parts, ["נָה", "נָ", "בָּ"])
        XCTAssertEqual(SyllablesCardArt.parts(hebrew: true).lit, 2)
        XCTAssertEqual(SyllablesCardArt.parts(hebrew: false).parts, ["ba", "na", "na"])
        XCTAssertEqual(SyllablesCardArt.parts(hebrew: false).lit, 0)
        XCTAssertEqual(SyllablesLanguage(learnedLanguage: .hebrew), .hebrew)
        XCTAssertEqual(SyllablesLanguage(learnedLanguage: .english), .english)
    }

    func testQAScenesParse() {
        XCTAssertEqual(
            SyllablesQAScene.parse("wrong.he.l3"),
            SyllablesQAScene(state: .wrong, language: .hebrew, level: 3, mix: false)
        )
        XCTAssertEqual(
            SyllablesQAScene.parse("start"),
            SyllablesQAScene(state: .start, language: nil, level: nil, mix: false)
        )
        XCTAssertEqual(
            SyllablesQAScene.parse("right.en.mix"),
            SyllablesQAScene(state: .right, language: .english, level: nil, mix: true)
        )
        XCTAssertEqual(SyllablesQAScene.parse("levelup.en.l9")?.level, nil)
        XCTAssertNil(SyllablesQAScene.parse("video"))
        XCTAssertNil(SyllablesQAScene.parse(nil))
        XCTAssertEqual(SyllablesQAScene.parse("levelup")?.progress.level, 2)
        XCTAssertEqual(SyllablesQAScene.parse("finished")?.progress.maxCount, 4)
        XCTAssertEqual(SyllablesQAScene.parse("full")?.progress, SyllablesProgress(level: 3, stars: 5, finished: true))
        XCTAssertEqual(SyllablesQAScene.parse("clap.he")?.progress.guided, true)
        // The run check passes scene ids through this pattern.
        let pattern = try? NSRegularExpression(pattern: "^[A-Za-z0-9.+@\\ _-]*$")
        for state in SyllablesQAScene.State.allCases {
            let id = "\(SyllablesQAScene.prefix).\(state.rawValue).he.l2"
            XCTAssertNotNil(pattern?.firstMatch(in: id, range: NSRange(id.startIndex..., in: id)), id)
        }
    }

    func testStringsAreInBothCatalogs() throws {
        let keys = [
            "plusMenu.title.syllables",
            "syllables.instruction.guided",
            "syllables.instruction.alone",
            "syllables.answer %lld",
            "syllables.stars %lld",
            "syllables.finished",
            "Hear the instructions",
            "Awesome! You're moving up to level %lld!",
            "Close",
            "Level up!"
        ]
        let all = try catalogStrings(variant: "All")
        let englishOnly = try catalogStrings(variant: "EnglishOnly")
        for key in keys {
            let allLocales = try XCTUnwrap(localizations(all[key]), key)
            let englishOnlyLocales = try XCTUnwrap(localizations(englishOnly[key]), key)
            XCTAssertTrue(allLocales.isSuperset(of: ["en", "he", "ar", "ru"]), key)
            XCTAssertFalse(englishOnlyLocales.contains("he"), key)
            XCTAssertEqual(allLocales.subtracting(["he"]), englishOnlyLocales, key)
        }
    }

    private func localizations(_ entry: Any?) -> Set<String>? {
        guard let entry = entry as? [String: Any],
              let localizations = entry["localizations"] as? [String: Any] else {
            return nil
        }
        return Set(localizations.keys)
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
