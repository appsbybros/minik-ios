import Foundation

/// The picture-choice practices built on the First Letter Pictures page (Android WriteScreen,
/// Screen.SELECT_FROM_PICTURES, commit 4241394): the same board, four picture cards, feedback and
/// score; only what is asked changes (the owner's plan of 2026-12-10, "תוספות למיניק"). None of them
/// shows a written word: the words are only heard.
///
/// - `rhymes` (Letters): a picture at the top is said aloud; the child finds the one picture that rhymes with it.
/// - `opposites` (Thinking): a picture at the top (big, hot, day...); the child finds the picture of its opposite.
/// - `oddOneOut` (Thinking): no top picture; three pictures belong together and the child finds the fourth.
///
/// The raw values are the hub's LanguageActivityKind raw values ("language.rhymes" and so on).
enum PictureGame: String, CaseIterable, Hashable, Sendable {
    case rhymes
    case opposites
    case oddOneOut

    /// Android PictureGame.progressCode: the game's name in the saved progress ("r=12;o=3;x=0").
    var progressCode: String {
        switch self {
        case .rhymes: return "r"
        case .opposites: return "o"
        case .oddOneOut: return "x"
        }
    }

    /// The page's instruction (Android picture_rhymes_instruction, picture_opposites_instruction,
    /// picture_odd_one_out_instruction), in the interface language.
    var instructionKey: String.LocalizationValue {
        switch self {
        case .rhymes: return "pictureGames.rhymes.instruction"
        case .opposites: return "pictureGames.opposites.instruction"
        case .oddOneOut: return "pictureGames.oddOneOut.instruction"
        }
    }

    /// Odd One Out has no picture at the top.
    var hasPrompt: Bool { self != .oddOneOut }
}

/// The language of the words the child hears: the language the child learns (Hebrew or English).
enum PictureGameLanguage: String, CaseIterable, Hashable, Sendable {
    case hebrew
    case english

    init(learnedLanguage: LanguageIdentifier) {
        self = learnedLanguage == .hebrew ? .hebrew : .english
    }

    var identifier: LanguageIdentifier { self == .hebrew ? .hebrew : .english }

    /// "he" or "en", in item ids and saved keys.
    var code: String { self == .hebrew ? "he" : "en" }
}

/// A picture (its Android drawable's name, PictureGameAssets maps it to the iOS image set) and the word
/// said for it.
struct PictureWord: Hashable, Sendable {
    let picture: String
    let word: String
}

/// One round: `prompt` is the picture at the top (nil in Odd One Out), `options` the four cards and
/// `answer` the index of the right one. `key` names what the round asks about (a rhyme family, an
/// opposite pair, an odd-one-out set), so the next round can ask about something else; `tier` is its
/// difficulty (0 easiest, 2 hardest).
struct PictureRound: Hashable, Sendable {
    let game: PictureGame
    let prompt: PictureWord?
    let options: [PictureWord]
    let answer: Int
    let key: String
    let tier: Int

    var answerWord: PictureWord { options[answer] }

    /// The words said after the right picture is tapped (the owner's notes of 2026-12-15): the tapped
    /// picture's word, and only in Rhymes with the parents' encouragement messages on, the top word before
    /// it (the two words that rhyme). Opposites never says the top word again; Odd One Out has none. With
    /// encouragement off the next round waits until this word is said.
    func wordsAfterRightAnswer(encouragement: Bool) -> [String] {
        if game == .rhymes, encouragement, let prompt {
            return [prompt.word, answerWord.word]
        }
        return [answerWord.word]
    }
}

/// How far a child got in each picture game: the number of right answers so far, which sets the
/// difficulty. Stored per child and learned language as one string (PictureGameStoredKeys), e.g.
/// "r=12;o=3;x=0", as Android keeps "pictureGames_<slot>" (and "pictureGamesEn_<slot>").
struct PictureGameProgress: Hashable, Sendable {
    /// Right answers needed for the middle and the hardest difficulty.
    static let middleFrom = 8
    static let hardestFrom = 20

    private var counts: [PictureGame: Int]

    init(rightAnswers: [PictureGame: Int] = [:]) {
        counts = rightAnswers
    }

    func rightAnswers(_ game: PictureGame) -> Int { counts[game] ?? 0 }

    func withRightAnswer(_ game: PictureGame) -> PictureGameProgress {
        var next = counts
        let current = rightAnswers(game)
        next[game] = current == .max ? current : current + 1
        return PictureGameProgress(rightAnswers: next)
    }

    func tier(_ game: PictureGame) -> Int { Self.tier(forRightAnswers: rightAnswers(game)) }

    static func tier(forRightAnswers rightAnswers: Int) -> Int {
        if rightAnswers >= hardestFrom { return 2 }
        if rightAnswers >= middleFrom { return 1 }
        return 0
    }

    var serialized: String {
        PictureGame.allCases.map { "\($0.progressCode)=\(rightAnswers($0))" }.joined(separator: ";")
    }

    /// Android PictureGameProgress.parse: unknown games and unreadable parts are left out; a negative
    /// count is 0.
    static func parse(_ text: String?) -> PictureGameProgress {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return PictureGameProgress()
        }
        var counts: [PictureGame: Int] = [:]
        for part in text.split(separator: ";", omittingEmptySubsequences: false) {
            let pieces = part.split(separator: "=", omittingEmptySubsequences: false)
            guard pieces.count == 2 else { continue }
            let code = pieces[0].trimmingCharacters(in: .whitespaces)
            guard let game = PictureGame.allCases.first(where: { $0.progressCode == code }),
                  let value = Int(pieces[1].trimmingCharacters(in: .whitespaces)) else { continue }
            counts[game] = max(0, value)
        }
        return PictureGameProgress(rightAnswers: counts)
    }
}
