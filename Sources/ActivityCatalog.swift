import Foundation

enum ActivityTheme: String, Sendable {
    case sky
    case meadow
    case sunshine
    case coral
    case berry
}

struct ActivitySection<Kind: Hashable & Sendable>: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let activities: [Kind]
}

enum ActivityCatalog {
    /// Android's Plus menu (PlusMenu.groups): the categories in order, each with the practices whose
    /// switch is on in this app; a category left with nothing is not shown. [learnsEnglish] places the
    /// letter forms (PlusMenu.letters).
    static func languageSections(
        for configuration: ProductConfiguration,
        learnsEnglish: Bool = false
    ) -> [ActivitySection<LanguageActivityKind>] {
        guard configuration.contentDomain == .language else {
            return []
        }

        return PlusMenu.sections(learnsEnglish: learnsEnglish).compactMap { section -> ActivitySection<LanguageActivityKind>? in
            let activities = section.activities.filter {
                isLanguageActivity($0, availableIn: configuration)
            }
            guard !activities.isEmpty else { return nil }
            return ActivitySection(
                id: section.id,
                title: section.title,
                subtitle: section.subtitle,
                activities: activities
            )
        }
    }

    /// Whether the product has this activity: a practice with a Plus switch (PlusFeature, Android's
    /// PLUS_FEATURES) follows it; every other activity is always there (Android PlusMenu.SWITCHED).
    /// With a switch off the hub opens nothing of that practice either.
    static func isLanguageActivity(
        _ activity: LanguageActivityKind,
        availableIn configuration: ProductConfiguration
    ) -> Bool {
        guard let feature = activity.plusFeature else { return true }
        return configuration.isOn(feature)
    }

    static func mathSections(
        for configuration: ProductConfiguration,
        levelID: MathCurriculumLevelID
    ) -> [ActivitySection<MathProductionActivityID>] {
        guard configuration.contentDomain == .math else {
            return []
        }

        return MathProductionActivityID.sections.compactMap { section in
            let activities = section.activities.filter { $0.curriculumRole == .curriculum }
            guard !activities.isEmpty else { return nil }
            return ActivitySection(
                id: section.id,
                title: section.title,
                subtitle: section.subtitle,
                activities: activities
            )
        }
    }

    static func productGameSections(
        for configuration: ProductConfiguration
    ) -> [ActivitySection<ProductGameKind>] {
        guard configuration.variant == .minikMath else {
            return []
        }
        return [
            ActivitySection(
                id: "just-for-fun",
                title: String(localized: "Just for Fun"),
                subtitle: String(localized: "Take a playful break with Minik."),
                activities: [.pingPong]
            )
        ]
    }
}

enum ProductGameKind: String, Hashable, Identifiable, Sendable {
    case pingPong

    var id: String { rawValue }
    var title: String { String(localized: "Ping Pong") }
    var subtitle: String { String(localized: "Play table tennis with Minik") }
    var symbolName: String { "figure.table.tennis" }
    var theme: ActivityTheme { .berry }
}

enum LanguageActivityKind: String, CaseIterable, Hashable, Identifiable, Sendable {
    case learn
    case multipleChoice
    case build
    case pairs
    case memory
    case firstLetterChoices
    case firstLetterPictures
    case wordBuild
    case letterPairs
    case imageToWord
    case wordToImage
    case wordMemory
    case wordCards
    case mixed
    case soccer
    case tower
    // This is a language-product menu item, not a language-learning activity.
    // Its destination deliberately bypasses LanguageActivitySessionFactory.
    case ticTacToe
    // The new Plus games (Android 81f1b67: the first row of the games). Each one is behind its own
    // product flag (ActivityCatalog.isLanguageActivity) and opens on its own hub route. The raw value
    // "letterBridge" makes the activity id language.letterBridge (LetterBridgeProgressReporting).
    case letterBridge
    case toyStore
    // The picture games on the First Letter Pictures screen (Android 4241394): Rhymes in Letters,
    // Opposites and Odd One Out in Thinking. Clap the Syllables (2f22350) in Letters.
    case rhymes
    case opposites
    case oddOneOut
    case syllables
    // The flying-Minik games (Android b2cfe35), the Magic Lab (ccb5b61, c53aaed), the Number and Shape Bridges
    // (ff0c637), Big · Small · Equal (81a1d4d) and Minik's Cinema (0791f93). Each opens full screen over the menu;
    // the raw values are the games' progress ids (language.catchLetters, language.bigSmallEqual, ...).
    case catchLetters
    case letterForms
    case magicLab
    case catchNumbers
    case numberBridge
    case shapeBridge
    case bigSmallEqual
    case catchShapes
    case cinema

