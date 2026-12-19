import Foundation

/// The iOS games of Minik Plus that were already here before Learning Progress, read the way Android's report their
/// answers (03112d5): each game view calls one of these with what it has at hand, and `LearningRecorder.record`s
/// the result.
enum LearningGameReports {
    // MARK: The word screens (First Letter Choices and Pictures, Answers with Words and with Pictures)

    /// A tap on an answer of a word screen (Android WriteScreen.learningChoice), right or wrong. `firstTry`: the first
    /// tap on this question. The first letter games: the item is the asked first letter and a wrong answer keeps the
    /// letter picked (Choices) or the first letter of the picture picked (Pictures). The word games: the item is the
    /// asked word in the learning language and a wrong answer keeps the word picked.
    static func choiceAnswer(
        presentation: MultipleChoicePresentation, challenge: Challenge, chosen: Choice, right: Bool, firstTry: Bool
    ) -> LearningAnswer? {
        let hebrew = LearningRecorder.learnsHebrew
        let englishOnly = LearningRecorder.englishOnly
        let level = LearningRecorder.wordLevel
        guard case .semanticValue(let expected) = challenge.expectedAnswer else { return nil }
        switch presentation {
        case .firstLetterPictureToLetter, .firstLetterLetterToPicture:
            guard let target = initialLetter(of: expected) else { return nil }
            return LearningAnswers.wordGameAnswer(
                game: presentation == .firstLetterPictureToLetter ? .firstLetterChoices : .firstLetterPictures,
                item: target, chosen: initialLetter(of: chosen.semanticValue), right: right, firstTry: firstTry,
                hebrew: hebrew, englishOnly: englishOnly, level: level
            )
        case .pictureToWord, .wordToPicture:
            guard case .contentItem(let wordID) = expected,
                  let word = wordText(of: wordID, hebrew: hebrew) else { return nil }
            var picked: String?
            if case .contentItem(let chosenID) = chosen.semanticValue {
                picked = wordText(of: chosenID, hebrew: hebrew)
            }
            return LearningAnswers.wordGameAnswer(
                game: presentation == .pictureToWord ? .pictureToWord : .wordToPicture,
                item: word, chosen: picked, right: right, firstTry: firstTry,
                hebrew: hebrew, englishOnly: englishOnly, level: level
            )
        case .pictureGame(let game):
            // Rhymes, Opposites, Odd One Out (Android learningChoice with a picture game): the right picture's word,
            // the word of the picture tapped when wrong, level = the round's tier + 1. Each card carries its word
            // in the learning language (PictureGameSession.challenge).
            guard let answer = challenge.choices.first(where: { $0.semanticValue == expected })?.speechCue?.text
            else { return nil }
            let tier = Int((challenge.difficulty.value * Double(PictureRoundGenerator.maxTier)).rounded())
            return LearningAnswers.wordGameAnswer(
                game: learningGame(of: game), item: answer, chosen: chosen.speechCue?.text, right: right,
                firstTry: firstTry, hebrew: hebrew, englishOnly: englishOnly, level: tier + 1
            )
        default:
            return nil
        }
    }

    static func learningGame(of game: PictureGame) -> LearningGame {
        switch game {
        case .rhymes: return .rhymes
        case .opposites: return .opposites
        case .oddOneOut: return .oddOneOut
        }
    }

    // MARK: The games of the Plus menu's categories (Android 03112d5, 856ec95)

    /// A tap on a flying Minik (Android CatchGameFragment.onFlyerTapped: LearningAnswers.catchAnswer), right or
    /// wrong, before it is judged. `spokenHebrew`: the game speaks Hebrew (the child learns Hebrew).
    static func catchAnswer(_ answer: CatchGameAnswer, spokenHebrew: Bool) -> LearningAnswer {
        let t = answer.task
        let game: LearningAnswers.CatchGame
        switch t.mode.game {
        case .letters: game = .letters
        case .forms: game = .forms
        case .numbers: game = .numbers
        case .shapes: game = .shapes
        }
        let chosen = t.choices.indices.contains(answer.chosenIndex) ? t.choices[answer.chosenIndex].id : nil
        return LearningAnswers.catchAnswer(
            game: game, target: t.target, chosenID: chosen, right: answer.isCorrect, modeHebrew: t.mode.hebrew,
            isCount: t.prompt == .count, isMeet: t.prompt == .meet, level: t.level, firstTry: answer.firstTry,
            spokenHebrew: spokenHebrew, englishOnly: LearningRecorder.englishOnly,
            responseMs: Int64(answer.responseMilliseconds)
        )
    }

