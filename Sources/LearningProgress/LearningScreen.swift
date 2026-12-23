import Foundation

// Android progress/LearningScreen.kt (856ec95, 1013d4b): the Learning Progress screen's choices, apart from the
// views (unit tested).

/// The two small cards: right answers and practice time over the last days.
struct LearningPracticeSummary: Hashable, Sendable {
    /// Right answers out of all answers, or nil before the first answer.
    let accuracy: Int?
    let answers: Int
    /// Average minutes on the days the child played, or nil before the first minute.
    let minutesPerDay: Int?
    let daysPlayed: Int
}

/// What "What to practise?" shows.
enum LearningAdviceState: Hashable, Sendable {
    /// Not one area has enough answers yet: "Minik is still getting to know ...".
    case learningTheChild
    /// Enough answers, nothing worth strengthening.
    case allGood
    case recommendations
}

enum LearningScreen {
    /// The area cards: the English-only apps have no English card (their Letters card is the English letters).
    static func areas(englishOnly: Bool) -> [LearningArea] {
        englishOnly
            ? [.letters, .words, .reading, .math, .feelings]
            : [.letters, .words, .reading, .math, .english, .feelings]
    }

    /// The areas judged from answers (Feelings & Sequence shows what was done instead).
    static func judgedAreas(englishOnly: Bool) -> [LearningArea] {
        areas(englishOnly: englishOnly).filter { $0 != .feelings }
    }

    /// `days`: day ("yyyyMMdd") to its answers and seconds. Only the days from `since` on count.
    static func practiceSummary(daily: [String: (right: Int, wrong: Int)], seconds: [String: Int64], since: String)
        -> LearningPracticeSummary {
        let days = daily.filter { $0.key >= since }
        let right = days.values.reduce(0) { $0 + $1.right }
        let all = right + days.values.reduce(0) { $0 + $1.wrong }
        let played = seconds.filter { $0.key >= since && $0.value > 0 }
        let total = played.values.reduce(Int64(0), +)
        let minutes: Int?
        if !played.isEmpty && total >= 30 {
            minutes = max(1, Int((Double(total) / 60.0 / Double(played.count)).rounded(.toNearestOrAwayFromZero)))
        } else {
            minutes = nil
        }
        return LearningPracticeSummary(
            accuracy: all > 0 ? Int((100.0 * Double(right) / Double(all)).rounded(.toNearestOrAwayFromZero)) : nil,
            answers: all,
            minutesPerDay: minutes,
            daysPlayed: played.count
        )
    }

    /// The same from the store's days (LearningStore.loadDays).
    static func practiceSummary(days: [String: LearningDay], since: String) -> LearningPracticeSummary {
        practiceSummary(
            daily: days.mapValues { (right: $0.right, wrong: $0.wrong) },
            seconds: days.mapValues { Int64($0.seconds.rounded()) },
            since: since
        )
    }

    /// The first day of the small cards' period ("yyyyMMdd"): the last `statsDays` days, today included.
    static func since(now: Date, config: LearningConfig = .default, calendar: Calendar = .current) -> String {
        let start = calendar.date(byAdding: .day, value: -(config.statsDays - 1), to: now) ?? now
        return LearningStore.dayKey(start)
    }

    static func adviceState(
        _ profile: LearningProfile,
        areas: [LearningArea],
        recommendations: [LearningRecommendation],
        config: LearningConfig = .default
    ) -> LearningAdviceState {
        if !recommendations.isEmpty { return .recommendations }
        if areas.contains(where: { LearningRules.summary(profile, $0, config: config).judgement.mastery != .notEnough }) {
            return .allGood
        }
        return .learningTheChild
    }

    /// Whether the suggestion's game must be played in the language it was played in (letters, numbers and shapes
    /// said in Hebrew or English, the Magic Lab in Hebrew). Big · Small · Equal is the same in both.
    static func needsLanguage(_ game: LearningGame) -> Bool {
        game != .bigSmallEqual
    }

    /// The films finished, of `films` (ids), in either learning language.
    static func filmsDone(_ films: [String], hebrewDone: String?, englishDone: String?) -> Int {
        func parse(_ value: String?) -> [String] {
            (value ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        let filmSet = Set(films)
        return Set(parse(hebrewDone) + parse(englishDone)).filter { filmSet.contains($0) }.count
    }

    /// The practice menu's game a suggestion opens (Android practiceOf): every game that reports answers is on the
    /// iOS menu.
    static func activity(of game: LearningGame) -> LanguageActivityKind {
        switch game {
        case .catchLetters: return .catchLetters
        case .letterForms: return .letterForms
        case .catchNumbers: return .catchNumbers
        case .catchShapes: return .catchShapes
        case .magicLab: return .magicLab
        case .bigSmallEqual: return .bigSmallEqual
        case .firstLetterPictures: return .firstLetterPictures
        case .firstLetterChoices: return .firstLetterChoices
        case .letterPairs: return .letterPairs
        case .letterBridge: return .letterBridge
        case .pictureToWord: return .imageToWord
        case .wordToPicture: return .wordToImage
        case .buildWord: return .wordBuild
        case .letterTower: return .tower
        case .letterSoccer: return .soccer
        case .opposites: return .opposites
        case .oddOneOut: return .oddOneOut
        case .syllables: return .syllables
        case .rhymes: return .rhymes
        case .numberBridge: return .numberBridge
        case .shapeBridge: return .shapeBridge
        case .toyStore: return .toyStore
        case .cinema: return .cinema
        }
    }
}

/// A suggestion's Practice: the child, the learning language (nil: keep the one in use) and the game, with its
/// focused round if it has one (Android LearningProgressDialog.PendingOpen).
struct LearningPracticeRequest: Hashable, Sendable {
    let learner: ChildProfileLearner
    let language: LanguageIdentifier?
    let game: LearningGame
    let focus: LearningFocus?

    var activity: LanguageActivityKind { LearningScreen.activity(of: game) }
}
