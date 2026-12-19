import AVFoundation
import SwiftUI
import UIKit

/// Big · Small · Equal ("גדול • קטן • שווה"), a Minik Plus game (Android BigSmallEqualFragment, 81a1d4d): the
/// child drags (or taps) the right sign, <, = or >, into the small square between two big ones. Level 1
/// compares school things (the same thing in both squares), level 2 numbers to 10 and level 3 numbers from 10
/// to 20; 8 right answers move the child up, on the same screen. After the third level Minik's walk to school
/// plays full screen, then the level-up window, and the game goes on with a mix of the levels.
///
/// The hub shows it full screen. `language` is the learned language: it only chooses where the child's place
/// is kept (Hebrew and English apart, as Android); the texts and the voice follow the interface language
/// (`\.interfaceLocaleID`), as Android's game follows the app's language. `onAttempt` reports every sign put in
/// the middle square (points, streak, Progress & Statistics, Learning Progress: BigSmallEqualHubSupport);
/// `onExit` closes the game.
struct BigSmallEqualView: View {
    @StateObject private var game: BigSmallEqualGame
    private let onExit: () -> Void

    init(
        language: LanguageIdentifier,
        store: BigSmallEqualProgressStoring? = nil,
        onAttempt: @escaping (BigSmallEqualAttempt) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        let progressStore = store ?? BigSmallEqualUserDefaultsStore(language: language)
        _game = StateObject(wrappedValue: BigSmallEqualGame(store: progressStore, onAttempt: onAttempt))
        self.onExit = onExit
    }

    var body: some View {
        BigSmallEqualScreen(game: game, onExit: onExit)
    }
}

/// The screen of a game: the sky, the room with the exercise, the texts, the sign buttons, the star pill and the
/// top bar, then the confetti, the end video and the level-up window over it. Every place comes from
/// BigSmallEqualGeometry for the screen's size.
struct BigSmallEqualScreen: View {
    static let space = "bigSmallEqual"

    @ObservedObject private var game: BigSmallEqualGame
    private let onExit: () -> Void
    /// Called once, when the first exercise is on the screen (the QA screens set their state then).
    private let onReady: (() -> Void)?

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var lastSize: CGSize = .zero
    @State private var isReady = false

    init(game: BigSmallEqualGame, onExit: @escaping () -> Void, onReady: (() -> Void)? = nil) {
        _game = ObservedObject(wrappedValue: game)
        self.onExit = onExit
        self.onReady = onReady
    }

    var body: some View {
        GeometryReader { outer in
            ZStack(alignment: .topLeading) {
                MinikSkyBackground()
                GeometryReader { inner in
                    BigSmallEqualPlayArea(game: game, bottomInset: outer.safeAreaInsets.bottom, onClose: { close() })
                        .frame(width: inner.size.width, height: inner.size.height)
                        .onAppear { update(inner.size) }
                        .onChange(of: inner.size) { _, size in update(size) }
                }
                if let confetti = game.confetti {
                    ToyStoreConfettiView(startedAt: confetti.start, seconds: confetti.seconds)
                        .id(confetti.start)
                        .ignoresSafeArea()
                }
                if game.videoShowing {
                    BigSmallEqualVideoView(skip: game.copy.skip, onFinish: { game.finishVideo() }, stillAt: game.videoStillAt)
                        .transition(.opacity)
                }
                if let message = game.levelUpMessage {
                    ToyStoreLevelUpView(message: message, onClose: { game.closeLevelUp() })
                }
            }
        }
        .onChange(of: interfaceLocaleID) { _, _ in update(nil) }
        .onChange(of: dynamicTypeSize) { _, _ in update(nil) }
        .onChange(of: game.exercise) { _, exercise in
            guard exercise != nil, !isReady else { return }
            isReady = true
            onReady?()
        }
        .onDisappear { game.stop() }
    }

    private func update(_ size: CGSize?) {
        if let size { lastSize = size }
        game.update(size: lastSize, fontScale: ToyStoreView.fontScale, locale: interfaceLocaleID)
    }

    private func close() {
        game.stop()
        onExit()
    }
}

private extension View {
    /// Puts the view on `box` (in the play area's points).
    func bigSmallEqualPlace(_ box: BigSmallEqualBox) -> some View {
        frame(width: max(0, box.width), height: max(0, box.height))
            .position(x: box.centerX, y: box.centerY)
    }
}

