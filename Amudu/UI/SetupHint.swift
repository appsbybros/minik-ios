import SwiftUI

/// Android `SetupHint` (3ef1ec6): a pointer on the setup page in a player's first games (owner, 2026-12-18): a gently
/// bobbing arrow pointing down at the control under it, with a short label saying what is there.
struct SetupHint: View {
    static let BLUE: UInt32 = 0xff4fc3ff
    static let GREEN: UInt32 = 0xff3dff8b
    /// Games a player starts with the pointers shown.
    static let GAMES = 3

    let text: String
    let color: UInt32
    @State private var bob = false

    var body: some View {
        HStack(spacing: 8) {
            SetupHintArrow()
                .fill(Color(argb: color))
                .frame(width: 30, height: 36)
                .offset(y: bob ? 5 : 0)
                .accessibilityHidden(true)
            Text(text)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color(argb: color))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { bob = true }
        }
    }
}

/// Android `SetupHint.Arrow`: a shaft and a head pointing down.
private struct SetupHintArrow: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let shaft = w * 0.17, head = h * 0.48
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + w / 2 - shaft, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + w / 2 + shaft, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + w / 2 + shaft, y: rect.minY + h - head))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.94, y: rect.minY + h - head))
        p.addLine(to: CGPoint(x: rect.minX + w / 2, y: rect.minY + h))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.06, y: rect.minY + h - head))
        p.addLine(to: CGPoint(x: rect.minX + w / 2 - shaft, y: rect.minY + h - head))
        p.closeSubpath()
        return p
    }
}
