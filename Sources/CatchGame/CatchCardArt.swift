import SwiftUI

/// The menu card's picture of a flying-Minik game (Android CatchCardArt, a Drawable of 640 x 560): the sky with a
/// rainbow, and two flying Minik carrying the game's cards (Android PlusMenuLook.art). The hub shows it on the
/// game's card with CatchGameCopy.menuLabel under it (docs/catch-games-ios-handoff.md).
struct CatchCardArt: View {
    /// Android getIntrinsicWidth / getIntrinsicHeight.
    static let aspectRatio: CGFloat = 640.0 / 560.0

    let items: [CatchItem]

    init(game: CatchGameKind, learnsEnglish: Bool) {
        items = Self.items(game, learnsEnglish: learnsEnglish)
    }

    /// The cards the two Minik carry: English A and b or Hebrew א and מ; A and a, or א in print and in cursive;
    /// 7 and 12; a star and a heart.
    static func items(_ game: CatchGameKind, learnsEnglish: Bool) -> [CatchItem] {
        switch game {
        case .letters:
            return learnsEnglish
                ? [CatchItem(id: "a", glyph: .upper), CatchItem(id: "b", glyph: .lower)]
                : [CatchItem(id: "א", glyph: .print), CatchItem(id: "מ", glyph: .print)]
        case .forms:
            return learnsEnglish
                ? [CatchItem(id: "a", glyph: .upper), CatchItem(id: "a", glyph: .lower)]
                : [CatchItem(id: "א", glyph: .print), CatchItem(id: "א", glyph: .cursive)]
        case .numbers:
            return [CatchItem(id: "7", glyph: .number), CatchItem(id: "12", glyph: .number)]
        case .shapes:
            return [CatchItem(id: "star", glyph: .shape, color: 2), CatchItem(id: "heart", glyph: .shape, color: 6)]
        }
    }

    var body: some View {
        let items = self.items
        Canvas { context, size in
            Self.draw(context, size: size, items: items)
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .accessibilityHidden(true)
    }

    static func draw(_ context: GraphicsContext, size: CGSize, items: [CatchItem]) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        var c = context
        c.clip(to: ToyStorePainter.roundRect(CGRect(x: 0, y: 0, width: w, height: h), 0.09 * min(w, h)))
        c.fill(
            Path(CGRect(x: 0, y: 0, width: w, height: h)),
            with: ToyStorePainter.vertical(CatchPainter.hex(0x8ED2FF), CatchPainter.hex(0xDDF3FF), 0, h)
        )
        CatchPainter.drawRainbow(c, w * 0.98, h * 0.62, w * 0.5)
        CatchPainter.drawCloud(c, w * 0.02, h * 0.7, w * 0.4, w * 0.17)
        let pictures = CatchPainter.minikPictures
        if let first = items.first {
            var big = c
            big.translateBy(x: 0.05 * w, y: 0.3 * h)
            let minik = c.resolve(Image(pictures[0]))
            CatchPainter.drawFlyer(big, size: 0.62 * h, vehicle: .balloon, variant: 0, facingLeft: false, minik: minik, item: first)
        }
        if items.count > 1 {
            var small = c
            small.translateBy(x: 0.56 * w, y: 0.06 * h)
            let minik = c.resolve(Image(pictures.count > 1 ? pictures[1] : pictures[0]))
            CatchPainter.drawFlyer(small, size: 0.5 * h, vehicle: .plane, variant: 0, facingLeft: true, minik: minik, item: items[1])
        }
    }
}
