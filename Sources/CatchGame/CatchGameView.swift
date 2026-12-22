import SwiftUI
import UIKit

/// The flying-Minik games of Minik Plus and Minik Plus English (Android CatchGameFragment, f322517): Catch the
/// Letters, the letter forms (print and cursive for a child who learns Hebrew, LOWER-UPPER case for one who learns
/// English), Catch the Numbers and Catch the Shapes. Minik fly over the hills, each on a balloon, a plane, a cloud,
/// a rocket, a bird or a little dragon, carrying a card; the child taps the Minik with what was said or shown.
/// Five levels of ten tasks (the forms' first level goes through the whole alphabet); a level's end opens the
/// next one, and a child who has played chooses to continue or start over.
///
/// The hub shows it full screen. `language` is the learned language (Hebrew letters, numbers and shapes when it is
/// Hebrew; English otherwise; Minik Plus English passes English). `onAnswer` reports every tap (points, streak,
/// Progress & Statistics: CatchGameProgressReporting); `onExit` closes the game (the hub checks the records then,
/// as for the other Plus games). `focus`: a Learning Progress suggestion's focused round (Catch the Letters only).
struct CatchGameView: View {
    @StateObject private var game: CatchGame
    private let onExit: () -> Void

    init(
        game kind: CatchGameKind,
        language: LanguageIdentifier,
        store: CatchProgressStoring = CatchUserDefaultsProgressStore(),
        focus: LearningFocus? = nil,
        onAnswer: @escaping (CatchGameAnswer) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        _game = StateObject(wrappedValue: CatchGame(
            kind: kind, learnedLanguage: language, store: store, focus: focus, onAnswer: onAnswer
        ))
        self.onExit = onExit
    }

    var body: some View {
        CatchGameScreen(game: game, onExit: onExit)
    }
}

/// The screen of a game: everything from the model's layout, in Android's drawing order (the scene, the title and
/// the instruction, the flying Minik, the sparkles, the confetti, the panel, then the top bar over all of it).
struct CatchGameScreen: View {
    @ObservedObject private var game: CatchGame
    private let onExit: () -> Void

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.languageEncouragementEnabled) private var encouragement
    @Environment(\.scenePhase) private var scenePhase
    // Android sets the texts in sp, which follow the system text size; here they follow Dynamic Type, up to 1.3
    // times (the geometry shrinks everything together when the texts grow).
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100
    @State private var lastSize: CGSize = .zero

    init(game: CatchGame, onExit: @escaping () -> Void) {
        _game = ObservedObject(wrappedValue: game)
        self.onExit = onExit
    }

    private var fontScale: CGFloat {
        min(max(textPercent / 100, 0.85), 1.3)
    }

    var body: some View {
        GeometryReader { outer in
            ZStack(alignment: .topLeading) {
                CatchPainter.hex(0x8ED2FF)
                    .ignoresSafeArea()
                GeometryReader { inner in
                    CatchPlayArea(
                        game: game,
                        bottomInset: outer.safeAreaInsets.bottom,
                        active: scenePhase == .active && !game.stillForQA,
                        onClose: { close() }
                    )
                    .frame(width: inner.size.width, height: inner.size.height)
                    .onAppear { update(inner.size) }
                    .onChange(of: inner.size) { _, size in update(size) }
                }
            }
        }
        .onAppear { game.encouragement = encouragement }
        .onChange(of: encouragement) { _, value in game.encouragement = value }
        .onChange(of: interfaceLocaleID) { _, _ in update(nil) }
        .onChange(of: textPercent) { _, _ in update(nil) }
        .onDisappear { game.stop() }
    }

    private func update(_ size: CGSize?) {
        if let size { lastSize = size }
        game.update(size: lastSize, fontScale: fontScale, locale: interfaceLocaleID)
    }

    private func close() {
        game.stop()
        onExit()
    }
}

extension View {
    /// Puts the view on `box` (in the play area's points).
    fileprivate func catchPlace(_ box: CatchBox) -> some View {
        frame(width: max(0, box.width), height: max(0, box.height))
            .position(x: box.centerX, y: box.centerY)
    }
}

