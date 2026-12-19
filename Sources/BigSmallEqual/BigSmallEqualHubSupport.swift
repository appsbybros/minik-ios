import Foundation

// What the hub needs to run Big · Small · Equal as Android's ButtonsMenuFragment and BigSmallEqualFragment do:
// the child's place in the game (per child and per learned language), the points and streak of every sign put
// in the middle square, Progress & Statistics, Learning Progress and the analytics names. See
// docs/big-small-equal-ios-handoff.md.

// MARK: - The child's place

/// Where the stage and the right answers in it are kept.
protocol BigSmallEqualProgressStoring: AnyObject {
    func load() -> BigSmallEqualProgress
    func save(_ progress: BigSmallEqualProgress)
}

/// The game's values in UserDefaults. Android keeps "stage,correct" per child and per learned language
/// (LearningProgress.key("bigSmallEqual_") + child slot: Hebrew and English apart); here the learned language
/// is in the key and ChildProfileStore swaps both keys per child (`learnerKeys`).
enum BigSmallEqualStoredKeys {
    static let progressPrefix = "minik.big-small-equal.progress.v1"
    static let hebrewProgress = progressPrefix + ".he"
    static let englishProgress = progressPrefix + ".en"

    /// The key for the learned `language`: Hebrew, or English for every other language (English Only too).
    static func progress(for language: LanguageIdentifier) -> String {
        language == .hebrew ? hebrewProgress : englishProgress
    }

    /// The per-child keys (`ChildProfileStoredKey.learnerKeys(for:)` must list them; the tests check the names).
    static var learnerKeys: [ChildProfileStoredKey] {
        [
            ChildProfileStoredKey(name: hebrewProgress, kind: .string),
            ChildProfileStoredKey(name: englishProgress, kind: .string)
        ]
    }
}

final class BigSmallEqualUserDefaultsStore: BigSmallEqualProgressStoring {
    private let defaults: UserDefaults
    private let key: String

    init(language: LanguageIdentifier, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.key = BigSmallEqualStoredKeys.progress(for: language)
    }

    func load() -> BigSmallEqualProgress {
        BigSmallEqualProgress.parse(defaults.string(forKey: key))
    }

    func save(_ progress: BigSmallEqualProgress) {
        defaults.set(progress.serialized, forKey: key)
    }
}

/// Keeps nothing after the screen closes: the QA screens and the tests.
final class BigSmallEqualMemoryStore: BigSmallEqualProgressStoring {
    private(set) var progress: BigSmallEqualProgress

    init(_ progress: BigSmallEqualProgress = BigSmallEqualProgress()) {
        self.progress = progress
    }

    func load() -> BigSmallEqualProgress { progress }
    func save(_ progress: BigSmallEqualProgress) { self.progress = progress }
}

// MARK: - One answer

/// A sign put in the middle square (tapped, or let go over it): Android scores it as the other Plus games
/// (scoreCorrect / scoreWrong, incDailyOutcome) and records it for Learning Progress (LearningAnswers.bseAnswer,
/// 856ec95).
struct BigSmallEqualAttempt: Hashable, Sendable {
    let exercise: BigSmallEqualExercise
    /// The sign the child put in the middle square.
    let chosen: BigSmallEqualSign
    let isCorrect: Bool
    /// 1 for the first sign put in on this exercise, then 2, 3 ... (Android firstTry = wrongTries == 0).
    let attemptIndex: Int
    /// The stage it was played in: 1 to 3, or 4 for the mix (Android level = progress.stage).
    let stage: Int
    /// The interface language was Hebrew (Android spokenHebrew: the instructions were said in Hebrew).
    let spokenHebrew: Bool

    var isFirstTry: Bool { attemptIndex == 1 }

    /// Learning Progress's item: "objects", "numbers" or "big_numbers".
    var learningItem: String { exercise.kind.rawValue }

    /// Learning Progress's wrong choice: "<answer>_<chosen>" ("less_greater"), nil for a right one.
    var learningChosen: String? {
        isCorrect ? nil : "\(exercise.answer.rawValue)_\(chosen.rawValue)"
    }
}