    var id: String { rawValue }

    /// The practice's Plus switch (Android PlusMenu.SWITCHED and PLUS_FEATURES); nil when it is always shown.
    var plusFeature: PlusFeature? {
        switch self {
        case .letterBridge: return .letterBridge
        case .toyStore: return .toyStore
        case .rhymes: return .rhymes
        case .opposites: return .opposites
        case .oddOneOut: return .oddOneOut
        case .syllables: return .syllables
        case .catchLetters: return .catchLetters
        case .letterForms: return .letterForms
        case .magicLab: return .magicLab
        case .catchNumbers: return .catchNumbers
        case .numberBridge: return .numberBridge
        case .shapeBridge: return .shapeBridge
        case .bigSmallEqual: return .bigSmallEqual
        case .catchShapes: return .catchShapes
        case .cinema: return .cinema
        case .wordCards: return .flashCards
        case .mixed: return .mixedPractice
        case .learn, .multipleChoice, .build, .pairs, .memory, .firstLetterChoices, .firstLetterPictures,
             .wordBuild, .letterPairs, .imageToWord, .wordToImage, .wordMemory, .soccer, .tower, .ticTacToe:
            return nil
        }
    }
    var title: String { String(localized: titleKey) }

    var titleKey: String.LocalizationValue {
        switch self {
        case .learn: return "Learn"
        case .multipleChoice: return "Choose"
        case .build: return "Build"
        case .pairs: return "Pairs"
        case .memory: return "Memory"
        case .firstLetterChoices: return "First Letter"
        case .firstLetterPictures: return "Picture Starters"
        case .wordBuild: return "Word Build"
        case .letterPairs: return "Letter Pairs"
        case .imageToWord: return "Picture to Word"
        case .wordToImage: return "Word to Picture"
        case .wordMemory: return "Picture Memory"
        case .wordCards: return "Word Cards"
        case .mixed: return "Mixed"
        case .soccer: return "Soccer"
        case .tower: return "Alphabet Blocks"
        case .ticTacToe: return "Tic-Tac-Toe"
        // The games' own names (Android letter_bridge_title and toy_store_title): one line for Progress &
        // Statistics, and the menu cards' VoiceOver labels as Android's contentDescription. The cards'
        // two-line captions are LanguageMenuAndroidText's.
        case .letterBridge: return "Minik's Letter Bridge"
        case .toyStore: return "toyStore.title"
        // Android plus_menu_rhymes / _opposites / _odd_one_out (one line) and syllables_title.
        case .rhymes: return "plusMenu.card.rhymes"
        case .opposites: return "plusMenu.card.opposites"
        case .oddOneOut: return "plusMenu.card.oddOneOut"
        case .syllables: return "plusMenu.title.syllables"
        // The new games' titles (Android catch_*_title, magic_lab_title, number_bridge_title, shape_bridge_title,
        // big_small_equal_title, cinema_title). Letter Forms' name follows the learned language
        // (letterFormsTitleKey); Progress & Statistics names it by the app (EducationalProgressActivityNames).
        case .catchLetters: return "catchGame.lettersTitle"
        case .letterForms: return "catchGame.formsHeTitle"
        case .magicLab: return "magicLab.title"
        case .catchNumbers: return "catchGame.numbersTitle"
        case .numberBridge: return "sequenceBridge.numbers.title"
        case .shapeBridge: return "sequenceBridge.shapes.title"
        case .bigSmallEqual: return "bigSmallEqual.title"
        case .catchShapes: return "catchGame.shapesTitle"
        case .cinema: return "cinema.title"
        }
    }

