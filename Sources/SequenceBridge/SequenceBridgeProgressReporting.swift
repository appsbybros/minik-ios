import Foundation

/// A brick dropped on an empty slot of a Number or Shape Bridge: what the hub turns into points, the streak
/// and Progress & Statistics (Android scoreCorrect / scoreWrong and incDailyOutcome), and what Learning
/// Progress records (Android 03112d5, LearningAnswers.bridgeAnswer; not wired on iOS yet). A brick let go away
/// from the bridge is no attempt: it just goes back to the tray.
struct SequenceBridgeAttempt: Hashable, Sendable {
    let round: SequenceBridgeRound
    /// The learned language: the language the numbers are said in.
    let language: LetterBridgeLanguage
    /// The gap the brick was dropped on.
    let slot: Int
    /// The brick's label: a number, or a shape token "#shape:colour".
    let label: String
    let isCorrect: Bool
    /// 1 for the first brick dropped on this gap in this bridge, then 2, 3 ... (Android's Learning Progress
    /// counts only the first one, `firstTry`).
    let attemptIndex: Int

    var kind: SequenceBridgeKind { round.kind }
    var level: Int { round.level }
    var target: String { round.cells.indices.contains(slot) ? round.cells[slot] : "" }
    var isFirstTry: Bool { attemptIndex == 1 }
}

/// What the hub records for the sequence bridges, in the shapes the other Language activities use (as
/// LetterBridgeProgressReporting): a brick put in its gap is a correct answer (a point and the streak), a
/// brick dropped on the wrong gap a wrong one (the streak ends, no point is lost).
enum SequenceBridgeProgressReporting {
    /// "language." + the LanguageActivityKind raw value the hub gives each game ("numberBridge", "shapeBridge").
    static func activityID(for kind: SequenceBridgeKind) -> ProgressActivityID {
        ProgressActivityID(rawValue: "language.\(kind.activityName)")
    }

    static func skillID(for kind: SequenceBridgeKind) -> SkillID {
        switch kind {
        case .numbers: return SkillID(rawValue: "language.numberSequence")
        case .shapes: return SkillID(rawValue: "language.shapePattern")
        }
    }

    /// A brick matched to its gap. No other mapper takes this family with these activities and skills.
    static let activityFamily: ActivityFamily = .pairs

    /// "numberBridge.he.7" (the missing number) or "shapeBridge.en.AAB" (the pattern).
    static func itemID(for attempt: SequenceBridgeAttempt) -> ActivityItemID {
        let language = attempt.language == .hebrew ? "he" : "en"
        let item = attempt.kind == .numbers ? attempt.target : pattern(of: attempt.round.cells)
        return ActivityItemID(rawValue: "\(attempt.kind.activityName).\(language).\(item.isEmpty ? "-" : item)")
    }

    static func attemptData(for attempt: SequenceBridgeAttempt) -> ActivityAttemptData? {
        ActivityAttemptData(
            itemID: itemID(for: attempt),
            attemptIndex: attempt.attemptIndex,
            result: attempt.isCorrect ? .correct : .incorrect,
            activityFamily: activityFamily,
            skillID: skillID(for: attempt.kind)
        )
    }

    static func activityEvent(
        for attempt: SequenceBridgeAttempt,
        product: ProductVariant,
        sessionID: ActivitySessionID,
        occurredAt: Date = Date()
    ) -> ActivityEvent? {
        guard let data = attemptData(for: attempt) else { return nil }
        return ActivityEvent(
            sessionID: sessionID,
            context: ActivityEventContext(product: product, activityID: activityID(for: attempt.kind), skillID: skillID(for: attempt.kind)),
            kind: .gradedAttempt,
            occurredAt: occurredAt,
            attemptData: data
        )
    }

    // MARK: - Learning Progress (Android 03112d5 LearningAnswers.bridgeAnswer; for the hub to wire later)

    /// A shape bridge's pattern, its letters in order of appearance: "AB", "AAB", "ABB", "ABC" (Android
    /// LearningAnswers.patternOf).
    static func pattern(of cells: [String]) -> String {
        var names: [String: Character] = [:]
        var sequence: [Character] = []
        for cell in cells {
            if names[cell] == nil {
                names[cell] = Character(UnicodeScalar(UInt8(65 + names.count)))
            }
            sequence.append(names[cell] ?? "A")
        }
        guard !sequence.isEmpty else { return "" }
        let period = (1 ... sequence.count).first { p in
            sequence.indices.allSatisfy { sequence[$0] == sequence[$0 % p] }
        } ?? sequence.count
        return String(sequence.prefix(period))
    }

    /// The step of a number bridge (+1, +2, +5, +10, -1), or nil (Android LearningAnswers.bridgeStep).
    static func step(of round: SequenceBridgeRound) -> Int? {
        guard round.cells.count > 1, let a = Int(round.cells[0]), let b = Int(round.cells[1]) else { return nil }
        return b - a
    }

    /// What Android's Learning Progress records for a drop: the game, the skill and the item. Counting by one
    /// is judged by the range of the missing number (or "down"), counting by 2, 5 or 10 by its step, a shape
    /// bridge by its pattern. Its area is Math (and English too for a child who learns English, in a Hebrew
    /// app, for the numbers). Only the first brick tried on a gap is the independent answer (`isFirstTry`).
    static func learningAnswer(for attempt: SequenceBridgeAttempt) -> (game: String, skill: String, item: String)? {
        if attempt.kind == .shapes {
            return ("SHAPE_BRIDGE", "PATTERNS", pattern(of: attempt.round.cells))
        }
        guard let step = step(of: attempt.round), let number = Int(attempt.target) else { return nil }
        let skip = abs(step) != 1
        let item: String
        if skip {
            item = String(abs(step))
        } else if step < 0 {
            item = "down"
        } else if number <= 10 {
            item = "1-10"
        } else if number <= 20 {
            item = "11-20"
        } else {
            item = "21+"
        }
        return ("NUMBER_BRIDGE", skip ? "SKIP_COUNT" : "NUMBER_ORDER", item)
    }
}

/// A sequence bridge drop as a reward: a brick in its gap is a correct answer, a brick on the wrong gap a
/// wrong one (Minik Plus and Minik Plus English only, as the other Language games).
enum SequenceBridgeRewardMapper {
    static func rewardEvent(for activityEvent: ActivityEvent) -> RewardEvent? {
        let activities = SequenceBridgeKind.allCases.map { SequenceBridgeProgressReporting.activityID(for: $0) }
        let skills = SequenceBridgeKind.allCases.map { SequenceBridgeProgressReporting.skillID(for: $0) }
        guard activityEvent.kind == .gradedAttempt,
              activities.contains(activityEvent.context.activityID),
              activityEvent.context.product == .minikPlus || activityEvent.context.product == .minikPlusEnglish,
              let attempt = activityEvent.attemptData,
              attempt.activityFamily == SequenceBridgeProgressReporting.activityFamily,
              let skill = attempt.skillID, skills.contains(skill),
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
    /// Android SequenceBridgeFragment scoreCorrect / scoreWrong: the same as the Letter Bridge's (a brick in
    /// its place is a point and adds to the streak; a wrong drop ends the streak and costs nothing).
    static var androidSequenceBridgeReference: RewardPolicy {
        androidLetterBridgeReference
    }
}
