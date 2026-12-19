import SwiftUI
import UIKit

/// Android `ReadyOverlay` (5925fa6): the Ready screen over a game that has just opened (`ReadyGate`). The field shows
/// through a dark veil that takes every touch, so nothing in the game moves. While the field is still loading it says
/// so; then a big Ready button. Online, it shows who is in the game and who the game is still waiting for, and the host
/// is asked after a minute whether to keep waiting or start now. This is the state; `ReadyOverlayView` draws it.
@MainActor final class ReadyOverlay: ObservableObject {
    struct Player: Equatable, Identifiable {
        let id: String
        let name: String
        let character: String
        let ready: Bool
        let you: Bool
    }

    struct State: Equatable {
        var meReady = false
        var players: [Player] = []
        var waiting: [String] = []
        var asking = false
        var canStart = true
        var hostNow = false
    }

    let online: Bool
    let ownCharacter: String
    var onReady: (@MainActor () -> Void)?
    var onKeepWaiting: (@MainActor () -> Void)?
    var onStartNow: (@MainActor () -> Void)?
    @Published private(set) var state = State()
    @Published private(set) var loaded = false
    @Published private(set) var tapped = false
    @Published private(set) var closing = false

    init(online: Bool, ownCharacter: String) {
        self.online = online
        self.ownCharacter = ownCharacter
        // If the field never reports its first picture, the player can still start.
        _ = afterDelay(8) { [weak self] in self?.sceneLoaded() }
    }

    /// The field has drawn its first picture: the Ready button can be tapped.
    func sceneLoaded() {
        if loaded || closing { return }
        loaded = true
    }

    func show(_ next: State) {
        if closing || next == state { return }
        state = next
    }

    /// Fades out and leaves the game (the model removes it after the fade).
    func close() {
        if closing { return }
        closing = true
    }

    func tapReady() {
        if tapped || !loaded { return }
        tapped = true
        onReady?()
    }
}

/// Android `ReadyOverlay`'s views: title, subtitle, the player's own portrait (alone), the players' chips (online), the
/// loading line, the pulsing Ready button, the green "Ready ✓", the waiting line and the host's card. A landscape phone
/// (height under 520 points) is compact: the host's question comes first there.
struct ReadyOverlayView: View {
    @ObservedObject var overlay: ReadyOverlay
    let art: ArtStore
    let hebrew: Bool
    @State private var popped = false
    @State private var pulsing = false
    @State private var chipPopped = false
    @State private var cardShown = false

    private func tr(_ en: String, _ he: String) -> String {
        return GameText.t(en, he, hebrew: hebrew)
    }

