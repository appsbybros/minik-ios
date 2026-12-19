import SwiftUI

/// The Letter Bridge menu card's picture, drawn like the game's scene: Minik next to a small bridge of three
/// letter bricks, the river and the flag, with rounded corners (Android LetterBridgeCardArt, a 640 x 560
/// drawable shown fitCenter in the card's art box). The menu shows g, t, n when the child learns English
/// (English Only included) and ת, ל, ב when the child learns Hebrew (Android ButtonsMenuFragment).
struct LetterBridgeCardArt: View {
    /// The drawable's 640 x 560.
    static let aspectRatio: CGFloat = 640.0 / 560.0

    let letters: [String]

    init(letters: [String]) {
        self.letters = letters
    }

    /// Android: `englishOnly || learnedLanguage == "en"` shows the English letters.
    init(learnedLanguage: LanguageIdentifier, englishOnly: Bool = false) {
        letters = Self.menuLetters(learnedLanguage: learnedLanguage, englishOnly: englishOnly)
    }

    static func menuLetters(learnedLanguage: LanguageIdentifier, englishOnly: Bool) -> [String] {
        englishOnly || learnedLanguage != .hebrew ? ["g", "t", "n"] : ["ת", "ל", "ב"]
    }

    var body: some View {
        let shown = self.letters
        Canvas { context, size in
            // Rounded corners, like a picture on the card.
            let radius = 0.09 * min(size.width, size.height)
            context.clip(to: Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: radius, style: .circular))
            LetterBridgePainter.drawCard(context, size: size, letters: shown)
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
