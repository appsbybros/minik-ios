import Foundation

/// Where a sequence bridge keeps the child's place: the level, the stars and the hard bridges in a row
/// ("level,stars,hard", LetterBridgeProgress), and the bridges shown lately (their signatures).
protocol SequenceBridgeStore: AnyObject {
    func loadProgress() -> LetterBridgeProgress
    func saveProgress(_ progress: LetterBridgeProgress)
    func loadRecent() -> [String]
    func saveRecent(_ recent: [String])
}

/// The games' values in UserDefaults, per child and per learned language. Android keeps them per child as
/// "numberBridge_<slot>" / "numberBridgeRecent_<slot>" (and "shapeBridge..."), with English twins
/// "numberBridgeEn_<slot>" for a child who learns English (a9a3f88: "in English everything starts from the
/// beginning"). Here the learned language is part of the key; ChildProfileStore swaps every key of
/// `learnerKeys` when another child plays.
enum SequenceBridgeStoredKeys {
    static func progress(_ kind: SequenceBridgeKind, language: LetterBridgeLanguage) -> String {
        "minik.\(base(kind)).progress.v1.\(code(language))"
    }

    static func recent(_ kind: SequenceBridgeKind, language: LetterBridgeLanguage) -> String {
        "minik.\(base(kind)).recent.v1.\(code(language))"
    }

    /// The per-child keys: both games, both learned languages (ChildProfileStoredKey.learnerKeys(for:) lists them).
    static var learnerKeys: [ChildProfileStoredKey] {
        SequenceBridgeKind.allCases.flatMap { kind in
            LetterBridgeLanguage.allCases.flatMap { language in
                [
                    ChildProfileStoredKey(name: progress(kind, language: language), kind: .string),
                    ChildProfileStoredKey(name: recent(kind, language: language), kind: .string)
                ]
            }
        }
    }

    /// Android: `split(";").filter { it.isNotBlank() }` (a signature holds "," and "|").
    static func parseRecent(_ value: String?) -> [String] {
        guard let value else { return [] }
        return value.split(separator: ";", omittingEmptySubsequences: false)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static func base(_ kind: SequenceBridgeKind) -> String {
        switch kind {
        case .numbers: return "number-bridge"
        case .shapes: return "shape-bridge"
        }
    }

    private static func code(_ language: LetterBridgeLanguage) -> String {
        language == .hebrew ? "he" : "en"
    }
}

final class SequenceBridgeUserDefaultsStore: SequenceBridgeStore {
    private let defaults: UserDefaults
    private let kind: SequenceBridgeKind
    private let progressKey: String
    private let recentKey: String

    init(kind: SequenceBridgeKind, language: LetterBridgeLanguage, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.kind = kind
        progressKey = SequenceBridgeStoredKeys.progress(kind, language: language)
        recentKey = SequenceBridgeStoredKeys.recent(kind, language: language)
    }

    func loadProgress() -> LetterBridgeProgress {
        LetterBridgeProgress.parse(defaults.string(forKey: progressKey), maxLevel: kind.maxLevel)
    }

    func saveProgress(_ progress: LetterBridgeProgress) {
        defaults.set(progress.serialized, forKey: progressKey)
    }

    func loadRecent() -> [String] {
        SequenceBridgeStoredKeys.parseRecent(defaults.string(forKey: recentKey))
    }

    func saveRecent(_ recent: [String]) {
        defaults.set(recent.joined(separator: ";"), forKey: recentKey)
    }
}

/// Keeps nothing after the screen closes: the QA screens and the tests.
final class SequenceBridgeMemoryStore: SequenceBridgeStore {
    private(set) var progress: LetterBridgeProgress
    private(set) var recent: [String]

    init(progress: LetterBridgeProgress = LetterBridgeProgress(), recent: [String] = []) {
        self.progress = progress
        self.recent = recent
    }

    func loadProgress() -> LetterBridgeProgress { progress }
    func saveProgress(_ progress: LetterBridgeProgress) { self.progress = progress }
    func loadRecent() -> [String] { recent }
    func saveRecent(_ recent: [String]) { self.recent = recent }
}
