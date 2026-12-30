import UIKit
import XCTest
@testable import MinikPlus

/// Android PictureGamesTest (4241394, 00bbc0a): Rhymes, Opposites and Odd One Out, their data and their
/// rounds (the owner's plan of 2026-12-10), on the iOS pictures.
final class PictureGamesTests: XCTestCase {
    private let languages = PictureGameLanguage.allCases

    private func rounds(
        _ game: PictureGame,
        _ language: PictureGameLanguage,
        tier: Int,
        count: Int = 2000,
        seed: UInt64 = 7
    ) -> [PictureRound] {
        var generator = PictureRoundGenerator(game: game, language: language, random: PictureGameRandom(seed: seed))
        var list: [PictureRound] = []
        for _ in 0 ..< count {
            list.append(generator.next(tier: tier))
        }
        return list
    }

    private func family(of picture: String, in families: [RhymeFamily]) -> RhymeFamily? {
        families.first { family in family.words.contains { $0.picture == picture } }
    }

    // MARK: Data.

    func testEveryPictureHasItsImageSet() {
        for picture in PictureGameAssets.allPictures.sorted() {
            let asset = PictureGameAssets.assetName(for: picture)
            XCTAssertNotNil(UIImage(named: asset), "No image set \(asset) for \(picture)")
        }
        XCTAssertEqual(PictureGameAssets.assetName(for: "pic_coop"), "picture_game_coop")
        XCTAssertEqual(PictureGameAssets.assetName(for: "broccoli"), "picture_game_broccoli")
        XCTAssertEqual(PictureGameAssets.assetName(for: "cat"), "cat")
        for game in PictureGame.allCases {
            for learnsEnglish in [true, false] {
                let name = PictureGameCardArt.assetName(for: game, learnsEnglish: learnsEnglish)
                XCTAssertNotNil(UIImage(named: name), name)
            }
        }
    }

    func testRhymeFamiliesAreWellFormed() {
        for language in languages {
            let families = RhymeBank.families(language)
            XCTAssertEqual(families.count, Set(families.map(\.sound)).count, "\(language): one family per rhyme sound")
            let words = families.flatMap(\.words)
            XCTAssertEqual(words.count, Set(words.map(\.word)).count, "\(language): no word twice")
            XCTAssertEqual(words.count, Set(words.map(\.picture)).count, "\(language): no picture twice")
            for family in families {
                XCTAssertGreaterThanOrEqual(family.words.count, 2, "\(family.sound): two words at least")
                XCTAssertGreaterThanOrEqual(family.words.filter(\.answer).count, 1, "\(family.sound): a word the child can find")
                XCTAssertTrue((0 ... PictureRoundGenerator.maxTier).contains(family.tier), "\(family.sound): tier")
                for word in family.words {
                    XCTAssertFalse(word.alsoHeardAs.contains(family.sound), "\(word.word) cannot also be heard as its own rhyme")
                    XCTAssertTrue(word.alsoHeardAs.allSatisfy { sound in families.contains { $0.sound == sound } },
                                  "\(word.word): sounds it is also heard as exist")
                }
            }
            // Pairs a round can ask: two words of a family, at least one of which the child can recognise.
            var pairs = 0
            for family in families {
                for i in family.words.indices {
                    for j in (i + 1) ..< family.words.count where family.words[i].answer || family.words[j].answer {
                        pairs += 1
                    }
                }
            }
            XCTAssertGreaterThanOrEqual(pairs, 25, "\(language): \(pairs) rhyme pairs")
            XCTAssertGreaterThanOrEqual(families.filter { $0.tier == 0 }.count, 6, "\(language): easy families to start with")
        }
    }

