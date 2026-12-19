import Foundation

/// A learned-language identifier backed by a locale identifier so the domain
/// can grow without adding a case to `ProductVariant`.
struct LanguageIdentifier: RawRepresentable, Hashable, Sendable {
    let rawValue: String

    init(rawValue: String) {
        precondition(!rawValue.isEmpty, "A language identifier cannot be empty.")
        self.rawValue = rawValue
    }

    static let english = LanguageIdentifier(rawValue: "en")
    static let hebrew = LanguageIdentifier(rawValue: "he")
}

enum ProductVariant: String, Codable, Hashable, Sendable {
    case minikPlus
    case minikPlusEnglish
    case minikMath
    case minikPingPong
}

extension ProductVariant {
    /// The shared family messages (Family/, Android MinikFamilyServices): the "More Minik apps &
    /// games" card, its ad-break promotion and reminder. Android Minik dropped them (59f6dd6), so
    /// Minik Plus and Minik Plus English show none and never load the family catalogue.
    var showsFamilyMessages: Bool {
        self != .minikPlus && self != .minikPlusEnglish
    }
}

enum ContentDomain: Equatable, Sendable {
    case language
    case math
    case game
}

enum ProductLaunchExperience: Equatable, Sendable {
    case activityHub
    case pingPong
}

struct ProductConfiguration: Equatable, Sendable {
    let variant: ProductVariant
    let displayName: String
    let contentDomain: ContentDomain
    let allowedLearnedLanguages: Set<LanguageIdentifier>
    let fixedLearnedLanguage: LanguageIdentifier?
    let isLearningLanguageSelectionAvailable: Bool
    /// The new Plus games, each behind its own flag, as Android's PLUS_GAME_FLAGS in app/build.gradle.kts
    /// (BuildConfig.GAME_LETTER_BRIDGE and GAME_TOY_STORE: on in the Plus apps, off in the others). With a
    /// flag off, the game's menu card is gone and nothing of the game can be reached
    /// (ActivityCatalog.languageSections, ButtonsMenuFragment.setupNewGames).
    let showsLetterBridge: Bool
    let showsToyStore: Bool

    private init(
        variant: ProductVariant,
        displayName: String,
        contentDomain: ContentDomain,
        allowedLearnedLanguages: Set<LanguageIdentifier>,
        fixedLearnedLanguage: LanguageIdentifier?,
        isLearningLanguageSelectionAvailable: Bool,
        showsLetterBridge: Bool = false,
        showsToyStore: Bool = false
    ) {
        precondition(
            fixedLearnedLanguage.map(allowedLearnedLanguages.contains) ?? true,
            "A fixed learned language must also be allowed."
        )

        self.variant = variant
        self.displayName = displayName
        self.contentDomain = contentDomain
        self.allowedLearnedLanguages = allowedLearnedLanguages
        self.fixedLearnedLanguage = fixedLearnedLanguage
        self.isLearningLanguageSelectionAvailable = isLearningLanguageSelectionAvailable
        self.showsLetterBridge = showsLetterBridge
        self.showsToyStore = showsToyStore
    }

    func allowsLearnedLanguage(_ language: LanguageIdentifier) -> Bool {
        allowedLearnedLanguages.contains(language)
    }

    /// The same product with the new games' flags set: how a test turns a game off, as Android's
    /// `-Pminik.letterBridge=false` does for a build.
    func settingNewGames(letterBridge: Bool, toyStore: Bool) -> ProductConfiguration {
        ProductConfiguration(
            variant: variant,
            displayName: displayName,
            contentDomain: contentDomain,
            allowedLearnedLanguages: allowedLearnedLanguages,
            fixedLearnedLanguage: fixedLearnedLanguage,
            isLearningLanguageSelectionAvailable: isLearningLanguageSelectionAvailable,
            showsLetterBridge: letterBridge,
            showsToyStore: toyStore
        )
    }

    var launchExperience: ProductLaunchExperience {
        variant == .minikPingPong ? .pingPong : .activityHub
    }

    /// Resolves persisted user state against the current product rules.
    func resolveRestoredLearnedLanguage(
        _ restoredLanguage: LanguageIdentifier?
    ) -> LanguageIdentifier? {
        if let fixedLearnedLanguage {
            return fixedLearnedLanguage
        }

        guard let restoredLanguage, allowsLearnedLanguage(restoredLanguage) else {
            return nil
        }

        return restoredLanguage
    }

    static func configuration(for variant: ProductVariant) -> ProductConfiguration {
        switch variant {
        case .minikPlus:
            return ProductConfiguration(
                variant: variant,
                displayName: "Minik Plus",
                contentDomain: .language,
                allowedLearnedLanguages: [.english, .hebrew],
                fixedLearnedLanguage: nil,
                isLearningLanguageSelectionAvailable: true,
                showsLetterBridge: true,
                showsToyStore: true
            )
        case .minikPlusEnglish:
            return ProductConfiguration(
                variant: variant,
                displayName: "Minik Plus English",
                contentDomain: .language,
                allowedLearnedLanguages: [.english],
                fixedLearnedLanguage: .english,
                isLearningLanguageSelectionAvailable: false,
                showsLetterBridge: true,
                showsToyStore: true
            )
        case .minikMath:
            return ProductConfiguration(
                variant: variant,
                displayName: "Minik Math",
                contentDomain: .math,
                allowedLearnedLanguages: [],
                fixedLearnedLanguage: nil,
                isLearningLanguageSelectionAvailable: false
            )
        case .minikPingPong:
            return ProductConfiguration(
                variant: variant,
                displayName: "Minik Ping Pong",
                contentDomain: .game,
                allowedLearnedLanguages: [],
                fixedLearnedLanguage: nil,
                isLearningLanguageSelectionAvailable: false
            )
        }
    }
}
