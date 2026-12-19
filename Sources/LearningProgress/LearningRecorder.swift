import Foundation
import UIKit

/// THE reporting API of Learning Progress (Android LearningRecorder): the one place a game reports an answer.
///
///     LearningRecorder.record(LearningAnswers.wordGameAnswer(game: .letterBridge, item: "ת", chosen: "ל",
///         right: false, firstTry: true, hebrew: LearningRecorder.learnsHebrew,
///         englishOnly: LearningRecorder.englishOnly, level: 2))
///
/// It files the answer under the playing child (the guest, or the child's permanent UUID), in the background: it
/// never slows a game down and never throws into it. Only Minik Plus and Minik Plus English keep anything; in the
/// other apps `record` does nothing. A game reports every answer, right or wrong, with `firstTry` true only for the
/// child's first answer to that question (Android's own rule per game is listed in docs/plus-progress-ios-handoff.md).
///
/// The hub keeps the context up to date (`configure`): the product, the playing child and the learning language.
/// Games read `learnsHebrew` and `englishOnly` for their answers' language, and `wordLevel` for the word games' level.
enum LearningRecorder {
    private static let lock = NSLock()
    private static var state = State()

    private struct State {
        var enabled = false
        var englishOnly = false
        var learnsHebrew = false
        var childID = guestID
        var wordLevel = 1
        var practiceStarted: Date?
        var practiceChild = guestID
        var observing = false
    }

    /// Android ChildIds.GUEST: the record of the child playing without a profile.
    static let guestID = "guest"

    /// The store the answers go to (the tests give their own).
    static var store: LearningStore = .shared

    /// The apps with the Learning Progress screen (Android BuildConfig.LEARNING_PROGRESS).
    static func isAvailable(in product: ProductVariant) -> Bool {
        product == .minikPlus || product == .minikPlusEnglish
    }

    /// The record id of a learner: "guest", or the child's UUID (Android ChildIds: a permanent id per child).
    static func childID(for learner: ChildProfileLearner) -> String {
        switch learner {
        case .guest: return guestID
        case .child(let id): return id.uuidString
        }
    }

    /// The hub's context. `learnedLanguage`: the language the child learns now; `wordLevel`: the word level (A = 1).
    static func configure(
        product: ProductVariant, learner: ChildProfileLearner, learnedLanguage: LanguageIdentifier, wordLevel: Int
    ) {
        lock.lock()
        state.enabled = isAvailable(in: product)
        state.englishOnly = product == .minikPlusEnglish
        state.learnsHebrew = product != .minikPlusEnglish && learnedLanguage == .hebrew
        state.childID = childID(for: learner)
        state.wordLevel = max(1, wordLevel)
        let startObserving = state.enabled && !state.observing
        if startObserving { state.observing = true }
        lock.unlock()
        if startObserving {
            // Android LearningStore.flush when the app stops: what waits is written when the app leaves.
            NotificationCenter.default.addObserver(
                forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: nil
            ) { _ in
                LearningRecorder.store.flush()
            }
        }
    }

    static var enabled: Bool { read { $0.enabled } }
    /// Minik Plus English (Android DeviceStatusManager.englishOnly).
    static var englishOnly: Bool { read { $0.englishOnly } }
    /// The child learns Hebrew now (Android LearningLanguage.learnsHebrew; never in Minik Plus English).
    static var learnsHebrew: Bool { read { $0.learnsHebrew } }
    /// The playing child's record id.
    static var currentChildID: String { read { $0.childID } }
    /// The word level, A = 1 ... E = 5 (Android DeviceStatusManager.userCurrentLevel.ordinal + 1).
    static var wordLevel: Int { read { $0.wordLevel } }

    /// Reports one answer (nil: nothing to report). Also counts it for the day's accuracy card.
    static func record(_ answer: LearningAnswer?, at date: Date = Date()) {
        guard let answer else { return }
        let context = read { ($0.enabled, $0.childID) }
        guard context.0 else { return }
        let time = Int64((date.timeIntervalSince1970 * 1000).rounded())
        store.add(answer, childID: context.1, time: time)
        store.addToDay(childID: context.1, day: LearningStore.dayKey(date), right: answer.right, seconds: 0)
    }

    /// A game screen opened (true) or closed, or the app left or came back (Android's practice seconds per day):
    /// the time in between counts for the playing child's day.
    static func practiceVisible(_ visible: Bool, at date: Date = Date()) {
        lock.lock()
        let enabled = state.enabled
        var finished: (Date, String)?
        if visible {
            if state.practiceStarted == nil {
                state.practiceStarted = date
                state.practiceChild = state.childID
            }
        } else if let started = state.practiceStarted {
            finished = (started, state.practiceChild)
            state.practiceStarted = nil
        }
        lock.unlock()
        guard enabled, let finished else { return }
        let child = finished.1
        var from = finished.0
        let calendar = Calendar.current
        // Split at midnight, so each day keeps its own minutes.
        while from < date {
            let nextDay = calendar.startOfDay(for: from).addingTimeInterval(36 * 3600)
            let dayEnd = min(date, calendar.startOfDay(for: nextDay))
            let seconds = dayEnd.timeIntervalSince(from)
            if seconds > 0 {
                store.addToDay(childID: child, day: LearningStore.dayKey(from), right: nil, seconds: seconds)
            }
            if dayEnd <= from { break }
            from = dayEnd
        }
    }

    /// A child was removed: its learning record goes with it (Android LearningStore.deleteChild).
    static func deleteRecord(of learner: ChildProfileLearner) {
        store.deleteChild(childID(for: learner))
    }

    private static func read<T>(_ body: (State) -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body(state)
    }
}