    func testTheOwnersExamplesAreThere() {
        func rhyme(_ language: PictureGameLanguage, _ a: String, _ b: String) -> Bool {
            RhymeBank.families(language).contains { family in
                family.words.contains { $0.word == a } && family.words.contains { $0.word == b }
            }
        }
        let english = [("cat", "hat"), ("dog", "frog"), ("sun", "run"), ("cake", "snake"), ("fox", "box"),
                       ("bee", "tree"), ("mouse", "house"), ("moon", "spoon"), ("bear", "chair"), ("fish", "dish")]
        for (a, b) in english {
            XCTAssertTrue(rhyme(.english, a, b), "\(a)–\(b)")
        }
        let hebrew = [("בלון", "חלון"), ("חתול", "לול"), ("דוב", "צהוב"), ("פיל", "מעיל"), ("כפית", "חבית"), ("שעון", "ארון")]
        for (a, b) in hebrew {
            XCTAssertTrue(rhyme(.hebrew, a, b), "\(a)–\(b)")
        }
        XCTAssertTrue(RhymeBank.hebrew.contains { family in family.words.contains { $0.word == "גמל" } })
        XCTAssertTrue(RhymeBank.hebrew.contains { family in family.words.contains { $0.word == "סירה" } })
    }

    func testOppositePairsAreWellFormed() {
        let pictures = OppositeBank.pairs.flatMap(\.pictures)
        XCTAssertEqual(pictures.count, Set(pictures).count, "no picture in two pairs")
        for language in languages {
            let words = OppositeBank.pairs.flatMap { pair in pair.pictures.map { pair.word(for: $0, language: language) } }
            XCTAssertEqual(words.count, Set(words).count, "\(language): no word twice")
        }
        for pair in OppositeBank.pairs {
            XCTAssertNotEqual(pair.first, pair.second)
            XCTAssertEqual(pair.other(pair.first), pair.second)
            XCTAssertEqual(OppositeBank.pair(of: pair.second)?.id, pair.id)
            // Every pair has at least three pairs of other groups for the wrong cards.
            XCTAssertGreaterThanOrEqual(OppositeBank.pairs.filter { $0.group != pair.group }.count, 3, pair.id)
        }
        XCTAssertGreaterThanOrEqual(OppositeBank.pairs.filter { $0.tier == 0 }.count, 4)
    }

    func testOddSetsHaveOneDefensibleAnswer() {
        for set in OddOneOutBank.sets {
            XCTAssertGreaterThanOrEqual(Set(set.members).count, 3, "\(set.id): three members at least")
            XCTAssertFalse(set.intruders.isEmpty, "\(set.id): an intruder")
            XCTAssertFalse(set.intruders.contains { set.members.contains($0) }, "\(set.id): no intruder is a member")
            for picture in set.members + set.intruders {
                XCTAssertNotNil(OddOneOutBank.names[picture], "\(picture) has words")
            }
        }
        // Every picture of the game is named in both languages, with different names for different pictures.
        let used = Set(OddOneOutBank.sets.flatMap { $0.members + $0.intruders })
        for language in languages {
            let words = used.map { OddOneOutBank.word(for: $0, language: language) }
            XCTAssertEqual(words.count, Set(words).count, "\(language): no two pictures with one name")
        }
    }

    // MARK: Rounds.

