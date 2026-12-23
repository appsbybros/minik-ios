import Foundation

// What the hub needs to run Minik's Cinema as Android's ButtonsMenuFragment and CinemaFragment do: the films a child
// finished (per child and per learning language), the points and streak of each answer, what Learning Progress is
// told, and the analytics names. See docs/cinema-ios-handoff.md.

/// Where the films a child finished are kept ("birthday_gift,first_day_of_school").
protocol CinemaProgressStoring: AnyObject {
    func load() -> String?
    func save(_ value: String)
}

/// Android saves the finished films under LearningProgress.key("cinema_") + the child's slot (a9a3f88): "cinema_<slot>"
/// is the Hebrew progress and "cinemaEn_<slot>" the English one, so a child who learns both keeps a gold star per
/// language; the English-only apps keep their (English) progress under "cinema_<slot>". Here the same two keys, swapped
/// per child by ChildProfileStore (ChildProfileStoredKey.learnerKeys lists both).
final class CinemaProgressRepository: CinemaProgressStoring {
    static let key = "minik.cinema.completed.v1"
    static let englishKey = "minik.cinema.completed.v1.en"

    /// Android LearningProgress.keyFor("cinema_", learnsHebrew, englishOnly).
    static func key(learnsHebrew: Bool, englishOnly: Bool) -> String {
        englishOnly || learnsHebrew ? key : englishKey
    }

    private let userDefaults: UserDefaults
    private let key: String

    init(learnedLanguage: LanguageIdentifier, englishOnly: Bool, userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        key = Self.key(learnsHebrew: learnedLanguage == .hebrew, englishOnly: englishOnly)
    }

    func load() -> String? { userDefaults.string(forKey: key) }

    func save(_ value: String) { userDefaults.set(value, forKey: key) }
}

/// A store that forgets: the QA screens use it, so they never change a child's stars.
final class CinemaMemoryProgressStore: CinemaProgressStoring {
    private var value: String?

    init(_ value: String? = nil) { self.value = value }

    func load() -> String? { value }

    func save(_ value: String) { self.value = value }
}

/// One answer of the Cinema: a story picture dropped on a place (right or wrong; a full place is not an answer) or a
/// feeling chosen. Android scores each (scoreCorrect / scoreWrong), counts it in the day's outcomes (incDailyOutcome)
/// and tells Learning Progress (LearningAnswers.cinemaOrderAnswer / cinemaFeelingAnswer).
struct CinemaAnswer: Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        /// A picture of `film` on a place: Learning Progress skill STORY_ORDER, item the film's id.
        case order(film: String)
        /// A feeling question: skill FEELINGS, item the right feeling, `chosen` the feeling the child chose.
        case feeling(answer: String, chosen: String)
    }

    let kind: Kind
    let correct: Bool
    /// The first try (a picture's first drop in this game; a question's first feeling), the independent answer.
    let firstTry: Bool
    /// Android counts a feeling once per question in Learning Progress (a wrong card tapped again is not counted
    /// twice); points, streak and the day's outcomes count every tap.
    let countsInLearningProgress: Bool
    /// The film's language: "he" or "en".
    let language: String
}

/// Android CinemaFragment.scoreCorrect / scoreWrong: a right picture or feeling is one point and one more in the
/// streak (and the best streak); a wrong one ends the streak and costs no point.
enum CinemaRewardMapper {
    static func rewardEvent(
        sourceEventID: UUID,
        product: ProductVariant,
        answer: CinemaAnswer,
        occurredAt: Date
    ) -> RewardEvent? {
        guard product == .minikPlus || product == .minikPlusEnglish else { return nil }
        return RewardEvent(
            id: sourceEventID,
            sourceActivityEventID: sourceEventID,
            scope: RewardScope(ownerID: .localDefault, product: product),
            reason: answer.correct ? .correctAnswer : .incorrectAnswer,
            occurredAt: occurredAt
        )
    }
}

extension RewardPolicy {
    /// CinemaFragment: +1 point and +1 streak for a right picture or feeling; a wrong one resets the streak without
    /// taking a point (mistakes are answered gently).
    static var androidCinemaReference: RewardPolicy {
        RewardPolicy(rules: [
            .correctAnswer: RewardRule(pointsDelta: 1, streakEffect: .increment),
            .incorrectAnswer: RewardRule(pointsDelta: 0, streakEffect: .reset)
        ])!
    }
}

/// The names Android's PracticeAnalytics sends for the game (PracticeKind.CINEMA), for the day iOS has analytics:
/// "minik_practice_selected" when the menu card is tapped and "minik_practice_opened" when the game opens, each with
/// practice_mode and screen CINEMA.
enum CinemaAnalytics {
    static let selectedEvent = "minik_practice_selected"
    static let openedEvent = "minik_practice_opened"
    static let practiceMode = "CINEMA"
    static let screen = "CINEMA"
}
