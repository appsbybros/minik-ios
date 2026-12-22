import UIKit
import XCTest
@testable import MinikPlus

/// Android SyllableRulesTest: the words, the counts, the recent words and the progress; and the iOS speech of the
/// Hebrew words (the vocabulary's clips, a recorded sound per part).
final class SyllablesRulesTests: XCTestCase {
    private let hebrew = SyllablesWords.hebrew
    private let english = SyllablesWords.english

    private func he(_ picture: String) -> SyllablesWord {
        hebrew.first { $0.picture == picture }!
    }

    private func en(_ picture: String) -> SyllablesWord {
        english.first { $0.picture == picture }!
    }

    func testEveryWordHasItsPicture() {
        for word in hebrew + english {
            XCTAssertNotNil(UIImage(named: word.picture), "no picture for \(word.picture)")
        }
    }

    func testTheWebsiteWordsAreThereSplitTheSameWay() {
        // The website course he26 (both units), as the owner approved them there.
        let website = ["banana": 3, "dog": 2, "fish": 1, "ball": 2, "horse": 1, "balloon": 2, "carrot": 2, "chocolate": 3]
        for (picture, count) in website {
            XCTAssertEqual(hebrew.filter { $0.picture == picture }.count, 1, picture)
            XCTAssertEqual(he(picture).count, count, picture)
        }
        XCTAssertEqual(he("banana").parts, ["בָּ", "נָ", "נָה"])
        XCTAssertEqual(he("chocolate").parts, ["שׁוֹ", "קוֹ", "לָד"])
    }

    func testEnglishPartsSpellTheWord() {
        for word in english {
            XCTAssertEqual(word.text, word.picture)
        }
    }

    func testHebrewPartsAreHebrewWithVowelMarksAndEveryPartHasAVowel() throws {
        let vowel = try NSRegularExpression(pattern: "[\u{05B0}-\u{05C7}\u{05BB}]|ו[\u{05B9}\u{05BC}]|י")
        for word in hebrew {
            XCTAssertTrue(word.text.unicodeScalars.allSatisfy { (0x05B0 ... 0x05F4).contains($0.value) }, word.text)
            for part in word.parts {
                let range = NSRange(part.startIndex..., in: part)
                XCTAssertNotNil(vowel.firstMatch(in: part, range: range), "\(word.picture): \(part)")
            }
            for said in word.say {
                XCTAssertFalse(said.trimmingCharacters(in: .whitespaces).isEmpty, word.picture)
            }
        }
    }

    func testTheVoiceGetsClosedPartsWithoutTheirShvaAndSomeWholeWords() {
        XCTAssertEqual(he("mango").parts, ["מַנְ", "גּוֹ"])
        XCTAssertEqual(he("mango").say, ["מַן", "גּוֹ"])
        XCTAssertEqual(he("mango").sayWord, "מַנְגּוֹ")
        XCTAssertEqual(he("kiwi").text, "קִיוִי")
        XCTAssertEqual(he("kiwi").say, ["קִי", "wi"])
        XCTAssertEqual(he("kiwi").sayWord, "kiwi")
        XCTAssertEqual(he("castle").sayWord, "טִירָא")
        XCTAssertEqual(he("train").say, ["רָה", "כֶּה", "vet"])
        XCTAssertEqual(en("avocado").parts, ["a", "vo", "ca", "do"])
        XCTAssertEqual(en("avocado").say, ["ah", "voe", "kah", "doe"])
        XCTAssertEqual(en("papaya").say, ["pah", "pah", "yah"])
        XCTAssertEqual(en("television").say, ["tell", "eh", "vee", "shun"])
        XCTAssertEqual(en("avocado").sayWord, "avocado")
        for word in hebrew + english {
            XCTAssertEqual(word.say.count, word.count, word.picture)
        }
    }

    func testEnoughWordsOfEveryLength() {
        for words in [hebrew, english] {
            for count in 1 ... 4 {
                XCTAssertGreaterThanOrEqual(words.filter { $0.count == count }.count, 4, "\(count) parts")
            }
            XCTAssertEqual(Set(words.map(\.picture)).count, words.count)
        }
    }

    // MARK: - iOS speech

    /// iOS says the whole Hebrew word as the vocabulary writes it (the clip every game says), with one sound per part.
    func testEveryHebrewWordIsSaidAsItsCatalogueWord() {
        let items = LanguageWordCatalog.allItems
        for word in hebrew {
            XCTAssertNotNil(SyllablesWords.hebrewSpeech[word.picture], word.picture)
            XCTAssertTrue(
                items.contains { $0.imageAssetReference?.rawValue == word.picture && $0.hebrewText == word.spokenWord },
                "\(word.spokenWord) / \(word.picture) is not a catalogue word"
            )
            XCTAssertNotNil(word.partClipKeys, word.picture)
            let keys = word.partClipKeys
            XCTAssertEqual(keys?.count, word.count, word.picture)
            if word.count == 1 {
                XCTAssertEqual(keys, [word.spokenWord])
            }
        }
        XCTAssertEqual(SyllablesWords.hebrewSpeech.count, hebrew.count)
        for word in english {
            XCTAssertNil(word.partClipKeys)
            XCTAssertEqual(word.spokenWord, word.sayWord)
        }
    }

    func testEveryHebrewWordHasItsRecordedClip() {
        for word in hebrew {
            XCTAssertNotNil(HebrewRecordedSpeech.clipURLs(for: word.spokenWord, languageTag: "he-IL"), word.spokenWord)
        }
    }