    func testRhymeRoundsHaveExactlyOneRhyme() throws {
        for language in languages {
            let families = RhymeBank.families(language)
            for tier in 0 ... 2 {
                for round in rounds(.rhymes, language, tier: tier) {
                    let prompt = try XCTUnwrap(round.prompt)
                    let rhyme = try XCTUnwrap(family(of: prompt.picture, in: families))
                    XCTAssertEqual(Set(round.options.map(\.picture)).count, 4)
                    XCTAssertFalse(round.options.map(\.picture).contains(prompt.picture))
                    XCTAssertEqual(round.key, "rhyme:\(rhyme.sound)")
                    XCTAssertEqual(family(of: round.answerWord.picture, in: families)?.sound, rhyme.sound)
                    XCTAssertEqual(rhyme.words.first { $0.picture == round.answerWord.picture }?.answer, true)
                    let wrong = round.options.enumerated().filter { $0.offset != round.answer }.map(\.element)
                    let wrongFamilies = wrong.compactMap { family(of: $0.picture, in: families) }
                    XCTAssertEqual(wrongFamilies.count, 3)
                    XCTAssertFalse(wrongFamilies.contains { $0.sound == rhyme.sound }, "no wrong card rhymes: \(round)")
                    XCTAssertEqual(Set(wrongFamilies.map(\.sound)).count, 3, "the wrong cards rhyme with nothing else either")
                    for (card, cardFamily) in zip(wrong, wrongFamilies) {
                        let word = try XCTUnwrap(cardFamily.words.first { $0.picture == card.picture })
                        XCTAssertTrue(word.answer, "\(word.word) is a card the child can name")
                        XCTAssertFalse(word.alsoHeardAs.contains(rhyme.sound), "\(word.word) could be heard as a rhyme of \(prompt.word)")
                    }
                    let sameVowel = wrongFamilies.filter { $0.vowel == rhyme.vowel }.count
                    if tier == 0 { XCTAssertEqual(sameVowel, 0, "tier 0: no close sound: \(round)") }
                    if tier == 1 { XCTAssertLessThanOrEqual(sameVowel, 1, "tier 1: one close sound at most: \(round)") }
                }
            }
        }
    }

    func testHardRhymesBringCloserSounds() {
        for language in languages {
            let families = RhymeBank.families(language)
            let close = rounds(.rhymes, language, tier: 2).filter { round in
                guard let prompt = round.prompt, let rhyme = family(of: prompt.picture, in: families) else { return false }
                return round.options.enumerated().contains { index, card in
                    index != round.answer && family(of: card.picture, in: families)?.vowel == rhyme.vowel
                }
            }.count
            // English has rhymes whose vowel no other family has ("cat", "bee"): those rounds cannot get closer.
            XCTAssertGreaterThan(close, 600, "\(language): \(close) of 2000 hard rounds have a close sound")
        }
    }

    func testOppositeRoundsHaveExactlyOneOpposite() throws {
        for language in languages {
            for tier in 0 ... 2 {
                for round in rounds(.opposites, language, tier: tier) {
                    let prompt = try XCTUnwrap(round.prompt)
                    let pair = try XCTUnwrap(OppositeBank.pair(of: prompt.picture))
                    XCTAssertEqual(round.answerWord.picture, pair.other(prompt.picture))
                    XCTAssertEqual(round.answerWord.word, pair.word(for: round.answerWord.picture, language: language))
                    XCTAssertEqual(prompt.word, pair.word(for: prompt.picture, language: language))
                    let wrongPairs = round.options.enumerated().filter { $0.offset != round.answer }
                        .compactMap { OppositeBank.pair(of: $0.element.picture) }
                    XCTAssertEqual(wrongPairs.count, 3)
                    XCTAssertFalse(wrongPairs.contains { $0.group == pair.group }, "no wrong card is of the same group: \(round)")
                    XCTAssertEqual(Set(wrongPairs.map(\.id)).count, 3, "no two wrong cards are opposites")
                }
            }
        }
    }

    func testOddOneOutRoundsHaveExactlyOneOddPicture() throws {
        for language in languages {
            for tier in 0 ... 2 {
                for round in rounds(.oddOneOut, language, tier: tier) {
                    let set = try XCTUnwrap(OddOneOutBank.sets.first { "odd:\($0.id)" == round.key })
                    XCTAssertNil(round.prompt)
                    XCTAssertEqual(Set(round.options.map(\.picture)).count, 4)
                    let outside = round.options.indices.filter { !set.members.contains(round.options[$0].picture) }
                    XCTAssertEqual(outside, [round.answer], "exactly one picture does not belong: \(round)")
                    XCTAssertTrue(set.intruders.contains(round.answerWord.picture))
                    for card in round.options {
                        XCTAssertEqual(card.word, OddOneOutBank.word(for: card.picture, language: language))
                    }
                }
            }
        }
    }

