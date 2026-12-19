import Foundation

/// Where the game keeps the child's place: the level, the stars and whether the last level is done
/// ("level,stars,finished"), and the pictures shown lately. Android keeps both per child and per learning language
/// (LearningProgress.key("syllables_") and key("syllablesRecent_"), a9a3f88): a child who learns Hebrew and English
/// has a level in each.
protocol SyllablesStore: AnyObject {
    func loadProgress() -> SyllablesProgress
    func saveProgress(_ progress: SyllablesProgress)
    func loadRecent() -> [String]
    func saveRecent(_ recent: [String])
}

/// The game's values in UserDefaults, one pair per learning language. They belong to the playing child:
/// ChildProfileStore swaps every key of `ChildProfileStoredKey.learnerKeys(for:)` when another child plays, and all
/// four belong there (docs/syllables-ios-handoff.md).
enum SyllablesStoredKeys {
    static let progressPrefix = "minik.syllables.progress.v1"
    static let recentPrefix = "minik.syllables.recent.v1"

    /// "minik.syllables.progress.v1.he" / ".en".
    static func progress(for language: SyllablesLanguage) -> String {
        "\(progressPrefix).\(language.code)"
    }

    /// "minik.syllables.recent.v1.he" / ".en".
    static func recent(for language: SyllablesLanguage) -> String {
        "\(recentPrefix).\(language.code)"
    }

    /// The per-child keys (`ChildProfileStoredKey.learnerKeys(for:)` should list them).
    static var learnerKeys: [ChildProfileStoredKey] {
        SyllablesLanguage.allCases.flatMap { language in
            [
                ChildProfileStoredKey(name: progress(for: language), kind: .string),
                ChildProfileStoredKey(name: recent(for: language), kind: .string)
            ]
        }
    }

    /// Android: `split(",").filter { it.isNotBlank() }`.
    static func parseRecent(_ value: String?) -> [String] {
        guard let value else { return [] }
        return value.components(separatedBy: ",")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

final class SyllablesUserDefaultsStore: SyllablesStore {
    private let defaults: UserDefaults
    private let progressKey: String
    private let recentKey: String

    init(language: SyllablesLanguage, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        progressKey = SyllablesStoredKeys.progress(for: language)
        recentKey = SyllablesStoredKeys.recent(for: language)
    }

    func loadProgress() -> SyllablesProgress {
        SyllablesProgress.parse(defaults.string(forKey: progressKey))
    }

    func saveProgress(_ progress: SyllablesProgress) {
        defaults.set(progress.serialized, forKey: progressKey)
    }

    func loadRecent() -> [String] {
        SyllablesStoredKeys.parseRecent(defaults.string(forKey: recentKey))
    }

    func saveRecent(_ recent: [String]) {
        defaults.set(recent.joined(separator: ","), forKey: recentKey)
    }
}

/// Keeps nothing after the screen closes: the QA screens (StoreScreenshotScene) and the tests.
final class SyllablesMemoryStore: SyllablesStore {
    private(set) var progress: SyllablesProgress
    private(set) var recent: [String]

    init(progress: SyllablesProgress = SyllablesProgress(), recent: [String] = []) {
        self.progress = progress
        self.recent = recent
    }

    func loadProgress() -> SyllablesProgress { progress }
    func saveProgress(_ progress: SyllablesProgress) { self.progress = progress }
    func loadRecent() -> [String] { recent }
    func saveRecent(_ recent: [String]) { self.recent = recent }
}
