import Foundation

/// An answer button tapped: what the hub turns into points, the streak and Progress & Statistics (Android
/// scoreCorrect / scoreWrong and incDailyOutcome). A button that was already tried (or is still red from a wrong tap)
/// is no attempt.
struct SyllablesAttempt: Hashable, Sendable {
    let word: SyllablesWord
    /// The number of claps the child chose.
    let chosen: Int
    let isCorrect: Bool
    /// 1 for the first answer to this word, then 2, 3 ...
    let attemptIndex: Int
    let level: Int
    /// Level 1: Minik clapped the parts with the child first (Android LearningAnswers "helped").
    let guided: Bool
}

/// What the hub records for Clap the Syllables, in the shapes the other Language activities use. Android counts a
/// right answer as a point and adds to the streak (scoreCorrect, incDailyOutcome(true)) and a wrong one ends the
/// streak without losing a point (scoreWrong, incDailyOutcome(false)).
///
/// The hub dispatches `attemptData(for:)` with `recordLanguageAttempt(_:activity: .syllables)` (activity id
/// "language.syllables") and gives `SyllablesRewardMapper.rewardEvent(for:)` the
/// `RewardPolicy.androidSyllablesReference` in its reward handler (docs/syllables-ios-handoff.md).
enum SyllablesProgressReporting {
    /// "language." + the LanguageActivityKind raw value the hub opens the game for ("syllables").
    static let activityID = ProgressActivityID(rawValue: "language.syllables")
    /// Hearing a word's syllables and counting them.
    static let skillID = SkillID(rawValue: "language.syllables")
    /// One of 3 or 4 answers. No other mapper takes this activity and skill (the choice mapper takes only its own
    /// routes, and the automatic level evidence needs a vocabulary item, which these attempts do not carry).
    static let activityFamily: ActivityFamily = .multipleChoice

    static func itemID(for word: SyllablesWord) -> ActivityItemID {
        ActivityItemID(rawValue: "syllables.\(word.language.code).\(word.picture)")
    }

    static func attemptData(for attempt: SyllablesAttempt) -> ActivityAttemptData? {
        ActivityAttemptData(
            itemID: itemID(for: attempt.word),
            attemptIndex: attempt.attemptIndex,
            result: attempt.isCorrect ? .correct : .incorrect,
            activityFamily: activityFamily,
            skillID: skillID
        )
    }

    static func activityEvent(
        for attempt: SyllablesAttempt,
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

/// A Clap the Syllables answer as a reward: right is a correct answer, wrong an incorrect one (Minik Plus and Minik
/// Plus English only, as the other Language games).
enum SyllablesRewardMapper {
    static func rewardEvent(for activityEvent: ActivityEvent) -> RewardEvent? {
        guard activityEvent.kind == .gradedAttempt,
              activityEvent.context.activityID == SyllablesProgressReporting.activityID,
              activityEvent.context.product == .minikPlus || activityEvent.context.product == .minikPlusEnglish,
              let attempt = activityEvent.attemptData,
              attempt.activityFamily == SyllablesProgressReporting.activityFamily,
              attempt.skillID == SyllablesProgressReporting.skillID,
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
    /// Android SyllablesFragment: a right answer is a point and adds to the streak (scoreCorrect); a wrong one ends
    /// the streak and costs nothing (scoreWrong).
    static var androidSyllablesReference: RewardPolicy {
        RewardPolicy(rules: [
            .correctAnswer: RewardRule(pointsDelta: 1, streakEffect: .increment),
            .incorrectAnswer: RewardRule(pointsDelta: 0, streakEffect: .reset)
        ])!
    }
}
