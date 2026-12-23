import SwiftUI
import UIKit

/// The small views of the Letter Bridge screen (Android letterbridge/BridgeViews.kt), drawn in code with the
/// same sizes and colours.
enum LetterBridgePieces {
    /// A picture card: white with a purple-to-blue frame and a soft shadow (PictureCardView). Tapping it
    /// says the word.
    static func drawPictureCard(_ context: GraphicsContext, size: CGSize, picture: GraphicsContext.ResolvedImage?) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let radius = 0.16 * w
        let line = 0.035 * w
        context.fill(
            Path(roundedRect: CGRect(x: 0, y: 0.03 * h, width: w, height: h - 0.03 * h), cornerRadius: radius, style: .circular),
            with: .color(MinikPretty.color(0x2B3467, opacity: 31.0 / 255))
        )
        let face = CGRect(x: line / 2, y: line / 2, width: w - line, height: h - 0.03 * h - line)
        let shape = Path(roundedRect: face, cornerRadius: radius, style: .circular)
        context.fill(shape, with: .color(.white))
        context.stroke(
            shape,
            with: .linearGradient(
                Gradient(colors: [MinikPretty.color(0x9C7BF7), MinikPretty.color(0x5EC3F5)]),
                startPoint: .zero,
                endPoint: CGPoint(x: w, y: h)
            ),
            lineWidth: line
        )
        guard let picture else { return }
        let inset = 0.12 * w
        let boxW = w - 2 * inset
        let boxH = face.height - 2 * inset
        guard boxW > 0, boxH > 0 else { return }
        let iw = picture.size.width > 0 ? picture.size.width : boxW
        let ih = picture.size.height > 0 ? picture.size.height : boxH
        let scale = min(boxW / iw, boxH / ih)
        let dw = iw * scale
        let dh = ih * scale
        context.draw(picture, in: CGRect(x: (w - dw) / 2, y: face.minY + (face.height - dh) / 2, width: dw, height: dh))
    }

    /// The star pill under the bricks: the good bridges at this level, out of 3 (StarPillView). In Hebrew and Arabic
    /// the stars fill from the right (Android draws them from the left in every language).
    static func drawStarPill(_ context: GraphicsContext, size: CGSize, stars: Int, popIndex: Int, pop: CGFloat, rtl: Bool = false) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let line = 0.07 * h
        let rect = CGRect(x: line / 2, y: line / 2, width: w - line, height: h - line)
        let shape = Path(roundedRect: rect, cornerRadius: h / 2, style: .circular)
        context.fill(shape, with: .color(MinikPretty.color(0xF3EFFF)))
        context.stroke(shape, with: .color(MinikPretty.color(0xA592F5)), lineWidth: line)
        let starSize = 0.72 * h
        let gap = (w - 3 * starSize) / 4
        for i in 0 ..< LetterBridgeRules.starsToLevelUp {
            let scale = i == popIndex ? pop : 1
            let s = starSize * scale
            let place = rtl ? LetterBridgeRules.starsToLevelUp - 1 - i : i
            let cx = gap + starSize / 2 + CGFloat(place) * (starSize + gap)
            let cy = h / 2
            LetterBridgeSoftStar.draw(context, in: CGRect(x: cx - s / 2, y: cy - s / 2, width: s, height: s), filled: i < stars)
        }
    }

    /// The places of the bricks in the tray: a dashed outline shows where a brick was taken from
    /// (TrayHolesView). A little inside the brick's place, so a brick at home hides it completely.
    static func drawTrayHoles(_ context: GraphicsContext, holes: [CGRect]) {
        for hole in holes {
            let u = hole.width
            let inset = 0.05 * u
            let rect = hole.insetBy(dx: inset, dy: inset)
            let shape = Path(roundedRect: rect, cornerRadius: 0.18 * u, style: .circular)
            context.fill(shape, with: .color(MinikPretty.color(0xF6F3FF)))
            context.stroke(
                shape,
                with: .color(MinikPretty.color(0xC3B6F4)),
                style: StrokeStyle(lineWidth: 0.035 * u, dash: [0.12 * u, 0.08 * u])
            )
        }
    }
}

/// The frosted panel behind the title and pictures, and the tray (Android MaterialCardView with
/// pretty_glass_strong #F2FFFFFF, a 2 dp white rim and pretty_panel_radius: 28, 36 on tablets).
struct LetterBridgeGlass: View {
    let cornerRadius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .circular)
            .fill(Color.white.opacity(242.0 / 255))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .circular)
                    .strokeBorder(Color.white, lineWidth: 2)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A letter brick the child drags (BrickView): white in the tray, stone once it is on the bridge.
struct LetterBridgeBrickView: View {
    let brick: LetterBridgeBrick
    let home: LetterBridgeBox
    let date: Date
    let accessibilityText: String
    let onBegin: (Int) -> Bool
    let onMove: (Int, CGSize) -> Void
    let onEnd: (Int) -> Void
    let onCancel: (Int) -> Void

    @GestureState private var touching = false
    @State private var accepted: Bool?

    var body: some View {
        let pose = brick.pose(at: date)
        let placed = brick.looksPlaced(at: date)
        let letter = brick.letter
        Canvas { context, size in
            LetterBridgePainter.drawBrick(context, CGRect(origin: .zero, size: size), letter: letter, placed: placed)
        }
        .frame(width: home.width, height: home.height)
        .scaleEffect(pose.scale)
        .rotationEffect(.degrees(Double(pose.rotation)))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named(LetterBridgeScreen.boardSpace))
                .updating($touching) { _, state, _ in
                    state = true
                }
                .onChanged { value in
                    // The first change is the finger coming down (Android ACTION_DOWN).
                    if accepted == nil {
                        accepted = onBegin(brick.id)
                    }
                    if accepted == true {
                        onMove(brick.id, value.translation)
                    }
                }
                .onEnded { _ in
                    // The game ignores it unless this brick is the one being dragged.
                    onEnd(brick.id)
                    accepted = nil
                }
        )
        .onChange(of: touching) { _, isTouching in
            guard !isTouching else { return }
            accepted = nil
            // A touch the system took away never reaches onEnded: the brick goes home. Done a moment later,
            // so an ordinary release is always dropped first (the game then ignores this).
            let id = brick.id
            DispatchQueue.main.async {
                onCancel(id)
            }
        }
        // Before .position, so VoiceOver frames the brick and not the whole board.
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: accessibilityText))
        .position(x: home.centerX + pose.x, y: home.centerY + pose.y)
    }
}
