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
    /// The Plus switches, one set per app, as Android's PLUS_FEATURES in app/build.gradle.kts
    /// (BuildConfig.GAME_LETTER_BRIDGE, GAME_TOY_STORE, GAME_RHYMES ..., SHOW_FLASH_CARDS, PLAY_REMINDERS).
    /// A practice whose switch is off has no menu card and nothing of it can be reached
    /// (ActivityCatalog.isLanguageActivity, PlusMenu.groups).
    let plusFeatures: Set<PlusFeature>

    /// Android GAME_LETTER_BRIDGE and GAME_TOY_STORE.
    var showsLetterBridge: Bool { plusFeatures.contains(.letterBridge) }
    var showsToyStore: Bool { plusFeatures.contains(.toyStore) }

    private init(
        variant: ProductVariant,
        displayName: String,
        contentDomain: ContentDomain,
        allowedLearnedLanguages: Set<LanguageIdentifier>,
        fixedLearnedLanguage: LanguageIdentifier?,
        isLearningLanguageSelectionAvailable: Bool,
        plusFeatures: Set<PlusFeature> = []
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
        self.plusFeatures = plusFeatures
    }

    func allowsLearnedLanguage(_ language: LanguageIdentifier) -> Bool {
        allowedLearnedLanguages.contains(language)
    }

    /// Whether this app has the Plus switch on (Android BuildConfig.<switch>).
    func isOn(_ feature: PlusFeature) -> Bool {
        plusFeatures.contains(feature)
    }

    /// The same product with one switch set: how a test turns a game off or on, as Android's
    /// `-Pminik.<name>=false` does for a build.
    func setting(_ feature: PlusFeature, on: Bool) -> ProductConfiguration {
        var features = plusFeatures
        if on {
            features.insert(feature)
        } else {
            features.remove(feature)
        }
        return ProductConfiguration(
            variant: variant,
            displayName: displayName,
            contentDomain: contentDomain,
            allowedLearnedLanguages: allowedLearnedLanguages,
            fixedLearnedLanguage: fixedLearnedLanguage,
            isLearningLanguageSelectionAvailable: isLearningLanguageSelectionAvailable,
            plusFeatures: features
        )
    }

    /// The same product with Letter Bridge's and the Toy Store's switches set.
    func settingNewGames(letterBridge: Bool, toyStore: Bool) -> ProductConfiguration {
        setting(.letterBridge, on: letterBridge).setting(.toyStore, on: toyStore)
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
                plusFeatures: PlusFeature.onInPlusApps
            )
        case .minikPlusEnglish:
            return ProductConfiguration(
                variant: variant,
                displayName: "Minik Plus English",
                contentDomain: .language,
                allowedLearnedLanguages: [.english],
                fixedLearnedLanguage: .english,
                isLearningLanguageSelectionAvailable: false,
                plusFeatures: PlusFeature.onInPlusApps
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

/// Android's PLUS_FEATURES (app/build.gradle.kts): one switch per Plus practice or feature, on or off per app.
/// Minik Plus and Minik Plus English are Android's `plus` and `plus-english-only` columns. A game another port
/// brings adds its case here and to `onInPlusApps` (and its card in PlusMenu.groups).
enum PlusFeature: String, CaseIterable, Hashable, Sendable {
    /// GAME_LETTER_BRIDGE
    case letterBridge
    /// GAME_TOY_STORE
    case toyStore
    /// GAME_RHYMES (the picture game on the First Letter Pictures screen, in Letters).
    case rhymes
    /// GAME_OPPOSITES (Thinking).
    case opposites
    /// GAME_ODD_ONE_OUT (Thinking).
    case oddOneOut
    /// GAME_SYLLABLES (Clap the Syllables, in Letters).
    case syllables
    /// GAME_CATCH_LETTERS (Catch the Letters, in Letters).
    case catchLetters
    /// GAME_LETTER_FORMS (print and cursive, or UPPER and lower case, in Letters).
    case letterForms
    /// GAME_MAGIC_LAB (the Magic Lab, Early reading: the nikud for a Hebrew learner, phonics for an English one).
    case magicLab
    /// GAME_CATCH_NUMBERS (Math).
    case catchNumbers
    /// GAME_NUMBER_BRIDGE (Math).
    case numberBridge
    /// GAME_SHAPE_BRIDGE (Math).
    case shapeBridge
    /// GAME_BIG_SMALL_EQUAL (Math).
    case bigSmallEqual
    /// GAME_CATCH_SHAPES (Math).
    case catchShapes
    /// GAME_CINEMA (Minik's Cinema, Thinking).
    case cinema
    /// SHOW_FLASH_CARDS: Flash Cards left the menu (owner, 2026-12-11); the code stays, to bring them back.
    case flashCards
    /// SHOW_MIXED_PRACTICE: Mixed Practice left the menu too.
    case mixedPractice
    /// PLAY_REMINDERS: the practice reminders (the owner, 2026-12-23; Android 1d6f312 keeps this flag for them), at most
    /// one a day at the parent's time (Sources/PracticeReminders.swift). They replaced "Minik misses you" every 3 days.
    case playReminders

    /// The switches that are on in both Plus apps (Android's `plus` and `plus-english-only` columns, 1.25.0;
    /// GAME_MAGIC_LAB too since the English lab, 2026-12-16). Flash Cards and Mixed Practice are off in all of them.
    static let onInPlusApps: Set<PlusFeature> = [
        .letterBridge, .toyStore, .rhymes, .opposites, .oddOneOut, .syllables, .catchLetters, .letterForms, .magicLab,
        .catchNumbers, .numberBridge, .shapeBridge, .bigSmallEqual, .catchShapes, .cinema, .playReminders,
    ]
}
