import AVFoundation
import SwiftUI
import UIKit

// The Magic Lab's screen (Android fragment_magic_lab.xml with MagicLabFragment / MagicLabEnglishFragment): the lab
// drawn by LabPainter, the texts, the answer cards and potion bottles, Minik's lesson, the entry, My Magic Book, the
// unit's panel and the level-up video. MagicLabGame holds the state.

struct MagicLabView: View {
    static let space = "magicLab"

    private let onAnswer: (MagicLabAnswer) -> Void
    private let onLearning: (MagicLabLearningAnswer) -> Void
    private let onExit: () -> Void
    @StateObject private var game: MagicLabGame
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.languageEncouragementEnabled) private var encouragementEnabled
    @Environment(\.scenePhase) private var scenePhase

    /// `course`: MagicLabCourseKind.forLearner (the English lab in the English-only app and for a child who learns
    /// English). Each course keeps its own progress per child (MagicLabProgressRepository).
    init(
        course: MagicLabCourseKind,
        englishOnly: Bool,
        progressStore: MagicLabProgressStoring? = nil,
        focusTopic: Int? = nil,
        onAnswer: @escaping (MagicLabAnswer) -> Void = { _ in },
        onLearning: @escaping (MagicLabLearningAnswer) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        self.onAnswer = onAnswer
        self.onLearning = onLearning
        self.onExit = onExit
        _game = StateObject(wrappedValue: MagicLabGame(
            course: Self.makeCourse(course, englishOnly: englishOnly, store: progressStore), focusTopic: focusTopic
        ))
    }

    /// A prepared game (the QA screens).
    init(game: @autoclosure @escaping () -> MagicLabGame, onExit: @escaping () -> Void) {
        onAnswer = { _ in }
        onLearning = { _ in }
        self.onExit = onExit
        _game = StateObject(wrappedValue: game())
    }

    @MainActor
    static func makeCourse(_ kind: MagicLabCourseKind, englishOnly: Bool, store: MagicLabProgressStoring?) -> MagicLabCourse {
        let store = store ?? MagicLabProgressRepository(course: kind)
        switch kind {
        case .hebrew: return HebrewLabCourse(store: store)
        case .english: return EnglishLabCourse(store: store, englishOnly: englishOnly)
        }
    }

    var body: some View {
        GeometryReader { outer in
            ZStack(alignment: .topLeading) {
                MinikSkyBackground()
                GeometryReader { inner in
                    MagicLabPlayArea(game: game, bottomInset: outer.safeAreaInsets.bottom, onClose: { close() })
                        .frame(width: inner.size.width, height: inner.size.height)
                        .onAppear { update(inner.size) }
                        .onChange(of: inner.size) { _, size in update(size) }
                }
                if let confetti = game.confetti {
                    ToyStoreConfettiView(startedAt: confetti.start, seconds: confetti.seconds)
                        .id(confetti.start)
                        .ignoresSafeArea()
                }
                if game.videoLayer {
                    MagicLabVideoLayer(game: game)
                        .ignoresSafeArea()
                }
                if let message = game.levelUpMessage {
                    ToyStoreLevelUpView(message: message, onClose: { game.closeLevelUp() })
                }
            }
        }
        .onAppear {
            game.onAnswer = onAnswer
            game.onLearning = onLearning
            game.encourage = encouragementEnabled
        }
        .onChange(of: encouragementEnabled) { _, on in game.encourage = on }
        .onChange(of: interfaceLocaleID) { _, _ in update(nil) }
        .onChange(of: dynamicTypeSize) { _, _ in update(nil) }
        .onChange(of: scenePhase) { _, phase in game.setActive(phase == .active) }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
            guard let item = notification.object as? AVPlayerItem, item === game.videoPlayer?.currentItem else { return }
            game.finishVideo()
        }
        .onDisappear { game.stop() }
    }

    @State private var lastSize: CGSize = .zero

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
    func labPlace(_ box: LabBox) -> some View {
        frame(width: max(0, box.width), height: max(0, box.height))
            .position(x: box.centerX, y: box.centerY)
    }
}

/// A glossy pill button of the given size with its label's letters in the middle (UI rule 1).
struct LabPillButtonStyle: ButtonStyle {
    let look: MinikPretty.PillLook
    let label: String
    let fontSize: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            MinikPretty.PillBackground(look: look, pressed: configuration.isPressed)
            MinikInkCenteredText(label, fontSize: fontSize)
                .font(MinikPretty.titleFont(fontSize))
                .foregroundStyle(look.ink)
                .shadow(color: look.inkShadow, radius: 1.5, x: 0, y: 1)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 12)
                .padding(.bottom, 3)
        }
        .scaleEffect(configuration.isPressed ? 0.97 : 1)
        .contentShape(Capsule())
    }
}