/// Everything of the screen. The geometry already mirrors the screen for Hebrew and Arabic, so the area is laid
/// out left to right.
private struct CatchPlayArea: View {
    @ObservedObject var game: CatchGame
    let bottomInset: CGFloat
    let active: Bool
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let l = game.layout, let texts = game.texts {
                content(l, texts)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func content(_ l: CatchLayout, _ texts: CatchScreenTexts) -> some View {
        let copy = game.copy
        let task = game.task
        let bar = game.progressBar
        Group {
            CatchSceneView(
                layout: l,
                shown: task?.shown ?? [],
                count: task?.prompt == .count ? (task?.count ?? 0) : 0,
                countKind: task?.countKind ?? 0,
                bottomInset: bottomInset
            )
            .equatable()

            CatchProgressBarView(layout: l, bar: bar, active: active)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: progressDescription(copy)))

            textLabel(texts.title, box: l.title, width: texts.titleWidth, offset: texts.titleOffset)
                .accessibilityAddTraits(.isHeader)
            textLabel(texts.instruction, box: l.instruction, width: texts.instructionWidth, offset: texts.instructionOffset)

            CatchFlyersView(game: game, layout: l, active: active)

            CatchSparklesView(bursts: game.sparkles, layout: l, active: active)

            if let confetti = game.confetti {
                ToyStoreConfettiView(startedAt: confetti.start, seconds: confetti.seconds)
                    .id(confetti.start)
                    .frame(width: l.width, height: l.height + bottomInset)
                    .position(x: l.width / 2, y: (l.height + bottomInset) / 2)
            }
        }

        if game.panel != nil, let panel = game.panelLayout {
            CatchPanelView(game: game, panel: panel, layout: l, bottomInset: bottomInset)
        }

        Group {
            Image(MinikPretty.Art.languageLogo)
                .resizable()
                .scaledToFit()
                .catchPlace(l.logo)
                .accessibilityHidden(true)

            Button { game.speakAgain() } label: {
                ToyStoreSpeakerFace(diameter: l.speaker.width)
                    .contentShape(Circle())
            }
            .buttonStyle(LanguageSkyPressStyle())
            .catchPlace(l.speaker)
            .accessibilityLabel(Text(verbatim: copy.hearAgain))

            Button { onClose() } label: {
                MinikArtworkImage(name: MinikVisualAsset.close)
                    .padding(3 * l.scale)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .catchPlace(l.close)
            .accessibilityLabel(Text(verbatim: copy.close))
        }
    }

    private func progressDescription(_ copy: CatchGameCopy) -> String {
        let progress = game.progress
        // A focused round says its own count (Android updateProgressDescription).
        if game.focus != nil {
            return copy.progress(level: progress.level, done: game.focusDone, tasks: CatchRules.focusTasks)
        }
        let spec = CatchRules.level(game.mode, progress.level)
        return copy.progress(level: progress.level, done: progress.done, tasks: spec.tasks)
    }