    func testNoRoundAsksAboutTheSameThingAsTheRoundBefore() {
        for (ordinal, game) in PictureGame.allCases.enumerated() {
            for language in languages {
                for tier in 0 ... 2 {
                    let list = rounds(game, language, tier: tier, count: 600, seed: UInt64(tier * 31 + ordinal))
                    let name = "\(game) \(language) tier \(tier)"
                    for index in 1 ..< list.count {
                        let a = list[index - 1]
                        let b = list[index]
                        XCTAssertNotEqual(a.key, b.key, name)
                        XCTAssertNotEqual(a.prompt?.picture ?? a.answerWord.picture, b.prompt?.picture ?? b.answerWord.picture,
                                          "\(name): same picture on top")
                    }
                    // And not about anything of the last three rounds either.
                    for index in 3 ..< list.count {
                        let earlier = list[(index - 3) ..< index].map(\.key)
                        XCTAssertFalse(earlier.contains(list[index].key), "\(name): \(earlier) \(list[index].key)")
                    }
                }
            }
        }
    }

    /// Android oppositesComeBackOnlyAfterHalfTheUnlockedPairs (the owner, 2026-12-30: "they repeat
    /// themselves too fast").
    func testOppositesComeBackOnlyAfterHalfTheUnlockedPairs() {
        for language in languages {
            for tier in 0 ... 2 {
                let unlocked = OppositeBank.pairs.filter { $0.tier <= tier }.count
                let memory = PictureRoundGenerator(game: .opposites, language: language).memory(unlocked: unlocked)
                XCTAssertEqual(memory, max(3, unlocked / 2), "tier \(tier): half of the \(unlocked) unlocked pairs")
                let keys = rounds(.opposites, language, tier: tier, count: 3000, seed: UInt64(11 + tier)).map(\.key)
                for index in memory ..< keys.count {
                    let earlier = keys[(index - memory) ..< index]
                    XCTAssertFalse(earlier.contains(keys[index]), "\(language) tier \(tier): \(keys[index]) again within \(memory)")
                }
                var counts: [String: Int] = [:]
                keys.forEach { counts[$0, default: 0] += 1 }
                XCTAssertEqual(counts.count, unlocked, "\(language) tier \(tier): every unlocked pair is asked")
                let fair = Double(keys.count) / Double(unlocked)
                XCTAssertTrue(counts.values.allSatisfy { Double($0) < fair * 1.8 }, "no pair dominates: \(counts)")
                XCTAssertTrue(counts.values.allSatisfy { Double($0) > fair * 0.4 }, "none is forgotten: \(counts)")
            }
        }
        // Rhymes and Odd One Out keep their memory of three rounds.
        XCTAssertEqual(PictureRoundGenerator(game: .rhymes, language: .english).memory(unlocked: 30), PictureRoundGenerator.memory)
        XCTAssertEqual(PictureRoundGenerator(game: .oddOneOut, language: .english).memory(unlocked: 30), PictureRoundGenerator.memory)
    }

    func testTwentyFiveMoreOpposites() {
        XCTAssertEqual(OppositeBank.pairs.count, 37)
        for tier in 0 ... 2 {
            XCTAssertGreaterThanOrEqual(OppositeBank.pairs.filter { $0.tier == tier }.count, 10, "tier \(tier)")
        }
        let groupOf = { (id: String) in OppositeBank.pairs.first { $0.id == id }?.group }
        for (a, b) in [("day_night", "sunny_rainy"), ("hot_cold", "summer_winter"), ("day_night", "awake_asleep"),
                       ("heavy_light", "many_few"), ("heavy_light", "hard_soft"), ("full_empty", "in_out"),
                       ("up_down", "high_low"), ("up_down", "floating_sinking"), ("up_down", "over_under"),
                       ("clean_dirty", "tidy_messy"), ("whole_broken", "straight_bent"), ("sweet_sour", "healthy_sick"),
                       ("happy_sad", "laughing_crying"), ("open_closed", "on_off")] {
            XCTAssertNotNil(groupOf(a))
            XCTAssertEqual(groupOf(a), groupOf(b), "\(a) and \(b)")
        }
    }

