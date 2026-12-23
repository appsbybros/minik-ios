import AVFoundation
import SwiftUI
import UIKit

/// Number Bridge ("גשר המספרים של מיניק") and Shape Bridge ("גשר הצורות של מיניק"), Minik Plus games: the
/// Letter Bridge without the pictures and arrows. The bridge shows a sequence of numbers or a pattern of shapes
/// with bricks missing; the child drags the missing ones from the tray. Same scenery, video, stars and levels
/// as the Letter Bridge (the video only for a full star pill). Android SequenceBridgeFragment (ff0c637,
/// 48c6891, 4b834e9).
///
/// The hub shows it full screen. `language` is the learned language (the numbers are said in it; English
/// Only passes English). `onAttempt` reports every brick dropped on a gap (points, streak, Progress &
/// Statistics: SequenceBridgeProgressReporting); `onExit` closes the game. The view saves the child's place
/// itself (SequenceBridgeUserDefaultsStore, per learned language).
struct SequenceBridgeView: View {
    @StateObject private var game: SequenceBridgeGame
    private let onExit: () -> Void

    init(
        kind: SequenceBridgeKind,
        language: LanguageIdentifier,
        store: SequenceBridgeStore? = nil,
        onAttempt: @escaping (SequenceBridgeAttempt) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        let bridgeLanguage = LetterBridgeLanguage(learnedLanguage: language)
        _game = StateObject(wrappedValue: SequenceBridgeGame(
            kind: kind,
            language: bridgeLanguage,
            store: store ?? SequenceBridgeUserDefaultsStore(kind: kind, language: bridgeLanguage),
            onAttempt: onAttempt
        ))
        self.onExit = onExit
    }

    var body: some View {
        SequenceBridgeScreen(game: game, onExit: onExit)
    }
}

/// The screen: the sky, the top bar, the panel with the title and the instruction, the scene with the bridge
/// and its bricks, the tray with the bricks and the star pill, then the video and the level-up message over
/// it. Every place comes from LetterBridgeGeometry (showPictures: false) for the screen's size.
struct SequenceBridgeScreen: View {
    @ObservedObject private var game: SequenceBridgeGame
    private let onExit: () -> Void
    /// Called once, when the first bridge is on the screen (the QA screens set their state then).
    private let onReady: (() -> Void)?

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.languageEncouragementEnabled) private var encouragementEnabled
    // The texts follow Dynamic Type up to 1.3 times, as the Letter Bridge's.
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100
    @State private var isReady = false
    @State private var isClosing = false

    init(game: SequenceBridgeGame, onExit: @escaping () -> Void, onReady: (() -> Void)? = nil) {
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
                ZStack(alignment: .topLeading) {
                    // Always there, so the first bridge starts even before anything is drawn.
                    Color.clear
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
                .onAppear {
                    // The first bridge needs the width: a narrow phone gets 5 cells at most.
                    if geometry.size.width > 1 {
                        game.startIfNeeded(boardWidth: geometry.size.width)
                    }
                }
                .onChange(of: geometry.size.width) { _, width in
                    if width > 1 {
                        game.startIfNeeded(boardWidth: width)
                    }
                }
            }
            if game.videoShowing {
                // Android: the layer fades in over 280 ms and out over 220 ms.
                LetterBridgeVideoLayer(player: game.videoPlayer, textScale: textScale) {
                    game.finishVideo()
                }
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

    private var title: String {
        interfaceLocaleID.text(String.LocalizationValue(game.titleKey))
    }

    private var instruction: String {
        interfaceLocaleID.text(String.LocalizationValue(game.instructionKey))
    }

    private func makeLayout(size: CGSize, round: SequenceBridgeRound) -> LetterBridgeLayout {
        let title = self.title
        let instruction = self.instruction
        let scale = textScale
        return LetterBridgeGeometry.layout(
            width: size.width,
            height: size.height,
            pictures: round.cells.count,
            bricks: round.bricks.count,
            rtl: interfaceLocaleID.layoutDirection == .rightToLeft,
            showPictures: false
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

    private func board(layout: LetterBridgeLayout, round: SequenceBridgeRound) -> some View {
        TimelineView(.animation(minimumInterval: nil, paused: !game.isAnimating)) { timeline in
            boardContent(layout: layout, round: round, date: timeline.date)
        }
        .frame(width: layout.width, height: layout.height)
        .coordinateSpace(.named(LetterBridgeScreen.boardSpace))
        // Every place comes from the layout, which already puts the logo and the close button on the
        // interface language's sides.
        .environment(\.layoutDirection, .leftToRight)
    }

    private func boardContent(layout: LetterBridgeLayout, round: SequenceBridgeRound, date: Date) -> some View {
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

            LetterBridgeTextBlock(title: title, instruction: instruction, layout: layout, textScale: textScale)

            // The bricks already on the bridge sit above the scene, under the tray's bricks.
            ForEach(game.given) { brick in
                if layout.slots.indices.contains(brick.id) {
                    givenBrick(brick, box: layout.slots[brick.id], date: date)
                }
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
                    accessibilityText: brickDescription(brick.letter),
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

    /// A brick that was on the bridge from the start: stone, in its slot; a tap makes it pulse (and says a
    /// number).
    private func givenBrick(_ brick: SequenceBridgeGivenBrick, box: LetterBridgeBox, date: Date) -> some View {
        let scale = brick.scale.value(at: date)
        let label = brick.label
        let cell = brick.id
        return Canvas { context, size in
            LetterBridgePainter.drawBrick(context, CGRect(origin: .zero, size: size), letter: label, placed: true)
        }
        .frame(width: box.width, height: box.height)
        .scaleEffect(scale)
        .contentShape(Rectangle())
        .onTapGesture {
            game.tapGiven(cell)
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: brickDescription(label)))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            game.tapGiven(cell)
        }
        .position(x: box.centerX, y: box.centerY)
    }

    private func brickDescription(_ label: String) -> String {
        SequenceBridgeRules.isShapeToken(label)
            ? interfaceLocaleID.text("sequenceBridge.shapes.brick")
            : interfaceLocaleID.text("sequenceBridge.numbers.brick \(label)")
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

    private func close() {
        guard !isClosing else { return }
        isClosing = true
        game.stop()
        onExit()
    }
}