/// Everything of the screen but the overlays, in Android's drawing order. The geometry already mirrors the top
/// bar for Hebrew and Arabic, and the squares and the signs are never mirrored, so the area is laid out left to
/// right.
private struct BigSmallEqualPlayArea: View {
    @ObservedObject var game: BigSmallEqualGame
    let bottomInset: CGFloat
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let l = game.layout, let texts = game.texts {
                TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !game.isAnimating)) { timeline in
                    // At rest every animation is over: its end values are drawn.
                    let date = game.isAnimating ? timeline.date : Date.distantFuture
                    content(l, texts, date: date)
                }
            }
        }
        .coordinateSpace(name: BigSmallEqualScreen.space)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func content(_ l: BigSmallEqualLayout, _ texts: BigSmallEqualScreenTexts, date: Date) -> some View {
        let copy = game.copy
        let stars = game.pillStars
        let popIndex = game.starPop?.index
        let popScale = game.starPopScale(at: date)
        ZStack(alignment: .topLeading) {
            BigSmallEqualSceneCanvas(game: game, layout: l, bottomInset: bottomInset, date: date)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: game.exercise.map { copy.squares($0.left, $0.right) } ?? ""))

            textLabel(texts.title, box: l.title, width: texts.titleWidth, offset: texts.titleOffset)
                .accessibilityAddTraits(.isHeader)
            textLabel(texts.instruction, box: l.instruction, width: texts.instructionWidth, offset: texts.instructionOffset)

            Canvas { context, size in
                BigSmallEqualPainter.drawStarPill(context, size: size, stars: stars, popIndex: popIndex, popScale: popScale, rtl: l.rtl)
            }
            .bigSmallEqualPlace(l.pill)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: copy.progress(game.progress.correct, BigSmallEqualRules.correctPerLevel)))

            ForEach(Array(BigSmallEqualSign.allCases.enumerated()), id: \.element) { index, sign in
                if index < l.buttons.count {
                    BigSmallEqualSignButton(game: game, sign: sign, home: l.buttons[index], date: date, label: copy.name(of: sign))
                        .zIndex(game.dragging == sign || game.snapping == sign ? 3 : 0)
                }
            }

            Group {
                Image(MinikPretty.Art.languageLogo)
                    .resizable()
                    .scaledToFit()
                    .bigSmallEqualPlace(l.logo)
                    .accessibilityHidden(true)

                Button { game.speakInstruction() } label: {
                    ToyStoreSpeakerFace(diameter: l.speaker.width)
                        .contentShape(Circle())
                }
                .buttonStyle(LanguageSkyPressStyle())
                .bigSmallEqualPlace(l.speaker)
                .accessibilityLabel(Text(verbatim: copy.hearInstructions))

                Button { onClose() } label: {
                    MinikArtworkImage(name: MinikVisualAsset.close)
                        .padding(3 * l.scale)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .bigSmallEqualPlace(l.close)
                .accessibilityLabel(Text(verbatim: copy.close))
            }
            .zIndex(2)
        }
    }

    private func textLabel(_ text: ToyStoreStyledText, box: BigSmallEqualBox, width: CGFloat, offset: CGFloat) -> some View {
        // The offset as a SwiftUI offset, not ToyStoreTextLabel's offsetY (the label's own translation): on screen
        // the Hebrew title stayed on the English base line, 5.5 px low, while Skip, moved by .offset, was centred
        // (screenshot run 50458998818). SwiftUI likely sets the hosted label's frame, undoing the translation.
        ToyStoreTextLabel(text: text, width: width, height: box.height)
            .offset(y: offset)
            .frame(width: max(0, width), height: max(0, box.height))
            .position(x: box.centerX, y: box.centerY)
            .allowsHitTesting(false)
    }
}

/// The room behind the buttons (Android BseSceneView): Minik's bedroom, the title's sign and the instruction's
/// pill, the school things on the rug, the bag, Minik, the two squares with the exercise and the middle square,
/// and the sparkles of a right answer.
private struct BigSmallEqualSceneCanvas: View {
    @ObservedObject var game: BigSmallEqualGame
    let layout: BigSmallEqualLayout
    let bottomInset: CGFloat
    let date: Date

