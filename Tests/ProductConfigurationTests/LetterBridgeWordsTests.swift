import UIKit
import XCTest
@testable import MinikPlus

/// Android BridgeWordsTest: the Letter Bridge words against the iOS word catalogue and its pictures.
final class LetterBridgeWordsTests: XCTestCase {
    private let hebrew = LetterBridgeWords.all(for: .hebrew)
    private let english = LetterBridgeWords.all(for: .english)

    func testEveryWordWithAnIOSPictureIsPlayedAndTheOthersAreListed() {
        for word in hebrew + english {
            let missing = LetterBridgeWords.picturesMissingOnIOS.contains(word.picture)
            XCTAssertEqual(LetterBridgeWords.hasIOSPicture(word.picture), !missing, "\(word.text) / \(word.picture)")
            if !missing {
                XCTAssertNotNil(UIImage(named: word.picture), "No picture \(word.picture) for \(word.text)")
            }
        }
        for language in LetterBridgeLanguage.allCases {
            let playable = LetterBridgeWords.playable(for: language)
            XCTAssertTrue(playable.allSatisfy { !LetterBridgeWords.picturesMissingOnIOS.contains($0.picture) })
            XCTAssertEqual(
                playable.count + LetterBridgeWords.all(for: language)
                    .filter { LetterBridgeWords.picturesMissingOnIOS.contains($0.picture) }.count,
                LetterBridgeWords.all(for: language).count
            )
        }
        XCTAssertEqual(LetterBridgeWords.playable(for: .hebrew).count, 72)
        XCTAssertEqual(LetterBridgeWords.playable(for: .english).count, 46)
    }

    func testEveryHebrewWordIsTheCatalogueWordOfItsPicture() {
        let items = LanguageWordCatalog.allItems
        for word in LetterBridgeWords.playable(for: .hebrew) {
            XCTAssertTrue(
                items.contains { $0.imageAssetReference?.rawValue == word.picture && $0.hebrewText == word.text },
                "\(word.text) / \(word.picture) is not a catalogue word"
            )
        }
    }

    func testEveryEnglishWordIsInTheCatalogue() {
        let items = LanguageWordCatalog.allItems
        for word in LetterBridgeWords.playable(for: .english) {
            XCTAssertTrue(
                items.contains { $0.imageAssetReference?.rawValue == word.picture && $0.englishText == word.text },
                "\(word.text) is not a catalogue word"
            )
            XCTAssertEqual(LetterBridgeRules.pictureName(word.text), word.picture)
        }
    }

    func testNoRepeatedWordsOrPictures() {
        for list in [hebrew, english] {
            XCTAssertEqual(Set(list.map(\.text)).count, list.count)
            XCTAssertEqual(Set(list.map(\.picture)).count, list.count)
        }
    }

    func testHebrewLastLettersKeepTheirFinalForms() throws {
        let expected = [
            "בלון": "ן", "שום": "ם", "תוף": "ף", "עץ": "ץ", "מלך": "ך", "כלב": "ב",
            "רכבת": "ת", "קיווי": "י", "אופניים": "ם", "תפוח": "ח"
        ]
        for (text, letter) in expected {
            let word = try XCTUnwrap(hebrew.first { $0.text == text }, text)
            XCTAssertEqual(word.lastLetter, letter, text)
        }
        // A word never ends in the middle form of a letter that has a final form (a spelling error).
        for word in hebrew {
            XCTAssertFalse(["מ", "נ", "פ", "צ", "כ"].contains(word.lastLetter), word.text)
            // Silent or vowel letters (א ה ע ו) are never the answer; only קיווי ends in a vowel (י), from level 4.
            XCTAssertFalse(["א", "ה", "ע", "ו"].contains(word.lastLetter), word.text)
        }
        XCTAssertEqual(hebrew.filter(\.isVowelEnding).map(\.text), ["קיווי"])
        // Final forms are the level 4 letters.
        XCTAssertEqual(Set(hebrew.filter(\.isFocus).map(\.lastLetter)), ["ם", "ן", "ף", "ץ", "ך"])
        XCTAssertEqual(Set(LetterBridgeWords.playable(for: .hebrew).filter(\.isFocus).map(\.lastLetter)), ["ם", "ן", "ף", "ץ", "ך"])
    }