/// Everything of the screen but the overlays, in Android's drawing order. The geometry already mirrors the screen
/// for Hebrew and Arabic, so the area is laid out left to right.
private struct MagicLabPlayArea: View {
    @ObservedObject var game: MagicLabGame
    let bottomInset: CGFloat
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let l = game.layout, let texts = game.texts {
                content(l, texts)
            }
        }
        .coordinateSpace(name: MagicLabView.space)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func content(_ l: LabLayout, _ texts: LabScreenTexts) -> some View {
        let s = l.scale
        let copy = game.copy
        MagicLabSceneView(game: game, layout: l, bottomInset: bottomInset)

        textLabel(texts.title)
            .accessibilityAddTraits(.isHeader)
        if let stage = texts.stage { textLabel(stage) }
        if let instruction = texts.instruction { textLabel(instruction) }
        if let target = texts.target {
            textLabel(target)
                .accessibilityLabel(Text(verbatim: game.task?.targetAccessibility ?? game.targetText))
        }

        switch game.mode {
        case .task:
            if let task = game.task {
                if let picture = task.picture {
                    Image(picture)
                        .resizable()
                        .scaledToFit()
                        .labPlace(l.targetPicture)
                        .accessibilityHidden(true)
                }
                if task.bottles {
                    ForEach(0 ..< min(task.options.count, l.bottles.count), id: \.self) { i in
                        LabBottleView(game: game, index: i, task: task, box: l.bottles[i], scale: s)
                            .zIndex(game.dragging == i ? 10 : 1)
                    }
                } else {
                    ForEach(0 ..< min(task.options.count, l.cards.count), id: \.self) { i in
                        LabCardView(game: game, index: i, task: task, box: l.cards[i], scale: s, rtl: l.rtl)
                            .zIndex(1)
                    }
                }
                LabStarPillView(game: game)
                    .labPlace(l.pill)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: game.pillDescription))
            }
        case .teach:
            if game.showsTeachCards {
                LabTeachLetterView(game: game, scale: s)
                    .labPlace(l.teachLetter)
                LabTeachPictureView(game: game, scale: s, rtl: l.rtl)
                    .labPlace(l.teachPicture)
            }
            if let replay = game.panels.replay {
                let title = copy.text("magicLab.replay")
                Button { game.replayTeach() } label: { Color.clear }
                    .buttonStyle(LabPillButtonStyle(look: .white, label: title, fontSize: 17 * s * game.fontScaleValue))
                    .labPlace(replay)
                    .accessibilityLabel(Text(verbatim: title))
            }
            if let go = game.panels.go {
                let title = copy.text(game.teachGoKey)
                Button { game.endTeach() } label: { Color.clear }
                    .buttonStyle(LabPillButtonStyle(look: .purple, label: title, fontSize: 17 * s * game.fontScaleValue))
                    .labPlace(go)
                    .accessibilityLabel(Text(verbatim: title))
            }
        case .entry:
            entry(l, copy)
        case .book:
            LabBookPanel(game: game, scale: s)
                .labPlace(l.book)
        case .unitEnd:
            unitPanel(l, copy)
        }

        topBar(l, copy)
    }

    @ViewBuilder
    private func entry(_ l: LabLayout, _ copy: LabCopy) -> some View {
        let s = l.scale
        let fontSize = 18 * s * game.fontScaleValue
        let buttons: [(String, MinikPretty.PillLook, () -> Void)] = {
            var list: [(String, MinikPretty.PillLook, () -> Void)] = [(copy.text(game.mainButtonKey), .purple, { game.mainPressed() })]
            if game.showsPracticeButton { list.append((copy.text("magicLab.practiceAgain"), .yellow, { game.practicePressed() })) }
            list.append((copy.text("magicLab.book"), .white, { game.showBook() }))
            return list
        }()
        ForEach(0 ..< min(buttons.count, game.panels.entryButtons.count), id: \.self) { i in
            Button { buttons[i].2() } label: { Color.clear }
                .buttonStyle(LabPillButtonStyle(look: buttons[i].1, label: buttons[i].0, fontSize: fontSize))
                .labPlace(game.panels.entryButtons[i])
                .accessibilityLabel(Text(verbatim: buttons[i].0))
        }
        if let row = game.panels.namesRow {
            LabNamesRow(game: game, label: copy.text("magicLab.names"), fontSize: 15 * s * game.fontScaleValue, scale: s, rtl: l.rtl)
                .labPlace(row)
        }
    }

    @ViewBuilder
    private func unitPanel(_ l: LabLayout, _ copy: LabCopy) -> some View {
        let s = l.scale
        let p = game.panels
        if let panel = p.unit {
            LanguageSkyWash()
                .labPlace(panel)
            if let full = p.unitTitle {
                let text = game.unitTitleStyled(s)
                let box = LabTextStyle.balanced(text, full)
                ToyStoreTextLabel(text: text, width: box.width, height: box.height,
                                  offsetY: ToyStoreTextMeasure.bodyOffset(text, width: box.width, height: box.height))
                    .labPlace(box)
                    .accessibilityAddTraits(.isHeader)
            }
            if let box = p.unitStars, let unit = game.unitPanel {
                Canvas { context, size in
                    LabPainter.drawStars(context, size: size, stars: unit.stars, rtl: game.isRTL)
                }
                .labPlace(box)
                .accessibilityHidden(true)
            }
            if let full = p.unitMessage, let text = game.unitMessageStyled(s) {
                let box = LabTextStyle.balanced(text, full)
                ToyStoreTextLabel(text: text, width: box.width, height: box.height,
                                  offsetY: ToyStoreTextMeasure.bodyOffset(text, width: box.width, height: box.height))
                    .labPlace(box)
            }
            let fontSize = 17 * s * game.fontScaleValue
            if let box = p.unitContinue {
                let title = copy.text("magicLab.continueUnit")
                Button { game.continueAfterUnit() } label: { Color.clear }
                    .buttonStyle(LabPillButtonStyle(look: .purple, label: title, fontSize: fontSize))
                    .labPlace(box)
                    .accessibilityLabel(Text(verbatim: title))
            }
            if let box = p.unitFinish {
                let title = copy.text("magicLab.finishToday")
                Button { onClose() } label: { Color.clear }
                    .buttonStyle(LabPillButtonStyle(look: .white, label: title, fontSize: fontSize))
                    .labPlace(box)
                    .accessibilityLabel(Text(verbatim: title))
            }
        }
    }

    @ViewBuilder
    private func topBar(_ l: LabLayout, _ copy: LabCopy) -> some View {
        Image(MinikPretty.Art.languageLogo)
            .resizable()
            .scaledToFit()
            .labPlace(l.logo)
            .accessibilityHidden(true)

        Button { game.speakerPressed() } label: {
            ToyStoreSpeakerFace(diameter: l.speaker.width)
                .contentShape(Circle())
        }
        .buttonStyle(LanguageSkyPressStyle())
        .labPlace(l.speaker)
        .accessibilityLabel(Text(verbatim: copy.text("magicLab.hear")))

        Button { onClose() } label: {
            MinikArtworkImage(name: MinikVisualAsset.close)
                .padding(3 * l.scale)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .labPlace(l.close)
        .accessibilityLabel(Text(verbatim: game.locale.text("Close")))
    }

    private func textLabel(_ label: LabLabel) -> some View {
        ToyStoreTextLabel(text: label.text, width: label.box.width, height: label.box.height, offsetY: label.offset)
            .frame(width: max(0, label.box.width), height: max(0, label.box.height))
            .position(x: label.box.centerX, y: label.box.centerY)
            .allowsHitTesting(false)
    }
}

