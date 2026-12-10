import XCTest
@testable import MinikPlus

/// Android BridgeRulesTest (letterbridge, commit 6052005), on the words the iOS game plays (Android's list
/// without the words whose pictures iOS does not have yet) and, where it matters, on Android's whole list.
final class LetterBridgeRulesTests: XCTestCase {
    private func rounds(
        _ language: LetterBridgeLanguage,
        level: Int,
        count: Int = 400,
        words: [LetterBridgeWord]? = nil
    ) throws -> [LetterBridgeRound] {
        let words = words ?? LetterBridgeWords.playable(for: language)
        var generator = LetterBridgeRandom(seed: UInt64(1234 + level))
        var recent: [String] = []
        var result: [LetterBridgeRound] = []
        for _ in 0 ..< count {
            let round = try XCTUnwrap(
                LetterBridgeRules.pickRound(words: words, level: level, recent: recent, using: &generator),
                "\(language) level \(level)"
            )
            recent = LetterBridgeRules.rememberRecent(recent, round: round)
            result.append(round)
        }
        return result
    }

    func testLevelsFollowTheSpec() {
        XCTAssertEqual((1 ... 5).map { LetterBridgeRules.level($0).pictures }, [2, 3, 4, 4, 4])
        XCTAssertEqual((1 ... 5).map { LetterBridgeRules.level($0).bricks }, [2, 3, 4, 4, 6])
        XCTAssertEqual(LetterBridgeRules.level(0).level, 1)
        XCTAssertEqual(LetterBridgeRules.level(9).level, 5)
    }

    func testEveryBrickHasADifferentSound() throws {
        for language in LetterBridgeLanguage.allCases {
            for level in 1 ... 5 {
                for round in try rounds(language, level: level) {
                    let name = "\(language) \(level) \(round.bricks)"
                    XCTAssertEqual(Set(round.bricks).count, round.bricks.count, name)
                    XCTAssertEqual(
                        Set(round.bricks.map { LetterBridgeRules.soundGroup($0, language: language) }).count,
                        round.bricks.count,
                        name
                    )
                    for word in round.pictures {
                        XCTAssertTrue(round.bricks.contains(word.lastLetter), name)
                    }
                    XCTAssertEqual(round.distractors.count, LetterBridgeRules.level(level).distractors, name)
                    for distractor in round.distractors {
                        XCTAssertNil(round.slot(for: distractor), "Distractor \(distractor) fits a picture")
                    }
                    for (index, word) in round.pictures.enumerated() {
                        XCTAssertEqual(round.slot(for: word.lastLetter), index, name)
                    }
                }
            }
        }
    }

    func testEarlyLevelsHaveOnlyClearConsonantEndings() throws {
        for language in LetterBridgeLanguage.allCases {
            for level in 1 ... 2 {
                for round in try rounds(language, level: level) {
                    for word in round.pictures {
                        XCTAssertFalse(word.isFocus || word.isVowelEnding, word.text)
                    }
                }
            }
            for round in try rounds(language, level: 3) {
                XCTAssertLessThanOrEqual(round.pictures.filter(\.isFocus).count, 1)
                XCTAssertTrue(round.pictures.allSatisfy { !$0.isVowelEnding })
            }
        }
    }

    func testLevelsFourAndFiveBringMoreFinalLetters() throws {
        for language in LetterBridgeLanguage.allCases {
            for level in 4 ... 5 {
                for round in try rounds(language, level: level) {
                    let focus = round.pictures.filter(\.isFocus).count
                    XCTAssertTrue((2 ... 3).contains(focus), "\(language) \(level) \(round.pictures.map(\.text))")
                    XCTAssertLessThanOrEqual(round.pictures.filter(\.isVowelEnding).count, 2)
                }
            }
        }
        // Hebrew: the final forms ם ן ף ץ ך all show up.
        let finals = try Set(rounds(.hebrew, level: 4).flatMap { $0.pictures.map(\.lastLetter) })
        XCTAssertTrue(finals.isSuperset(of: ["ם", "ן", "ף", "ץ", "ך"]))
    }

    func testSoundAlikesAreOneSound() {
        XCTAssertEqual(
            LetterBridgeRules.soundGroup("ט", language: .hebrew),
            LetterBridgeRules.soundGroup("ת", language: .hebrew)
        )
        XCTAssertEqual(
            LetterBridgeRules.soundGroup("ח", language: .hebrew),
            LetterBridgeRules.soundGroup("ך", language: .hebrew)
        )
        XCTAssertNotEqual(
            LetterBridgeRules.soundGroup("ס", language: .hebrew),
            LetterBridgeRules.soundGroup("ש", language: .hebrew)
        )
        XCTAssertNotEqual(
            LetterBridgeRules.soundGroup("ם", language: .hebrew),
            LetterBridgeRules.soundGroup("ן", language: .hebrew)
        )
        XCTAssertEqual(
            LetterBridgeRules.soundGroup("i", language: .english),
            LetterBridgeRules.soundGroup("y", language: .english)
        )
        XCTAssertEqual(LetterBridgeRules.lastLetter("בלון", language: .hebrew), "ן")
        XCTAssertEqual(LetterBridgeRules.lastLetter("Dog", language: .english), "g")
    }