    func testEnglishEndingsAreClearlyHeard() {
        let clusters = [
            "ck", "sh", "ng", "th", "ch", "nk", "nd", "mp", "lk", "rk", "rd", "rt", "st", "ft", "lt",
            "nt", "ss", "ll", "ff", "gh", "ph", "wn"
        ]
        for word in english {
            let text = word.text.lowercased()
            XCTAssertFalse(text.hasSuffix("e"), "Silent e: \(word.text)")
            XCTAssertFalse(clusters.contains { text.hasSuffix($0) }, "Cluster ending: \(word.text)")
            XCTAssertEqual(word.lastLetter, word.lastLetter.lowercased(), word.text)
            XCTAssertEqual(word.lastLetter.count, 1, word.text)
        }
        // The first levels have consonant endings only (no r, no -y/-ow/vowel endings).
        for word in english where !word.isFocus {
            XCTAssertFalse(["a", "e", "i", "o", "u", "y", "w", "r"].contains(word.lastLetter), word.text)
        }
        XCTAssertEqual(Set(english.filter(\.isVowelEnding).map(\.lastLetter)), ["y", "w", "i", "o", "a"])
    }

    func testEveryLevelCanBeBuiltManyTimesInBothLanguages() {
        for (index, language) in LetterBridgeLanguage.allCases.enumerated() {
            for words in [LetterBridgeWords.playable(for: language), LetterBridgeWords.all(for: language)] {
                for level in LetterBridgeRules.minLevel ... LetterBridgeRules.maxLevel {
                    var recent: [String] = []
                    var generator = LetterBridgeRandom(seed: UInt64(level * 31 + index))
                    for _ in 0 ..< 300 {
                        guard let round = LetterBridgeRules.pickRound(
                            words: words,
                            level: level,
                            recent: recent,
                            using: &generator
                        ) else {
                            XCTFail("\(language) level \(level): no bridge")
                            break
                        }
                        recent = LetterBridgeRules.rememberRecent(recent, round: round)
                        XCTAssertEqual(round.pictures.count, LetterBridgeRules.level(level).pictures)
                    }
                }
            }
        }
    }

    func testEveryPlayableWordHasItsRecordedHebrewClip() {
        for word in LetterBridgeWords.playable(for: .hebrew) {
            XCTAssertNotNil(HebrewRecordedSpeech.clipURLs(for: word.text, languageTag: "he-IL"), word.text)
        }
    }
}

