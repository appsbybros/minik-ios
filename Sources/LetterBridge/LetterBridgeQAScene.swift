import SwiftUI

/// QA screens of Letter Bridge for the run check and screenshots: launch with
/// `-MinikScreenshotScene minikqa.letterbridge.<state>[.he|.en][.l1 ... .l5]`.
///
/// - `start`: a new bridge, nothing placed yet.
/// - `hover`: the first picture's brick held over its slot (the slot lights up).
/// - `placed`: one brick in its place on the bridge.
/// - `done`: a finished bridge with its glow and the new (second) star: a short praise, then the next
///   bridge (Android 4b834e9).
/// - `donefull`: the bridge that fills the star pill (the third star), before the video.
/// - `video`: Minik crossing the bridge (the video stopped at 2 seconds) with Skip.
/// - `levelup`: the level-up message over the next bridge.
///
/// `.he` / `.en` choose the words and the interface language (default: the app's learned and interface
/// languages; English Only always has English words and no Hebrew interface). `.l1` to `.l5` choose the
/// level (default 1, and 2 for `levelup`). The bridges are always the same for a scene (a fixed seed),
/// nothing is saved, and nothing is spoken.
struct LetterBridgeQAScene: Equatable {
    enum State: String, CaseIterable {
        case start
        case hover
        case placed
        case done
        case donefull
        case video
        case levelup
    }

    let state: State
    let language: LanguageIdentifier?
    let level: Int?

    static let prefix = "minikqa.letterbridge"

    static var current: LetterBridgeQAScene? {
        parse(StoreScreenshotScene.value(after: prefix))
    }

    /// "done.he.l3" -> done, Hebrew, level 3.
    static func parse(_ value: String?) -> LetterBridgeQAScene? {
        guard let value else { return nil }
        let parts = value.split(separator: ".").map(String.init)
        guard let first = parts.first, let state = State(rawValue: first) else { return nil }
        var language: LanguageIdentifier?
        var level: Int?
        for part in parts.dropFirst() {
            switch part {
            case "he":
                language = .hebrew
            case "en":
                language = .english
            default:
                if part.hasPrefix("l"), let number = Int(part.dropFirst()),
                   (LetterBridgeRules.minLevel ... LetterBridgeRules.maxLevel).contains(number) {
                    level = number
                }
            }
        }
        return LetterBridgeQAScene(state: state, language: language, level: level)
    }

    /// The interface language the scene asks for, if the app has it.
    func interfaceLocale(for configuration: ProductConfiguration) -> InterfaceLocaleID? {
        guard let language else { return nil }
        let locale: InterfaceLocaleID = language == .hebrew ? .hebrew : .english
        return InterfaceLocalePolicy.allowedLocales(for: configuration.variant).contains(locale) ? locale : nil
    }

    func learnedLanguage(for configuration: ProductConfiguration) -> LanguageIdentifier {
        if let fixed = configuration.fixedLearnedLanguage { return fixed }
        if let language, configuration.allowedLearnedLanguages.contains(language) { return language }
        return LearnedLanguageRepository().load(for: configuration) ?? .english
    }
}

/// The game in a QA scene's state (RootView shows it in place of the hub).
struct LetterBridgeQAScreen: View {
    private let scene: LetterBridgeQAScene
    private let interfaceLocale: InterfaceLocaleID?
    @StateObject private var game: LetterBridgeGame

    init(scene: LetterBridgeQAScene, configuration: ProductConfiguration) {
        self.scene = scene
        interfaceLocale = scene.interfaceLocale(for: configuration)
        let level = scene.level ?? (scene.state == .levelup ? 2 : 1)
        // Two stars before the bridge that fills the pill (it plays the video); one before any other.
        let stars = scene.state == .donefull || scene.state == .video ? 2 : 1
        let store = LetterBridgeMemoryStore(progress: LetterBridgeProgress(level: level, stars: stars, hardInRow: 0))
        _game = StateObject(wrappedValue: LetterBridgeGame(
            language: LetterBridgeLanguage(learnedLanguage: scene.learnedLanguage(for: configuration)),
            store: store,
            generator: LetterBridgeRandom(seed: 20_261_211),
            playsMedia: false,
            loadsVideo: scene.state == .video
        ))
    }

    var body: some View {
        let game = self.game
        let scene = self.scene
        let screen = LetterBridgeScreen(game: game, onExit: {}, onReady: {
            Self.apply(scene, to: game)
        })
        if let interfaceLocale {
            screen
                .environment(\.interfaceLocaleID, interfaceLocale)
                .environment(\.locale, interfaceLocale.locale)
                .environment(\.layoutDirection, interfaceLocale.layoutDirection)
        } else {
            screen
        }
    }

    @MainActor
    private static func apply(_ scene: LetterBridgeQAScene, to game: LetterBridgeGame) {
        switch scene.state {
        case .start:
            break
        case .hover:
            game.qaHoverFirstSlot()
        case .placed:
            game.qaPlaceNextBrick()
        case .done, .donefull:
            game.qaFinishBridge()
        case .video:
            game.qaShowVideo(at: 2)
        case .levelup:
            game.qaShowLevelUp(game.progress.level)
        }
    }
}
