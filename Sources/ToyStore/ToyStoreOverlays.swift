import AVFoundation
import SwiftUI
import UIKit

// The intro video (Android toyStoreVideoLayer with VideoPlayer and the Skip button) and the
// level-up window (Android LevelUpDialogFragment, dialog_level_up.xml), ported from 6052005.

/// Minik opens the store: res/raw/toy_store_intro.mp4 at 20% volume, fitted on #FCE3EC, with a
/// Skip button 28 points above the bottom. It plays once each time the game opens; its end or
/// Skip starts the first order. It pauses while the app is in the background.
struct ToyStoreIntroView: View {
    let onFinish: () -> Void

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.scenePhase) private var scenePhase
    @State private var player: AVPlayer?
    @State private var finished = false

    static let resource = "toy_store_intro"

    var body: some View {
        ZStack(alignment: .bottom) {
            ToyStoreColors.hex(0xFCE3EC)
                .ignoresSafeArea()
            ToyStoreVideoSurface(player: player)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            Button(action: finish) {
                Text(verbatim: interfaceLocaleID.text("Skip"))
                    .font(MinikPretty.titleFont(19))
                    .foregroundStyle(ToyStoreColors.prettyNavy)
                    .lineLimit(1)
                    .padding(.horizontal, 28)
                    .frame(minWidth: 140, minHeight: 52, maxHeight: 52)
                    .offset(y: MinikPretty.inkCenterOffset(interfaceLocaleID.text("Skip"), fontSize: 19))
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(Color.white.opacity(0xF2 / 255.0))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(ToyStoreColors.hex(0x7B61E8), lineWidth: 2)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            }
            .buttonStyle(LanguageSkyPressStyle())
            .padding(.bottom, 28)
        }
        // The layer takes every touch while it shows (android:clickable).
        .contentShape(Rectangle())
        .onTapGesture {}
        .task {
            guard player == nil else { return }
            guard let url = Bundle.main.url(forResource: Self.resource, withExtension: "mp4") else {
                finish()
                return
            }
            let introPlayer = AVPlayer(url: url)
            introPlayer.volume = 0.2
            player = introPlayer
            introPlayer.play()
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
            guard let item = player?.currentItem,
                  let ended = notification.object as? AVPlayerItem,
                  ended === item else { return }
            finish()
        }
        .onChange(of: scenePhase) { _, phase in
            // Android onPause / onResume: the intro waits while the app is away.
            if phase == .active {
                if !finished { player?.play() }
            } else {
                player?.pause()
            }
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        player?.pause()
        onFinish()
    }
}

private struct ToyStoreVideoSurface: UIViewRepresentable {
    let player: AVPlayer?

    func makeUIView(context: Context) -> ToyStoreVideoView {
        let view = ToyStoreVideoView()
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ uiView: ToyStoreVideoView, context: Context) {
        uiView.playerLayer.player = player
    }

    static func dismantleUIView(_ uiView: ToyStoreVideoView, coordinator: ()) {
        uiView.playerLayer.player = nil
    }
}

@MainActor
private final class ToyStoreVideoView: UIView {
    nonisolated override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

/// LevelUpDialogFragment as the store shows it: the "Level up!" card with the magenta-to-blue
/// gradient, the message ("Awesome! You're moving up to level 2!"), the hopping picture and the
/// close button; a tap outside also closes it. The store plays the sound and the confetti itself
/// (as ToyStoreFragment does), so the card has neither.
struct ToyStoreLevelUpView: View {
    let message: String
    let onClose: () -> Void

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title2) private var titleSize: CGFloat = 24
    @ScaledMetric(relativeTo: .body) private var messageSize: CGFloat = 16
    @State private var hopping = false

    /// bg_level_up_gradient: #FF00C6, #7C4DFF and #00E5FF at 45 degrees.
    private static let gradient = LinearGradient(
        colors: [
            Color(red: 1.0, green: 0.0, blue: 198 / 255),
            Color(red: 124 / 255, green: 77 / 255, blue: 1.0),
            Color(red: 0.0, green: 229 / 255, blue: 1.0)
        ],
        startPoint: .bottomLeading,
        endPoint: .topTrailing
    )

    var body: some View {
        GeometryReader { geometry in
            let cardWidth = max(1, min(geometry.size.width - 36, 520))
            ZStack {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture(perform: onClose)
                    .accessibilityHidden(true)
                ViewThatFits(in: .vertical) {
                    card
                    ScrollView {
                        card
                    }
                }
                .frame(width: cardWidth)
                .frame(maxHeight: max(1, geometry.size.height - 24))
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
        .onAppear {
            if !reduceMotion { hopping = true }
        }
    }

    private var card: some View {
        VStack(spacing: 0) {
            Text(verbatim: interfaceLocaleID.text("Level up!"))
                .font(MinikPretty.titleFont(titleSize))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 35)
                .accessibilityAddTraits(.isHeader)

            Text(verbatim: message)
                .font(MinikPretty.bodyFont(messageSize))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 15)
                .padding(.horizontal, 10)

            MinikArtworkImage(name: MinikVisualAsset.success)
                .frame(width: 102, height: 102)
                .offset(y: hopping ? -25 : 0)
                .animation(
                    hopping
                        ? Animation.easeInOut(duration: 0.28).repeatForever(autoreverses: true)
                        : Animation.default,
                    value: hopping
                )
                .padding(.top, 34)
                .padding(.bottom, 16)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Self.gradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
        .overlay(alignment: .topLeading) {
            Button(action: onClose) {
                MinikArtworkImage(name: MinikVisualAsset.close)
                    .frame(width: 28, height: 28)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .padding(.leading, 6)
            .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("Close")))
        }
        .accessibilityElement(children: .contain)
    }
}