    /// Letter Forms' name: print and cursive for a child who learns Hebrew, UPPER and lower case for one who learns
    /// English (Android PlusMenuLook.description: catch_forms_he_title or catch_forms_en_title).
    static func letterFormsTitleKey(learnsEnglish: Bool) -> String.LocalizationValue {
        learnsEnglish ? "catchGame.formsEnTitle" : "catchGame.formsHeTitle"
    }

    var subtitle: String {
        switch self {
        case .learn: return String(localized: "Meet new words and letters")
        case .multipleChoice: return String(localized: "Pick the matching answer")
        case .build: return String(localized: "Put the pieces in order")
        case .pairs: return String(localized: "Match what belongs together")
        case .memory: return String(localized: "Flip and find matches")
        case .firstLetterChoices: return String(localized: "Choose the starting letter")
        case .firstLetterPictures: return String(localized: "Match the first sound to a picture")
        case .wordBuild: return String(localized: "Spell the whole word")
        case .letterPairs: return String(localized: "Match words with their starters")
        case .imageToWord: return String(localized: "Find the word for the picture")
        case .wordToImage: return String(localized: "Find the picture for the word")
        case .wordMemory: return String(localized: "Match pictures and hear their words")
        case .wordCards: return String(localized: "Browse words again and again")
        case .mixed: return String(localized: "Cycle through picture, word, and spelling practice")
        case .soccer: return String(localized: "Kick letters to build the word")
        case .tower: return String(localized: "Drag letters to build a word tower")
        case .ticTacToe: return String(localized: "Just for Fun")
        case .letterBridge: return String(localized: "Drag the last letter to the right place on the bridge")
        case .toyStore: return String(localized: "toyStore.help")
        case .rhymes, .opposites, .oddOneOut, .syllables, .catchLetters, .letterForms, .magicLab, .catchNumbers,
             .numberBridge, .shapeBridge, .bigSmallEqual, .catchShapes, .cinema:
            return title
        }
    }

    var symbolName: String {
        switch self {
        case .learn: return "sparkles"
        case .multipleChoice: return "checkmark.circle"
        case .build: return "textformat.abc"
        case .pairs: return "square.grid.2x2"
        case .memory: return "rectangle.on.rectangle"
        case .firstLetterChoices: return "text.cursor"
        case .firstLetterPictures: return "photo.on.rectangle"
        case .wordBuild: return "text.badge.plus"
        case .letterPairs: return "link"
        case .imageToWord: return "photo"
        case .wordToImage: return "photo.fill"
        case .wordMemory: return "square.stack.3d.up"
        case .wordCards: return "rectangle.stack"
        case .mixed: return "shuffle"
        case .soccer: return "soccerball"
        case .tower: return "building.columns"
        case .ticTacToe: return "squareshape.split.3x3"
        case .letterBridge: return "textformat"
        case .toyStore: return "cart"
        case .rhymes: return "music.note"
        case .opposites: return "arrow.left.arrow.right"
        case .oddOneOut: return "questionmark.square"
        case .syllables: return "hands.clap"
        case .catchLetters: return "hand.tap"
        case .letterForms: return "textformat.size"
        case .magicLab: return "wand.and.stars"
        case .catchNumbers: return "number"
        case .numberBridge: return "list.number"
        case .shapeBridge: return "triangle"
        case .bigSmallEqual: return "lessthan.square"
        case .catchShapes: return "star"
        case .cinema: return "film"
        }
    }