/// What the hub gets from Letter Bridge: the saved progress, the attempts and their rewards, the menu card's
/// letters, the QA scenes and the strings.
final class LetterBridgeHubTests: XCTestCase {
    func testProgressAndRecentPicturesAreSavedPerKey() throws {
        let suiteName = "LetterBridgeHubTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = LetterBridgeUserDefaultsStore(defaults: defaults)

        XCTAssertEqual(store.loadProgress(), LetterBridgeProgress())
        XCTAssertEqual(store.loadRecent(), [])
        store.saveProgress(LetterBridgeProgress(level: 3, stars: 1, hardInRow: 0))
        store.saveRecent(["dog", "balloon"])
        XCTAssertEqual(defaults.string(forKey: LetterBridgeStoredKeys.progress), "3,1,0")
        XCTAssertEqual(defaults.string(forKey: LetterBridgeStoredKeys.recent), "dog,balloon")
        XCTAssertEqual(store.loadProgress(), LetterBridgeProgress(level: 3, stars: 1, hardInRow: 0))
        XCTAssertEqual(store.loadRecent(), ["dog", "balloon"])

        XCTAssertEqual(LetterBridgeStoredKeys.parseRecent(nil), [])
        XCTAssertEqual(LetterBridgeStoredKeys.parseRecent(""), [])
        XCTAssertEqual(LetterBridgeStoredKeys.parseRecent("a,, ,b"), ["a", "b"])
        XCTAssertEqual(
            Set(LetterBridgeStoredKeys.learnerKeys.map(\.name)),
            [LetterBridgeStoredKeys.progress, LetterBridgeStoredKeys.recent]
        )
        // Each child has its own bridge level: ChildProfileStore swaps these keys with the learner.
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let keys = Set(ChildProfileStoredKey.learnerKeys(for: product))
            XCTAssertTrue(keys.isSuperset(of: LetterBridgeStoredKeys.learnerKeys), "\(product)")
        }
    }

    func testDropsAreGradedAttemptsAndRewards() throws {
        let word = LetterBridgeWord(text: "כלב", picture: "dog", language: .hebrew)
        let right = LetterBridgeAttempt(word: word, letter: "ב", isCorrect: true, attemptIndex: 1, level: 1)
        let wrong = LetterBridgeAttempt(word: word, letter: "ת", isCorrect: false, attemptIndex: 2, level: 1)

        let data = try XCTUnwrap(LetterBridgeProgressReporting.attemptData(for: right))
        XCTAssertEqual(data.itemID, ActivityItemID(rawValue: "letterBridge.he.dog"))
        XCTAssertEqual(data.result, .correct)
        XCTAssertEqual(data.activityFamily, .pairs)
        XCTAssertEqual(data.skillID, LetterBridgeProgressReporting.skillID)

        let policy = RewardPolicy.androidLetterBridgeReference
        XCTAssertEqual(policy.rules[.correctAnswer], RewardRule(pointsDelta: 1, streakEffect: .increment))
        XCTAssertEqual(policy.rules[.incorrectAnswer], RewardRule(pointsDelta: 0, streakEffect: .reset))

        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let correctEvent = try XCTUnwrap(
                LetterBridgeProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(correctEvent.context.activityID, ProgressActivityID(rawValue: "language.letterBridge"))
            XCTAssertEqual(LetterBridgeRewardMapper.rewardEvent(for: correctEvent)?.reason, .correctAnswer)
            let wrongEvent = try XCTUnwrap(
                LetterBridgeProgressReporting.activityEvent(for: wrong, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(LetterBridgeRewardMapper.rewardEvent(for: wrongEvent)?.reason, .incorrectAnswer)
        }
        for product in [ProductVariant.minikMath, .minikPingPong] {
            let event = try XCTUnwrap(
                LetterBridgeProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertNil(LetterBridgeRewardMapper.rewardEvent(for: event))
        }
    }

    func testMenuCardLetters() {
        XCTAssertEqual(LetterBridgeCardArt.menuLetters(learnedLanguage: .hebrew, englishOnly: false), ["ת", "ל", "ב"])
        XCTAssertEqual(LetterBridgeCardArt.menuLetters(learnedLanguage: .english, englishOnly: false), ["g", "t", "n"])
        XCTAssertEqual(LetterBridgeCardArt.menuLetters(learnedLanguage: .hebrew, englishOnly: true), ["g", "t", "n"])
        XCTAssertEqual(LetterBridgeLanguage(learnedLanguage: .hebrew), .hebrew)
        XCTAssertEqual(LetterBridgeLanguage(learnedLanguage: .english), .english)
    }

    func testQAScenesParse() {
        XCTAssertEqual(
            LetterBridgeQAScene.parse("done.he.l3"),
            LetterBridgeQAScene(state: .done, language: .hebrew, level: 3)
        )
        XCTAssertEqual(
            LetterBridgeQAScene.parse("start"),
            LetterBridgeQAScene(state: .start, language: nil, level: nil)
        )
        XCTAssertEqual(
            LetterBridgeQAScene.parse("levelup.en.l9"),
            LetterBridgeQAScene(state: .levelup, language: .english, level: nil)
        )
        XCTAssertNil(LetterBridgeQAScene.parse("finished"))
        XCTAssertNil(LetterBridgeQAScene.parse(nil))
        // The run check passes scene ids through this pattern.
        let pattern = try? NSRegularExpression(pattern: "^[A-Za-z0-9.+@\\ _-]*$")
        for state in LetterBridgeQAScene.State.allCases {
            let id = "\(LetterBridgeQAScene.prefix).\(state.rawValue).he.l2"
            XCTAssertNotNil(pattern?.firstMatch(in: id, range: NSRange(id.startIndex..., in: id)), id)
        }
    }

    func testStringsAreInBothCatalogs() throws {
        let keys = [
            "Minik's Letter Bridge",
            "Drag the last letter to the right place on the bridge",
            "Letter\nBridge",
            "Well done! You helped Minik finish the bridge!",
            "Hear the instructions",
            "Picture %lld: tap to hear the word",
            "%lld of 3 stars to the next level",
            "Awesome! You're moving up to level %lld!",
            "Letter %@",
            "Skip",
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