// MARK: The lab

/// The lab behind the views (LabSceneView): the wall, the floor, the sign, the bubble, the shelf, the table, the
/// cauldron, Minik and his wand, and the bubbles.
private struct MagicLabSceneView: View {
    @ObservedObject var game: MagicLabGame
    let layout: LabLayout
    let bottomInset: CGFloat

    var body: some View {
        let l = layout
        let mode = game.mode
        let task = game.task
        let flags = LabScene.Flags(
            bubble: mode == .entry || mode == .teach || mode == .task,
            frame: mode == .task && (task?.targetKind.framed ?? false),
            shelf: mode == .task && (task?.bottles ?? false),
            stagePill: mode == .task,
            scene: mode != .book
        )
        let splash = game.splash
        let wand = game.wandStart
        let ambient = game.ambient && flags.scene
        let epoch = game.epoch
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !(ambient || game.animating))) { timeline in
            let date = timeline.date
            Canvas { context, _ in
                let minik = context.resolve(Image("magic_lab_minik"))
                LabScene.draw(
                    context, l, flags: flags, minik: minik, date: date, splash: splash, wandStart: wand,
                    ambient: ambient, epoch: epoch, extraBottom: bottomInset
                )
            }
        }
        .frame(width: l.width, height: l.height + bottomInset)
        .position(x: l.width / 2, y: (l.height + bottomInset) / 2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

enum LabScene {
    struct Flags: Equatable {
        var bubble: Bool
        var frame: Bool
        var shelf: Bool
        var stagePill: Bool
        var scene: Bool
    }

    /// A bubble lives until its life (1, less 0.55 a second) is gone.
    static let bubbleLife: Double = 1 / 0.55
    static let splashSeconds: Double = 1.1
    static let wandSeconds: Double = 0.9

    static func draw(
        _ context: GraphicsContext, _ l: LabLayout, flags: Flags, minik: GraphicsContext.ResolvedImage, date: Date,
        splash: MagicLabGame.Splash?, wandStart: Date?, ambient: Bool, epoch: Date, extraBottom: CGFloat
    ) {
        let s = l.scale
        LabPainter.drawWall(context, l.wall, s)
        LabPainter.drawFloor(context, top: l.floorTop, width: l.width, height: l.height + extraBottom, s)
        LabPainter.drawSign(context, l.sign, s)
        if flags.stagePill { LabPainter.drawPill(context, l.stagePill, s) }
        if flags.bubble {
            LabPainter.drawBubble(context, l.bubble, tailX: l.minik.left + 0.55 * l.minik.width, tail: 14 * s, s)
            if flags.frame { LabPainter.drawTargetFrame(context, l.targetFrame, s) }
        }
        if flags.shelf { LabPainter.drawShelf(context, l.shelf, s) }
        guard flags.scene else { return }
        var brew: CGFloat = 0
        var glow: CGFloat = 0
        if let splash {
            let e = date.timeIntervalSince(splash.start)
            if e >= 0 && e < splashSeconds {
                brew = CGFloat(1 - LabCurve.accelerateDecelerate.value(e / splashSeconds))
                glow = splash.right ? brew : 0
            }
        }
        LabPainter.drawTable(context, l.table, s)
        LabPainter.drawCauldron(context, l.cauldron, s, brew: brew, glow: glow)
        let m = minikRect(l, minik.size)
        context.draw(minik, in: m)
        if let wandStart {
            let w = LabCurve.accelerateDecelerate.value(date.timeIntervalSince(wandStart) / wandSeconds)
            let e = date.timeIntervalSince(wandStart)
            if e > 0 && e < wandSeconds { drawWandSparkle(context, l, m, CGFloat(w)) }
        }
        drawBubbles(context, l, date: date, splash: splash, ambient: ambient, epoch: epoch)
    }

    /// Minik in his box, as large as fits, at its bottom left.
    static func minikRect(_ l: LabLayout, _ image: CGSize) -> CGRect {
        let b = l.minik
        guard image.width > 0, image.height > 0 else { return b.rect }
        let k = min(b.width / image.width, b.height / image.height)
        let w = image.width * k
        let h = image.height * k
        return CGRect(x: b.left, y: b.bottom - h, width: w, height: h)
    }

    private static func drawWandSparkle(_ context: GraphicsContext, _ l: LabLayout, _ m: CGRect, _ wand: CGFloat) {
        let x = m.minX + 0.89 * m.width
        let y = m.minY + 0.2 * m.height
        let r = (10 + 22 * sin(CGFloat.pi * wand)) * l.scale
        context.fill(LabPainter.circle(x, y, r), with: LabPainter.radial(CGPoint(x: x, y: y), r, .argb(220, 255, 245, 170), .clear))
        for i in 0 ..< 5 {
            let a = (CGFloat(i) * 72 + wand * 140) * CGFloat.pi / 180
            let rr = r * (0.8 + 0.6 * wand)
            LabPainter.star(context, x + rr * cos(a), y + rr * sin(a), 4 * l.scale, .hex(0xFFE27A), .hex(0xF0A818))
        }
    }

    private struct Bubble {
        var x: CGFloat
        var y: CGFloat
        var r: CGFloat
        var speed: CGFloat
        var wobble: CGFloat
        var color: LabRGBA
        var star: Bool
        var age: Double
    }

    private static let splashColors: [LabRGBA] = [.hex(0xF29CFF), .hex(0x9FD8FF), .hex(0xFFE27A), .hex(0xA8F0B8)]

    /// The gentle stream from the cauldron (about three a second) and a splash's sixteen bubbles and stars. Each
    /// bubble is worked out from its start, so the drawing keeps no state.
    private static func drawBubbles(_ context: GraphicsContext, _ l: LabLayout, date: Date, splash: MagicLabGame.Splash?, ambient: Bool, epoch: Date) {
        let c = l.cauldron
        let s = l.scale
        var bubbles: [Bubble] = []
        if ambient {
            let elapsed = date.timeIntervalSince(epoch)
            let newest = Int(elapsed * 3)
            for k in max(0, newest - 7) ... max(0, newest) {
                var random = MagicLabRandom(seed: UInt64(k) &* 0x9E37_79B9 &+ 17)
                let born = (Double(k) + random.double()) / 3
                let age = elapsed - born
                guard age >= 0, age < bubbleLife else { continue }
                bubbles.append(Bubble(
                    x: c.left + c.width * (0.3 + 0.4 * CGFloat(random.double())), y: c.top + 0.08 * c.height,
                    r: (2.5 + 3.5 * CGFloat(random.double())) * s, speed: (28 + 30 * CGFloat(random.double())) * s,
                    wobble: 6 * CGFloat(random.double()), color: .hex(0xE6A4FF), star: false, age: age
                ))
            }
        }
        if let splash {
            let age = date.timeIntervalSince(splash.start)
            if age >= 0 && age < bubbleLife {
                var random = MagicLabRandom(seed: splash.seed)
                for _ in 0 ..< 16 {
                    let x = c.left + c.width * (0.2 + 0.6 * CGFloat(random.double()))
                    let r = (3 + 6 * CGFloat(random.double())) * s
                    let speed = (60 + 120 * CGFloat(random.double())) * s
                    let wobble = 6 * CGFloat(random.double())
                    let color = splashColors[random.int(splashColors.count)]
                    let star = random.double() < 0.4
                    bubbles.append(Bubble(x: x, y: c.top + 0.08 * c.height, r: r, speed: speed, wobble: wobble, color: color, star: star, age: age))
                }
            }
        }
        for b in bubbles {
            let life = 1 - 0.55 * b.age
            guard life > 0 else { continue }
            let y = b.y - b.speed * CGFloat(b.age)
            let x = b.x + sin(b.wobble + 4 * CGFloat(b.age)) * 3
            let alpha = 255 * min(1, life * 1.6)
            if b.star {
                LabPainter.star(context, x, y, b.r * 1.3, .argb(alpha, 255, 226, 122), .argb(alpha, 240, 168, 24))
            } else {
                context.fill(LabPainter.circle(x, y, b.r), with: .color(b.color.alpha(alpha * 0.55).color))
                context.fill(LabPainter.circle(x - b.r * 0.35, y - b.r * 0.35, b.r * 0.28), with: .color(LabRGBA.argb(alpha * 0.8, 255, 255, 255).color))
            }
        }
    }
}

// MARK: The answers

/// An answer card (OptionCardView): a tap chooses it; a tap on its speaker badge says the picture's name.
private struct LabCardView: View {
    @ObservedObject var game: MagicLabGame
    let index: Int
    let task: LabScreenTask
    let box: LabBox
    let scale: CGFloat
    let rtl: Bool
    @GestureState private var pressing = false

    var body: some View {
        let piece = game.cards[index]
        let option = task.options[index]
        let names = task.namedPictures && game.namesOn
        let hintStart = game.hintStart
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !game.animating)) { timeline in
            let date = timeline.date
            let pose = piece.track.pose(at: date)
            let pulse = piece.state == .hint ? hintStart.map { LabKeyframes.pulse(date.timeIntervalSince($0)) } ?? 0 : 0
            let shake = piece.shakeStart.map { LabKeyframes.cardShake(date.timeIntervalSince($0)) } ?? 0
            Canvas { context, size in
                LabPieces.drawCard(context, size: size, option: option, showName: names, badge: task.namedPictures,
                                   state: piece.state, pulse: CGFloat(pulse), scale: scale, rtl: rtl)
            }
            .rotationEffect(.degrees(pose.rotation + shake))
            .scaleEffect(pose.scale * (pressing && piece.enabled ? 0.96 : 1))
            .opacity(max(0, min(1, pose.alpha)))
            .offset(x: pose.dx, y: pose.dy)
        }
        .frame(width: box.width, height: box.height)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($pressing) { _, state, _ in state = true }
                .onEnded { value in
                    let size = CGSize(width: box.width, height: box.height)
                    let hasBadge = task.namedPictures && option.picture != nil && option.say != nil
                    if hasBadge, let badge = LabPieces.badgeRect(size: size, scale: scale, rtl: rtl),
                       badge.insetBy(dx: -8, dy: -8).contains(value.location) {
                        game.sayBadge(index)
                    } else {
                        game.choose(index)
                    }
                }
        )
        .position(x: box.centerX, y: box.centerY)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: option.text.isEmpty ? (option.say ?? "") : option.text))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { game.choose(index) }
    }
}

