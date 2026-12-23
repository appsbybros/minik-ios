import Foundation

/// Where the picture games keep the child's right answers ("r=12;o=3;x=0", PictureGameProgress). Android
/// saves them per child as pictureGames_<slot>, and since a9a3f88 apart for a child who learns English
/// (pictureGamesEn_<slot>).
protocol PictureGameProgressStore: AnyObject {
    func loadProgress() -> PictureGameProgress
    func saveProgress(_ progress: PictureGameProgress)
}

/// The games' two values in UserDefaults, one per learned language. They belong to the playing child:
/// ChildProfileStore swaps every key of `ChildProfileStoredKey.learnerKeys(for:)` when another child
/// plays, and both are listed there.
enum PictureGameStoredKeys {
    static let hebrewProgress = "minik.picture-games.progress.v1.he"
    static let englishProgress = "minik.picture-games.progress.v1.en"

    static func progress(for language: PictureGameLanguage) -> String {
        language == .hebrew ? hebrewProgress : englishProgress
    }

    /// The per-child keys (`ChildProfileStoredKey.learnerKeys(for:)` lists them).
    static var learnerKeys: [ChildProfileStoredKey] {
        [
            ChildProfileStoredKey(name: hebrewProgress, kind: .string),
            ChildProfileStoredKey(name: englishProgress, kind: .string)
        ]
    }
}

final class PictureGameUserDefaultsStore: PictureGameProgressStore {
    private let defaults: UserDefaults
    private let key: String

    init(language: PictureGameLanguage, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        key = PictureGameStoredKeys.progress(for: language)
    }

    func loadProgress() -> PictureGameProgress {
        PictureGameProgress.parse(defaults.string(forKey: key))
    }

    func saveProgress(_ progress: PictureGameProgress) {
        defaults.set(progress.serialized, forKey: key)
    }
}

/// Keeps nothing after the screen closes: the QA scenes and the tests.
final class PictureGameMemoryStore: PictureGameProgressStore {
    private(set) var progress: PictureGameProgress

    init(progress: PictureGameProgress = PictureGameProgress()) {
        self.progress = progress
    }

    func loadProgress() -> PictureGameProgress { progress }
    func saveProgress(_ progress: PictureGameProgress) { self.progress = progress }
}
