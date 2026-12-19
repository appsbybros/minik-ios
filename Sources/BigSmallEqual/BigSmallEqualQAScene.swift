import SwiftUI

/// QA screens of Big · Small · Equal for the run check and screenshots: launch with
/// `-MinikScreenshotScene minikqa.bse.<state>[.<language>][.s1 ... .s4]`.
///
/// - `start`: a new exercise of the stage, nothing placed (`.s1` school things, `.s2` numbers to 10, `.s3`
///   numbers 10 to 20, `.s4` the mix).
/// - `objects`, `numbers`, `bignumbers`, `mixed`: `start` at stage 1, 2, 3 and 4.
/// - `drag`: the right sign held by a finger half way to the middle square (lifted, the slot not lit).
/// - `hover`: the right sign held over the middle square (the slot lit).
/// - `right`: the right sign in the middle square, glowing green, with the new star.
/// - `laststar`: `right` on the level's 8th answer (the full pill before the next level).
/// - `wrong`: a wrong sign as it lands in the middle square, before it goes back.
/// - `wobble`: the wrong sign back on its button, turning (the wobble).
/// - `stageup`: the next level's first exercise with the confetti (the pill starts again).
/// - `video`: Minik's walk to school (stopped at 2 seconds) with Skip.
/// - `finished`: the level-up window after the video ("Amazing! You finished all the levels!") over the mix.
/// - `card`: the menu card's picture and label.
///
/// `.he`, `.en`, `.ar` ... choose the interface language (any of the app's: default the app's own). The
/// exercises are always the same for a scene (a fixed seed), nothing is saved, and nothing is spoken.
struct BigSmallEqualQAScene: Equatable {
    enum State: String, CaseIterable {
        case start
        case objects
        case numbers
        case bignumbers
        case mixed
        case drag
        case hover
        case right
        case laststar
        case wrong
        case wobble
        case stageup
        case video
        case finished
        case card
    }

    let state: State
    let locale: InterfaceLocaleID?
    let stage: Int?

    static let prefix = "minikqa.bse"
    static let seed: UInt64 = 20_261_219

    static var current: BigSmallEqualQAScene? {
        parse(StoreScreenshotScene.value(after: prefix))
    }

    /// "hover.he.s3" -> hover, Hebrew, stage 3.
    static func parse(_ value: String?) -> BigSmallEqualQAScene? {
        guard let value else { return nil }
        let parts = value.split(separator: ".").map(String.init)
        guard let first = parts.first, let state = State(rawValue: first) else { return nil }
        var locale: InterfaceLocaleID?
        var stage: Int?
        for part in parts.dropFirst() {
            if let id = InterfaceLocaleID(rawValue: part) {
                locale = id
            } else if part.hasPrefix("s"), let number = Int(part.dropFirst()), (1...BigSmallEqualRules.mixed).contains(number) {
                stage = number
            }
        }
        return BigSmallEqualQAScene(state: state, locale: locale, stage: stage)
    }

    /// The interface language the scene asks for, if the app has it.
    func interfaceLocale(for configuration: ProductConfiguration) -> InterfaceLocaleID? {
        guard let locale else { return nil }
        return InterfaceLocalePolicy.allowedLocales(for: configuration.variant).contains(locale) ? locale : nil
    }

    /// The saved place the scene starts from.
    var progress: BigSmallEqualProgress {
        switch state {
        case .objects: return BigSmallEqualProgress(stage: 1, correct: 3)
        case .numbers: return BigSmallEqualProgress(stage: 2, correct: 3)
        case .bignumbers: return BigSmallEqualProgress(stage: 3, correct: 3)
        case .mixed, .finished: return BigSmallEqualProgress(stage: BigSmallEqualRules.mixed, correct: 0)
        case .laststar: return BigSmallEqualProgress(stage: stage ?? 1, correct: BigSmallEqualRules.correctPerLevel - 1)
        case .stageup: return BigSmallEqualProgress(stage: stage ?? 2, correct: 0)
        case .video: return BigSmallEqualProgress(stage: BigSmallEqualRules.levels, correct: BigSmallEqualRules.correctPerLevel - 1)
        case .start, .drag, .hover, .right, .wrong, .wobble, .card:
            return BigSmallEqualProgress(stage: stage ?? 1, correct: 3)
        }
    }
}

/// The game in a QA scene's state (RootView shows it over the hub, as the Toy Store's).
struct BigSmallEqualQAScreen: View {
    private let scene: BigSmallEqualQAScene
    private let interfaceLocale: InterfaceLocaleID?
    @StateObject private var game: BigSmallEqualGame

    init(scene: BigSmallEqualQAScene, configuration: ProductConfiguration) {
        self.scene = scene
        interfaceLocale = scene.interfaceLocale(for: configuration)
        _game = StateObject(wrappedValue: BigSmallEqualGame(
            store: BigSmallEqualMemoryStore(scene.progress),
            random: BigSmallEqualRandom(seed: BigSmallEqualQAScene.seed),
            speaks: false
        ))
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

    @MainActor @ViewBuilder
    private var screen: some View {
        if scene.state == .card {
            BigSmallEqualQACard()
        } else {
            let game = self.game
            let scene = self.scene
            BigSmallEqualScreen(game: game, onExit: {}, onReady: {
                Self.apply(scene, to: game)
            })
        }
    }

    @MainActor
    private static func apply(_ scene: BigSmallEqualQAScene, to game: BigSmallEqualGame) {
        guard let answer = game.exercise?.answer else { return }
        switch scene.state {
        case .start, .objects, .numbers, .bignumbers, .mixed, .card:
            break
        case .drag:
            game.qaHold(answer, part: 0.5)
        case .hover:
            game.qaHold(answer, part: 0.92)
        case .right, .laststar:
            game.qaPlaceRight()
        case .wrong:
            game.qaLandWrong()
        case .wobble:
            game.qaWobble()
        case .stageup:
            game.qaStageUp()
        case .video:
            game.qaShowVideo(at: 2)
        case .finished:
            game.qaShowFinished()
        }
    }
}

/// The menu card's picture and label, as the hub's card shows them (lavender, bg_menu_card_lavender).
private struct BigSmallEqualQACard: View {
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID

    var body: some View {
        ZStack {
            MinikSkyBackground()
            VStack(spacing: 12) {
                BigSmallEqualCardArt()
                    .frame(width: 220)
                Text(verbatim: BigSmallEqualCopy(locale: interfaceLocaleID).menu)
                    .font(MinikPretty.titleFont(20))
                    .foregroundStyle(MinikPretty.navy)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