/// A potion bottle on the shelf (BottleView): tap it, or drag it onto the letter or the cauldron.
private struct LabBottleView: View {
    @ObservedObject var game: MagicLabGame
    let index: Int
    let task: LabScreenTask
    let box: LabBox
    let scale: CGFloat
    @GestureState private var pressing = false

    var body: some View {
        let piece = game.bottles[index]
        let option = task.options[index]
        let dragged = game.dragging == index
        let offset = game.dragOffset
        let hintStart = game.hintStart
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !game.animating)) { timeline in
            let date = timeline.date
            let pose = dragged ? LabPose(dx: offset.width, dy: offset.height) : piece.track.pose(at: date)
            let pulse = piece.state == .hint ? hintStart.map { LabKeyframes.pulse(date.timeIntervalSince($0)) } ?? 0 : 0
            Canvas { context, size in
                LabPieces.drawBottleCard(context, size: size, option: option, state: piece.state, pulse: CGFloat(pulse), scale: scale)
            }
            .rotationEffect(.degrees(pose.rotation))
            .scaleEffect(pose.scale)
            .opacity(max(0, min(1, pose.alpha)))
            .offset(x: pose.dx, y: pose.dy)
        }
        .frame(width: box.width, height: box.height)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named(MagicLabView.space))
                .updating($pressing) { _, state, _ in state = true }
                .onChanged { value in game.bottleDragChanged(index, translation: value.translation) }
                .onEnded { value in game.bottleDragEnded(index, translation: value.translation) }
        )
        .onChange(of: pressing) { _, isPressing in
            guard !isPressing else { return }
            // A touch that ends without onEnded was cancelled (Android ACTION_CANCEL).
            let i = index
            Task { @MainActor in game.bottleDragCancelled(i) }
        }
        .position(x: box.centerX, y: box.centerY)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: option.text))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { game.choose(index) }
    }
}