    func testRecentPicturesAreNotRepeatedWhenThereIsAChoice() throws {
        for language in LetterBridgeLanguage.allCases {
            for level in 1 ... 5 {
                let all = try rounds(language, level: level, count: 200)
                for index in 1 ..< all.count {
                    let before = Set(all[index - 1].pictures.map(\.picture))
                    XCTAssertTrue(
                        all[index].pictures.allSatisfy { !before.contains($0.picture) },
                        "\(language) \(level): \(all[index].pictures.map(\.text)) after \(before)"
                    )
                }
            }
        }
        let first = try XCTUnwrap(try rounds(.english, level: 2, count: 1).first)
        let recent = LetterBridgeRules.rememberRecent((0 ..< 20).map { "p\($0)" }, round: first)
        XCTAssertEqual(recent.count, LetterBridgeRules.recentWords)
        XCTAssertEqual(Array(recent.suffix(first.pictures.count)), first.pictures.map(\.picture))
    }

    func testThreeGoodBridgesMoveUpAndTwoHardOnesDown() {
        var progress = LetterBridgeProgress()
        for _ in 0 ..< 2 {
            let result = progress.afterBridge(wrongDrops: 1, pictures: 2)
            XCTAssertEqual(result.change, LetterBridgeLevelChange.none)
            progress = result.progress
        }
        XCTAssertEqual(progress.stars, 2)
        let up = progress.afterBridge(wrongDrops: 0, pictures: 2)
        XCTAssertEqual(up.change, .up)
        XCTAssertEqual(up.progress, LetterBridgeProgress(level: 2, stars: 0, hardInRow: 0))

        // A bridge in between keeps the stars.
        let middle = LetterBridgeProgress(level: 3, stars: 2, hardInRow: 1).afterBridge(wrongDrops: 2, pictures: 4)
        XCTAssertEqual(middle.progress, LetterBridgeProgress(level: 3, stars: 2, hardInRow: 0))
        XCTAssertFalse(middle.earnedStar)

        let hard1 = LetterBridgeProgress(level: 3, stars: 2, hardInRow: 0).afterBridge(wrongDrops: 4, pictures: 4)
        XCTAssertEqual(hard1.progress, LetterBridgeProgress(level: 3, stars: 2, hardInRow: 1))
        let hard2 = hard1.progress.afterBridge(wrongDrops: 5, pictures: 4)
        XCTAssertEqual(hard2.change, .down)
        XCTAssertEqual(hard2.progress, LetterBridgeProgress(level: 2, stars: 0, hardInRow: 0))

        // Never below level 1, never above 5.
        XCTAssertEqual(LetterBridgeProgress(level: 1, stars: 0, hardInRow: 1).afterBridge(wrongDrops: 9, pictures: 2).progress.level, 1)
        let top = LetterBridgeProgress(level: 5, stars: 2, hardInRow: 0).afterBridge(wrongDrops: 0, pictures: 4)
        XCTAssertEqual(top.change, LetterBridgeLevelChange.none)
        XCTAssertEqual(top.progress, LetterBridgeProgress(level: 5, stars: 0, hardInRow: 0))
    }

    func testProgressIsSavedAndRead() {
        let progress = LetterBridgeProgress(level: 4, stars: 2, hardInRow: 1)
        XCTAssertEqual(progress.serialized, "4,2,1")
        XCTAssertEqual(LetterBridgeProgress.parse(progress.serialized), progress)
        XCTAssertEqual(LetterBridgeProgress.parse(nil), LetterBridgeProgress())
        XCTAssertEqual(LetterBridgeProgress.parse("garbage"), LetterBridgeProgress())
        XCTAssertEqual(LetterBridgeProgress.parse("9,7,8"), LetterBridgeProgress(level: 5, stars: 2, hardInRow: 2))
        XCTAssertEqual(LetterBridgeProgress.parse(" 3 , 1 "), LetterBridgeProgress(level: 3, stars: 1, hardInRow: 0))
    }

    func testTheSameSeedMakesTheSameBridges() throws {
        let words = LetterBridgeWords.playable(for: .hebrew)
        var first = LetterBridgeRandom(seed: 20_261_211)
        var second = LetterBridgeRandom(seed: 20_261_211)
        for level in 1 ... 5 {
            XCTAssertEqual(
                LetterBridgeRules.pickRound(words: words, level: level, recent: [], using: &first),
                LetterBridgeRules.pickRound(words: words, level: level, recent: [], using: &second)
            )
        }
        XCTAssertNil(LetterBridgeRules.pickRound(words: [], level: 1, recent: [], using: &first))
    }
}
