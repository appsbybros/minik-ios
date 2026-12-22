import SwiftUI

/// QA screens of the Number Bridge and the Shape Bridge for the run check and screenshots: launch with
/// `-MinikScreenshotScene minikqa.numberbridge.<state>[.he|.en][.l1 ... .l8]` or
/// `-MinikScreenshotScene minikqa.shapebridge.<state>[.he|.en][.l1 ... .l5]`.
///
/// - `start`: a new bridge, nothing placed yet.
/// - `hover`: the first gap's brick held over it (the slot lights up).
/// - `placed`: one brick in its gap.
/// - `done`: a finished bridge with its glow and the new (second) star: a short praise, then the next bridge.
/// - `donefull`: the bridge that fills the star pill (the third star), before the video.
/// - `video`: Minik crossing the bridge (the video stopped at 2 seconds) with Skip.
/// - `levelup`: the level-up message over the next bridge.
///
/// `.he` / `.en` choose the learned language and the interface language (default: the app's; English Only
/// always learns English and has no Hebrew interface). `.lN` chooses the level (default 1, and 2 for
/// `levelup`). The bridges are always the same for a scene (a fixed seed), nothing is saved, and nothing is
/// spoken.
struct SequenceBridgeQAScene: Equatable {
    enum State: String, CaseIterable {
        case start
        case hover
        case placed
        case done
        case donefull
        case video
        case levelup
    }

    let kind: SequenceBridgeKind
    let state: State
    let language: LanguageIdentifier?
    let level: Int?

    static let numbersPrefix = "minikqa.numberbridge"
    static let shapesPrefix = "minikqa.shapebridge"

    static func prefix(for kind: SequenceBridgeKind) -> String {
        kind == .numbers ? numbersPrefix : shapesPrefix
    }

    static var current: SequenceBridgeQAScene? {
        for kind in SequenceBridgeKind.allCases {
            if let scene = parse(StoreScreenshotScene.value(after: prefix(for: kind)), kind: kind) {
                return scene
            }
        }
        return nil
    }

    /// "done.he.l3" -> done, Hebrew, level 3.
    static func parse(_ value: String?, kind: SequenceBridgeKind) -> SequenceBridgeQAScene? {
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
                   (SequenceBridgeRules.minLevel ... kind.maxLevel).contains(number) {
                    level = number
                }
            }
        }
        return SequenceBridgeQAScene(kind: kind, state: state, language: language, level: level)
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
struct SequenceBridgeQAScreen: View {
    private let scene: SequenceBridgeQAScene
    private let interfaceLocale: InterfaceLocaleID?
    @StateObject private var game: SequenceBridgeGame

    init(scene: SequenceBridgeQAScene, configuration: ProductConfiguration) {
        self.scene = scene
        interfaceLocale = scene.interfaceLocale(for: configuration)
        let level = scene.level ?? (scene.state == .levelup ? 2 : 1)
        // Two stars before the bridge that fills the pill (it plays the video); one before any other.
        let stars = scene.state == .donefull || scene.state == .video ? 2 : 1
        let store = SequenceBridgeMemoryStore(progress: LetterBridgeProgress(level: level, stars: stars, hardInRow: 0))
        _game = StateObject(wrappedValue: SequenceBridgeGame(
            kind: scene.kind,
            language: LetterBridgeLanguage(learnedLanguage: scene.learnedLanguage(for: configuration)),
            store: store,
            generator: LetterBridgeRandom(seed: 20_261_212),
            playsMedia: false,
            loadsVideo: scene.state == .video
        ))
    }

    var body: some View {
        let game = self.game
        let scene = self.scene
        let screen = SequenceBridgeScreen(game: game, onExit: {}, onReady: {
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
    private static func apply(_ scene: SequenceBridgeQAScene, to game: SequenceBridgeGame) {
        switch scene.state {
        case .start:
            break
        case .hover:
            game.qaHoverFirstGap()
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
