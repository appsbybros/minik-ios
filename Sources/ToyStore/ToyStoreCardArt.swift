import SwiftUI

/// The menu card's picture (Android ToyStoreCardArt, a Drawable of 640 x 560): a small shop front
/// with the awning, a shelf of toys, Minik, the counter with the basket and the register, in a
/// rounded rectangle. The hub shows it on the Toy Store card with ToyStoreCopy.menu under it.
struct ToyStoreCardArt: View {
    /// Android getIntrinsicWidth / getIntrinsicHeight.
    static let aspectRatio: CGFloat = 640.0 / 560.0

    var body: some View {
        Canvas { context, size in
            Self.draw(context, size: size)
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .accessibilityHidden(true)
    }

    static func draw(_ context: GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        var c = context
        c.clip(to: ToyStorePainter.roundRect(CGRect(x: 0, y: 0, width: w, height: h), 0.09 * min(w, h)))
        let s = w / 320
        // Sky, wall, awning.
        c.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: ToyStorePainter.vertical(ToyStoreColors.hex(0xBFE8FF), ToyStoreColors.hex(0xE8F7FF), 0, h))
        c.fill(Path(CGRect(x: 0, y: 0.2 * h, width: w, height: 0.8 * h)), with: .color(ToyStoreColors.hex(0xFFEDE6)))
        ToyStorePainter.drawAwning(c, width: w, top: 0.04 * h, bottom: 0.3 * h, s: s)
        // A shelf with toys, a counter, Minik behind it.
        let shelfY = 0.56 * h
        ToyStorePainter.drawPlank(c, left: 0.38 * w, right: 0.96 * w, top: shelfY, h: 0.04 * h)
        let toyH = 0.2 * h
        for (i, id) in ["car", "teddy", "ball", "doll"].enumerated() {
            guard let toy = ToyStoreToys.byID(id) else { continue }
            let left = 0.4 * w + CGFloat(i) * 0.14 * w
            ToyStorePainter.drawToy(c, toy, in: CGRect(x: left, y: shelfY - toyH, width: 0.13 * w, height: toyH), variant: i)
        }
        let minik = c.resolve(Image(MinikVisualAsset.success))
        ToyStorePainter.drawImageFit(c, minik, ToyStoreBox(0.02 * w, 0.33 * h, 0.38 * w, 0.92 * h))
        c.fill(Path(CGRect(x: 0, y: 0.8 * h, width: w, height: 0.2 * h)), with: ToyStorePainter.vertical(ToyStoreColors.hex(0xE8AE6C), ToyStoreColors.hex(0xC98A4B), 0.8 * h, h))
        ToyStorePainter.drawBasket(c, ToyStoreBox(0.42 * w, 0.66 * h, 0.66 * w, 0.84 * h))
        ToyStorePainter.drawRegister(c, ToyStoreBox(0.72 * w, 0.62 * h, 0.94 * w, 0.84 * h), price: nil)
    }
}
