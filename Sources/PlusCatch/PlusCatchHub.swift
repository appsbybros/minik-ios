import SwiftUI

/// The games of the plus-catch port (Android Minik Plus 1.21 to 1.25): the flying-Minik games (Catch the Letters,
/// the letter forms, Catch the Numbers, Catch the Shapes), Big · Small · Equal, and the Number and Shape Bridges.
/// docs/plus-catch-ios-handoff.md says what the hub still has to do for them.
enum PlusCatchGames {
    /// The games' per-child values, kept apart per learned language as Android keeps them since a9a3f88.
    /// `ChildProfileStoredKey.learnerKeys(for:)` adds them, so every child has their own place in each game.
    static var learnerKeys: [ChildProfileStoredKey] {
        CatchGameStoredKeys.learnerKeys + BigSmallEqualStoredKeys.learnerKeys + SequenceBridgeStoredKeys.learnerKeys
    }
}

/// QA captures of the plus-catch games (`-MinikScreenshotScene minikqa.catch.*`, `minikqa.bse.*`,
/// `minikqa.numberbridge.*`, `minikqa.shapebridge.*`): RootView lays this over everything, as it does the Toy
/// Store's, so a QA launch shows the game in the scene's state. A normal launch shows nothing here.
struct PlusCatchQAOverlay: View {
    let configuration: ProductConfiguration

    var body: some View {
        if configuration.contentDomain == .language {
            if let scene = CatchGameQAScene.current {
                CatchGameQAScreen(scene: scene, configuration: configuration)
            } else if let scene = BigSmallEqualQAScene.current {
                BigSmallEqualQAScreen(scene: scene, configuration: configuration)
            } else if let scene = SequenceBridgeQAScene.current {
                SequenceBridgeQAScreen(scene: scene, configuration: configuration)
            }
        }
    }
}
