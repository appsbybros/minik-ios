import AVFoundation
import SwiftUI
import UIKit

/// Letter Bridge ("גשר האותיות של מיניק"), a Minik Plus game: the child drags each picture's last letter
/// (Hebrew final forms included) onto the bridge under it. A full bridge gets a short praise and a new bridge
/// comes; the bridge that fills the star pill plays the video of Minik crossing it first. Android
/// LetterBridgeFragment (commits 6052005 and 4b834e9).
///
/// The hub shows it full screen. `language` is the learned language (Hebrew words when it is Hebrew, English
/// words otherwise; English Only passes English). `onAttempt` reports every brick dropped on a slot (points,
/// streak, Progress & Statistics: LetterBridgeProgressReporting); `onExit` closes the game.
struct LetterBridgeView: View {
    @StateObject private var game: LetterBridgeGame
    private let onExit: () -> Void

    init(
        language: LanguageIdentifier,
        store: LetterBridgeStore = LetterBridgeUserDefaultsStore(),
        onAttempt: @escaping (LetterBridgeAttempt) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        _game = StateObject(wrappedValue: LetterBridgeGame(
            language: LetterBridgeLanguage(learnedLanguage: language),
            store: store,
            onAttempt: onAttempt
        ))
        self.onExit = onExit
    }

    var body: some View {
        LetterBridgeScreen(game: game, onExit: onExit)
    }
}

/// The screen of a game: the sky, the top bar, the panel with the title, the instruction and the pictures,
/// the scene with the bridge, the tray with the bricks and the star pill, then the video and the level-up
/// message over it. Every place comes from LetterBridgeGeometry for the screen's size.
struct LetterBridgeScreen: View {
    static let boardSpace = "letterBridgeBoard"