    func testDifficultyGrowsWithTheTier() {
        for game in PictureGame.allCases {
            for language in languages {
                XCTAssertTrue(rounds(game, language, tier: 0).allSatisfy { $0.tier == 0 }, "\(game): tier 0 asks only easy things")
                let middle = rounds(game, language, tier: 1)
                XCTAssertTrue(middle.allSatisfy { $0.tier <= 1 })
                XCTAssertGreaterThan(middle.filter { $0.tier == 1 }.count, 500, "\(game): tier 1 brings new things")
                let hard = rounds(game, language, tier: 2)
                XCTAssertGreaterThan(hard.filter { $0.tier == 2 }.count, 500, "\(game): tier 2 brings the hardest")
                XCTAssertGreaterThan(hard.filter { $0.tier < 2 }.count, 200, "\(game): and easier ones in between")
            }
        }
    }

    func testTheAnswerIsNotAlwaysInTheSamePlace() {
        for game in PictureGame.allCases {
            var places: [Int: Int] = [:]
            for round in rounds(game, .hebrew, tier: 1) {
                places[round.answer, default: 0] += 1
            }
            XCTAssertEqual(Set(places.keys), [0, 1, 2, 3], "\(game)")
            XCTAssertTrue(places.values.allSatisfy { $0 > 350 }, "\(game): \(places)")
        }
    }

    func testARightAnswerSaysTheTappedWordAndRhymesAlsoTheTopWordWithEncouragement() throws {
        for language in languages {
            let rhyme = try XCTUnwrap(rounds(.rhymes, language, tier: 0, count: 50).first)
            let top = try XCTUnwrap(rhyme.prompt)
            XCTAssertEqual(rhyme.wordsAfterRightAnswer(encouragement: true), [top.word, rhyme.answerWord.word])
            // Encouragement off: only the tapped picture (the two words ran into the next round's word).
            XCTAssertEqual(rhyme.wordsAfterRightAnswer(encouragement: false), [rhyme.answerWord.word])
            // Opposites: the chosen word only, never the top word again (the owner, 2026-12-15).
            let opposite = try XCTUnwrap(rounds(.opposites, language, tier: 0, count: 50).first)
            let odd = try XCTUnwrap(rounds(.oddOneOut, language, tier: 0, count: 50).first)
            for encouragement in [true, false] {
                XCTAssertEqual(opposite.wordsAfterRightAnswer(encouragement: encouragement), [opposite.answerWord.word])
                XCTAssertEqual(odd.wordsAfterRightAnswer(encouragement: encouragement), [odd.answerWord.word])
            }
        }
    }

    func testProgressCountsRightAnswersAndSetsTheTier() {
        var progress = PictureGameProgress.parse(nil)
        XCTAssertEqual(progress.tier(.rhymes), 0)
        for _ in 0 ..< PictureGameProgress.middleFrom {
            progress = progress.withRightAnswer(.rhymes)
        }
        XCTAssertEqual(progress.tier(.rhymes), 1)
        XCTAssertEqual(progress.tier(.opposites), 0)
        let restored = PictureGameProgress.parse(progress.serialized)
        XCTAssertEqual(restored.serialized, progress.serialized)
        XCTAssertEqual(restored.rightAnswers(.rhymes), PictureGameProgress.middleFrom)
        XCTAssertEqual(progress.serialized, "r=8;o=0;x=0")
        XCTAssertEqual(PictureGameProgress.tier(forRightAnswers: PictureGameProgress.hardestFrom), 2)
        XCTAssertEqual(PictureGameProgress.tier(forRightAnswers: PictureGameProgress.hardestFrom - 1), 1)
        XCTAssertEqual(PictureGameProgress.parse("garbage;r=x;o=-4").rightAnswers(.opposites), 0)
        XCTAssertEqual(PictureGameProgress.parse("x=3").rightAnswers(.oddOneOut), 3)
    }

    // MARK: The iOS page, speech, storage and rewards.

