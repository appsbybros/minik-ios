import Foundation

/// Where the game keeps the child's place: the level, the stars and the hard bridges in a row
/// ("level,stars,hard"), and the pictures shown lately. Android saves them per child as
/// letterBridge_<slot> and letterBridgeRecent_<slot> (LetterBridgeFragment).
protocol LetterBridgeStore: AnyObject {
    func loadProgress() -> LetterBridgeProgress
    func saveProgress(_ progress: LetterBridgeProgress)
    func loadRecent() -> [String]
    func saveRecent(_ recent: [String])
}

/// The game's two values in UserDefaults. They belong to the playing child: ChildProfileStore swaps every
/// key of `ChildProfileStoredKey.learnerKeys(for:)` when another child plays, and both are listed there.
enum LetterBridgeStoredKeys {
    static let progress = "minik.letter-bridge.progress.v1"
    static let recent = "minik.letter-bridge.recent.v1"

    /// The per-child keys (`ChildProfileStoredKey.learnerKeys(for:)` lists them; the tests check it).
    static var learnerKeys: [ChildProfileStoredKey] {
        [
            ChildProfileStoredKey(name: progress, kind: .string),
            ChildProfileStoredKey(name: recent, kind: .string)
        ]
    }

    /// Android: `split(",").filter { it.isNotBlank() }`.
    static func parseRecent(_ value: String?) -> [String] {
        guard let value else { return [] }
        return value.split(separator: ",", omittingEmptySubsequences: false)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

final class LetterBridgeUserDefaultsStore: LetterBridgeStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadProgress() -> LetterBridgeProgress {
        LetterBridgeProgress.parse(defaults.string(forKey: key(LetterBridgeStoredKeys.progress)))
    }

    func saveProgress(_ progress: LetterBridgeProgress) {
        defaults.set(progress.serialized, forKey: key(LetterBridgeStoredKeys.progress))
    }

    func loadRecent() -> [String] {
        LetterBridgeStoredKeys.parseRecent(defaults.string(forKey: key(LetterBridgeStoredKeys.recent)))
    }

    func saveRecent(_ recent: [String]) {
        defaults.set(recent.joined(separator: ","), forKey: key(LetterBridgeStoredKeys.recent))
    }

    /// Learning Progress (Android a9a3f88, letterBridgeEn_<slot>): English twins while the child learns English.
    private func key(_ base: String) -> String {
        LearningLanguageProgress.key(base, in: defaults)
    }
}

/// Keeps nothing after the screen closes: the QA screens (StoreScreenshotScene) and the tests.
final class LetterBridgeMemoryStore: LetterBridgeStore {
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