/// The unit's star pill.
private struct LabStarPillView: View {
    @ObservedObject var game: MagicLabGame

    var body: some View {
        let pop = game.starPop
        let count = game.pillCount
        let stars = game.pillStars
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: pop == nil || !game.animating)) { timeline in
            Canvas { context, size in
                var scale: CGFloat = 1
                if let pop {
                    let t = timeline.date.timeIntervalSince(pop.start) / 0.52
                    scale = CGFloat(0.2 + 0.8 * LabCurve.overshoot(3).value(t))
                }
                LabPainter.drawStarPill(context, size: size, count: count, stars: stars, popIndex: pop?.index, popScale: scale, rtl: game.isRTL)
            }
        }
    }
}

// MARK: Minik's lesson

private struct LabTeachLetterView: View {
    @ObservedObject var game: MagicLabGame
    let scale: CGFloat

    var body: some View {
        let letter = game.teachLetter
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !game.animating)) { timeline in
            let date = timeline.date
            let pose = letter.track.pose(at: date)
            Canvas { context, size in
                LabPieces.drawTeachLetter(context, size: size, bare: letter.bare, full: letter.full,
                                          drop: letter.drop(at: date), glow: letter.glow, scale: scale)
            }
            .scaleEffect(pose.scale)
            .opacity(letter.shown ? max(0, min(1, pose.alpha)) : 0)
        }
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: letter.shown ? letter.full : ""))
        .accessibilityHidden(!letter.shown)
    }
}

