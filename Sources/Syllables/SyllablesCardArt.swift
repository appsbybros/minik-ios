import SwiftUI

/// The Clap the Syllables menu card's picture (Android SyllablesCardArt, a 640 x 560 drawable shown fitCenter in the
/// card's art box): a banana on a warm yellow ground, a clap's rays beside it, and its word in three parts on pills,
/// the first part lit (בָּ-נָ-נָה when the child learns Hebrew, ba-na-na otherwise; Android ButtonsMenuFragment passes
/// hebrew = !learnsEnglish).
struct SyllablesCardArt: View {
    /// The drawable's 640 x 560.
    static let aspectRatio: CGFloat = 640.0 / 560.0

    let hebrew: Bool

    init(hebrew: Bool) {
        self.hebrew = hebrew
    }

    /// The parts as Android lists them, left to right on the card, and which one is lit (the word's first part:
    /// the right one in Hebrew).
    static func parts(hebrew: Bool) -> (parts: [String], lit: Int) {
        hebrew ? (["נָה", "נָ", "בָּ"], 2) : (["ba", "na", "na"], 0)
    }

    var body: some View {
        let hebrew = self.hebrew
        Canvas { context, size in
            Self.draw(context, size: size, hebrew: hebrew, banana: context.resolve(Image("banana")))
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    static func draw(_ context: GraphicsContext, size: CGSize, hebrew: Bool, banana: GraphicsContext.ResolvedImage?) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        var context = context
        let radius = 0.09 * min(w, h)
        context.clip(to: Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: radius, style: .circular))
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [MinikPretty.color(0xFFF6D8), MinikPretty.color(0xFFE7A6)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: h)
            )
        )

        // The banana in the middle top (fitted into its square).
        let picture = 0.5 * h
        if let banana {
            let iw = banana.size.width > 0 ? banana.size.width : picture
            let ih = banana.size.height > 0 ? banana.size.height : picture
            let scale = min(picture / iw, picture / ih)
            let dw = iw * scale
            let dh = ih * scale
            let left = (w - picture) / 2
            let top = 0.06 * h
            context.draw(banana, in: CGRect(x: left + (picture - dw) / 2, y: top + (picture - dh) / 2, width: dw, height: dh))
        }

        // A clap beside it: yellow rays.
        let cx = 0.17 * w
        let cy = 0.24 * h
        let r = 0.11 * w
        let rays = StrokeStyle(lineWidth: 0.018 * w, lineCap: .round)
        for i in 0 ..< 8 {
            let a = -Double.pi / 2 + Double(i) * Double.pi / 4
            var path = Path()
            path.move(to: CGPoint(x: cx + 0.45 * r * CGFloat(cos(a)), y: cy + 0.45 * r * CGFloat(sin(a))))
            path.addLine(to: CGPoint(x: cx + r * CGFloat(cos(a)), y: cy + r * CGFloat(sin(a))))
            context.stroke(path, with: .color(MinikPretty.color(0xFFB81C)), style: rays)
        }

        // The three parts on pills, each part's ink centred in its pill.
        let (shown, litIndex) = Self.parts(hebrew: hebrew)
        let textSize = 0.13 * h
        let factor = textSize / SyllablesGlyphs.referenceSize
        let pillH = 0.22 * h
        let gap = 0.035 * w
        let lines = shown.map { SyllablesGlyphs.line($0) }
        let widths = lines.map { ($0?.advance ?? 0) * factor + 0.09 * w }
        let total = widths.reduce(0, +) + gap * CGFloat(shown.count - 1)
        var x = (w - total) / 2
        let top = 0.66 * h
        for (i, line) in lines.enumerated() {
            let lit = i == litIndex
            let rect = CGRect(x: x, y: top, width: widths[i], height: pillH)
            let shape = Path(roundedRect: rect, cornerRadius: 0.3 * pillH, style: .circular)
            context.fill(shape, with: .color(lit ? MinikPretty.color(0xFFD94A) : .white))
            context.stroke(shape, with: .color(MinikPretty.color(lit ? 0xF0A202 : 0xB9A8F7)), lineWidth: 0.012 * w)
            if let line {
                SyllablesGlyphs.fill(
                    context, line, size: textSize,
                    x: rect.midX - line.ink.midX * factor,
                    baseline: rect.midY - line.ink.midY * factor,
                    color: lit ? SyllablesPieces.litInk : SyllablesPieces.ink
                )
            }
            x += widths[i] + gap
        }
    }
}