    /// A sign put in the middle square of Big · Small · Equal (Android BigSmallEqualFragment.placeSign).
    static func bigSmallEqualAnswer(_ attempt: BigSmallEqualAttempt) -> LearningAnswer {
        LearningAnswers.bseAnswer(
            kind: attempt.learningItem, answer: attempt.exercise.answer.rawValue, chosen: attempt.chosen.rawValue,
            firstTry: attempt.isFirstTry, level: attempt.stage, spokenHebrew: attempt.spokenHebrew
        )
    }

    /// A brick dropped on a gap of a Number or Shape Bridge (Android SequenceBridgeFragment.drop); the first brick
    /// tried on a gap is the independent answer.
    static func sequenceBridgeAnswer(_ attempt: SequenceBridgeAttempt) -> LearningAnswer? {
        LearningAnswers.bridgeAnswer(
            cells: attempt.round.cells, isShapes: attempt.kind == .shapes, level: attempt.level, slot: attempt.slot,
            chosen: attempt.label, firstTry: attempt.isFirstTry, hebrew: attempt.language == .hebrew,
            englishOnly: LearningRecorder.englishOnly
        )
    }

    /// An answer button of Clap the Syllables (Android SyllablesFragment.answer), once per button.
    static func syllablesAnswer(_ attempt: SyllablesAttempt) -> LearningAnswer {
        LearningAnswers.syllablesAnswer(
            count: attempt.word.count, chosen: attempt.chosen, firstTry: attempt.attemptIndex == 1,
            guided: attempt.guided, hebrew: attempt.word.language == .hebrew, englishOnly: LearningRecorder.englishOnly,
            level: attempt.level
        )
    }

    /// A choice in the Magic Lab, Hebrew or English (Android LearningAnswers.labAnswer, EnglishLabAnswers.answer):
    /// the lab works out the area, skill and item (MagicLabLearning) with Android's keys.
    static func magicLabAnswer(_ answer: MagicLabLearningAnswer) -> LearningAnswer? {
        let areas = answer.areas.compactMap(LearningArea.init(rawValue:))
        guard !areas.isEmpty else { return nil }
        return LearningAnswer(
            game: .magicLab, areas: areas, skill: answer.skill, item: answer.item, right: answer.right,
            firstTry: answer.firstTry, helped: answer.helped, lang: answer.lang, chosen: answer.right ? nil : answer.chosen,
            level: answer.level
        )
    }

    /// Minik's Cinema (Android CinemaFragment): a picture dropped on a free place, or the first tap on a feeling for
    /// a question (a feeling tried again is not reported: `countsInLearningProgress`).
    static func cinemaAnswer(_ answer: CinemaAnswer) -> LearningAnswer? {
        guard answer.countsInLearningProgress else { return nil }
        switch answer.kind {
        case .order(let film):
            return LearningAnswers.cinemaOrderAnswer(
                film: film, right: answer.correct, firstTry: answer.firstTry, lang: answer.language
            )
        case .feeling(let asked, let chosen):
            return LearningAnswers.cinemaFeelingAnswer(
                feeling: asked, chosen: chosen, firstTry: answer.firstTry, lang: answer.language
            )
        }
    }

    /// Letter Pairs (Android LetterPairsFragment): two cards chosen, the first card's letter, and the other card's
    /// when they do not match. Every pair is a first try.
    static func pairAnswer(first: SemanticValue, second: SemanticValue) -> LearningAnswer? {
        guard let firstLetter = initialLetter(of: first), let secondLetter = initialLetter(of: second) else { return nil }
        return LearningAnswers.wordGameAnswer(
            game: .letterPairs, item: firstLetter, chosen: secondLetter, right: firstLetter == secondLetter,
            firstTry: true, hebrew: LearningRecorder.learnsHebrew, englishOnly: LearningRecorder.englishOnly,
            level: LearningRecorder.wordLevel
        )
    }