private struct LabTeachPictureView: View {
    @ObservedObject var game: MagicLabGame
    let scale: CGFloat
    let rtl: Bool

    var body: some View {
        let picture = game.teachPicture
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !game.animating)) { timeline in
            let pose = picture.track.pose(at: timeline.date)
            Canvas { context, size in
                guard let option = picture.option else { return }
                LabPieces.drawCard(context, size: size, option: option, showName: picture.names, badge: false,
                                   state: .normal, pulse: 0, scale: scale, rtl: rtl)
            }
            .scaleEffect(pose.scale)
            .opacity(picture.shown ? max(0, min(1, pose.alpha)) : 0)
        }
        .contentShape(Rectangle())
        .onTapGesture { game.teachPictureTapped() }
        .allowsHitTesting(picture.shown)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: picture.option?.text ?? ""))
        .accessibilityHidden(!picture.shown)
    }
}

// MARK: The entry and the book

/// "Names under the pictures" with its switch, on the inner panel.
private struct LabNamesRow: View {
    @ObservedObject var game: MagicLabGame
    let label: String
    let fontSize: CGFloat
    let scale: CGFloat
    let rtl: Bool

    var body: some View {
        HStack(spacing: 8) {
            MinikInkCenteredText(label, fontSize: fontSize)
                .font(MinikPretty.bodyFont(fontSize))
                .foregroundStyle(MinikPretty.color(0x2B3467))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture { game.setNames(!game.namesOn) }
            Toggle(isOn: Binding(get: { game.namesOn }, set: { game.setNames($0) })) {
                Text(verbatim: label)
            }
            .labelsHidden()
            .tint(MinikPretty.color(0x7B61E8))
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .background(LanguageSkyWash())
        .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
        .accessibilityElement(children: .combine)
    }
}

/// My Magic Book: every topic in order, with its number, a tick when done or a lock, its level and its stars.
private struct LabBookPanel: View {
    @ObservedObject var game: MagicLabGame
    let scale: CGFloat