    @ObservedObject private var game: LetterBridgeGame
    private let onExit: () -> Void
    /// Called once, when the first bridge is on the screen (the QA screens set their state then).
    private let onReady: (() -> Void)?

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.languageEncouragementEnabled) private var encouragementEnabled
    // Android sets the texts in sp, which follow the system text size; here they follow Dynamic Type, up to
    // 1.3 times (LetterBridgeGeometryTests checks the layout at 1.3).
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100
    @State private var isReady = false
    @State private var isClosing = false

    init(game: LetterBridgeGame, onExit: @escaping () -> Void, onReady: (() -> Void)? = nil) {
        _game = ObservedObject(wrappedValue: game)
        self.onExit = onExit
        self.onReady = onReady
    }

    private var textScale: CGFloat {
        min(max(textPercent / 100, 0.85), 1.3)
    }

    var body: some View {
        ZStack {
            MinikSkyBackground()
            GeometryReader { geometry in
                if let round = game.round, geometry.size.width > 1, geometry.size.height > 1 {
                    let layout = makeLayout(size: geometry.size, round: round)
                    board(layout: layout, round: round)
                        .onAppear {
                            game.updateLayout(layout)
                            if !isReady {
                                isReady = true
                                onReady?()
                            }
                        }
                        .onChange(of: layout) { _, newLayout in
                            game.updateLayout(newLayout)
                        }
                }
            }
            if game.videoShowing {
                // Android: the layer fades in over 280 ms and out over 220 ms.
                videoLayer
                    .transition(.asymmetric(
                        insertion: .opacity.animation(.easeInOut(duration: 0.28)),
                        removal: .opacity.animation(.easeInOut(duration: 0.22))
                    ))
                    .zIndex(1)
            }
            if let level = game.levelUpLevel {
                LetterBridgeLevelUpView(level: level) {
                    game.levelUpLevel = nil
                }
                .zIndex(2)
            }
        }
        .onAppear {
            game.interfaceLocale = interfaceLocaleID
            game.encouragementEnabled = encouragementEnabled
            game.startIfNeeded()
        }
        .onDisappear {
            game.stop()
        }
        .onChange(of: interfaceLocaleID) { _, newLocale in
            game.interfaceLocale = newLocale
        }
        .onChange(of: encouragementEnabled) { _, enabled in
            game.encouragementEnabled = enabled
        }
        .onChange(of: scenePhase) { _, phase in
            game.setActive(phase == .active)
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
            guard let item = game.videoPlayer?.currentItem,
                  let ended = notification.object as? AVPlayerItem,
                  ended === item else { return }
            game.finishVideo()
        }
    }

    // MARK: - Layout

    private func makeLayout(size: CGSize, round: LetterBridgeRound) -> LetterBridgeLayout {
        let title = interfaceLocaleID.text("Minik's Letter Bridge")
        let instruction = interfaceLocaleID.text("Drag the last letter to the right place on the bridge")
        let scale = textScale
        return LetterBridgeGeometry.layout(
            width: size.width,
            height: size.height,
            pictures: round.pictures.count,
            bricks: round.bricks.count,
            rtl: interfaceLocaleID.layoutDirection == .rightToLeft
        ) { innerWidth, s in
            LetterBridgeText.blockHeight(
                title: title,
                instruction: instruction,
                width: innerWidth,
                scale: s,
                textScale: scale
            )
        }
    }

    // MARK: - The board

    private func board(layout: LetterBridgeLayout, round: LetterBridgeRound) -> some View {
        TimelineView(.animation(minimumInterval: nil, paused: !game.isAnimating)) { timeline in
            boardContent(layout: layout, round: round, date: timeline.date)
        }
        .frame(width: layout.width, height: layout.height)
        .coordinateSpace(.named(Self.boardSpace))
        // Every place comes from the layout, which already puts the logo and the close button on the
        // interface language's sides (Android's root is laid out left to right from BridgeGeometry).
        .environment(\.layoutDirection, .leftToRight)
    }

    private func boardContent(layout: LetterBridgeLayout, round: LetterBridgeRound, date: Date) -> some View {
        let panelRadius: CGFloat = min(layout.width, layout.height) >= 600 ? 36 : 28
        let scene = LetterBridgePainter.Scene(layout: layout)
        let hovered = game.hovered
        let glow = game.glow.value(at: date)
        let sparkle = game.sparkle
        let sparkleProgress = sparkle?.progress.value(at: date) ?? 1
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                LetterBridgePainter.draw(context, scene: scene, hovered: hovered, glow: glow)
                if let sparkle, layout.slots.indices.contains(sparkle.slot) {
                    LetterBridgePainter.drawSparkles(context, slot: layout.slots[sparkle.slot].rect, progress: sparkleProgress)
                }
            }
            .frame(width: layout.width, height: layout.height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            LetterBridgeGlass(cornerRadius: panelRadius)
                .frame(width: layout.panel.width, height: layout.panel.height)
                .position(x: layout.panel.centerX, y: layout.panel.centerY)

            textBlock(layout: layout)

            ForEach(Array(round.pictures.enumerated()), id: \.offset) { index, word in
                pictureCard(word: word, index: index, box: layout.pictures[index], date: date)
            }

            LetterBridgeGlass(cornerRadius: panelRadius)
                .frame(width: layout.tray.width, height: layout.tray.height)
                .position(x: layout.tray.centerX, y: layout.tray.centerY)

            Canvas { context, _ in
                LetterBridgePieces.drawTrayHoles(context, holes: layout.bricks.map(\.rect))
            }
            .frame(width: layout.width, height: layout.height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            starPill(layout: layout, date: date)

            // The round's bricks and the layout's tray places come from the same round, one for one.
            ForEach(game.bricks) { brick in
                LetterBridgeBrickView(
                    brick: brick,
                    home: layout.bricks[min(max(brick.id, 0), layout.bricks.count - 1)],
                    date: date,
                    accessibilityText: interfaceLocaleID.text("Letter \(brick.letter)"),
                    onBegin: { game.beginDrag($0) },
                    onMove: { game.drag($0, translation: $1) },
                    onEnd: { game.endDrag($0) },
                    onCancel: { game.cancelDrag($0) }
                )
                .zIndex(brick.lifted ? 10 : 0)
            }

            MinikLanguageLogo()
                .frame(width: layout.logo.width, height: layout.logo.height)
                .position(x: layout.logo.centerX, y: layout.logo.centerY)

            Button {
                game.speakInstruction()
            } label: {
                LanguageSkySpeakerFace(diameter: layout.speaker.width, glyphRatio: 0.6)
                    .contentShape(Circle())
            }
            .buttonStyle(LanguageSkyPressStyle())
            .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("Hear the instructions")))
            .position(x: layout.speaker.centerX, y: layout.speaker.centerY)

            Button(action: close) {
                MinikArtworkImage(name: MinikVisualAsset.close)
                    .padding(3 * layout.scale)
                    .frame(width: layout.close.width, height: layout.close.height)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isClosing)
            .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("Close")))
            .position(x: layout.close.centerX, y: layout.close.centerY)
        }
        .frame(width: layout.width, height: layout.height, alignment: .topLeading)
    }

    private func textBlock(layout: LetterBridgeLayout) -> some View {
        LetterBridgeTextBlock(
            title: interfaceLocaleID.text("Minik's Letter Bridge"),
            instruction: interfaceLocaleID.text("Drag the last letter to the right place on the bridge"),
            layout: layout,
            textScale: textScale
        )
    }

    private func pictureCard(word: LetterBridgeWord, index: Int, box: LetterBridgeBox, date: Date) -> some View {
        let scale = game.pictureScales.indices.contains(index) ? game.pictureScales[index].value(at: date) : 1
        let picture = word.picture
        return Canvas { context, size in
            LetterBridgePieces.drawPictureCard(context, size: size, picture: context.resolve(Image(picture)))
        }
        .frame(width: box.width, height: box.height)
        .scaleEffect(scale)
        .contentShape(Rectangle())
        .onTapGesture {
            game.tapPicture(index)
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("Picture \(index + 1): tap to hear the word")))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            game.tapPicture(index)
        }
        .position(x: box.centerX, y: box.centerY)
    }

    private func starPill(layout: LetterBridgeLayout, date: Date) -> some View {
        let stars = game.pillStars
        let pop = game.pillPop
        let popScale = pop?.scale.value(at: date) ?? 1
        return Canvas { context, size in
            LetterBridgePieces.drawStarPill(
                context, size: size, stars: stars, popIndex: pop?.index ?? -1, pop: popScale,
                rtl: interfaceLocaleID.layoutDirection == .rightToLeft
            )
        }
        .frame(width: layout.pill.width, height: layout.pill.height)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("\(stars) of 3 stars to the next level")))
        .position(x: layout.pill.centerX, y: layout.pill.centerY)
    }

    // MARK: - The video

    /// Minik crosses the bridge: the success video on the sky, fitted, with Skip at the bottom.
    private var videoLayer: some View {
        LetterBridgeVideoLayer(player: game.videoPlayer, textScale: textScale) {
            game.finishVideo()
        }
    }

    private func close() {
        guard !isClosing else { return }
        isClosing = true
        game.stop()
        onExit()
    }
}

