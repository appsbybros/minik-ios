import Foundation

/// What the hub records for Letter Bridge, in the shapes the other Language activities use. Android counts a
/// brick put in its place as a correct answer (a point and the streak, scoreCorrect, incDailyOutcome(true))
/// and a brick dropped on the wrong slot as a wrong one: the streak ends but no point is lost (scoreWrong,
/// incDailyOutcome(false)). Bricks let go away from the bridge are no answer.
///
/// The hub dispatches `activityEvent(for:)` through its ActivityOutcomeDispatcher and gives
/// `LetterBridgeRewardMapper.rewardEvent(for:)` the `RewardPolicy.androidLetterBridgeReference` in its
/// reward handler (docs/letter-bridge-ios-handoff.md).
enum LetterBridgeProgressReporting {
    /// "language." + the LanguageActivityKind raw value the hub gives the game ("letterBridge").
    static let activityID = ProgressActivityID(rawValue: "language.letterBridge")
    /// Hearing a word's last sound and finding its letter.
    static let skillID = SkillID(rawValue: "language.lastLetter")
    /// A brick matched to its picture. No other mapper takes this family with this activity and skill.
    static let activityFamily: ActivityFamily = .pairs

    static func itemID(for word: LetterBridgeWord) -> ActivityItemID {
        let language = word.language == .hebrew ? "he" : "en"
        return ActivityItemID(rawValue: "letterBridge.\(language).\(word.picture)")
    }

    static func attemptData(for attempt: LetterBridgeAttempt) -> ActivityAttemptData? {
        ActivityAttemptData(
            itemID: itemID(for: attempt.word),
            attemptIndex: attempt.attemptIndex,
            result: attempt.isCorrect ? .correct : .incorrect,
            activityFamily: activityFamily,
            skillID: skillID
        )
    }

    static func activityEvent(
        for attempt: LetterBridgeAttempt,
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

/// A Letter Bridge drop as a reward: a brick in its place is a correct answer, a brick on the wrong slot a
/// wrong one (Minik Plus and Minik Plus English only, as the other Language games).
enum LetterBridgeRewardMapper {
    static func rewardEvent(for activityEvent: ActivityEvent) -> RewardEvent? {
        guard activityEvent.kind == .gradedAttempt,
              activityEvent.context.activityID == LetterBridgeProgressReporting.activityID,
              activityEvent.context.product == .minikPlus || activityEvent.context.product == .minikPlusEnglish,
              let attempt = activityEvent.attemptData,
              attempt.activityFamily == LetterBridgeProgressReporting.activityFamily,
              attempt.skillID == LetterBridgeProgressReporting.skillID,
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
    /// Android LetterBridgeFragment: a brick in its place is a point and adds to the streak; a wrong drop
    /// ends the streak and costs nothing ("the spec asks for a gentle answer to mistakes").
    static var androidLetterBridgeReference: RewardPolicy {
        RewardPolicy(rules: [
            .correctAnswer: RewardRule(pointsDelta: 1, streakEffect: .increment),
            .incorrectAnswer: RewardRule(pointsDelta: 0, streakEffect: .reset)
        ])!
    }
}
