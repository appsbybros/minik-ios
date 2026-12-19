import Foundation

// What the hub needs to run the Toy Store as Android's ButtonsMenuFragment and ToyStoreFragment
// do: the per-child progress, the points and streak of each Done and Pay, and the analytics
// names. See docs/toy-store-ios-handoff.md.

/// Where the child's level, stars and hard rounds are kept.
protocol ToyStoreProgressStoring: AnyObject {
    func load() -> String?
    func save(_ value: String)
}

/// Android saves "level,stars,hard" under "toyStore_<child slot>". Here the key is swapped per
/// child by ChildProfileStore (ChildProfileStoredKey.learnerKeys lists it).
final class ToyStoreProgressRepository: ToyStoreProgressStoring {
    static let key = "minik.toy-store.progress.v1"

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func load() -> String? {
        userDefaults.string(forKey: storageKey)
    }

    func save(_ value: String) {
        userDefaults.set(value, forKey: storageKey)
    }

    /// Learning Progress (Android a9a3f88, toyStoreEn_<slot>): an English twin while the child learns English.
    private var storageKey: String {
        LearningLanguageProgress.key(Self.key, in: userDefaults)
    }
}

/// A store that forgets: the QA screens use it, so they never change a child's level.
final class ToyStoreMemoryProgressStore: ToyStoreProgressStoring {
    private var value: String?

    init(_ value: String? = nil) {
        self.value = value
    }

    func load() -> String? { value }

    func save(_ value: String) {
        self.value = value
    }
}

/// One checked answer: a Done (the basket) or a Pay (the coins). Android scores each as the
/// other Plus games do (scoreCorrect / scoreWrong) and counts it in the day's outcomes
/// (incDailyOutcome).
enum ToyStoreAnswer: Hashable, Sendable {
    case correct
    case incorrect
}

/// Android ToyStoreFragment.scoreCorrect / scoreWrong: a right Done or Pay is one point and one
/// more in the streak (and the best streak); a wrong one ends the streak and costs no point.
enum ToyStoreRewardMapper {
    static func rewardEvent(
        sourceEventID: UUID,
        product: ProductVariant,
        answer: ToyStoreAnswer,
        occurredAt: Date
    ) -> RewardEvent? {
        guard product == .minikPlus || product == .minikPlusEnglish else { return nil }
        return RewardEvent(
            id: sourceEventID,
            sourceActivityEventID: sourceEventID,
            scope: RewardScope(ownerID: .localDefault, product: product),
            reason: answer == .correct ? .correctAnswer : .incorrectAnswer,
            occurredAt: occurredAt
        )
    }
}

extension RewardPolicy {
    /// ToyStoreFragment: +1 point and +1 streak for a right Done or Pay; a wrong one resets the
    /// streak without taking a point (mistakes are answered gently).
    static var androidToyStoreReference: RewardPolicy {
        RewardPolicy(rules: [
            .correctAnswer: RewardRule(pointsDelta: 1, streakEffect: .increment),
            .incorrectAnswer: RewardRule(pointsDelta: 0, streakEffect: .reset)
        ])!
    }
}

/// The names Android's PracticeAnalytics sends for the game (PracticeKind.TOY_STORE), for the
/// day iOS has analytics: "minik_practice_selected" when the menu card is tapped and
/// "minik_practice_opened" when the game opens, each with practice_mode and screen TOY_STORE.
enum ToyStoreAnalytics {
    static let selectedEvent = "minik_practice_selected"
    static let openedEvent = "minik_practice_opened"
    static let practiceMode = "TOY_STORE"
    static let screen = "TOY_STORE"
}