/// The title and the instruction in the panel, in balanced lines (Letter, Number and Shape Bridge).
struct LetterBridgeTextBlock: View {
    let title: String
    let instruction: String
    let layout: LetterBridgeLayout
    let textScale: CGFloat

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID

    var body: some View {
        let titleSize = layout.titleTextSize * textScale
        let instructionSize = layout.instructionTextSize * textScale
        let titleWidth = LetterBridgeText.balancedWidth(
            title, font: LetterBridgeText.titleFont(titleSize), lineSpacing: 0, maxWidth: layout.text.width
        )
        let instructionWidth = LetterBridgeText.balancedWidth(
            instruction, font: LetterBridgeText.instructionFont(instructionSize),
            lineSpacing: LetterBridgeText.instructionLineSpacing, maxWidth: layout.text.width
        )
        return VStack(spacing: 4 * layout.scale) {
            Text(verbatim: title)
                .font(MinikPretty.titleFont(titleSize))
                .foregroundStyle(LetterBridgeText.titleColor)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: titleWidth)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: instruction)
                .font(MinikPretty.bodyFont(instructionSize))
                .lineSpacing(LetterBridgeText.instructionLineSpacing)
                .foregroundStyle(LetterBridgeText.instructionColor)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: instructionWidth)
        }
        .frame(width: layout.text.width, height: layout.text.height, alignment: .top)
        .environment(\.layoutDirection, interfaceLocaleID.layoutDirection)
        .position(x: layout.text.centerX, y: layout.text.centerY)
    }
}

/// Minik crosses the bridge: the success video on the sky, fitted, with Skip at the bottom (Letter, Number
/// and Shape Bridge).
struct LetterBridgeVideoLayer: View {
    let player: AVPlayer?
    let textScale: CGFloat
    let onSkip: () -> Void

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID

    private var skip: String { interfaceLocaleID.text("Skip") }

