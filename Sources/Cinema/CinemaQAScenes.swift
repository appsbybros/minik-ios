import SwiftUI

/// QA captures of Minik's Cinema: launch with `-MinikScreenshotScene minikqa.cinema.<scene>[.<film id>][.en]` (and
/// `-AppleLanguages (he)`, `(en)`, `(ar)`...). `.en` tells the films in English (a child who learns English); without
/// it a Minik Plus child learns Hebrew. The default film is asking_for_help (five pictures, two questions, its own
/// feeling pictures, a closing message). RootView shows the scene over the hub; normal launches never set the
/// argument. The game is seeded and quiet, and the child's gold stars are untouched (a memory store).
enum CinemaQAScene: String, CaseIterable {
    /// The posters ("Choose a film"), The Birthday Gift with its gold star.
    case select
    /// The first viewing: the film playing in the middle, its name under it.
    case watch
    /// The first viewing paused by a tap on the film: the film stands still under the play button (2026-12-21).
    case paused
    /// The ordering activity: two pictures in their places, the rest on the tray.
    case order
    /// A picture chosen by a tap: lifted with a glow, the empty places glowing.
    case choose
    /// The first feeling question.
    case question
    /// The second feeling question (asking_for_help, first_day_of_school, new_friend_at_recess have two).
    case question2
    /// A right answer with its feedback on the cinema screen.
    case feedback
    /// The last right answer's closing message on the cinema screen.
    case closing
    /// The success screen: Minik, "Well done!", Play again and Choose another film.
    case success
    /// The menu card's picture and label.
    case card

    static let prefix = "minikqa.cinema"

    static var current: (scene: CinemaQAScene, film: String, english: Bool)? {
        guard let value = StoreScreenshotScene.value(after: prefix) else { return nil }
        let parts = value.split(separator: ".").map(String.init)
        guard let first = parts.first, let scene = CinemaQAScene(rawValue: first) else { return nil }
        let film = parts.dropFirst().first { $0 != "en" && $0 != "he" } ?? "asking_for_help"
        return (scene, film, parts.contains("en"))
    }
}

struct CinemaQAScreen: View {
    let scene: CinemaQAScene
    let film: String
    @StateObject private var game: CinemaGame
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID

    init(scene: CinemaQAScene, film: String, english: Bool) {
        self.scene = scene
        self.film = film
        #if MINIK_PLUS_ENGLISH
        let englishOnly = true
        #else
        let englishOnly = false
        #endif
        _game = StateObject(wrappedValue: CinemaGame(
            learnedLanguage: english ? .english : .hebrew,
            englishOnly: englishOnly,
            progressStore: CinemaMemoryProgressStore("birthday_gift"),
            seed: 7,
            speaks: false
        ))
    }

    var body: some View {
        if scene == .card {
            ZStack {
                MinikSkyBackground()
                VStack(spacing: 12) {
                    CinemaCardArt()
                        .frame(width: 220)
                    Text(verbatim: CinemaCopy(locale: interfaceLocaleID).menu)
                        .font(MinikPretty.titleFont(20))
                        .foregroundStyle(MinikPretty.navy)
                        .multilineTextAlignment(.center)
                }
            }
        } else {
            CinemaView(game: game, onExit: {})
                .task { await prepare() }
        }
    }

    /// Waits for the first layout, then puts the game where the scene shows it.
    @MainActor
    private func prepare() async {
        try? await Task.sleep(nanoseconds: 400_000_000)
        switch scene {
        case .select, .card:
            return
        default:
            break
        }
        game.qaStart(film)
        switch scene {
        case .select, .card, .watch:
            break
        case .paused:
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            game.tapScreen()
        case .order:
            game.qaOrder(placed: 2)
        case .choose:
            game.qaOrder(placed: 1)
            try? await Task.sleep(nanoseconds: 300_000_000)
            game.qaChoose()
        case .question:
            game.qaQuestion(0)
        case .question2:
            game.qaQuestion(1)
        case .feedback:
            game.qaQuestion(0)
            try? await Task.sleep(nanoseconds: 300_000_000)
            game.qaFeedback()
        case .closing:
            game.qaClosing()
        case .success:
            game.qaSuccess()
        }
    }
}