    private func textLabel(_ text: ToyStoreStyledText, box: CatchBox, width: CGFloat, offset: CGFloat) -> some View {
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

/// The sky, the hills, the sign, the instruction bubble with its Minik, and the prompt (Android CatchSceneView).
private struct CatchSceneView: View, Equatable {
    let layout: CatchLayout
    let shown: [CatchItem]
    let count: Int
    let countKind: Int
    let bottomInset: CGFloat

    var body: some View {
        let l = layout
        let shown = self.shown
        let count = self.count
        let countKind = self.countKind
        let bottomInset = self.bottomInset
        Canvas { context, _ in
            CatchPainter.drawSky(context, l, extraBottom: bottomInset)
            ToyStorePainter.drawSign(context, l.sign, s: l.scale)
            CatchPainter.drawBubble(context, l, minik: context.resolve(Image(MinikVisualAsset.success)))
            let cards = l.promptCards
            if !shown.isEmpty, !cards.isEmpty {
                for (item, box) in zip(shown, cards) {
                    CatchPainter.drawCard(context, box.rect, item)
                }
                if cards.count == 2 {
                    let gapLeft = min(cards[0].right, cards[1].right)
                    let gapRight = max(cards[0].left, cards[1].left)
                    CatchPainter.drawEquals(context, (gapLeft + gapRight) / 2, cards[0].centerY, 0.8 * (gapRight - gapLeft))
                }
            }
            if count > 0, let panel = l.prompt {
                CatchPainter.drawObjects(context, panel, l.objects, countKind, l.scale)
            }
        }
        .frame(width: l.width, height: l.height + bottomInset)
        .position(x: l.width / 2, y: (l.height + bottomInset) / 2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The progress bar and the level badge; it redraws only while the bar grows.
private struct CatchProgressBarView: View {
    let layout: CatchLayout
    let bar: CatchProgressBar
    let active: Bool

    var body: some View {
        let l = layout
        let bar = self.bar
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: bar.start == nil || !active)) { timeline in
            Canvas { context, _ in
                CatchPainter.drawProgress(context, l, fraction: bar.fraction(at: timeline.date), level: bar.level)
            }
        }
        .frame(width: l.width, height: l.height)
        .position(x: l.width / 2, y: l.height / 2)
        .allowsHitTesting(false)
    }
}

/// The flying Minik, each at its place on its float every frame. A Minik's drawing is its own view, so moving it
/// never draws it again.
private struct CatchFlyersView: View {
    @ObservedObject var game: CatchGame
    let layout: CatchLayout
    let active: Bool

    var body: some View {
        let flyers = game.flyers
        let side = game.flyerSide
        let copy = game.copy
        let l = layout
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !active || flyers.isEmpty)) { timeline in
            let now = timeline.date
            ZStack(alignment: .topLeading) {
                ForEach(flyers) { flyer in
                    if let m = game.motion(flyer.id, at: now) {
                        CatchFlyerCanvas(flyer: flyer, side: side)
                            .equatable()
                            .frame(width: side, height: side)
                            .contentShape(Rectangle())
                            .onTapGesture { game.tap(flyer.id) }
                            .accessibilityElement()
                            .accessibilityLabel(Text(verbatim: copy.flyer(copy.itemName(flyer.item))))
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { game.tap(flyer.id) }
                            .scaleEffect(m.scale)
                            .rotationEffect(.degrees(Double(m.rotation)))
                            .opacity(Double(m.alpha))
                            .position(x: m.x, y: m.y)
                    }
                }
            }
            .frame(width: l.width, height: l.height, alignment: .topLeading)
        }
        .frame(width: l.width, height: l.height)
        .position(x: l.width / 2, y: l.height / 2)
    }
}

/// One Minik on its flying thing with its card (Android FlyerView), drawn once.
private struct CatchFlyerCanvas: View, Equatable {
    let flyer: CatchFlyer
    let side: CGFloat

    var body: some View {
        let flyer = self.flyer
        Canvas { context, size in
            CatchPainter.drawFlyer(
                context,
                size: min(size.width, size.height),
                vehicle: flyer.vehicle,
                variant: flyer.variant,
                facingLeft: flyer.facingLeft,
                minik: context.resolve(Image(flyer.picture)),
                item: flyer.item
            )
        }
    }
}

/// Android SparkleView: stars bursting from the right Minik (and the middle of the screen at a level's end).
private struct CatchSparklesView: View {
    let bursts: [CatchSparkleBurst]
    let layout: CatchLayout
    let active: Bool

    private static let colors: [(Int, Int, Int)] = [(255, 214, 64), (255, 146, 43), (255, 120, 180), (140, 92, 240), (255, 255, 255)]