    func testEachRoundIsAChoicePageWithOneRightPicture() throws {
        for game in PictureGame.allCases {
            for language in languages {
                for (number, round) in rounds(game, language, tier: 2, count: 40).enumerated() {
                    let challenge = try XCTUnwrap(PictureGameSession.challenge(for: round, number: number + 1, language: language))
                    XCTAssertEqual(challenge.choices.count, 4)
                    guard case .semanticValue(let expected) = challenge.expectedAnswer else {
                        return XCTFail("no expected answer")
                    }
                    let right = challenge.choices.indices.filter { challenge.choices[$0].semanticValue == expected }
                    XCTAssertEqual(right, [round.answer])
                    for (choice, card) in zip(challenge.choices, round.options) {
                        XCTAssertEqual(choice.representation, .imageAsset(AssetReference(rawValue: PictureGameAssets.assetName(for: card.picture))))
                        XCTAssertEqual(choice.learningSpeechCue, LearningSpeechUtterance(text: card.word, language: language.identifier))
                    }
                    XCTAssertEqual(challenge.primarySkill, PictureGameProgressReporting.skillID(for: game))
                    XCTAssertEqual(challenge.prompt.learningSpeechCue?.text, round.prompt?.word)
                    XCTAssertEqual(MultipleChoicePresentation.pictureGame(game).showsPrompt, game != .oddOneOut)
                    let itemID = MultipleChoiceAttemptIdentity.itemID(for: challenge, usesExpectedSemanticIdentity: true)
                    XCTAssertEqual(itemID.rawValue, "pictureGame.\(game.rawValue).\(language.code).\(round.answerWord.picture)")
                }
            }
        }
        let presentation = MultipleChoicePresentation.pictureGame(.rhymes)
        XCTAssertTrue(presentation.usesPictureAnswers)
        XCTAssertTrue(presentation.usesPicturePrompt)
        XCTAssertTrue(presentation.usesExpectedSemanticProgressIdentity)
        XCTAssertFalse(MultipleChoicePresentation.wordToPicture.isPictureGame)
        XCTAssertTrue(MultipleChoicePresentation.wordToPicture.showsPrompt)
    }

    @MainActor
    func testTheInstructionIsSaidOnceAndAgainWithTheSpeaker() {
        let session = PictureGameSession(game: .rhymes, learnedLanguage: .hebrew, store: PictureGameMemoryStore(),
                                         random: PictureGameRandom(seed: 3))
        let top = session.round.prompt?.word ?? ""
        let word = MultipleChoiceSpokenLine.word(LearningSpeechUtterance(text: top, language: .hebrew))
        XCTAssertEqual(session.roundSpeech(replay: false), [.instruction, word])
        XCTAssertEqual(session.roundSpeech(replay: true), [.instruction, word])
        session.nextRound()
        let next = MultipleChoiceSpokenLine.word(LearningSpeechUtterance(text: session.round.prompt?.word ?? "", language: .hebrew))
        XCTAssertEqual(session.roundSpeech(replay: false), [next])

        let odd = PictureGameSession(game: .oddOneOut, learnedLanguage: .english, store: PictureGameMemoryStore(),
                                     random: PictureGameRandom(seed: 3))
        XCTAssertEqual(odd.roundSpeech(replay: false), [.instruction])
        odd.nextRound()
        XCTAssertEqual(odd.roundSpeech(replay: false), [])
        XCTAssertEqual(odd.roundSpeech(replay: true), [.instruction])

        let quiet = PictureGameSession(game: .opposites, learnedLanguage: .hebrew, store: PictureGameMemoryStore(),
                                       random: PictureGameRandom(seed: 3), speaks: false)
        XCTAssertEqual(quiet.roundSpeech(replay: true), [])
    }