    /// The UIKit font MinikPretty.titleFont draws with.
    private static func skipFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Fredoka-Bold", size: size) ?? UIFont.systemFont(ofSize: size, weight: .bold)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            MinikSkyBackground()
            LetterBridgeVideoSurface(player: player)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            Button(action: onSkip) {
                // Centred on the letters' body (TextInk): centring the whole ink let the descender of "Skip"
                // lift it 1.2 pt (screenshot run 50443947653).
                Text(verbatim: skip)
                    .offset(y: TextInk.bodyOffset(skip, font: Self.skipFont(19 * textScale)))
                    .font(MinikPretty.titleFont(19 * textScale))
                    .foregroundStyle(LetterBridgeText.titleColor)
                    .lineLimit(1)
                    .padding(.horizontal, 28)
                    .frame(minWidth: 140, minHeight: 52, maxHeight: 52)
                    .background {
                        Capsule(style: .circular)
                            .fill(Color.white.opacity(242.0 / 255))
                    }
                    .overlay {
                        Capsule(style: .circular)
                            .strokeBorder(LetterBridgePainter.purple, lineWidth: 2)
                    }
                    .contentShape(Capsule(style: .circular))
            }
            .buttonStyle(LanguageSkyPressStyle())
            .padding(.bottom, 28)
        }
        // The layer takes every touch, as Android's clickable video layer.
        .contentShape(Rectangle())
        .onTapGesture {}
    }
}

/// The title and instruction texts: Fredoka Bold 21 and Fredoka Medium 16 (times the layout's scale and the
/// text size setting), centred, in balanced lines (Android breakStrategy="balanced").
enum LetterBridgeText {
    /// pretty_navy.
    static let titleColor = MinikPretty.color(0x2B3467)
    static let instructionColor = MinikPretty.color(0x3D4380)
    /// Android lineSpacingExtra 2 dp.
    static let instructionLineSpacing: CGFloat = 2

    static func titleFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Fredoka-Bold", size: size) ?? rounded(size, weight: .bold)
    }

    static func instructionFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Fredoka-Medium", size: size) ?? rounded(size, weight: .semibold)
    }

    /// The height of the title, the 4-point gap and the instruction for an inner panel width.
    static func blockHeight(title: String, instruction: String, width: CGFloat, scale: CGFloat, textScale: CGFloat) -> CGFloat {
        let titleHeight = height(title, font: titleFont(21 * scale * textScale), width: width, lineSpacing: 0)
        let instructionHeight = height(
            instruction,
            font: instructionFont(16 * scale * textScale),
            width: width,
            lineSpacing: instructionLineSpacing
        )
        return titleHeight + 4 * scale + instructionHeight
    }

    static func height(_ text: String, font: UIFont, width: CGFloat, lineSpacing: CGFloat) -> CGFloat {
        guard !text.isEmpty, width > 0 else { return 0 }
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineSpacing = lineSpacing
        let bounds = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font, .paragraphStyle: style],
            context: nil
        )
        return ceil(bounds.height)
    }

    /// The narrowest width that keeps the text's number of lines, so its lines come out about even.
    static func balancedWidth(_ text: String, font: UIFont, lineSpacing: CGFloat, maxWidth: CGFloat) -> CGFloat {
        guard maxWidth > 0 else { return 0 }
        let full = height(text, font: font, width: maxWidth, lineSpacing: lineSpacing)
        var low = maxWidth / 4
        var high = maxWidth
        for _ in 0 ..< 12 {
            let middle = (low + high) / 2
            if height(text, font: font, width: middle, lineSpacing: lineSpacing) <= full + 0.5 {
                high = middle
            } else {
                low = middle
            }
        }
        // A little room, so the text never wraps differently from the measurement.
        return min(maxWidth, ceil(high) + 4)
    }

    private static func rounded(_ size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let system = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = system.fontDescriptor.withDesign(.rounded) else { return system }
        return UIFont(descriptor: descriptor, size: size)
    }
}

/// The video surface (an AVPlayerLayer, fitted), as LanguageOpeningView shows its clip.
@MainActor
struct LetterBridgeVideoSurface: UIViewRepresentable {
    let player: AVPlayer?

    func makeUIView(context: Context) -> LetterBridgeVideoView {
        let view = LetterBridgeVideoView()
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ uiView: LetterBridgeVideoView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
    }

    static func dismantleUIView(_ uiView: LetterBridgeVideoView, coordinator: ()) {
        uiView.playerLayer.player = nil
    }
}

@MainActor
final class LetterBridgeVideoView: UIView {
    nonisolated override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer {
        // swiftlint:disable:next force_cast
        layer as! AVPlayerLayer
    }
}
