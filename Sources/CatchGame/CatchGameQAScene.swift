import SwiftUI

/// QA screens of the flying-Minik games for the run check and screenshots: launch with
/// `-MinikScreenshotScene minikqa.catch.<game>.<state>[.he|.en][.l1 ... .l5]`, where `<game>` is `letters`, `forms`,
/// `numbers` or `shapes`.
///
/// - `task`: a task of the level, the Minik flying (forms `.l1`: both forms at the top; forms `.l2`/`.l3`: one card).
/// - `wrong`: a wrong Minik tapped, its head held mid-shake.
/// - `right`: the right Minik tapped: the sparkles, the others faded, the progress bar grown (no next task).
/// - `resume`: "Welcome back!" with continue and start over (level N, four tasks done, the levels before finished).
/// - `levelend`: "Well done! You finished level N!" with the confetti (`.l5`: all the levels finished).
/// - `count`: a counting task of Catch the Numbers (default level 2; levels 2, 3 and 5 have them).
/// - `card`: the menu card's picture and label.
/// - `focus`: Catch the Letters' Learning Progress focused round (the child mixes up two letters: ב and כ in
///   Hebrew, b and d in English), two of its six tasks done.
/// - `focusend`: that round's end, "practise again" or "continue level N".
///
/// `.he` / `.en` choose the learned language and the interface language (default: the app's; Minik Plus English
/// always learns English and has no Hebrew interface). `.l1` to `.l5` choose the level (default 1, and 2 for
/// `count`). The tasks are always the same for a scene (a fixed seed), nothing is saved, and nothing is said.
struct CatchGameQAScene: Equatable {
    enum State: String, CaseIterable {
        case task
        case wrong
        case right
        case resume
        case levelend
        case count
        case card
        case focus
        case focusend
    }

    let game: CatchGameKind
    let state: State
    let language: LanguageIdentifier?
    let level: Int?

    static let prefix = "minikqa.catch"

    static var current: CatchGameQAScene? {
        parse(StoreScreenshotScene.value(after: prefix))
    }

    /// "numbers.count.he.l3" -> Catch the Numbers, a counting task, Hebrew, level 3.
    static func parse(_ value: String?) -> CatchGameQAScene? {
        guard let value else { return nil }
        let parts = value.split(separator: ".").map(String.init)
        guard parts.count >= 2, let game = CatchGameKind(rawValue: parts[0]), let state = State(rawValue: parts[1]) else {
            return nil
        }
        var language: LanguageIdentifier?
        var level: Int?
        for part in parts.dropFirst(2) {
            switch part {
            case "he":
                language = .hebrew
            case "en":
                language = .english
            default:
                if part.hasPrefix("l"), let number = Int(part.dropFirst()),
                   (CatchRules.minLevel...CatchRules.maxLevel).contains(number) {
                    level = number
                }
            }
        }
        return CatchGameQAScene(game: game, state: state, language: language, level: level)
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

    /// The level the scene plays.
    var playedLevel: Int {
        level ?? (state == .count ? 2 : CatchRules.minLevel)
    }

    /// The focused round of the `focus` and `focusend` scenes: a pair the child mixes up, beside letters known well.
    func learningFocus(learnsHebrew: Bool) -> LearningFocus? {
        guard state == .focus || state == .focusend else { return nil }
        return learnsHebrew
            ? LearningFocus(game: .catchLetters, skill: LearningSkill.letterByEar, items: ["ב", "כ"], known: ["א", "מ", "ש", "ל"])
            : LearningFocus(game: .catchLetters, skill: LearningSkill.letterByEar, items: ["b", "d"], known: ["a", "m", "s", "t"])
    }

    /// The saved progress the scene starts from.
    var progress: CatchProgress {
        let n = playedLevel
        switch state {
        case .resume:
            // Four tasks done of level N; the levels before it finished (level 1: only the four tasks).
            var p = CatchProgress(level: n, done: 4)
            if n > CatchRules.minLevel { p.finished = Set(CatchRules.minLevel..<n) }
            return p
        default:
            var p = CatchProgress(level: n)
            if n > CatchRules.minLevel { p.finished = Set(CatchRules.minLevel..<n) }
            return p
        }
    }
}

/// The game in a QA scene's state (RootView shows it in place of the hub).
struct CatchGameQAScreen: View {
    private let scene: CatchGameQAScene
    private let interfaceLocale: InterfaceLocaleID?
    private let learnsEnglish: Bool
    @StateObject private var game: CatchGame

    init(scene: CatchGameQAScene, configuration: ProductConfiguration) {
        self.scene = scene
        interfaceLocale = scene.interfaceLocale(for: configuration)
        let language = scene.learnedLanguage(for: configuration)
        learnsEnglish = language != .hebrew
        _game = StateObject(wrappedValue: Self.makeGame(scene: scene, language: language))
    }

    /// A seeded, quiet game on a store that forgets, which sets the scene's state once it has its screen.
    @MainActor
    private static func makeGame(scene: CatchGameQAScene, language: LanguageIdentifier) -> CatchGame {
        let store = CatchMemoryProgressStore(scene.progress.serialized, game: scene.game, learnsHebrew: language == .hebrew)
        let model = CatchGame(
            kind: scene.game,
            learnedLanguage: language,
            store: store,
            seed: 20_261_219,
            speaks: false,
            resumes: scene.state == .resume,
            autoAdvance: false,
            focus: scene.learningFocus(learnsHebrew: language == .hebrew)
        )
        model.onReady = { game in
            apply(scene, to: game)
            // Every state is set within about 2.5 s (a tap after 1.2 s, its sparkles and the bar); the capture
            // comes later. Then the scene holds still (CatchGame.stillForQA).
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                game.qaHoldStill()
            }
        }
        return model
    }

    var body: some View {
        if let interfaceLocale {
            screen
                .environment(\.interfaceLocaleID, interfaceLocale)
                .environment(\.locale, interfaceLocale.locale)
                .environment(\.layoutDirection, interfaceLocale.layoutDirection)
        } else {
            screen
        }
    }

    @ViewBuilder
    private var screen: some View {
        if scene.state == .card {
            CatchGameQACard(game: scene.game, learnsEnglish: learnsEnglish)
        } else {
            CatchGameScreen(game: game, onExit: {})
        }
    }

    /// Puts the game where the scene shows it, once the Minik have popped in.
    @MainActor
    private static func apply(_ scene: CatchGameQAScene, to game: CatchGame) {
        switch scene.state {
        case .task, .resume, .card:
            break
        case .count:
            game.qaStartTask(prompt: .count)
        case .wrong:
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                game.qaWrongTap()
            }
        case .right:
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                game.qaRightTap()
            }
        case .levelend:
            game.qaShowLevelEnd(finished: scene.playedLevel)
        case .focus:
            game.qaFocusProgress(done: 2)
        case .focusend:
            game.qaShowFocusEnd()
        }
    }
}

/// The menu card's picture with its label, as the hub would show it.
private struct CatchGameQACard: View {
    let game: CatchGameKind
    let learnsEnglish: Bool
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID

    var body: some View {
        let mode = CatchMode.of(game, learnsHebrew: !learnsEnglish)
        ZStack {
            MinikSkyBackground()
            VStack(spacing: 12) {
                CatchCardArt(game: game, learnsEnglish: learnsEnglish)
                    .frame(width: 220)
                Text(verbatim: CatchGameCopy(locale: interfaceLocaleID).menuLabel(mode))
                    .font(MinikPretty.titleFont(20))
                    .foregroundStyle(MinikPretty.navy)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