    @MainActor
    func testAnswersSayTheirWordsAndRightAnswersCount() throws {
        let store = PictureGameMemoryStore()
        let session = PictureGameSession(game: .rhymes, learnedLanguage: .english, store: store,
                                         random: PictureGameRandom(seed: 11))
        let challenge = try XCTUnwrap(session.makeChoiceSession()?.currentChallenge)
        let round = session.round
        let right = challenge.choices[round.answer]
        let wrong = challenge.choices[(round.answer + 1) % 4]
        let top = try XCTUnwrap(round.prompt)
        XCTAssertEqual(session.answerSpeech(choice: right, correct: true, encouragement: true).map(\.text),
                       [top.word, round.answerWord.word])
        XCTAssertEqual(session.answerSpeech(choice: right, correct: true, encouragement: false).map(\.text),
                       [round.answerWord.word])
        XCTAssertEqual(session.answerSpeech(choice: wrong, correct: false, encouragement: true).map(\.text),
                       [round.options[(round.answer + 1) % 4].word])

        let correct = try XCTUnwrap(ActivityAttemptData(
            itemID: ActivityItemID(rawValue: "a"), attemptIndex: 2, result: .correct, activityFamily: .multipleChoice
        ))
        let incorrect = try XCTUnwrap(ActivityAttemptData(
            itemID: ActivityItemID(rawValue: "a"), attemptIndex: 1, result: .incorrect, activityFamily: .multipleChoice
        ))
        session.record(incorrect)
        XCTAssertEqual(store.progress.rightAnswers(.rhymes), 0)
        session.record(correct)
        XCTAssertEqual(store.progress.rightAnswers(.rhymes), 1)
        XCTAssertEqual(store.progress.rightAnswers(.opposites), 0)

        let first = challenge.id
        let next = try XCTUnwrap(session.nextChoiceSession())
        XCTAssertNotEqual(next.currentChallenge.id, first)
        XCTAssertEqual(next.progressionPolicy, .retryUntilCorrect)
    }

