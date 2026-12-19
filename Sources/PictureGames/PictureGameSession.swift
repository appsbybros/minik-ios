import Foundation

/// One child's turn at a picture game, Android PictureGameSession: the rounds, the child's progress and
/// what is said. MultipleChoiceView shows the cards on the First Letter Pictures page (LanguageChoicePage)
/// and gives its usual feedback, score and Next; this decides what the cards are and what is heard.
@MainActor
final class PictureGameSession: ObservableObject {
    let game: PictureGame
    /// The words' language: the language the child learns (the instruction is in the app's language).
    let language: PictureGameLanguage
    private let speaks: Bool
    private let store: PictureGameProgressStore
    private var generator: PictureRoundGenerator
    private(set) var progress: PictureGameProgress
    private(set) var round: PictureRound
    /// Numbers the rounds of this visit, so every round's challenge and cards have ids of their own.
    private(set) var roundNumber = 1
    private var instructionSaid = false

    /// `speaks` false: nothing is said (the QA scenes).
    init(
        game: PictureGame,
        learnedLanguage: LanguageIdentifier,
        store: PictureGameProgressStore,
        random: PictureGameRandom = PictureGameRandom(),
        speaks: Bool = true
    ) {
        let wordLanguage = PictureGameLanguage(learnedLanguage: learnedLanguage)
        var roundGenerator = PictureRoundGenerator(game: game, language: wordLanguage, random: random)
        let saved = store.loadProgress()
        let first = roundGenerator.next(tier: saved.tier(game))
        self.game = game
        self.language = wordLanguage
        self.speaks = speaks
        self.store = store
        self.generator = roundGenerator
        self.progress = saved
        self.round = first
    }

    func nextRound() {
        round = generator.next(tier: progress.tier(game))
        roundNumber = roundNumber == .max ? 1 : roundNumber + 1
    }

    /// A right answer: it counts towards harder rounds (per child and learned language, kept between visits).
    func answeredRight() {
        progress = progress.withRightAnswer(game)
        store.saveProgress(progress)
    }

    /// Every answer the page reports; Android counts every right answer, after a wrong one too
    /// (WriteScreen.checkAnswer calls answeredRight for each right tap).
    func record(_ attempt: ActivityAttemptData) {
        if attempt.result == .correct {
            answeredRight()
        }
    }

    // MARK: The page.

    /// The current round as the page's only challenge: a wrong tap is tried again or skipped with Next,
    /// a right one goes on to the next round (makeNextSession), as on the word pages.
    func makeChoiceSession() -> MultipleChoiceSession? {
        guard let challenge = Self.challenge(for: round, number: roundNumber, language: language) else { return nil }
        return MultipleChoiceSession(challenges: [challenge], progressionPolicy: .retryUntilCorrect)
    }

    /// Android WriteScreen.nextPictureRound: after a right answer or Next.
    func nextChoiceSession() -> MultipleChoiceSession? {
        nextRound()
        return makeChoiceSession()
    }

    nonisolated static func challenge(for round: PictureRound, number: Int, language: PictureGameLanguage) -> Challenge? {
        let game = round.game
        let learned = language.identifier
        var choices: [Choice] = []
        for index in round.options.indices {
            let word = round.options[index]
            choices.append(Choice(
                id: ChoiceID(rawValue: "pictureGame.\(game.rawValue).\(number).\(index)"),
                representation: picture(word.picture),
                semanticValue: meaning(of: word, game: game, language: language),
                // A wrong tap says the card's word, as on every picture page.
                speechCue: LearningSpeechUtterance(text: word.word, language: learned)
            ))
        }
        // Odd One Out has no picture at the top: the page leaves the prompt out
        // (MultipleChoicePresentation.showsPrompt), and a challenge needs one, so the answer's picture
        // stands in for it unseen.
        let top = round.prompt ?? round.answerWord
        let topWord = round.prompt.map { LearningSpeechUtterance(text: $0.word, language: learned) }
        guard let prompt = Prompt(representations: [picture(top.picture)], speechCue: topWord),
              let difficulty = Difficulty(Double(round.tier) / Double(PictureRoundGenerator.maxTier)) else {
            return nil
        }
        return Challenge(
            id: ChallengeID(rawValue: "pictureGame.\(game.rawValue).\(number)"),
            prompt: prompt,
            choices: choices,
            interaction: .singleChoice,
            validationRule: .exactIdentity,
            expectedAnswer: .semanticValue(meaning(of: round.answerWord, game: game, language: language)),
            primarySkill: PictureGameProgressReporting.skillID(for: game),
            secondarySkills: [],
            curriculumStage: PictureGameProgressReporting.curriculumStage,
            difficulty: difficulty
        )
    }

    nonisolated private static func picture(_ name: String) -> Representation {
        .imageAsset(AssetReference(rawValue: PictureGameAssets.assetName(for: name)))
    }

    nonisolated private static func meaning(of word: PictureWord, game: PictureGame, language: PictureGameLanguage) -> SemanticValue {
        .contentItem(PictureGameProgressReporting.contentItemID(game: game, language: language, picture: word.picture))
    }

    // MARK: What is said.

    /// What MultipleChoiceView says for this game instead of the card words.
    var speechScript: MultipleChoiceSpeechScript {
        MultipleChoiceSpeechScript(
            prompt: { [weak self] _, replay in
                self?.roundSpeech(replay: replay) ?? []
            },
            answer: { [weak self] _, choice, correct, encouragement in
                self?.answerSpeech(choice: choice, correct: correct, encouragement: encouragement) ?? []
            }
        )
    }

    /// The round starts: the instruction the first time only, then the word at the top. The speaker button
    /// (`replay`) says everything: the instruction and the word (the owner, 2026-12-15, Android bfeebf8).
    func roundSpeech(replay: Bool) -> [MultipleChoiceSpokenLine] {
        guard speaks else { return [] }
        var lines: [MultipleChoiceSpokenLine] = []
        if !instructionSaid || replay {
            instructionSaid = true
            lines.append(.instruction)
        }
        if let prompt = round.prompt {
            lines.append(.word(utterance(prompt.word)))
        }
        return lines
    }

    /// A right answer says the tapped picture's word (in Rhymes with encouragement on, the two words that
    /// rhyme), PictureRound.wordsAfterRightAnswer; a wrong one the tapped card's word.
    func answerSpeech(choice: Choice, correct: Bool, encouragement: Bool) -> [LearningSpeechUtterance] {
        guard speaks else { return [] }
        if correct {
            return round.wordsAfterRightAnswer(encouragement: encouragement).map { utterance($0) }
        }
        if let cue = choice.learningSpeechCue {
            return [cue]
        }
        return []
    }

    private func utterance(_ word: String) -> LearningSpeechUtterance {
        LearningSpeechUtterance(text: word, language: language.identifier)
    }
}
