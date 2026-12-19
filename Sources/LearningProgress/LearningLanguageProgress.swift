import Foundation

/// Hebrew and English progress apart (Android helpers/LearningLanguageProgress.kt, a9a3f88; the owner, 2026-12-15:
/// "in English everything starts from the beginning"). A word the child knows in Hebrew may be new in English, and
/// every game speaks the learning language.
///
/// In Minik Plus every child keeps one progress per learning language in every game. The keys the app always used
/// stay the Hebrew progress; while a child learns English the games use their English twins (the key + ".en"):
/// "minik.letter-bridge.progress.v1" -> "minik.letter-bridge.progress.v1.en". Minik Plus English never uses the
/// twins: there the old keys are the English progress, as before. Every twin is a per-child key
/// (`ChildProfileStoredKey.learnerKeys`), so it moves with its child like the rest.
///
/// The twinned keys are those of Android's twin families on iOS: the words level ("userLevel"), the words' ramp and
/// answer counters ("userLevelRamp", "wordIdCorrect"/"wordIdWrong", the level gate: iOS keeps them together as the
/// auto progress), the Toy Store ("toyStore") and the Letter Bridge ("letterBridge", "letterBridgeRecent"). The
/// games Android twins later (catchNumbers, catchShapes, pictureGames, bigSmallEqual, numberBridge(Recent),
/// shapeBridge(Recent), syllables(Recent), cinema) came to iOS with a key per learning language of their own (".he"
/// and ".en", or the Cinema's two keys), so they need no twin; nor do the catch games and the Magic Lab.
enum LearningLanguageProgress {
    static let englishSuffix = ".en"
    /// Set once the existing progress was split (Android "learningProgressSplitV1").
    static let splitDoneKey = "minik.learning-progress.language-split.v1"

    /// The keys with an English twin, as the repositories name them.
    static func twinnedBaseKeys(for product: ProductVariant) -> [ChildProfileStoredKey] {
        guard product == .minikPlus else { return [] }
        let productID = product.rawValue
        return [
            ChildProfileStoredKey(name: "minik.language-levels.v1.\(productID).words", kind: .string),
            ChildProfileStoredKey(name: "minik.language-auto-progress.v1.\(productID).local-default", kind: .data),
            ChildProfileStoredKey(name: "minik.toy-store.progress.v1", kind: .string),
            ChildProfileStoredKey(name: LetterBridgeStoredKeys.progress, kind: .string),
            ChildProfileStoredKey(name: LetterBridgeStoredKeys.recent, kind: .string)
        ]
    }

    /// The English twins, for `ChildProfileStoredKey.learnerKeys`.
    static func learnerKeys(for product: ProductVariant) -> [ChildProfileStoredKey] {
        twinnedBaseKeys(for: product).map { ChildProfileStoredKey(name: $0.name + englishSuffix, kind: $0.kind) }
    }

    /// The key `base` for a child who learns Hebrew or English (Android LearningProgress.keyFor). Keys without a
    /// twin, and everything in the apps that do not teach both, come back unchanged.
    static func key(_ base: String, learnsHebrew: Bool, product: ProductVariant) -> String {
        guard product == .minikPlus, !learnsHebrew,
              twinnedBaseKeys(for: product).contains(where: { $0.name == base }) else { return base }
        return base + englishSuffix
    }

    /// `key(_:learnsHebrew:product:)` for the learning language saved in `userDefaults` now (the playing child's).
    static func key(_ base: String, in userDefaults: UserDefaults, product: ProductVariant = .current) -> String {
        guard product == .minikPlus else { return base }
        return key(base, learnsHebrew: learnsHebrew(in: userDefaults, product: product), product: product)
    }

    /// The learning language saved for the playing child, or the app's default for the language on screen (a Hebrew
    /// screen learns English), as LearnedLanguageRepository reads it.
    static func learnsHebrew(in userDefaults: UserDefaults, product: ProductVariant) -> Bool {
        learnsHebrew(storedLanguage: userDefaults.string(forKey: ChildProfileStoredKey.learnedLanguage(for: product).name),
                     userDefaults: userDefaults, product: product)
    }

    static func learnsHebrew(storedLanguage: String?, userDefaults: UserDefaults, product: ProductVariant) -> Bool {
        let configuration = ProductConfiguration.configuration(for: product)
        if let fixed = configuration.fixedLearnedLanguage { return fixed == .hebrew }
        let repository = LearnedLanguageRepository(
            userDefaults: userDefaults,
            interfaceLocale: { InterfaceLocaleRepository(userDefaults: userDefaults).load(for: $0) }
        )
        let stored = storedLanguage.map(LanguageIdentifier.init(rawValue:))
        let language = configuration.resolveRestoredLearnedLanguage(stored)
            ?? repository.defaultLanguage(for: configuration)
        return language == .hebrew
    }

    /// Once, when the progress is first kept apart (Android englishSeed): a child who learns English at that moment
    /// played in English until now, so what was saved is copied to its English twins and nothing is lost. It also
    /// stays as the Hebrew progress, as it always was. Twins that exist already are kept. Returns only the values to
    /// add.
    static func englishSeed(_ values: [String: Any], learnsEnglish: Bool, product: ProductVariant) -> [String: Any] {
        guard learnsEnglish else { return [:] }
        var out: [String: Any] = [:]
        for base in twinnedBaseKeys(for: product) {
            let twin = base.name + englishSuffix
            if let value = values[base.name], values[twin] == nil {
                out[twin] = value
            }
        }
        return out
    }
}