    /// minik_school_boy (385 x 425), a loose PNG of the Plus apps' LanguageMedia.
    static let minikImage = UIImage(named: "minik_school_boy")

    var body: some View {
        let l = layout
        let content = game.content
        let exercise = game.exercise
        let slotState = game.slotState
        let glow = game.glow.value(at: date)
        let pop = game.pop.value(at: date)
        let sparkle = game.sparkleStill ?? game.sparkleStart.map { date.timeIntervalSince($0) }
        Canvas { context, _ in
            let s = l.scale
            BigSmallEqualPainter.drawRoom(context, l, extraBottom: bottomInset)
            ToyStorePainter.drawSign(context, l.sign.toyStore, s: s)
            let pill = l.instructionPill
            context.fill(
                ToyStorePainter.roundRect(pill.rect, min(pill.height / 2, 18 * s)),
                with: .color(ToyStoreColors.argb(225, 255, 255, 255))
            )
            for item in l.rugThings where item.thing == .lunchBox || item.thing == .waterBottle {
                BigSmallEqualPainter.drawThing(context, item.thing, in: item.box.rect)
            }
            BigSmallEqualPainter.drawBackpack(context, l.backpack, s)
            for item in l.rugThings where item.thing != .lunchBox && item.thing != .waterBottle {
                if item.thing == .notebook {
                    // The notebooks lie on the rug, one on the other.
                    BigSmallEqualPainter.drawBookStack(context, in: item.box.rect)
                } else {
                    BigSmallEqualPainter.drawThing(context, item.thing, in: item.box.rect)
                }
            }
            if let image = Self.minikImage {
                ToyStorePainter.drawImageFit(context, context.resolve(Image(uiImage: image)), l.minik.toyStore)
            }

            BigSmallEqualPainter.drawSquare(context, l.left, s)
            BigSmallEqualPainter.drawSquare(context, l.right, s)
            BigSmallEqualPainter.drawSlot(context, l.slot, s, state: slotState, glow: glow)
            if let exercise {
                if let thing = exercise.thing {
                    for box in content.leftThings + content.rightThings {
                        var popped = context
                        popped.translateBy(x: box.centerX, y: box.centerY)
                        popped.scaleBy(x: pop, y: pop)
                        popped.translateBy(x: -box.centerX, y: -box.centerY)
                        BigSmallEqualPainter.drawThing(popped, thing, in: box.rect)
                    }
                } else {
                    for (value, box) in [(exercise.left, l.leftInner), (exercise.right, l.rightInner)] {
                        var popped = context
                        popped.translateBy(x: box.centerX, y: box.centerY)
                        popped.scaleBy(x: pop, y: pop)
                        popped.translateBy(x: -box.centerX, y: -box.centerY)
                        BigSmallEqualPainter.drawNumber(popped, value, box, inkHeight: content.inkHeight)
                    }
                }
            }
            if let sparkle {
                BigSmallEqualPainter.drawSparkles(context, slot: l.slot, elapsed: sparkle)
            }
        }
        .frame(width: l.width, height: l.height + bottomInset)
        .position(x: l.width / 2, y: (l.height + bottomInset) / 2)
        .allowsHitTesting(false)
    }
}

/// A sign button (Android SignButtonView): drag it into the middle square, or tap it.
private struct BigSmallEqualSignButton: View {
    @ObservedObject var game: BigSmallEqualGame
    let sign: BigSmallEqualSign
    let home: BigSmallEqualBox
    let date: Date
    let label: String
    @GestureState private var touching = false

    var body: some View {
        let pose = game.pose(of: sign, at: date)
        let pressed = game.pressed == sign
        Canvas { context, size in
            BigSmallEqualPainter.drawSignButton(context, CGRect(origin: .zero, size: size), sign: sign, pressed: pressed)
        }
        .contentShape(Rectangle())
        .scaleEffect(pose.scale)
        .rotationEffect(.degrees(Double(pose.rotation)))
        .offset(x: pose.x, y: pose.y)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named(BigSmallEqualScreen.space))
                .updating($touching) { _, state, _ in state = true }
                .onChanged { value in game.dragChanged(sign, translation: value.translation) }
                .onEnded { value in game.dragEnded(sign, translation: value.translation) }
        )
        .onChange(of: touching) { _, isTouching in
            guard !isTouching else { return }
            // A touch that ends without onEnded was cancelled (Android ACTION_CANCEL).
            let sign = self.sign
            Task { @MainActor in game.dragCancelled(sign) }
        }
        .bigSmallEqualPlace(home)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { game.choose(sign) }
    }
}

