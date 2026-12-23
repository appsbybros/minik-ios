import SwiftUI

/// Learning Progress's small vector icons (Android res/drawable/ic_lp_*.xml), drawn from the same path data.
enum LearningIcon: Hashable, Sendable {
    /// ic_lp_chart: three rising bars.
    case chart
    /// ic_lp_chevron: the purple arrow of the child picker and the cards (mirrored right to left).
    case chevron
    /// ic_lp_heart: Feelings & sequence.
    case heart
    /// ic_lp_play: the ▶ of Practice (mirrored right to left).
    case play
    /// ic_lp_target: accuracy.
    case target
    /// ic_lp_timer: practice time.
    case timer

    fileprivate var viewport: CGFloat {
        switch self {
        case .chart: return 32
        case .chevron: return 24
        case .play: return 12
        case .heart, .target, .timer: return 40
        }
    }

    fileprivate var mirrorsInRightToLeft: Bool { self == .chevron || self == .play }
}

struct LearningIconView: View {
    let icon: LearningIcon
    /// The chevron's own colour (#6A55D6), or another (the "previous" chevron is the same arrow turned around).
    var tint: Color?
    @Environment(\.layoutDirection) private var layoutDirection

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / icon.viewport
            context.translateBy(
                x: (size.width - icon.viewport * scale) / 2,
                y: (size.height - icon.viewport * scale) / 2
            )
            context.scaleBy(x: scale, y: scale)
            draw(in: &context)
        }
        .scaleEffect(x: icon.mirrorsInRightToLeft && layoutDirection == .rightToLeft ? -1 : 1, y: 1)
        .accessibilityHidden(true)
    }

    private func color(_ hex: UInt32, opacity: Double = 1) -> Color {
        MinikPretty.color(hex, opacity: opacity)
    }

    private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    private func line(_ from: CGPoint, _ to: CGPoint) -> Path {
        var path = Path()
        path.move(to: from)
        path.addLine(to: to)
        return path
    }

    private func draw(in context: inout GraphicsContext) {
        let round = StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round)
        switch icon {
        case .chart:
            let bars: [(CGFloat, CGFloat, UInt32)] = [(4, 18, 0x8FD3FF), (13, 11, 0x2B8FD6), (22, 3, 0x7B61E8)]
            for (x, top, hex) in bars {
                let rect = CGRect(x: x, y: top, width: 6, height: 29 - top)
                context.fill(Path(roundedRect: rect, cornerRadius: 2.5), with: .color(color(hex)))
            }
        case .chevron:
            var path = Path()
            path.move(to: CGPoint(x: 9, y: 5))
            path.addLine(to: CGPoint(x: 16, y: 12))
            path.addLine(to: CGPoint(x: 9, y: 19))
            var style = round
            style.lineWidth = 3
            context.stroke(path, with: .color(tint ?? color(0x6A55D6)), style: style)
        case .heart:
            var heart = Path()
            heart.move(to: CGPoint(x: 20, y: 35))
            heart.addCurve(to: CGPoint(x: 4, y: 14.6), control1: CGPoint(x: 11, y: 28.5), control2: CGPoint(x: 4, y: 22.6))
            heart.addCurve(to: CGPoint(x: 12.7, y: 5.6), control1: CGPoint(x: 4, y: 9.6), control2: CGPoint(x: 7.9, y: 5.6))
            heart.addCurve(to: CGPoint(x: 20, y: 9.5), control1: CGPoint(x: 15.7, y: 5.6), control2: CGPoint(x: 18.4, y: 7.1))
            heart.addCurve(to: CGPoint(x: 27.3, y: 5.6), control1: CGPoint(x: 21.6, y: 7.1), control2: CGPoint(x: 24.3, y: 5.6))
            heart.addCurve(to: CGPoint(x: 36, y: 14.6), control1: CGPoint(x: 32.1, y: 5.6), control2: CGPoint(x: 36, y: 9.6))
            heart.addCurve(to: CGPoint(x: 20, y: 35), control1: CGPoint(x: 36, y: 22.6), control2: CGPoint(x: 29, y: 28.5))
            heart.closeSubpath()
            context.fill(heart, with: .color(color(0xFF8FB1)))
            var shine = Path()
            shine.move(to: CGPoint(x: 11.2, y: 10.2))
            shine.addCurve(to: CGPoint(x: 7.8, y: 15.2), control1: CGPoint(x: 8.8, y: 10.8), control2: CGPoint(x: 7.6, y: 13))
            shine.addCurve(to: CGPoint(x: 9.4, y: 15.3), control1: CGPoint(x: 7.9, y: 16.1), control2: CGPoint(x: 9.2, y: 16.2))
            shine.addCurve(to: CGPoint(x: 12, y: 11.9), control1: CGPoint(x: 9.8, y: 13.6), control2: CGPoint(x: 10.7, y: 12.4))
            shine.addCurve(to: CGPoint(x: 11.2, y: 10.2), control1: CGPoint(x: 12.9, y: 11.5), control2: CGPoint(x: 12.2, y: 10))
            shine.closeSubpath()
            context.fill(shine, with: .color(Color.white.opacity(0.55)))
        case .play:
            var play = Path()
            play.move(to: CGPoint(x: 3, y: 1.6))
            play.addLine(to: CGPoint(x: 3, y: 10.4))
            play.addCurve(to: CGPoint(x: 4.6, y: 11.2), control1: CGPoint(x: 3, y: 11.2), control2: CGPoint(x: 3.9, y: 11.7))
            play.addLine(to: CGPoint(x: 10.8, y: 6.8))
            play.addCurve(to: CGPoint(x: 10.8, y: 5.2), control1: CGPoint(x: 11.4, y: 6.4), control2: CGPoint(x: 11.4, y: 5.6))
            play.addLine(to: CGPoint(x: 4.6, y: 0.8))
            play.addCurve(to: CGPoint(x: 3, y: 1.6), control1: CGPoint(x: 3.9, y: 0.3), control2: CGPoint(x: 3, y: 0.8))
            play.closeSubpath()
            context.fill(play, with: .color(tint ?? color(0x6A55D6)))
        case .target:
            context.fill(circle(20, 20, 16), with: .color(color(0xFF7A9C)))
            context.fill(circle(20, 20, 11.5), with: .color(.white))
            context.fill(circle(20, 20, 7.5), with: .color(color(0xFF7A9C)))
            context.fill(circle(20, 20, 3.8), with: .color(.white))
            var style = round
            style.lineWidth = 2.4
            context.stroke(line(CGPoint(x: 20, y: 20), CGPoint(x: 33, y: 7)), with: .color(color(0x2B3467)), style: style)
            var flight = Path()
            flight.move(to: CGPoint(x: 31, y: 4))
            flight.addLine(to: CGPoint(x: 36, y: 4))
            flight.addLine(to: CGPoint(x: 34.8, y: 7.8))
            flight.addLine(to: CGPoint(x: 31, y: 9))
            flight.closeSubpath()
            context.fill(flight, with: .color(color(0x2B8FD6)))
        case .timer:
            context.fill(Path(roundedRect: CGRect(x: 14.5, y: 2, width: 11, height: 3), cornerRadius: 1.5),
                         with: .color(color(0x2B8FD6)))
            context.fill(Path(CGRect(x: 18.5, y: 4, width: 3, height: 4)), with: .color(color(0x2B8FD6)))
            context.fill(circle(20, 22, 15), with: .color(color(0x2B8FD6)))
            context.fill(circle(20, 22, 11.5), with: .color(.white))
            var style = round
            style.lineWidth = 2.6
            context.stroke(line(CGPoint(x: 20, y: 22), CGPoint(x: 20, y: 14.5)), with: .color(color(0x2B3467)), style: style)
            context.stroke(line(CGPoint(x: 20, y: 22), CGPoint(x: 25.5, y: 25)), with: .color(color(0xFF7A9C)), style: style)
            context.fill(circle(20, 22, 1.8), with: .color(color(0x2B3467)))
        }
    }
}

/// An area's or suggestion's picture: the practice menu's icon, or the heart for Feelings & sequence.
struct LearningAreaIconView: View {
    let asset: String?

    var body: some View {
        if let asset {
            Image(asset)
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
        } else {
            LearningIconView(icon: .heart)
        }
    }
}
