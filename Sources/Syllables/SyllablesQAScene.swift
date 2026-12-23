import SwiftUI

/// QA screens of Clap the Syllables for the run check and screenshots: launch with
/// `-MinikScreenshotScene minikqa.syllables.<state>[.he|.en][.l1|.l2|.l3|.mix]`.
///
/// - `start`: a new word, nothing answered yet.
/// - `clap`: Minik clapping the word's second part (the word split, the part lit, the rays out).
/// - `wrong`: a wrong answer, still red.
/// - `right`: the right answer, green, with its new star.
/// - `full`: a full star pill in the mix: the right answer with the confetti.
/// - `levelup`: the level-up message over the next word, with the confetti.
/// - `finished`: the end of the last level ("Amazing! You finished all the levels!").
/// - `card`: the menu card's picture (SyllablesCardArt), large and at menu size.
///
/// `.he` / `.en` choose the words and the interface language (default: the app's learned and interface languages;
/// English Only always has English words and no Hebrew interface). `.l1` to `.l3` choose the level and `.mix` the mix
/// after it (default level 1; 2 for `levelup`, 3 for `finished`, the mix for `full`). The words are always the same
/// for a scene (a fixed seed), nothing is saved, and nothing is said.
struct SyllablesQAScene: Equatable {
    enum State: String, CaseIterable {
        case start
        case clap
        case wrong
        case right
        case full
        case levelup
        case finished
        case card
    }

    let state: State
    let language: LanguageIdentifier?
    let level: Int?
    let mix: Bool

    static let prefix = "minikqa.syllables"

    static var current: SyllablesQAScene? {
        parse(StoreScreenshotScene.value(after: prefix))
    }

    /// RootView shows `SyllablesQAScreen` in place of the hub when this is true.
    static var isRequested: Bool {
        current != nil
    }

    /// "wrong.he.l3" -> wrong, Hebrew, level 3.
    static func parse(_ value: String?) -> SyllablesQAScene? {
        guard let value else { return nil }
        let parts = value.split(separator: ".").map(String.init)
        guard let first = parts.first, let state = State(rawValue: first) else { return nil }
        var language: LanguageIdentifier?
        var level: Int?
        var mix = false
        for part in parts.dropFirst() {
            switch part {
            case "he":
                language = .hebrew
            case "en":
                language = .english
            case "mix":
                mix = true
            default:
                if part.hasPrefix("l"), let number = Int(part.dropFirst()), (1 ... SyllablesRules.levels).contains(number) {
                    level = number
                }
            }
        }
        return SyllablesQAScene(state: state, language: language, level: level, mix: mix)
    }

    /// The child's place the scene starts from (two stars already in the pill).
    var progress: SyllablesProgress {
        if mix || (state == .full && level == nil) {
            return SyllablesProgress(level: SyllablesRules.levels, stars: state == .full ? SyllablesRules.rightPerLevel - 1 : 2, finished: true)
        }
        let defaultLevel: Int
        switch state {
        case .levelup:
            defaultLevel = 2
        case .finished:
            defaultLevel = SyllablesRules.levels
        default:
            defaultLevel = 1
        }
        return SyllablesProgress(level: level ?? defaultLevel, stars: 2, finished: state == .finished)
    }

    /// The interface language the scene asks for, if the app has it. A run in another app language
    /// (Arabic, German, ...) keeps that language, so its texts are checked with the learned words.
    func interfaceLocale(for configuration: ProductConfiguration) -> InterfaceLocaleID? {
        guard let language else { return nil }
        let device = InterfaceLocalePolicy.deviceDefault(for: configuration.variant,
                                                         preferredLanguages: Locale.preferredLanguages)
        guard device == .english || device == .hebrew else { return nil }
        let locale: InterfaceLocaleID = language == .hebrew ? .hebrew : .english
        return InterfaceLocalePolicy.allowedLocales(for: configuration.variant).contains(locale) ? locale : nil
    }

    func learnedLanguage(for configuration: ProductConfiguration) -> LanguageIdentifier {
        if let fixed = configuration.fixedLearnedLanguage { return fixed }
        if let language, configuration.allowedLearnedLanguages.contains(language) { return language }
        return LearnedLanguageRepository().load(for: configuration) ?? .english
    }
}

/// The game (or the menu card's picture) in a QA scene's state. RootView shows it in place of the hub:
/// `else if configuration.contentDomain == .language, let scene = SyllablesQAScene.current {
/// SyllablesQAScreen(scene: scene, configuration: configuration) }`.
struct SyllablesQAScreen: View {
    private let scene: SyllablesQAScene
    private let interfaceLocale: InterfaceLocaleID?
    private let learnsHebrew: Bool
    @StateObject private var game: SyllablesGame

    init(scene: SyllablesQAScene, configuration: ProductConfiguration) {
        self.scene = scene
        interfaceLocale = scene.interfaceLocale(for: configuration)
        let learned = scene.learnedLanguage(for: configuration)
        learnsHebrew = learned == .hebrew && configuration.variant != .minikPlusEnglish
        _game = StateObject(wrappedValue: SyllablesGame(
            language: SyllablesLanguage(learnedLanguage: learned),
            store: SyllablesMemoryStore(progress: scene.progress),
            generator: LetterBridgeRandom(seed: 20_261_219),
            playsMedia: false
        ))
    }

    var body: some View {
        if let interfaceLocale {
            content
                .environment(\.interfaceLocaleID, interfaceLocale)
                .environment(\.locale, interfaceLocale.locale)
                .environment(\.layoutDirection, interfaceLocale.layoutDirection)
        } else {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        if scene.state == .card {
            cardArt
        } else {
            let game = self.game
            let scene = self.scene
            SyllablesScreen(game: game, onExit: {}, onReady: {
                Self.apply(scene, to: game)
            })
        }
    }

    /// The menu card's picture, large and at about the menu's size.
    private var cardArt: some View {
        ZStack {
            MinikSkyBackground()
            VStack(spacing: 28) {
                SyllablesCardArt(hebrew: learnsHebrew)
                    .frame(maxWidth: 360)
                SyllablesCardArt(hebrew: learnsHebrew)
                    .frame(height: 96)
                    .padding(12)
                    .background(Color.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .padding(24)
        }
    }

    @MainActor
    private static func apply(_ scene: SyllablesQAScene, to game: SyllablesGame) {
        switch scene.state {
        case .start, .card:
            break
        case .clap:
            game.qaShowClap(part: 1)
        case .wrong:
            game.qaShowWrong()
        case .right:
            game.qaShowRight()
        case .full:
            game.qaShowFullPill()
        case .levelup:
            game.qaShowCelebration(.levelUp(game.progress.level))
        case .finished:
            game.qaShowCelebration(.finished)
        }
    }
}