// MARK: - Progress & Statistics and rewards

/// What the hub records for the game, in the shapes the other activities use. A right sign is a correct answer
/// (a point and the streak), a wrong one ends the streak and costs no point.
///
/// The hub dispatches `activityEvent(for:product:sessionID:)` through its ActivityOutcomeDispatcher and gives
/// `BigSmallEqualRewardMapper.rewardEvent(for:)` the `RewardPolicy.androidBigSmallEqualReference`.
enum BigSmallEqualProgressReporting {
    /// "language." + the LanguageActivityKind raw value the hub gives the game ("bigSmallEqual").
    static let activityID = ProgressActivityID(rawValue: "language.bigSmallEqual")
    /// Comparing two amounts or numbers (Android LearningSkill.COMPARE).
    static let skillID = SkillID(rawValue: "math.compare")
    /// A sign matched to two squares. No other mapper takes this family with this activity and skill, and it
    /// feeds no language evidence (multipleChoice would).
    static let activityFamily: ActivityFamily = .pairs

    /// "bigSmallEqual.numbers.4.6": the kind and the two numbers (the same exercise has the same item).
    static func itemID(for exercise: BigSmallEqualExercise) -> ActivityItemID {
        ActivityItemID(rawValue: "bigSmallEqual.\(exercise.kind.rawValue).\(exercise.left).\(exercise.right)")
    }

    static func attemptData(for attempt: BigSmallEqualAttempt) -> ActivityAttemptData? {
        ActivityAttemptData(
            itemID: itemID(for: attempt.exercise),
            attemptIndex: attempt.attemptIndex,
            result: attempt.isCorrect ? .correct : .incorrect,
            activityFamily: activityFamily,
            skillID: skillID
        )
    }

    static func activityEvent(
        for attempt: BigSmallEqualAttempt,
        product: ProductVariant,
        sessionID: ActivitySessionID,
        occurredAt: Date = Date()
    ) -> ActivityEvent? {
        guard let data = attemptData(for: attempt) else { return nil }
        return ActivityEvent(
            sessionID: sessionID,
            context: ActivityEventContext(product: product, activityID: activityID, skillID: skillID),
            kind: .gradedAttempt,
            occurredAt: occurredAt,
            attemptData: data
        )
    }
}

/// A sign in the middle square as a reward (Minik Plus and Minik Plus English only, as Android's Plus games).
enum BigSmallEqualRewardMapper {
    static func rewardEvent(for activityEvent: ActivityEvent) -> RewardEvent? {
        guard activityEvent.kind == .gradedAttempt,
              activityEvent.context.activityID == BigSmallEqualProgressReporting.activityID,
              activityEvent.context.product == .minikPlus || activityEvent.context.product == .minikPlusEnglish,
              let attempt = activityEvent.attemptData,
              attempt.activityFamily == BigSmallEqualProgressReporting.activityFamily,
              attempt.skillID == BigSmallEqualProgressReporting.skillID,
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
    /// BigSmallEqualFragment.scoreCorrect / scoreWrong: a right sign is a point and one more in the streak; a
    /// wrong one ends the streak and costs nothing ("no points lost, no limit on tries", the owner).
    static var androidBigSmallEqualReference: RewardPolicy {
        RewardPolicy(rules: [
            .correctAnswer: RewardRule(pointsDelta: 1, streakEffect: .increment),
            .incorrectAnswer: RewardRule(pointsDelta: 0, streakEffect: .reset)
        ])!
    }
}

/// The names Android's PracticeAnalytics sends for the game (PracticeKind.BIG_SMALL_EQUAL), for the day iOS has
/// analytics: "minik_practice_selected" when the menu card is tapped and "minik_practice_opened" when the game
/// opens, each with practice_mode and screen BIG_SMALL_EQUAL.
enum BigSmallEqualAnalytics {
    static let selectedEvent = "minik_practice_selected"
    static let openedEvent = "minik_practice_opened"
    static let practiceMode = "BIG_SMALL_EQUAL"
    static let screen = "BIG_SMALL_EQUAL"
}