    var body: some View {
        let s = scale
        let fs = game.fontScaleValue
        let rows = game.bookRows
        let current = rows.first { $0.current }?.id
        VStack(spacing: 0) {
            Text(verbatim: game.copy.text("magicLab.bookHint"))
                .font(MinikPretty.bodyFont(15 * s * fs))
                .foregroundStyle(Color(LabTextStyle.instruction))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 6)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8 * s) {
                        ForEach(rows) { row in
                            LabBookRowView(game: game, row: row, scale: s)
                                .id(row.id)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                }
                .onAppear {
                    // The current topic as the second row (Android: one row's height above it).
                    if let current { proxy.scrollTo(max(0, current - 1), anchor: .top) }
                }
            }
        }
        .background(LanguageSkyWash())
        .environment(\.layoutDirection, game.isRTL ? .rightToLeft : .leftToRight)
    }
}

private struct LabBookRowView: View {
    @ObservedObject var game: MagicLabGame
    let row: MagicLabGame.BookRow
    let scale: CGFloat

    var body: some View {
        let s = scale
        let fs = game.fontScaleValue
        let shake = game.bookShake?.topic == row.id ? game.bookShake?.start : nil
        Button { game.openFromBook(row.id) } label: {
            HStack(spacing: 0) {
                Canvas { context, size in
                    LabPainter.drawBookBadge(context, size: size, number: row.id + 1, done: row.done, locked: !row.reached, current: row.current)
                }
                .frame(width: 40 * s, height: 40 * s)
                VStack(alignment: .leading, spacing: 4 * s) {
                    Text(verbatim: row.name)
                        .font(MinikPretty.titleFont(17 * s * fs))
                        .foregroundStyle(LabPainter.navy.color)
                        .lineLimit(2)
                    if let status = row.status {
                        Text(verbatim: status)
                            .font(MinikPretty.bodyFont(13 * s * fs))
                            .foregroundStyle(Color(LabTextStyle.status))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 10 * s)
                .padding(.trailing, 8 * s)
                if let stars = row.stars {
                    Canvas { context, size in
                        LabPainter.drawStars(context, size: size, stars: stars)
                    }
                    .frame(width: 66 * s, height: 22 * s)
                }
            }
            .padding(10 * s)
            .frame(minHeight: 60 * s)
            .background {
                RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                    .fill(row.current ? LabRGBA.hex(0xF3EFFF).color : Color.white)
                RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                    .strokeBorder(row.current ? LabRGBA.hex(0x7B61E8).color : LabPainter.cardEdge.color, lineWidth: (row.current ? 3 : 2) * s)
            }
            .opacity(row.reached ? 1 : 0.55)
        }
        .buttonStyle(MinikPretty.PressScaleStyle())
        .modifier(LabRowShake(start: shake))
        .accessibilityLabel(Text(verbatim: [row.name, row.status].compactMap { $0 }.joined(separator: ", ")))
    }
}

/// A locked row shakes sideways (360 ms).
private struct LabRowShake: ViewModifier {
    let start: Date?

    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: start.map { Date().timeIntervalSince($0) > 0.4 } ?? true)) { timeline in
            content.offset(x: start.map { CGFloat(LabKeyframes.rowShake(timeline.date.timeIntervalSince($0))) } ?? 0)
        }
    }
}

// MARK: The level-up video