/// The end: Minik walks to school (res/raw/big_small_equal_end.mp4), full screen and fitted (letterboxed, never
/// cropped) on the colours of the video's own edges, at 20% volume (Android VideoPlayer's), with Skip 28 points
/// above the bottom. The layer fades in with the video's first frame (at the latest after 1.5 s, so Skip is
/// always there). It pauses while the app is in the background.
struct BigSmallEqualVideoView: View {
    let skip: String
    let onFinish: () -> Void
    /// QA: the video stopped at this second instead of playing.
    var stillAt: Double?

    @Environment(\.scenePhase) private var scenePhase
    @State private var player: AVPlayer?
    @State private var finished = false
    @State private var shown = false

    static let resource = "big_small_equal_end"

    /// bg_big_small_equal_video: #73505D, #94706F, #9B719B from top to bottom.
    private static let backdrop = LinearGradient(
        colors: [ToyStoreColors.hex(0x73505D), ToyStoreColors.hex(0x94706F), ToyStoreColors.hex(0x9B719B)],
        startPoint: .top,
        endPoint: .bottom
    )

    var body: some View {
        ZStack(alignment: .bottom) {
            Self.backdrop
                .ignoresSafeArea()
            BigSmallEqualVideoSurface(player: player)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            Button(action: finish) {
                Text(verbatim: skip)
                    .font(MinikPretty.titleFont(19))
                    .foregroundStyle(ToyStoreColors.prettyNavy)
                    .lineLimit(1)
                    .padding(.horizontal, 28)
                    .frame(minWidth: 140, minHeight: 52, maxHeight: 52)
                    // Centred on the letters' body (TextInk), not the whole ink, which the descender of "Skip" lifts.
                    .offset(y: TextInk.bodyOffset(skip, font: UIFont(name: "Fredoka-Bold", size: 19)
                        ?? UIFont.systemFont(ofSize: 19, weight: .bold)))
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
        .opacity(shown ? 1 : 0)
        // The layer takes every touch while it shows (android:clickable).
        .contentShape(Rectangle())
        .onTapGesture {}
        .task {
            guard player == nil else { return }
            guard let url = Bundle.main.url(forResource: Self.resource, withExtension: "mp4") else {
                finish()
                return
            }
            let endPlayer = AVPlayer(url: url)
            endPlayer.volume = 0.2
            player = endPlayer
            if let stillAt {
                _ = await endPlayer.seek(to: CMTime(seconds: stillAt, preferredTimescale: 600))
                fadeIn()
                return
            }
            endPlayer.play()
            // The first frame, or 1.5 s at the latest.
            let started = Date()
            while !Task.isCancelled, !shown, Date().timeIntervalSince(started) < 1.5 {
                if endPlayer.currentTime().seconds > 0.03 { break }
                try? await Task.sleep(nanoseconds: 30_000_000)
            }
            fadeIn()
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
            guard let item = player?.currentItem,
                  let ended = notification.object as? AVPlayerItem,
                  ended === item else { return }
            finish()
        }
        .onChange(of: scenePhase) { _, phase in
            // Android onPause / onResume: Minik goes on walking where he stopped.
            guard stillAt == nil else { return }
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

    private func fadeIn() {
        guard !shown else { return }
        withAnimation(.linear(duration: 0.28)) {
            shown = true
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        player?.pause()
        onFinish()
    }
}

private struct BigSmallEqualVideoSurface: UIViewRepresentable {
    let player: AVPlayer?

    func makeUIView(context: Context) -> BigSmallEqualVideoUIView {
        let view = BigSmallEqualVideoUIView()
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ uiView: BigSmallEqualVideoUIView, context: Context) {
        uiView.playerLayer.player = player
    }

    static func dismantleUIView(_ uiView: BigSmallEqualVideoUIView, coordinator: ()) {
        uiView.playerLayer.player = nil
    }
}

@MainActor
private final class BigSmallEqualVideoUIView: UIView {
    nonisolated override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}