    var theme: ActivityTheme {
        switch self {
        case .learn, .wordCards, .firstLetterPictures, .imageToWord, .wordToImage, .mixed, .syllables, .numberBridge:
            return .sky
        case .multipleChoice, .firstLetterChoices, .toyStore, .rhymes, .catchShapes:
            return .sunshine
        case .build, .wordBuild, .letterForms, .cinema:
            return .coral
        case .pairs, .letterPairs, .tower, .ticTacToe, .letterBridge, .opposites, .catchLetters, .magicLab,
             .bigSmallEqual:
            return .berry
        case .memory, .wordMemory, .soccer, .oddOneOut, .catchNumbers, .shapeBridge:
            return .meadow
        }
    }

    /// The menu as Minik Plus shows it (its switches, a Hebrew learner): the categories with cards,
    /// a game copied into its category also in Games; see PlusMenu.
    static let sections: [ActivitySection<LanguageActivityKind>] =
        ActivityCatalog.languageSections(for: .configuration(for: .minikPlus))

    /// The Android-visible production menu contract: every practice on the menu once, in menu
    /// order (a game copied into its category and also in Games counts once). Generic engines
    /// such as `multipleChoice`, `build`, `pairs`, and `memory` remain available to development
    /// tooling but are not separate production activities. Flash Cards and Mixed Practice keep
    /// their code but are off in every app (PlusFeature.flashCards, .mixedPractice), so they are
    /// not production activities either until a switch brings them back.
    static let productionKinds: [LanguageActivityKind] = {
        var seen = Set<LanguageActivityKind>()
        return sections.flatMap(\.activities).filter { seen.insert($0).inserted }
    }()
}

/// Android's Plus menu (menu/PlusMenu.kt and PlusMenuLook.kt, 1.25.0; the owner's plan "תוספות למיניק",
/// 2026-12-10): categories in order, each a list of practices, two cards to a row. "Games" stays as it was;
/// Letter Bridge is also in Letters, Letter Tower and Letter Soccer in Words, and the Toy Store in Math (the
/// owner: "it's fine to have them twice"); both cards open the same game. A practice whose switch is off is
/// left out and a category left with nothing is not shown (ActivityCatalog.languageSections).
///
/// Every practice of Android's menu is on iOS (the ports merged 2026-12-19): a game added later goes in with its
/// LanguageActivityKind case, PlusFeature switch, place here, card look in LanguageMenuView and hub route (see
/// docs/plus-menu-ios-handoff.md).
enum PlusMenu {
    /// Android PlusMenuSection, in order.
    enum Section: String, CaseIterable, Sendable {
        case letters
        case words
        case reading
        case math
        case thinking
        case games
    }

    /// Android PlusMenu.letters: getting to know the letters first, the letter forms after Catch the
    /// Letters for an English learner (LOWER and UPPER case) and last for a Hebrew learner (print and cursive).
    static func letters(learnsEnglish: Bool) -> [LanguageActivityKind] {
        var list: [LanguageActivityKind] = [.learn, .catchLetters]
        if learnsEnglish { list.append(.letterForms) } // LOWER and UPPER case right after Catch the Letters
        list += [.firstLetterPictures, .firstLetterChoices, .letterPairs, .letterBridge, .rhymes, .syllables]
        if !learnsEnglish { list.append(.letterForms) } // print and cursive at the end
        return list
    }

    /// Android PlusMenu.WORDS. Mixed Practice and Flash Cards are switched off in every app.
    static let words: [LanguageActivityKind] = [.imageToWord, .wordToImage, .wordBuild, .tower, .soccer, .mixed, .wordCards]

    /// Android PlusMenu.reading: the Magic Lab, in both learning languages (the nikud for a child who learns
    /// Hebrew, phonics for one who learns English; the hub picks the course).
    static let reading: [LanguageActivityKind] = [.magicLab]

    /// Android PlusMenu.MATH (the Shape Bridge right after the Number Bridge).
    static let math: [LanguageActivityKind] = [
        .catchNumbers, .numberBridge, .shapeBridge, .bigSmallEqual, .toyStore, .catchShapes,
    ]

    /// Android PlusMenu.THINKING.
    static let thinking: [LanguageActivityKind] = [.oddOneOut, .opposites, .cinema]

