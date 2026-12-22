import Foundation

// What the hub needs to run the flying-Minik games as Android's ButtonsMenuFragment and CatchGameFragment do: the
// per-child progress of each game, the points and streak of every tap, the Progress & Statistics events, the
// analytics names, and the Learning Progress answer each tap reports on Android (856ec95, 03112d5; not wired on iOS
// yet). See docs/catch-games-ios-handoff.md.

/// Where a game keeps the child's place (CatchProgress.serialized).
protocol CatchProgressStoring: AnyObject {
    func load(_ game: CatchGameKind, learnsHebrew: Bool) -> String?
    func save(_ value: String, game: CatchGameKind, learnsHebrew: Bool)
}

/// The games' values in UserDefaults: one per game and learned language (Android "catchLettersHe_<slot>",
/// "letterFormsEn_<slot>"...; here the numbers and shapes are kept per learned language too, as the brief asks).
/// They belong to the playing child: ChildProfileStore swaps every key of `learnerKeys` when another child plays.
enum CatchGameStoredKeys {
    static func progress(_ game: CatchGameKind, learnsHebrew: Bool) -> String {
        "minik.catch-\(game.rawValue).progress.v1.\(learnsHebrew ? "he" : "en")"
    }

    /// Every key of both learned languages (ChildProfileStoredKey.learnerKeys must list them all).
    static var learnerKeys: [ChildProfileStoredKey] {
        CatchGameKind.allCases.flatMap { game in
            [true, false].map { hebrew in
                ChildProfileStoredKey(name: progress(game, learnsHebrew: hebrew), kind: .string)
            }
        }
    }
}

final class CatchUserDefaultsProgressStore: CatchProgressStoring {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load(_ game: CatchGameKind, learnsHebrew: Bool) -> String? {
        defaults.string(forKey: CatchGameStoredKeys.progress(game, learnsHebrew: learnsHebrew))
    }

    func save(_ value: String, game: CatchGameKind, learnsHebrew: Bool) {
        defaults.set(value, forKey: CatchGameStoredKeys.progress(game, learnsHebrew: learnsHebrew))
    }
}

/// Keeps nothing after the screen closes: the QA screens and the tests.
final class CatchMemoryProgressStore: CatchProgressStoring {
    private var values: [String: String] = [:]

    init(_ value: String? = nil, game: CatchGameKind = .letters, learnsHebrew: Bool = false) {
        if let value {
            values[CatchGameStoredKeys.progress(game, learnsHebrew: learnsHebrew)] = value
        }
    }

    func load(_ game: CatchGameKind, learnsHebrew: Bool) -> String? {
        values[CatchGameStoredKeys.progress(game, learnsHebrew: learnsHebrew)]
    }

    func save(_ value: String, game: CatchGameKind, learnsHebrew: Bool) {
        values[CatchGameStoredKeys.progress(game, learnsHebrew: learnsHebrew)] = value
    }
}

/// One tap on a flying Minik: what was asked, what was tapped, and whether it was the first tap of the task.
/// Android records every tap (LearningRecorder) and scores it (scoreCorrect, scoreWrong, incDailyOutcome).
struct CatchGameAnswer: Hashable, Sendable {
    let task: CatchTask
    let chosenIndex: Int
    /// No wrong tap before this one in the task.
    let firstTry: Bool
    /// The tap's number in the task, from 1 (ActivityAttemptData counts from 1): the wrong taps before it, plus one.
    let attemptIndex: Int
    /// From the task's start to this tap.
    let responseMilliseconds: Int

    var isCorrect: Bool { task.isRight(chosenIndex) }
}

/// What the hub records for the games, in the shapes the other Language activities use.
enum CatchGameProgressReporting {
    static func activityID(_ game: CatchGameKind) -> ProgressActivityID {
        switch game {
        case .letters: return ProgressActivityID(rawValue: "language.catchLetters")
        case .forms: return ProgressActivityID(rawValue: "language.letterForms")
        case .numbers: return ProgressActivityID(rawValue: "language.catchNumbers")
        case .shapes: return ProgressActivityID(rawValue: "language.catchShapes")
        }
    }

    /// Android LearningSkill of the task (letter_by_ear, print_cursive, upper_lower, number_by_ear, count, shapes).
    static func skillID(_ task: CatchTask) -> SkillID {
        SkillID(rawValue: "language." + CatchLearningAnswers.skill(task))
    }

    /// A Minik tapped among others: the same family as the other choice games of this port.
    static let activityFamily: ActivityFamily = .pairs

    static func itemID(_ task: CatchTask) -> ActivityItemID {
        ActivityItemID(rawValue: "catch.\(task.mode.androidKey).\(task.target)")
    }

    static func attemptData(for answer: CatchGameAnswer) -> ActivityAttemptData? {
        ActivityAttemptData(
            itemID: itemID(answer.task),
            attemptIndex: answer.attemptIndex,
            result: answer.isCorrect ? .correct : .incorrect,
            responseDurationSeconds: answer.responseMilliseconds >= 0 ? Double(answer.responseMilliseconds) / 1000 : nil,
            activityFamily: activityFamily,
            skillID: skillID(answer.task)
        )
    }

    static func activityEvent(
        for answer: CatchGameAnswer,
        product: ProductVariant,
        sessionID: ActivitySessionID,
        occurredAt: Date = Date()
    ) -> ActivityEvent? {
        guard let data = attemptData(for: answer) else { return nil }
        return ActivityEvent(
            sessionID: sessionID,
            context: ActivityEventContext(product: product, activityID: activityID(answer.task.mode.game), skillID: skillID(answer.task)),
            kind: .gradedAttempt,
            occurredAt: occurredAt,
            attemptData: data
        )
    }
}

