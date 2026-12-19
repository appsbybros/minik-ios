import SwiftUI

/// QA screens of the picture games for the run check and screenshots: launch with
/// `-MinikScreenshotScene minikqa.picturegames.<game>.<state>[.he|.en]`, game `rhymes`, `opposites` or
/// `oddoneout`.
///
/// - `start`: the game as it opens: the first round, nothing tapped (the real game view, quiet).
/// - `right`: the same round just after the right card was tapped: the card green, Minik's jump.
/// - `wrong`: the same round just after a wrong card was tapped: the card red, the try-again Minik, Next.
///
/// `.he` / `.en` choose the words and the interface language (default: the app's learned and interface
/// languages; English Only always has English words and no Hebrew interface). The round is always the
/// same for a scene (a fixed seed), nothing is saved, and nothing is spoken.
struct PictureGameQAScene: Equatable {
    enum State: String, CaseIterable {
        case start
        case right
        case wrong
    }

    let game: PictureGame
    let state: State
    let language: LanguageIdentifier?

    static let prefix = "minikqa.picturegames"
    static let seed: UInt64 = 20_261_219

    static var current: PictureGameQAScene? {
        parse(StoreScreenshotScene.value(after: prefix))
    }

    /// RootView shows PictureGameQAScreen in place of the hub when this is true.
    static var isRequested: Bool { current != nil }

    /// The game's name in a scene ("oddoneout" for Odd One Out).
    static func sceneName(of game: PictureGame) -> String {
        game.rawValue.lowercased()
    }

    /// "rhymes.wrong.he" -> Rhymes, wrong, Hebrew.
    static func parse(_ value: String?) -> PictureGameQAScene? {
        guard let value else { return nil }
        let parts = value.split(separator: ".").map(String.init)
        guard parts.count >= 2,
              let game = PictureGame.allCases.first(where: { sceneName(of: $0) == parts[0].lowercased() }),
              let state = State(rawValue: parts[1]) else { return nil }
        var language: LanguageIdentifier?
        for part in parts.dropFirst(2) {
            switch part {
            case "he": language = .hebrew
            case "en": language = .english
            default: break
            }
        }
        return PictureGameQAScene(game: game, state: state, language: language)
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

/// A picture game in a QA scene's state (RootView shows it in place of the hub).
struct PictureGameQAScreen: View {
    private let scene: PictureGameQAScene
    private let learnedLanguage: LanguageIdentifier
    private let interfaceLocale: InterfaceLocaleID?

    init(scene: PictureGameQAScene, configuration: ProductConfiguration) {
        self.scene = scene
        learnedLanguage = scene.learnedLanguage(for: configuration)
        interfaceLocale = scene.interfaceLocale(for: configuration)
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
        switch scene.state {
        case .start:
            PictureGameView(
                game: scene.game,
                language: learnedLanguage,
                store: PictureGameMemoryStore(),
                random: PictureGameRandom(seed: PictureGameQAScene.seed),
                speaks: false,
                onAttempt: { _ in },
                onExit: {}
            )
        case .right, .wrong:
            PictureGameQAAnswer(game: scene.game, language: learnedLanguage, right: scene.state == .right)
        }
    }
}

/// The page of the scene's first round just after a card was tapped, held still: the right card with
/// Minik's success jump at its height, or a wrong card with the try-again Minik and Next.
private struct PictureGameQAAnswer: View {
    let game: PictureGame
    let language: LanguageIdentifier
    let right: Bool

    var body: some View {
        let challenge = PictureGameSession.challenge(
            for: Self.firstRound(game: game, language: language), number: 1,
            language: PictureGameLanguage(learnedLanguage: language)
        )
        if let challenge {
            let chosen = Self.chosenChoice(in: challenge, right: right)
            if right {
                // The jump is drawn from when it started; starting it 0.6 seconds ago on every frame holds
                // Minik at the top of his jump for the screenshot.
                TimelineView(.animation) { context in
                    page(challenge, chosen: chosen, startedAt: context.date.addingTimeInterval(-0.6))
                }
            } else {
                page(challenge, chosen: chosen, startedAt: Date())
            }
        }
    }

    private func page(_ challenge: Challenge, chosen: ChoiceID?, startedAt: Date) -> some View {
        LanguageChoicePage(
            challenge: challenge,
            presentation: .pictureGame(game),
            result: right ? .correct : .incorrect,
            reaction: right ? .correct : .incorrect,
            selectedChoiceID: chosen,
            canSelect: false,
            canSkip: !right,
            feedbackStartedAt: startedAt,
            successAsset: MinikVisualAsset.success,
            successDirection: 1,
            feedbackBonusRun: 1,
            encouragementEnabled: true,
            onSelect: { _ in },
            onReplay: {},
            onSkip: {},
            onExit: {}
        )
    }

    /// The scene's round: the first round of a new child, from the scenes' seed (as `start` shows it).
    private static func firstRound(game: PictureGame, language: LanguageIdentifier) -> PictureRound {
        var generator = PictureRoundGenerator(
            game: game,
            language: PictureGameLanguage(learnedLanguage: language),
            random: PictureGameRandom(seed: PictureGameQAScene.seed)
        )
        return generator.next(tier: 0)
    }

    private static func chosenChoice(in challenge: Challenge, right: Bool) -> ChoiceID? {
        guard case .semanticValue(let expected) = challenge.expectedAnswer else { return nil }
        let choice = challenge.choices.first { right ? $0.semanticValue == expected : $0.semanticValue != expected }
        return choice?.id
    }
}