    /// Android PlusMenu.GAMES: each game's original card.
    static let games: [LanguageActivityKind] = [.letterBridge, .toyStore, .soccer, .tower, .wordMemory, .ticTacToe]

    static func activities(in section: Section, learnsEnglish: Bool) -> [LanguageActivityKind] {
        switch section {
        case .letters: return letters(learnsEnglish: learnsEnglish)
        case .words: return words
        case .reading: return reading
        case .math: return math
        case .thinking: return thinking
        case .games: return games
        }
    }

    /// Every category with every practice, before the switches (ActivityCatalog.languageSections
    /// filters them and drops an empty category).
    static func sections(learnsEnglish: Bool) -> [ActivitySection<LanguageActivityKind>] {
        Section.allCases.map { section in
            ActivitySection(
                id: section.rawValue,
                title: String(localized: section.titleKey),
                subtitle: "",
                activities: activities(in: section, learnsEnglish: learnsEnglish)
            )
        }
    }
}

extension PlusMenu.Section {
    /// Android plus_menu_<x>_section.
    var titleKey: String.LocalizationValue {
        switch self {
        case .letters: return "Letters"
        case .words: return "Words"
        case .reading: return "plusMenu.section.reading"
        case .math: return "plusMenu.section.math"
        case .thinking: return "plusMenu.section.thinking"
        case .games: return "Games"
        }
    }
}

enum MathActivityKind: String, CaseIterable, Hashable, Identifiable, Sendable {
    case learn
    case multipleChoice
    case build
    case tower
    case pairs
    case memory
    case soccer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .learn: return String(localized: "Learn")
        case .multipleChoice: return String(localized: "Choose")
        case .build: return String(localized: "Build")
        case .tower: return String(localized: "Tower")
        case .pairs: return String(localized: "Pairs")
        case .memory: return String(localized: "Memory")
        case .soccer: return String(localized: "Soccer")
        }
    }

    var subtitle: String {
        switch self {
        case .learn: return String(localized: "Meet a new number idea")
        case .multipleChoice: return String(localized: "Pick the right answer")
        case .build: return String(localized: "Build the answer step by step")
        case .tower: return String(localized: "Stack from smallest to biggest")
        case .pairs: return String(localized: "Match equal values")
        case .memory: return String(localized: "Find the matching pair")
        case .soccer: return String(localized: "Kick the right answer")
        }
    }

    var symbolName: String {
        switch self {
        case .learn: return "sparkles"
        case .multipleChoice: return "checkmark.circle"
        case .build: return "square.and.pencil"
        case .tower: return "building.columns"
        case .pairs: return "square.grid.2x2"
        case .memory: return "rectangle.stack"
        case .soccer: return "soccerball"
        }
    }

    var theme: ActivityTheme {
        switch self {
        case .learn, .memory:
            return .sky
        case .multipleChoice:
            return .sunshine
        case .build:
            return .coral
        case .tower:
            return .berry
        case .pairs, .soccer:
            return .meadow
        }
    }

    static let sections: [ActivitySection<MathActivityKind>] = [
        ActivitySection(
            id: "practice",
            title: String(localized: "Practice"),
            subtitle: String(localized: "Gentle number activities to build confidence."),
            activities: [.learn, .multipleChoice, .build]
        ),
        ActivitySection(
            id: "play",
            title: String(localized: "Play"),
            subtitle: String(localized: "Games that keep math moving and hands-on."),
            activities: [.tower, .pairs, .memory, .soccer]
        )
    ]
}

extension LanguageIdentifier {
    var hubTitle: String {
        switch self {
        case .english:
            return String(localized: "English")
        case .hebrew:
            return "עברית"
        default:
            return Locale(identifier: rawValue).localizedString(forIdentifier: rawValue) ?? rawValue
        }
    }

    var accessibilityTitle: String {
        switch self {
        case .english:
            return String(localized: "English")
        case .hebrew:
            return String(localized: "Hebrew")
        default:
            return hubTitle
        }
    }
}
