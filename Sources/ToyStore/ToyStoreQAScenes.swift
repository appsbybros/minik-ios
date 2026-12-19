import SwiftUI

/// QA captures of the Toy Store: launch with `-MinikScreenshotScene minikqa.toystore.<scene>` (and
/// `-AppleLanguages (he)` or `(en)`). RootView shows the scene over the hub; normal launches never
/// set the argument. The rounds are seeded, the game is quiet and the child's saved level is untouched.
enum ToyStoreQAScene: String, CaseIterable {
    /// The intro video with its Skip button.
    case intro
    /// Counting, level 4: three kinds in the order, nothing in the basket.
    case order
    /// Counting, level 4: the order in the basket, before Done.
    case basket
    /// Counting, level 5 (a kind that is not ordered): one toy short, Done tapped (the line wobbles).
    case wrong
    /// Paying, level 3: one coin in the first slot.
    case pay
    /// Paying, level 6: the coin of 10 in the row, 10 and 5 in the slots.
    case level6
    /// Change, level 7: "paid - price = ?" with the right coin in the slot.
    case change
    /// The level-up window ("You're moving up to level 2!") over the next round.
    case levelup
    /// The celebration of a right payment: confetti, Minik's jump, the new star.
    case done
    /// The menu card's picture and label.
    case card

    static let prefix = "minikqa.toystore"

    static var current: ToyStoreQAScene? {
        StoreScreenshotScene.value(after: prefix).flatMap { ToyStoreQAScene(rawValue: $0) }
    }

    /// The saved progress ("level,stars,hard") the scene starts from.
    var progress: String {
        switch self {
        case .intro, .levelup: return "2,0,0"
        case .order, .basket: return "4,1,0"
        case .wrong: return "5,0,0"
        case .pay, .done: return "3,1,0"
        case .level6: return "6,0,0"
        case .change: return "7,1,0"
        case .card: return "1,0,0"
        }
    }
}

struct ToyStoreQAScreen: View {
    let scene: ToyStoreQAScene
    @StateObject private var game: ToyStoreGame
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID

    init(scene: ToyStoreQAScene) {
        self.scene = scene
        _game = StateObject(wrappedValue: ToyStoreGame(
            progressStore: ToyStoreMemoryProgressStore(scene.progress),
            seed: 7,
            speaks: false,
            playsIntro: scene == .intro
        ))
    }

    var body: some View {
        if scene == .card {
            ZStack {
                MinikSkyBackground()
                VStack(spacing: 12) {
                    ToyStoreCardArt()
                        .frame(width: 220)
                    Text(verbatim: ToyStoreCopy(locale: interfaceLocaleID).menu)
                        .font(MinikPretty.titleFont(20))
                        .foregroundStyle(MinikPretty.navy)
                        .multilineTextAlignment(.center)
                }
            }
        } else {
            ToyStoreView(game: game, learnsHebrew: interfaceLocaleID == .hebrew, onExit: {})
                .task { await prepare() }
        }
    }

    /// Waits for the first round, then puts the game where the scene shows it.
    @MainActor
    private func prepare() async {
        try? await Task.sleep(nanoseconds: 400_000_000)
        guard let round = game.round else { return }
        switch scene {
        case .intro, .order, .card:
            break
        case .basket:
            game.qaFillBasket(short: false)
        case .wrong:
            game.qaFillBasket(short: true)
            try? await Task.sleep(nanoseconds: 300_000_000)
            game.checkCount()
        case .pay:
            game.qaEnterPay(coins: [round.coins.last(where: { $0 < round.price }) ?? 1])
        case .level6:
            game.qaEnterPay(coins: [10, 5])
        case .change:
            game.qaEnterPay(coins: [round.target])
        case .levelup:
            game.qaShowLevelUp(level: game.progress.level)
        case .done:
            game.qaCelebrate()
        }
    }
}