/// The cauldron's video over the whole screen (zoomed to fill, cropped at the sides), with the last thing made
/// rising from the cauldron at 2.3 s, and Skip.
private struct MagicLabVideoLayer: View {
    @ObservedObject var game: MagicLabGame

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !game.animating)) { timeline in
                let date = timeline.date
                ZStack(alignment: .topLeading) {
                    LabRGBA.hex(0x3B2466).color
                    MagicLabVideoSurface(player: game.videoPlayer)
                    if let risen = game.risen, let start = game.riseStart {
                        risenObject(risen, size: size, elapsed: date.timeIntervalSince(start))
                    }
                    skipButton(size)
                }
                .opacity(max(0, min(1, game.videoFade.pose(at: date).alpha)))
            }
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func risenObject(_ risen: LabRisen, size: CGSize, elapsed: Double) -> some View {
        let w = size.width
        let sc = max(size.width / MagicLabGame.videoSize.width, size.height / MagicLabGame.videoSize.height)
        let side = min(0.36 * MagicLabGame.videoSize.width * sc, 0.5 * w)
        let target = MagicLabGame.videoPoint(0.52, 0.33, in: size)
        let mouth = MagicLabGame.videoPoint(0.538, 0.664, in: size)
        let t = LabCurve.overshoot(1.1).value(elapsed / MagicLabGame.riseSeconds)
        let k = CGFloat(t)
        let scale = 0.15 + 0.85 * k
        let alpha = min(1, max(0, LabCurve.overshoot(1.1).value(elapsed / MagicLabGame.riseSeconds)))
        let dx = (mouth.x - target.x) * (1 - k)
        let dy = (mouth.y - target.y) * (1 - k)
        if let picture = risen.picture {
            Image(picture)
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
                .scaleEffect(scale)
                .opacity(alpha)
                .position(x: target.x + dx, y: target.y + dy)
                .accessibilityHidden(true)
        }
        if let text = risen.text, !text.isEmpty {
            let pill = LabRisenPill.measure(text, picture: risen.picture != nil, width: w, fontScale: game.fontScaleValue)
            let top = risen.picture == nil ? target.y - 0.3 * side : target.y + side / 2 + 4
            Canvas { context, canvasSize in
                LabRisenPill.draw(context, size: canvasSize, text: text, fontSize: pill.fontSize, ltr: game.english)
            }
            .frame(width: pill.size.width, height: pill.size.height)
            .scaleEffect(scale)
            .opacity(alpha)
            .position(x: w / 2 + dx, y: top + pill.size.height / 2 + dy)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: text))
        }
    }

    private func skipButton(_ size: CGSize) -> some View {
        let title = game.locale.text("Skip")
        return Button { game.finishVideo() } label: {
            MinikInkCenteredText(title, fontSize: 19)
                .font(MinikPretty.titleFont(19))
                .foregroundStyle(MinikPretty.color(0x2B3467))
                .padding(.horizontal, 28)
                .frame(minWidth: 140, minHeight: 52, maxHeight: 52)
                .background {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.white.opacity(0xF2 / 255.0))
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(LabRGBA.hex(0x7B61E8).color, lineWidth: 2)
                }
        }
        .buttonStyle(MinikPretty.PressScaleStyle())
        .position(x: size.width / 2, y: size.height - 28 - 26 - 20)
        .accessibilityLabel(Text(verbatim: title))
    }
}

/// The text that rises from the cauldron: white Fredoka on its own dark purple pill with a gold edge (the video
/// behind it is bright and busy), the ink with its nikud centred in the pill.
enum LabRisenPill {
    static func measure(_ text: String, picture: Bool, width: CGFloat, fontScale: CGFloat) -> (fontSize: CGFloat, size: CGSize) {
        var fontSize = (picture ? 36 : 64) * min(1.6, max(0.8, width / 393)) * fontScale
        let font = ToyStoreFonts.bold(fontSize)
        let glyphs = ToyStoreGlyphs(text, font: font)
        let padX: CGFloat = 18
        var pillW = glyphs.advance + 2 * padX + 4
        if pillW > 0.9 * width {
            // Android would wrap a long text; here it shrinks to fit on one line.
            fontSize *= (0.9 * width - 2 * padX - 4) / max(1, glyphs.advance)
            pillW = 0.9 * width
        }
        let f = ToyStoreFonts.bold(fontSize)
        let ink = ToyStoreGlyphs(text, font: f).bounds
        guard !ink.isNull else { return (fontSize, CGSize(width: pillW, height: f.lineHeight + 16)) }
        let gap = max(8, ink.minY + f.ascender, -f.descender - ink.maxY)
        return (fontSize, CGSize(width: pillW, height: ink.height + 2 * gap))
    }

    static func draw(_ context: GraphicsContext, size: CGSize, text: String, fontSize: CGFloat, ltr: Bool) {
        let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
        let pill = LabPainter.round(rect, rect.height / 2)
        context.fill(pill, with: .color(LabRGBA.argb(215, 59, 36, 102).color))
        context.stroke(pill, with: .color(LabRGBA.argb(230, 255, 226, 122).color), lineWidth: 2)
        let path = LabInkText.centered(text, size: fontSize, center: CGPoint(x: size.width / 2, y: size.height / 2))
        var shadow = context
        shadow.addFilter(.blur(radius: 3))
        shadow.fill(path.offsetBy(dx: 0, dy: 2), with: .color(LabRGBA.argb(0xAA, 0x3B, 0x24, 0x66).color))
        context.fill(path, with: .color(.white))
    }
}

/// AVPlayerLayer filling its box (Android PlayerView resize_mode zoom).
struct MagicLabVideoSurface: UIViewRepresentable {
    let player: AVPlayer?

    func makeUIView(context: Context) -> LetterBridgeVideoView {
        let view = LetterBridgeVideoView()
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspectFill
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