    func testEachLearnedLanguageHasItsOwnProgressForEachChild() throws {
        let suite = "PictureGamesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let hebrew = PictureGameUserDefaultsStore(language: .hebrew, defaults: defaults)
        let english = PictureGameUserDefaultsStore(language: .english, defaults: defaults)
        hebrew.saveProgress(PictureGameProgress(rightAnswers: [.rhymes: 9, .oddOneOut: 21]))
        XCTAssertEqual(defaults.string(forKey: "minik.picture-games.progress.v1.he"), "r=9;o=0;x=21")
        XCTAssertNil(defaults.string(forKey: "minik.picture-games.progress.v1.en"))
        XCTAssertEqual(hebrew.loadProgress().tier(.rhymes), 1)
        XCTAssertEqual(hebrew.loadProgress().tier(.oddOneOut), 2)
        XCTAssertEqual(english.loadProgress().rightAnswers(.rhymes), 0)
        XCTAssertEqual(
            Set(PictureGameStoredKeys.learnerKeys.map(\.name)),
            ["minik.picture-games.progress.v1.he", "minik.picture-games.progress.v1.en"]
        )
        // Each child has its own progress: ChildProfileStore swaps these keys with the learner.
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let keys = Set(ChildProfileStoredKey.learnerKeys(for: product))
            XCTAssertTrue(keys.isSuperset(of: PictureGameStoredKeys.learnerKeys), "\(product)")
        }
    }

    /// The answers score as on the First Letter Pictures page (LanguageChoiceRewardMapper), in Minik Plus
    /// and Minik Plus English only.
    func testAnswersAreGradedAttemptsWithRewards() throws {
        for game in PictureGame.allCases {
            let skill = PictureGameProgressReporting.skillID(for: game)
            for (result, reason) in [(GradedAttemptResult.correct, RewardReason.correctAnswer), (.incorrect, .incorrectAnswer)] {
                let attempt = try XCTUnwrap(ActivityAttemptData(
                    itemID: ActivityItemID(rawValue: "pictureGame.\(game.rawValue).he.cat"), attemptIndex: 1,
                    result: result, activityFamily: PictureGameProgressReporting.activityFamily, skillID: skill
                ))
                for product in [ProductVariant.minikPlus, .minikPlusEnglish, .minikMath] {
                    let event = try XCTUnwrap(ActivityEvent(
                        sessionID: ActivitySessionID(),
                        context: ActivityEventContext(product: product,
                                                      activityID: PictureGameProgressReporting.activityID(for: game),
                                                      skillID: skill),
                        kind: .gradedAttempt, occurredAt: Date(), attemptData: attempt
                    ))
                    let reward = LanguageChoiceRewardMapper.rewardEvent(for: event)
                    if product == .minikMath {
                        XCTAssertNil(reward)
                    } else {
                        XCTAssertEqual(reward?.reason, reason, "\(game) \(product)")
                    }
                }
            }
        }
        XCTAssertEqual(PictureGameProgressReporting.activityIDs, ["language.rhymes", "language.opposites", "language.oddOneOut"])
    }

    /// Android WriteScreen with the encouragement messages off (00bbc0a, 5dd4fbc; GameSpeechTest): the next
    /// word comes 0.7 seconds after the right answer's words, not sooner than 0.8 seconds after the answer and
    /// not later than 6.
    func testTheRightAnswerPauseWaitsForTheWordsAndABreath() {
        XCTAssertEqual(LanguageRightAnswerPause.secondsLeft(wordsEndedAfter: 2), 0.7, accuracy: 0.0001)
        XCTAssertEqual(LanguageRightAnswerPause.secondsLeft(wordsEndedAfter: 0.3), 0.7, accuracy: 0.0001)
        XCTAssertEqual(LanguageRightAnswerPause.secondsLeft(wordsEndedAfter: 0), 0.8, accuracy: 0.0001)
        XCTAssertEqual(LanguageRightAnswerPause.secondsLeft(wordsEndedAfter: 5.8), 0.2, accuracy: 0.0001)
        XCTAssertEqual(LanguageRightAnswerPause.secondsLeft(wordsEndedAfter: 7), 0, accuracy: 0.0001)
    }

    /// Every Hebrew word the games say and each instruction has its recording in Resources/HebrewSpeech
    /// (tools/hebrew-speech/hebrew_speech.py, the picture games' words): a missing clip would be said by the
    /// device voice, a second voice in one game.
    func testEveryHebrewWordAndInstructionIsRecorded() {
        var words = Set<String>()
        for family in RhymeBank.hebrew {
            words.formUnion(family.words.map(\.word))
        }
        for pair in OppositeBank.pairs {
            words.formUnion(pair.pictures.map { pair.word(for: $0, language: .hebrew) })
        }
        for set in OddOneOutBank.sets {
            words.formUnion((set.members + set.intruders).map { OddOneOutBank.word(for: $0, language: .hebrew) })
        }
        for word in words.sorted() {
            XCTAssertEqual(HebrewRecordedSpeech.clipURLs(for: word, languageTag: "he-IL")?.count, 1, "no recording of \(word)")
        }
        for game in PictureGame.allCases {
            let instruction = InterfaceLocaleID.hebrew.text(game.instructionKey)
            XCTAssertNotEqual(instruction, "pictureGames.\(game.rawValue).instruction", "no Hebrew instruction")
            XCTAssertEqual(HebrewRecordedSpeech.clipURLs(for: instruction, languageTag: "he-IL")?.count, 1,
                           "no recording of \(instruction)")
        }
    }

    func testQAScenesParse() {
        XCTAssertEqual(PictureGameQAScene.parse("rhymes.start"), PictureGameQAScene(game: .rhymes, state: .start, language: nil))
        XCTAssertEqual(PictureGameQAScene.parse("oddoneout.wrong.he"),
                       PictureGameQAScene(game: .oddOneOut, state: .wrong, language: .hebrew))
        XCTAssertEqual(PictureGameQAScene.parse("opposites.right.en"),
                       PictureGameQAScene(game: .opposites, state: .right, language: .english))
        XCTAssertNil(PictureGameQAScene.parse("rhymes"))
        XCTAssertNil(PictureGameQAScene.parse("memory.start"))
        XCTAssertNil(PictureGameQAScene.parse(nil))
    }
}