    /// Letter Pairs after its second card: the card chosen before `lastTapped` is the first card.
    static func pairAnswer(session: PairsSession, lastTapped: PairsItemID) -> LearningAnswer? {
        let chosen = [
            session.firstSelectedItemID, session.secondSelectedItemID,
            session.selectedLeftItemID, session.selectedRightItemID
        ].compactMap { $0 }
        guard let earlier = chosen.first(where: { $0 != lastTapped }),
              session.equivalenceSets.indices.contains(earlier.groupIndex),
              session.equivalenceSets.indices.contains(lastTapped.groupIndex) else { return nil }
        return pairAnswer(
            first: session.equivalenceSets[earlier.groupIndex].semanticValue,
            second: session.equivalenceSets[lastTapped.groupIndex].semanticValue
        )
    }

    /// Letter Bridge (Android LetterBridgeFragment.drop): the picture's last letter, the brick's letter; the first
    /// brick tried on a picture is the independent answer.
    static func letterBridgeAnswer(_ attempt: LetterBridgeAttempt, language: LanguageIdentifier) -> LearningAnswer? {
        LearningAnswers.wordGameAnswer(
            game: .letterBridge, item: attempt.word.lastLetter, chosen: attempt.letter, right: attempt.isCorrect,
            firstTry: attempt.attemptIndex == 1, hebrew: language == .hebrew,
            englishOnly: LearningRecorder.englishOnly, level: attempt.level
        )
    }

    // MARK: Names of letters and words

    /// "b" from "language.initialLetter.en.b" (LanguageLetterPairsContentProvider.initialConceptID), else nil.
    static func initialLetter(of value: SemanticValue) -> String? {
        guard case .contentItem(let id) = value else { return nil }
        let prefix = "language.initialLetter."
        guard id.rawValue.hasPrefix(prefix) else { return nil }
        let rest = id.rawValue.dropFirst(prefix.count)
        guard let dot = rest.firstIndex(of: ".") else { return nil }
        let letter = String(rest[rest.index(after: dot)...])
        return letter.isEmpty ? nil : letter
    }

    /// A catalogue word in the learning language (Android's learnedLaguageWordText).
    static func wordText(of id: ContentItemID, hebrew: Bool) -> String? {
        guard let item = wordsByID[id] else { return nil }
        let text = hebrew ? item.hebrewText : item.englishText
        return text.isEmpty ? nil : text
    }

    private static let wordsByID: [ContentItemID: LanguageWordCatalogItem] = {
        var map: [ContentItemID: LanguageWordCatalogItem] = [:]
        for item in LanguageWordCatalog.allItems where map[item.id] == nil {
            map[item.id] = item
        }
        return map
    }()
}

/// Build with Letters, Letter Tower and Letters Soccer report one answer per word (Android learningWord): wrong at
/// its first wrong letter, right when it was spelled without one, both as first tries. A view keeps one tracker.
final class LearningWordAnswerTracker {
    private var wordID: String?
    private var missed = false

    init() {}

    /// A letter placed (`right`) in the word `wordID`; `completesWord`: it was the word's last letter.
    func letter(
        game: LearningGame, wordID: String, word: String, hebrew: Bool, right: Bool, completesWord: Bool
    ) -> LearningAnswer? {
        if wordID != self.wordID {
            self.wordID = wordID
            missed = false
        }
        if !right {
            guard !missed else { return nil }
            missed = true
            return answer(game: game, word: word, hebrew: hebrew, right: false)
        }
        guard completesWord, !missed else { return nil }
        // The next word starts clean even if it is the same word again.
        self.wordID = nil
        return answer(game: game, word: word, hebrew: hebrew, right: true)
    }

    /// The word was finished (Letters Soccer finishes its round after the goal's celebration).
    func wordFinished(game: LearningGame, wordID: String, word: String, hebrew: Bool) -> LearningAnswer? {
        defer {
            self.wordID = nil
            missed = false
        }
        guard wordID != self.wordID || !missed else { return nil }
        return answer(game: game, word: word, hebrew: hebrew, right: true)
    }

    private func answer(game: LearningGame, word: String, hebrew: Bool, right: Bool) -> LearningAnswer? {
        LearningAnswers.wordGameAnswer(
            game: game, item: word, chosen: nil, right: right, firstTry: true, hebrew: hebrew,
            englishOnly: LearningRecorder.englishOnly, level: LearningRecorder.wordLevel
        )
    }

    /// Android's Tower and Soccer decide the language by the word's letters.
    static func hasHebrewLetters(_ text: String) -> Bool {
        text.unicodeScalars.contains { $0.value >= 0x05D0 && $0.value <= 0x05EA }
    }
}