    var body: some View {
        let l = layout
        let bursts = self.bursts
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: bursts.isEmpty || !active)) { timeline in
            Canvas { context, _ in
                Self.draw(context, bursts, at: timeline.date)
            }
        }
        .frame(width: l.width, height: l.height)
        .position(x: l.width / 2, y: l.height / 2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func draw(_ context: GraphicsContext, _ bursts: [CatchSparkleBurst], at date: Date) {
        for burst in bursts where burst.stars > 0 {
            for i in 0..<burst.stars {
                let a = 2 * Double.pi * Double(i) / Double(burst.stars) + 0.3
                let dx = burst.radius * CGFloat(cos(a))
                let dy = burst.radius * CGFloat(sin(a))
                let r = burst.radius * (0.13 + 0.05 * CGFloat(i % 3))
                let elapsed = date.timeIntervalSince(burst.start) - Double(i % 3) * 0.04
                guard elapsed >= 0, elapsed <= CatchGame.sparkleSeconds else { continue }
                let t = CGFloat(elapsed / CatchGame.sparkleSeconds)
                let ease = 1 - (1 - t) * (1 - t)
                let alpha = Int(255 * (1 - t * t))
                let x = burst.x + dx * ease
                let y = burst.y + dy * ease + 0.25 * r * t * 6
                let color = colors[i % colors.count]
                ToyStorePainter.drawStar(
                    context, x, y, r * (1 - 0.3 * t),
                    fill: CatchPainter.argb(alpha, color.0, color.1, color.2),
                    edge: CatchPainter.argb(alpha / 2, 240, 160, 30)
                )
                context.fill(
                    ToyStorePainter.circle(x - dx * 0.3 * ease, y - dy * 0.3 * ease, r * 0.18),
                    with: .color(CatchPainter.argb(alpha, 255, 255, 255))
                )
            }
        }
    }
}

/// "Continue or start over" and a level's end (Android showPanel): a dim layer that takes the taps, the card with
/// Minik over its top, the heading, the buttons, "or choose a level" and the five levels.
private struct CatchPanelView: View {
    @ObservedObject var game: CatchGame
    let panel: CatchPanelLayout
    let layout: CatchLayout
    let bottomInset: CGFloat

    var body: some View {
        let l = layout
        let copy = game.copy
        let progress = game.progress
        ZStack(alignment: .topLeading) {
            CatchPainter.argb(90, 30, 20, 80)
                .frame(width: l.width, height: l.height + bottomInset)
                .position(x: l.width / 2, y: (l.height + bottomInset) / 2)
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)

            RoundedRectangle(cornerRadius: panel.radius, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: panel.radius, style: .continuous)
                        .strokeBorder(CatchPainter.hex(0x8C7CF0), lineWidth: 3)
                )
                .catchPlace(panel.card)
                .accessibilityHidden(true)

            Image(panel.picture)
                .resizable()
                .scaledToFit()
                .catchPlace(panel.minik)
                .accessibilityHidden(true)

            // Offsets as SwiftUI offsets (see textLabel).
            ToyStoreTextLabel(text: panel.heading, width: panel.headingWidth, height: panel.headingBox.height)
                .offset(y: panel.headingOffset)
                .frame(width: max(0, panel.headingWidth), height: max(0, panel.headingBox.height))
                .position(x: panel.headingBox.centerX, y: panel.headingBox.centerY)
                .allowsHitTesting(false)
                .accessibilityAddTraits(.isHeader)

            ForEach(panel.buttons) { button in
                Button { game.panelAction(button.action) } label: { Color.clear }
                    .buttonStyle(CatchPillButtonStyle(label: button.label, face: button.face, lip: button.lip))
                    .catchPlace(button.box)
                    .accessibilityLabel(Text(verbatim: button.label))
            }

            ToyStoreTextLabel(text: panel.label, width: panel.labelWidth, height: panel.labelBox.height)
                .offset(y: panel.labelOffset)
                .frame(width: max(0, panel.labelWidth), height: max(0, panel.labelBox.height))
                .position(x: panel.labelBox.centerX, y: panel.labelBox.centerY)
                .allowsHitTesting(false)

            ForEach(Array(panel.bubbles.enumerated()), id: \.offset) { index, box in
                let level = CatchRules.minLevel + index
                let open = progress.isOpen(level)
                let finished = progress.finished.contains(level)
                let current = level == progress.level
                Button { game.chooseLevel(level) } label: {
                    Canvas { context, size in
                        CatchPainter.drawLevelBubble(context, size: size, level: level, finished: finished, current: current, open: open)
                    }
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .catchPlace(box)
                .accessibilityLabel(Text(verbatim: copy.level(level)))
                .accessibilityAddTraits(current ? .isSelected : [])
            }
        }
    }
}

/// Android PillButtonView: the face lifts back up when the finger leaves it.
private struct CatchPillButtonStyle: ButtonStyle {
    let label: String
    let face: UInt32
    let lip: UInt32

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let label = self.label
        let face = self.face
        let lip = self.lip
        return Canvas { context, size in
            CatchPainter.drawPill(context, size: size, label: label, face: face, lip: lip, pressed: pressed)
        }
        .contentShape(Rectangle())
    }
}