    private var language: String {
        return hebrew ? "he" : AppText.language
    }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 520
            let side = max((geo.size.width - 520) / 2, 20)
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    column(compact: compact, width: geo.size.width - side * 2)
                        .padding(.horizontal, side)
                        .padding(.vertical, 18)
                        .frame(minHeight: geo.size.height)
                }
                .onChange(of: cardVisible) { _, shown in
                    if shown { withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo("hostCard", anchor: .top) } }
                }
            }
        }
        .background(
            LinearGradient(colors: [Color(argb: 0xe0071726), Color(argb: 0xf2071726)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        // The veil takes every touch: nothing in the game moves.
        .contentShape(Rectangle())
        .onTapGesture {}
        .opacity(overlay.closing ? 0 : 1)
        .animation(.easeOut(duration: 0.24), value: overlay.closing)
        .environment(\.layoutDirection, AppText.rtl ? .rightToLeft : .leftToRight)
    }

    private var others: [String] {
        return overlay.state.waiting
    }

    private var cardVisible: Bool {
        return overlay.state.asking && !others.isEmpty
    }

    @ViewBuilder
    private func column(compact: Bool, width: CGFloat) -> some View {
        let s = overlay.state
        let meReady = s.meReady || overlay.tapped
        // A landscape phone has no room for everything: the host's question comes first (and Ready, if not tapped yet).
        let tight = compact && cardVisible
        let showChips = overlay.online && s.players.count > 1 && !(compact && s.asking)
        let chipsFit = CGFloat(s.players.count) * ((compact ? 46 : 58) + 14) <= width
        VStack(spacing: 0) {
            if !tight {
                centred(tr("Ready to play?", "מוכנים לשחק?"), size: compact ? 24 : 30, color: 0xffffffff, bold: true)
                    .shadow(color: Color(argb: 0x99000000), radius: 6, x: 0, y: 2)
                centred(overlay.online ? tr("The game starts when everyone taps Ready.", "המשחק יתחיל כשכולם ילחצו על מוכנים.")
                                       : tr("The game starts when you tap Ready.", "המשחק יתחיל כשתלחצו על מוכנים."),
                        size: 17, color: 0xffd7ecff, bold: false)
                    .lineSpacing(2)
                    .padding(.top, 8)
            }
            if !overlay.online && !compact {
                Image(uiImage: art.portrait(overlay.ownCharacter))
                    .resizable()
                    .scaledToFit()
                    .padding(10)
                    .frame(width: 96, height: 96)
                    .background(Circle().fill(Color(argb: 0x26ffffff)))
                    .overlay(Circle().strokeBorder(Color(argb: 0xffffc24d), lineWidth: 3))
                    .accessibilityHidden(true)
                    .padding(.top, 16)
            }
            if showChips {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(s.players) { chip($0, compact: compact) }
                    }
                }
                .fixedSize(horizontal: chipsFit, vertical: true)
                .padding(.top, 14)
            }
            if !overlay.loaded && !meReady {
                HStack(spacing: 12) {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .frame(width: 30, height: 30)
                    Text(tr("Getting the field ready…", "מכינים את המגרש…"))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(argb: 0xffd7ecff))
                }
                .frame(minHeight: 92)
                .padding(.top, 18)
            }
            if overlay.loaded && !meReady {
                readyButton(compact: compact)
                    .padding(.top, 18)
            }
            if meReady && !tight {
                Text(tr("Ready ✓", "מוכנים ✓"))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 26)
                    .frame(minWidth: 180, minHeight: 60)
                    .modifier(FamilyKit.RaisedLettering(cornerRadius: 30))
                    .background(SkySurface(color: 0xff2fbf71, radius: 30))
                    .scaleEffect(chipPopped ? 1 : 0.8)
                    .onAppear {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.55)) { chipPopped = true }
                    }
                    .accessibilityElement(children: .combine)
                    .padding(.top, 18)
            }
            if meReady && !others.isEmpty && !s.asking {
                centred(tr("Waiting for {0}", "מחכים {0}").replacingOccurrences(of: "{0}", with: ReadyNames.list(others, language, hebrewPrefix: "ל")),
                        size: 19, color: 0xffffffff, bold: true)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color(argb: 0x33ffffff))
                            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color(argb: 0x55ffffff), lineWidth: 1))
                    )
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)
            }
            if cardVisible {
                hostCard(width: width)
                    .id("hostCard")
                    .scaleEffect(cardShown ? 1 : 0.92)
                    .opacity(cardShown ? 1 : 0)
                    .onAppear {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.6)) { cardShown = true }
                    }
                    .onDisappear { cardShown = false }
                    .padding(.top, 18)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func centred(_ text: String, size: CGFloat, color: UInt32, bold: Bool) -> some View {
        Text(text)
            .font(.system(size: size, weight: bold ? .bold : .regular))
            .foregroundColor(Color(argb: color))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
    }

    /// Android `readyButton`: yellow (a gradient face), 32 sp (28 compact), at least 260 wide and 92 high (76 compact); it
    /// pops in when the field is ready and then pulses until it is tapped.
    private func readyButton(compact: Bool) -> some View {
        let height: CGFloat = compact ? 76 : 92
        return Button { overlay.tapReady() } label: {
            Text(tr("Ready button", "מוכנים!"))
                .font(.system(size: compact ? 28 : 32, weight: .bold))
                .foregroundColor(Color(argb: 0xff12324a))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 56)
                .padding(.vertical, 10)
                .frame(minWidth: 260, minHeight: height)
                .contentShape(Rectangle())
        }
        .buttonStyle(SkyButtonStyle(color: 0xffffc24d, radius: height / 2, faceGradient: [0xffffe27a, 0xffffa940]))
        .scaleEffect(popped ? (pulsing ? 1.06 : 1) : 0.6)
        .onAppear {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.45)) { popped = true }
            _ = afterDelay(0.38) {
                guard !overlay.tapped, !overlay.closing else { return }
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { pulsing = true }
            }
        }
    }

    /// Android `card`: who the game still waits for, and (when there are enough players) Keep waiting / Start now; a
    /// host who took over from the first one is told so.
    private func hostCard(width: CGFloat) -> some View {
        let s = overlay.state
        // Android: side by side when the card's inner width is at least 400, else one under the other.
        let wide = width - 40 >= 400
        return VStack(spacing: 0) {
            if s.hostNow {
                cardText(tr("You are the host now.", "עכשיו אתם המארחים."), size: 15, color: 0xff2f6f9f, bold: true)
            }
            cardText(tr("Still waiting for {0}", "עדיין מחכים {0}").replacingOccurrences(of: "{0}", with: ReadyNames.list(others, language, hebrewPrefix: "ל")),
                     size: 21, color: 0xff12324a, bold: true)
                .padding(.top, s.hostNow ? 4 : 0)
            if s.canStart {
                cardText(tr("Start without {0}?", "להתחיל בלי {0}?").replacingOccurrences(of: "{0}", with: ReadyNames.list(others, language)),
                         size: 17, color: 0xff12324a, bold: false)
                    .padding(.top, 8)
            } else {
                cardText(tr("At least 2 players are required to start a game.", "צריך לפחות 2 שחקנים כדי להתחיל משחק."),
                         size: 15, color: 0xffb3261e, bold: true)
                    .padding(.top, 8)
            }
            Group {
                if wide && s.canStart {
                    HStack(spacing: 12) {
                        cardButton(tr("Keep waiting", "ממשיכים לחכות"), color: 0xffc4e5ff) { overlay.onKeepWaiting?() }
                        cardButton(tr("Start now", "מתחילים עכשיו"), color: 0xffffb347) { overlay.onStartNow?() }
                    }
                } else {
                    VStack(spacing: 10) {
                        cardButton(tr("Keep waiting", "ממשיכים לחכות"), color: 0xffc4e5ff) { overlay.onKeepWaiting?() }
                        if s.canStart {
                            cardButton(tr("Start now", "מתחילים עכשיו"), color: 0xffffb347) { overlay.onStartNow?() }
                        }
                    }
                }
            }
            .padding(.top, 14)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background(SkySurface(color: 0xfff6f8ff, radius: 24, panel: true))
    }

    private func cardText(_ text: String, size: CGFloat, color: UInt32, bold: Bool) -> some View {
        centred(text, size: size, color: color, bold: bold)
    }

    private func cardButton(_ title: String, color: UInt32, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Color(argb: 0xff12324a))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 26)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 56)
                .contentShape(Rectangle())
        }
        .buttonStyle(SkyButtonStyle(color: color, radius: 28))
    }

    /// Android `chip(p)`: the portrait in a ring (green with a drawn tick once Ready, faded until then) and the name.
    private func chip(_ p: ReadyOverlay.Player, compact: Bool) -> some View {
        let size: CGFloat = compact ? 46 : 58
        let name = p.you ? tr("You", "אתם") : p.name
        return VStack(spacing: 0) {
            ZStack(alignment: .bottomTrailing) {
                Image(uiImage: art.portrait(p.character))
                    .resizable()
                    .scaledToFit()
                    .padding(6)
                    .frame(width: size, height: size)
                    .opacity(p.ready ? 1 : 0.55)
                    .background(Circle().fill(Color(argb: p.ready ? 0x4d2fbf71 : 0x26ffffff)))
                    .overlay(Circle().strokeBorder(Color(argb: p.ready ? 0xff2fbf71 : 0x66ffffff), lineWidth: 3))
                if p.ready {
                    CheckBadge()
                        .frame(width: 22, height: 22)
                }
            }
            Text(name)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(Color(argb: p.ready ? 0xffffffff : 0xffc9dcec))
                .lineLimit(1)
                .padding(.top, 5)
        }
        .padding(.horizontal, 7)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name + " · " + (p.ready ? tr("Ready ✓", "מוכנים ✓") : tr("Not ready yet", "עוד לא מוכנים")))
    }
}

/// Android `CheckBadge`: a green circle with a white tick, drawn (not a font glyph) so it sits exactly in its circle.
private struct CheckBadge: View {
    var body: some View {
        Canvas { context, size in
            let s = min(size.width, size.height)
            let r = s / 2
            let ring = s * 0.09
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let circle = Path(ellipseIn: CGRect(x: c.x - r + ring / 2, y: c.y - r + ring / 2, width: (r - ring / 2) * 2, height: (r - ring / 2) * 2))
            context.fill(circle, with: .color(Color(argb: 0xff2fbf71)))
            context.stroke(circle, with: .color(.white), lineWidth: ring)
            var tick = Path()
            tick.move(to: CGPoint(x: c.x - s * 0.22, y: c.y + s * 0.01))
            tick.addLine(to: CGPoint(x: c.x - s * 0.06, y: c.y + s * 0.17))
            tick.addLine(to: CGPoint(x: c.x + s * 0.24, y: c.y - s * 0.15))
            context.stroke(tick, with: .color(.white), style: StrokeStyle(lineWidth: s * 0.13, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}