/// A tap as a reward: the right Minik is a correct answer, a wrong one a wrong answer (Minik Plus and Minik Plus
/// English only, as the other Language games).
enum CatchGameRewardMapper {
    static func rewardEvent(for activityEvent: ActivityEvent) -> RewardEvent? {
        let games = Set(CatchGameKind.allCases.map { CatchGameProgressReporting.activityID($0) })
        guard activityEvent.kind == .gradedAttempt,
              games.contains(activityEvent.context.activityID),
              activityEvent.context.product == .minikPlus || activityEvent.context.product == .minikPlusEnglish,
              let attempt = activityEvent.attemptData,
              attempt.activityFamily == CatchGameProgressReporting.activityFamily,
              attempt.mathLevelID == nil else {
            return nil
        }
        let reason: RewardReason
        switch attempt.result {
        case .correct:
            reason = .correctAnswer
        case .incorrect:
            reason = .incorrectAnswer
        case .skipped:
            return nil
        }
        return RewardEvent(
            id: activityEvent.id,
            sourceActivityEventID: activityEvent.id,
            scope: RewardScope(ownerID: .localDefault, product: activityEvent.context.product),
            reason: reason,
            occurredAt: activityEvent.occurredAt
        )
    }
}

extension RewardPolicy {
    /// Android CatchGameFragment.scoreCorrect / scoreWrong: the right Minik is a point and one more in the streak;
    /// a wrong one ends the streak and costs no point.
    static var androidCatchGamesReference: RewardPolicy {
        RewardPolicy(rules: [
            .correctAnswer: RewardRule(pointsDelta: 1, streakEffect: .increment),
            .incorrectAnswer: RewardRule(pointsDelta: 0, streakEffect: .reset)
        ])!
    }
}

/// The names Android's PracticeAnalytics sends ("minik_practice_selected" on the menu card, "minik_practice_opened"
/// when the game opens), for the day iOS has analytics.
enum CatchGameAnalytics {
    static let selectedEvent = "minik_practice_selected"
    static let openedEvent = "minik_practice_opened"

    static func practiceMode(_ game: CatchGameKind) -> String {
        switch game {
        case .letters: return "CATCH_LETTERS"
        case .forms: return "LETTER_FORMS"
        case .numbers: return "CATCH_NUMBERS"
        case .shapes: return "CATCH_SHAPES"
        }
    }
}

/// Android LearningAnswers.catchAnswer (f322517): the Learning Progress answer of one tap. Pure; the hub wires it
/// when Learning Progress comes to iOS.
struct CatchLearningAnswer: Hashable, Sendable {
    /// Android LearningGame key: catch_letters, letter_forms, catch_numbers, catch_shapes.
    let game: String
    /// Android LearningArea keys: letters, math, english.
    let areas: [String]
    let skill: String
    let item: String
    let right: Bool
    let firstTry: Bool
    /// The forms' introduction shows the answer at the top.
    let helped: Bool
    let lang: String
    /// The wrong id tapped (nil for the right one).
    let chosen: String?
    let level: Int
    /// -1 unless it was the first try.
    let responseMs: Int
}

enum CatchLearningAnswers {
    static func skill(_ task: CatchTask) -> String {
        switch task.mode.game {
        case .letters: return "letter_by_ear"
        case .forms: return task.mode.hebrew ? "print_cursive" : "upper_lower"
        case .numbers: return task.prompt == .count ? "count" : "number_by_ear"
        case .shapes: return "shapes"
        }
    }

    /// `spokenHebrew`: the game speaks Hebrew (the child learns Hebrew). A number or shape said in English counts for
    /// Math and for English (the owner, 2026-12-16), in the Hebrew apps.
    static func answer(
        _ task: CatchTask,
        chosenIndex: Int,
        firstTry: Bool,
        spokenHebrew: Bool,
        englishOnly: Bool,
        responseMs: Int = -1
    ) -> CatchLearningAnswer {
        let right = task.isRight(chosenIndex)
        let chosen = right || chosenIndex < 0 || chosenIndex >= task.choices.count ? nil : task.choices[chosenIndex].id
        let hebrew: Bool
        switch task.mode.game {
        case .letters, .forms: hebrew = task.mode.hebrew
        default: hebrew = spokenHebrew && !englishOnly
        }
        let heardInEnglish = !hebrew && !englishOnly
        // Android languageArea: letters learned in English count for English in the Hebrew apps.
        let letters = !hebrew && !englishOnly ? "english" : "letters"
        let game: String
        let areas: [String]
        switch task.mode.game {
        case .letters:
            game = "catch_letters"
            areas = [letters]
        case .forms:
            game = "letter_forms"
            areas = [letters]
        case .numbers:
            game = "catch_numbers"
            areas = task.prompt != .count && heardInEnglish ? ["math", "english"] : ["math"]
        case .shapes:
            game = "catch_shapes"
            areas = heardInEnglish ? ["math", "english"] : ["math"]
        }
        return CatchLearningAnswer(
            game: game, areas: areas, skill: skill(task), item: task.target, right: right, firstTry: firstTry,
            helped: task.prompt == .meet, lang: hebrew ? "he" : "en", chosen: chosen, level: task.level,
            responseMs: firstTry ? responseMs : -1
        )
    }
}