    /// The part sounds are recorded by tools/hebrew-speech (syllables_part_keys); until then the device's voice says
    /// Android's spelling of each part.
    func testEveryHebrewPartHasItsRecordedClipOnceRecorded() throws {
        let sounds = SyllablesWords.hebrewPartSounds
        let recorded = sounds.filter {
            HebrewRecordedSpeech.clipURLs(forKeys: [SyllablesWord.partClipKey($0)], languageTag: "he-IL") != nil
        }
        if recorded.isEmpty {
            throw XCTSkip("The Syllables part sounds are not recorded yet (tools/hebrew-speech record).")
        }
        XCTAssertEqual(Set(recorded), Set(sounds))
    }

    // MARK: - Counts and words

    func testCountsAreBalancedAndNeverThreeInARow() {
        var generator = LetterBridgeRandom(seed: 7)
        for max in [3, 4] {
            var bag: [Int] = []
            var last: Int?
            var seen: [Int] = []
            for _ in 0 ..< 120 * max {
                let next = SyllablesRules.nextCount(bag: bag, last: last, maxCount: max, using: &generator)
                bag = next.bag
                last = next.count
                seen.append(next.count)
            }
            for count in 1 ... max {
                XCTAssertEqual(seen.filter { $0 == count }.count, 120, "\(count) of 1...\(max)")
            }
            for i in 0 ..< seen.count - 2 {
                XCTAssertFalse(seen[i] == seen[i + 1] && seen[i + 1] == seen[i + 2], "three \(seen[i]) in a row at \(i)")
            }
        }
    }

    func testAWordIsNotShownAgainSoon() {
        var generator = LetterBridgeRandom(seed: 3)
        var recent: [String] = []
        var shown: [String] = []
        for i in 0 ..< 200 {
            let word = SyllablesRules.pickWord(words: english, count: 1 + i % 3, recent: recent, using: &generator)
            recent = SyllablesRules.rememberRecent(recent, word: word)
            shown.append(word.picture)
        }
        // Words of 2 and 3 parts are many: the same one never comes back within 10 words.
        for start in 0 ... shown.count - SyllablesRules.recentWords {
            let window = shown[start ..< start + SyllablesRules.recentWords]
            XCTAssertEqual(Set(window).count, window.count, "\(window)")
        }
    }

    func testWhenEveryWordOfALengthWasJustSeenTheOldestComesBack() {
        let four = hebrew.filter { $0.count == 4 }.map(\.picture)
        let recent = Array(four.reversed()) // the last one in the list is the newest
        var generator = LetterBridgeRandom(seed: 1)
        let word = SyllablesRules.pickWord(words: hebrew, count: 4, recent: recent, using: &generator)
        XCTAssertEqual(word.picture, recent.first)
    }

    func testRecentWordsKeepTheNewestTen() {
        var recent: [String] = []
        for word in english.prefix(12) {
            recent = SyllablesRules.rememberRecent(recent, word: word)
        }
        XCTAssertEqual(recent, english.prefix(12).suffix(10).map(\.picture))
        recent = SyllablesRules.rememberRecent(recent, word: english[5])
        XCTAssertEqual(recent.last, english[5].picture)
        XCTAssertEqual(recent.count, 10)
    }

    // MARK: - Progress

    func testSixRightAnswersAtTheFirstTryMoveUp() {
        var progress = SyllablesProgress()
        XCTAssertTrue(progress.guided)
        XCTAssertEqual(progress.maxCount, 3)
        for _ in 0 ..< 5 {
            let result = progress.afterWord(firstTry: true)
            XCTAssertEqual(result.change, .none)
            XCTAssertTrue(result.earnedStar)
            progress = result.progress
        }
        let up = progress.afterWord(firstTry: true)
        XCTAssertEqual(up.change, .levelUp)
        XCTAssertEqual(up.progress, SyllablesProgress(level: 2, stars: 0, finished: false))
        XCTAssertFalse(up.progress.guided)
        XCTAssertEqual(up.progress.maxCount, 3)
    }

    func testARightAnswerAfterAMistakeEarnsNoStarButLosesNothing() {
        let progress = SyllablesProgress(level: 2, stars: 4)
        let result = progress.afterWord(firstTry: false)
        XCTAssertFalse(result.earnedStar)
        XCTAssertEqual(result.progress, progress)
        XCTAssertEqual(result.change, .none)
    }

    func testLevelThreeHasFourAnswersAndEndsInTheMix() {
        let progress = SyllablesProgress(level: 3, stars: 5)
        XCTAssertEqual(progress.maxCount, 4)
        let end = progress.afterWord(firstTry: true)
        XCTAssertEqual(end.change, .finished)
        XCTAssertTrue(end.progress.finished)
        XCTAssertEqual(end.progress.maxCount, 4)
        XCTAssertFalse(end.progress.guided)
        let again = SyllablesProgress(level: 3, stars: 5, finished: true).afterWord(firstTry: true)
        XCTAssertEqual(again.change, .fullPill)
        XCTAssertEqual(again.progress, SyllablesProgress(level: 3, stars: 0, finished: true))
    }

    func testProgressIsSavedAndRead() {
        for progress in [SyllablesProgress(), SyllablesProgress(level: 2, stars: 3), SyllablesProgress(level: 3, stars: 5, finished: true)] {
            XCTAssertEqual(SyllablesProgress.parse(progress.serialized), progress)
        }
        XCTAssertEqual(SyllablesProgress.parse(nil), SyllablesProgress())
        XCTAssertEqual(SyllablesProgress.parse(""), SyllablesProgress())
        XCTAssertEqual(SyllablesProgress.parse("9,99"), SyllablesProgress(level: 3, stars: 5))
        XCTAssertEqual(SyllablesProgress(level: 2, stars: 3, finished: false).serialized, "2,3,0")
    }
}
