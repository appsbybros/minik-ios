import SwiftUI

/// Rhymes, Opposites or Odd One Out (Android WriteScreen with a picture game, 4241394): the First Letter
/// Pictures page (MultipleChoiceView, LanguageChoicePage) with this game's rounds, words and progress.
/// Endless, as the word pages: a right answer or Next brings the next round; the close button leaves.
///
/// The hub opens it for LanguageActivityKind .rhymes, .opposites and .oddOneOut with the learned language
/// (`language`: the words the child hears; the instruction follows the app's language) and gives every
/// answer to recordLanguageAttempt (PictureGameProgressReporting).
struct PictureGameView: View {
    @StateObject private var session: PictureGameSession
    private let onAttempt: (ActivityAttemptData) -> Void
    private let onExit: () -> Void

    init(
        game: PictureGame,
        language: LanguageIdentifier,
        onAttempt: @escaping (ActivityAttemptData) -> Void,
        onExit: @escaping () -> Void
    ) {
        self.init(
            game: game,
            language: language,
            store: PictureGameUserDefaultsStore(language: PictureGameLanguage(learnedLanguage: language)),
            random: PictureGameRandom(),
            speaks: true,
            onAttempt: onAttempt,
            onExit: onExit
        )
    }

    /// The QA scenes: a memory store, a fixed seed and no speech.
    init(
        game: PictureGame,
        language: LanguageIdentifier,
        store: PictureGameProgressStore,
        random: PictureGameRandom,
        speaks: Bool,
        onAttempt: @escaping (ActivityAttemptData) -> Void,
        onExit: @escaping () -> Void
    ) {
        _session = StateObject(wrappedValue: PictureGameSession(
            game: game,
            learnedLanguage: language,
            store: store,
            random: random,
            speaks: speaks
        ))
        self.onAttempt = onAttempt
        self.onExit = onExit
    }

    var body: some View {
        let session = self.session
        let onAttempt = self.onAttempt
        if let first = session.makeChoiceSession() {
            MultipleChoiceView(
                session: first,
                progressActivityFamily: PictureGameProgressReporting.activityFamily,
                presentation: .pictureGame(session.game),
                onAttempt: { attempt in
                    session.record(attempt)
                    onAttempt(attempt)
                },
                speechScript: session.speechScript,
                makeNextSession: { session.nextChoiceSession() },
                onExit: onExit
            )
        } else {
            Color.clear.onAppear(perform: onExit)
        }
    }
}

/// The menu card's picture (Android PlusMenuLook: menu_rhymes_en for a child who learns English,
/// menu_rhymes_he for one who learns Hebrew, menu_opposites, menu_odd_one_out). The hub shows it on the
/// game's card with the card's label (plusMenu.card.*) under it.
struct PictureGameCardArt: View {
    let game: PictureGame
    let learnsEnglish: Bool

    static func assetName(for game: PictureGame, learnsEnglish: Bool) -> String {
        switch game {
        case .rhymes: return learnsEnglish ? "minik_pretty_menu_rhymes_en" : "minik_pretty_menu_rhymes_he"
        case .opposites: return "minik_pretty_menu_opposites"
        case .oddOneOut: return "minik_pretty_menu_odd_one_out"
        }
    }

    /// Width over height of the Android drawables (548 x 544; Odd One Out 430 x 560).
    static func aspectRatio(for game: PictureGame) -> CGFloat {
        game == .oddOneOut ? 430.0 / 560.0 : 548.0 / 544.0
    }

    var body: some View {
        Image(Self.assetName(for: game, learnsEnglish: learnsEnglish))
            .resizable()
            .aspectRatio(Self.aspectRatio(for: game), contentMode: .fit)
            .accessibilityHidden(true)
    }
}
