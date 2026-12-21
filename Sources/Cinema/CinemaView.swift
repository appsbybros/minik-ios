import AVFoundation
import SwiftUI
import UIKit

/// Minik's Cinema ("הקולנוע של מיניק"), the Minik Plus game of Android CinemaFragment (0791f93, 93e089f; Android
/// main f322517): listening, putting a story in order and naming feelings. The child chooses a film's poster; the film
/// plays on the cinema screen with its story read aloud, part by part; then the child puts the film's pictures in the
/// numbered places in the order of the story (dragging, or tapping a picture and then a place) and answers the film's
/// feeling questions one after the other. Then the success screen, and the film's poster gets a gold star.
///
/// The film (its name, narration, questions, feelings, feedback and closing) is in the language the child learns,
/// Hebrew or English (`learnedLanguage`; the English-only app always English); the instructions and buttons follow
/// the app's interface language (`\.interfaceLocaleID`). `onAnswer` reports every picture dropped and every feeling
/// chosen (points, streak, Learning Progress); `onExit` closes the game.
struct CinemaView: View {
    static let space = "cinema"

    private let onAnswer: (CinemaAnswer) -> Void
    private let onExit: () -> Void
    @StateObject private var game: CinemaGame
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var lastSize: CGSize = .zero

    init(
        learnedLanguage: LanguageIdentifier,
        englishOnly: Bool,
        progressStore: CinemaProgressStoring? = nil,
        onAnswer: @escaping (CinemaAnswer) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        self.onAnswer = onAnswer
        self.onExit = onExit
        let store = progressStore ?? CinemaProgressRepository(learnedLanguage: learnedLanguage, englishOnly: englishOnly)
        _game = StateObject(wrappedValue: CinemaGame(learnedLanguage: learnedLanguage, englishOnly: englishOnly, progressStore: store))
    }

    /// A prepared game (the QA screens).
    init(game: @autoclosure @escaping () -> CinemaGame, onExit: @escaping () -> Void) {
        self.onAnswer = { _ in }
        self.onExit = onExit
        _game = StateObject(wrappedValue: game())
    }

    var body: some View {
        GeometryReader { outer in
            ZStack(alignment: .topLeading) {
                CinemaColors.background.ignoresSafeArea()
                GeometryReader { inner in
                    CinemaPlayArea(game: game, insets: outer.safeAreaInsets, onClose: { close() })
                        .frame(width: inner.size.width, height: inner.size.height)
                        .onAppear { update(inner.size) }
                        .onChange(of: inner.size) { _, size in update(size) }
                }
                if let confetti = game.confetti {
                    ToyStoreConfettiView(startedAt: confetti.start, seconds: confetti.seconds)
                        .id(confetti.start)
                        .ignoresSafeArea()
                }
            }
        }
        .onAppear { game.onAnswer = onAnswer }
        .onChange(of: interfaceLocaleID) { _, _ in update(nil) }
        .onChange(of: dynamicTypeSize) { _, _ in update(nil) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { game.appCameBack() } else { game.appWentAway() }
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
    func cinemaPlace(_ box: CinemaBox) -> some View {
        frame(width: max(0, box.width), height: max(0, box.height))
            .position(x: box.centerX, y: box.centerY)
    }
}

/// Everything of the screen, in Android's view order. The geometry already mirrors the screen for Hebrew and Arabic,
/// so the area is laid out left to right.
private struct CinemaPlayArea: View {
    @ObservedObject var game: CinemaGame
    let insets: EdgeInsets
    let onClose: () -> Void

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !game.animating)) { timeline in
            ZStack(alignment: .topLeading) {
                if let l = game.layout, let texts = game.texts {
                    content(l, texts, date: timeline.date)
                }
            }
        }
        .coordinateSpace(name: CinemaView.space)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func content(_ l: CinemaLayout, _ texts: CinemaScreenTexts, date: Date) -> some View {
        let stage = game.stage
        let copy = game.copy
        let shift = game.filmShift.value(at: date)
        CinemaSceneCanvas(layout: l, texts: texts, stage: stage, shift: shift, showName: game.showName, insets: insets)
        accessibilityTexts(l, copy: copy, shift: shift)

        if stage == .select {
            CinemaShelf(game: game, layout: l)
        } else {
            CinemaScreenView(game: game, layout: l, date: date)
                .offset(y: shift)
        }

        if stage == .order || stage == .emotion {
            Button { game.watchAgain() } label: { Color.clear }
                .buttonStyle(CinemaButtonStyle(style: .watchAgain, label: copy.watchAgain, rtl: l.rtl))
                .cinemaPlace(l.watchAgain)
                .accessibilityLabel(Text(verbatim: copy.watchAgain))
        }
        if stage == .order { ordering(l, copy: copy, date: date) }
        if stage == .emotion { emotions(l, date: date) }
        if stage == .success { CinemaSuccessLayer(game: game, layout: l, texts: texts, insets: insets, date: date) }
        topBar(l, copy: copy)
    }

    /// The texts the scene draws, for VoiceOver.
    @ViewBuilder
    private func accessibilityTexts(_ l: CinemaLayout, copy: CinemaCopy, shift: CGFloat) -> some View {
        Color.clear.cinemaPlace(l.sign)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: copy.title))
            .accessibilityAddTraits(.isHeader)
        switch game.stage {
        case .select:
            Color.clear.cinemaPlace(l.marquee)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: copy.chooseFilm))
        case .watch:
            if game.showName, let film = game.current?.film {
                Color.clear.cinemaPlace(l.namePill.offsetBy(0, shift))
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: film.name[game.contentLanguage]))
            }
        case .order:
            Color.clear.cinemaPlace(l.orderPill)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: copy.putInOrder))
        case .emotion:
            if let question = game.session?.question {
                Color.clear.cinemaPlace(l.questionPill)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: question.question[game.contentLanguage]))
            }
        case .success:
            EmptyView()
        }
    }

    @ViewBuilder
    private func ordering(_ l: CinemaLayout, copy: CinemaCopy, date: Date) -> some View {
        if let session = game.session {
            // The places stay under the pictures put in them (Android PlaceView); picture i belongs in place i.
            ForEach(0..<min(session.film.pictureCount, l.places.count), id: \.self) { place in
                Canvas { context, size in
                    CinemaPainter.place(context, CGRect(origin: .zero, size: size), number: String(place + 1),
                                        s: min(1.6, size.width / 70), highlight: game.highlighted.contains(place),
                                        wrong: game.wrongPlace == place)
                }
                .contentShape(Rectangle())
                .onTapGesture { game.tapPlace(place) }
                .cinemaPlace(l.places[place])
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: copy.place(place + 1)))
                .accessibilityAddTraits(.isButton)
                .accessibilityHidden(game.isPlaced(place))
            }
            ForEach(0..<session.film.pictureCount, id: \.self) { picture in
                if let box = game.box(of: picture), let entry = game.current {
                    CinemaStoryCard(game: game, picture: picture, box: box, entry: entry, rtl: l.rtl, label: copy.storyPicture, date: date)
                        .zIndex(game.dragging == picture ? 20 : game.snapping == picture ? 10 : 0)
                }
            }
        }
    }

    @ViewBuilder
    private func emotions(_ l: CinemaLayout, date: Date) -> some View {
        if let session = game.session, let entry = game.current, let library = game.library {
            let options = session.options
            let alpha = game.emotionsAlpha.value(at: date)
            ForEach(Array(options.enumerated()), id: \.element.emotion) { index, option in
                if index < l.emotions.count {
                    let label = option.name[game.contentLanguage]
                    Button { game.answer(option.emotion) } label: { Color.clear }
                        .buttonStyle(CinemaEmotionStyle(
                            image: CinemaImages.image(entry.emotionURL(option, library: library), maxPixels: 480),
                            label: label,
                            right: game.rightEmotion == option.emotion
                        ))
                        .rotationEffect(.degrees(Double(game.emotionRotations[option.emotion]?.value(at: date) ?? 0)))
                        .opacity(Double(alpha))
                        .cinemaPlace(l.emotions[index])
                        .accessibilityLabel(Text(verbatim: label))
                }
            }
        }
    }

    @ViewBuilder
    private func topBar(_ l: CinemaLayout, copy: CinemaCopy) -> some View {
        Image(MinikPretty.Art.languageLogo)
            .resizable()
            .scaledToFit()
            .cinemaPlace(l.logo)
            .accessibilityHidden(true)
        if game.speakerShown {
            Button { game.speakInstruction() } label: {
                ToyStoreSpeakerFace(diameter: l.speaker.width)
                    .contentShape(Circle())
            }
            .buttonStyle(LanguageSkyPressStyle())
            .cinemaPlace(l.speaker)
            .accessibilityLabel(Text(verbatim: copy.hear))
        }
        Button { onClose() } label: {
            MinikArtworkImage(name: MinikVisualAsset.close)
                .padding(3 * l.scale)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .cinemaPlace(l.close)
        .accessibilityLabel(Text(verbatim: copy.close))
    }
}

/// The cinema hall behind everything (Android CinemaSceneView): wall, spotlight, curtains, valance, the audience during
/// the first viewing, the seats, the title sign, and each screen's marquee, frame, pills and panel; and the screen's
/// texts on their ink (UI rule 1). Drawn over the whole screen, the safe areas too.
private struct CinemaSceneCanvas: View {
    let layout: CinemaLayout
    let texts: CinemaScreenTexts
    let stage: CinemaStage
    let shift: CGFloat
    let showName: Bool
    let insets: EdgeInsets

    var body: some View {
        let l = layout
        let fullH = l.height + insets.top + insets.bottom
        Canvas { context, size in
            var c = context
            CinemaPainter.wall(c, size.width, size.height)
            c.fill(Path(CGRect(origin: .zero, size: size)), with: CinemaPainter.radial(
                CinemaColors.argb(70, 255, 230, 255), CinemaColors.argb(0, 255, 230, 255), 0.5 * size.width, 0.3 * size.height, 0.6 * size.width))
            c.translateBy(x: 0, y: insets.top)
            draw(c, l, bottomExtra: insets.bottom)
            // Above the play area (the status bar): the valance's red goes on to the top.
            if insets.top > 0 {
                c.fill(Path(CGRect(x: 0, y: -insets.top, width: l.width, height: insets.top)), with: .color(CinemaColors.red))
            }
        }
        .frame(width: l.width, height: fullH)
        .position(x: l.width / 2, y: (l.height + insets.bottom - insets.top) / 2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func rect(_ b: CinemaBox) -> CGRect { CGRect(x: b.left, y: b.top, width: b.width, height: b.height) }

    private func draw(_ c: GraphicsContext, _ l: CinemaLayout, bottomExtra: CGFloat) {
        let w = l.width
        let h = l.height
        let s = l.scale
        let seats = CGRect(x: 0, y: l.seats.top, width: w, height: l.seats.height + bottomExtra)
        // The curtains fall to the floor (behind the seats), tied back beside the posters or just under the screen.
        let curtainW = min(0.2 * w, 110 * s)
        let tieY = stage == .select ? l.shelf.top + 0.3 * l.shelf.height : l.watchAgain.centerY + shift
        let curtainH = seats.minY + 0.5 * seats.height
        CinemaPainter.curtain(c, w: w, cw: curtainW, ch: curtainH, left: true, tieY: min(tieY, 0.8 * curtainH))
        CinemaPainter.curtain(c, w: w, cw: curtainW, ch: curtainH, left: false, tieY: min(tieY, 0.8 * curtainH))
        CinemaPainter.valance(c, w: w, vh: 16 * s)

        if stage == .watch { audience(c, l, seats: seats, s: s) }
        CinemaPainter.seats(c, seats, s: s)

        // The title sign with a star at each end.
        let sign = rect(l.sign)
        CinemaPainter.sign(c, sign, rim: 4 * s)
        CinemaPainter.star(c, sign.minX + 4 * s, sign.midY, 0.42 * sign.height)
        CinemaPainter.star(c, sign.maxX - 4 * s, sign.midY, 0.42 * sign.height)
        text(c, texts.title, l.title, CinemaColors.purple)

        switch stage {
        case .select:
            let marquee = rect(l.marquee)
            CinemaPainter.sign(c, marquee, rim: 6 * s, face: CinemaColors.cream)
            CinemaPainter.bulbs(c, marquee.insetBy(dx: 3 * s, dy: 3 * s), radius: 2.2 * s, spacing: 16 * s)
            CinemaPainter.star(c, marquee.minX - 22 * s, marquee.midY - 6 * s, 11 * s)
            CinemaPainter.star(c, marquee.maxX + 22 * s, marquee.midY - 6 * s, 11 * s)
            text(c, texts.subtitle, l.subtitle, CinemaColors.subtitle)
            CinemaPainter.popcorn(c, cx: seats.midX, bottom: h - 2 * s, h: min(0.95 * l.seats.height + 18 * s, 80 * s))
        default:
            CinemaPainter.screenFrame(c, rect(l.screenFrame).offsetBy(dx: 0, dy: shift), s: s)
            switch stage {
            case .watch:
                if showName {
                    CinemaPainter.pill(c, rect(l.namePill).offsetBy(dx: 0, dy: shift), s: s)
                    text(c, texts.name, l.name.offsetBy(0, shift), CinemaColors.purple)
                }
            case .order:
                CinemaPainter.pill(c, rect(l.orderPill), s: s)
                text(c, texts.orderHeading, l.orderHeading, CinemaColors.purple)
                let panel = CinemaPainter.roundRect(rect(l.panel), 16 * s)
                c.fill(panel, with: .color(CinemaColors.argb(235, 246, 238, 255)))
                c.stroke(panel, with: .color(.white), lineWidth: 2 * s)
            case .emotion:
                CinemaPainter.pill(c, rect(l.questionPill), s: s)
                text(c, texts.question, l.question, CinemaColors.purple)
            default:
                break
            }
        }
    }

    private func text(_ c: GraphicsContext, _ block: CinemaTextBlock, _ box: CinemaBox, _ color: Color) {
        c.fill(block.path(centerX: box.centerX, centerY: box.centerY), with: .color(color))
    }

    /// Rows of red seats between the film's name and the front row, smaller further back (the first viewing).
    private func audience(_ c: GraphicsContext, _ l: CinemaLayout, seats: CGRect, s: CGFloat) {
        let front = CGRect(x: 0, y: l.seats.top, width: l.width, height: l.seats.height)
        let top = l.namePill.bottom + shift + 22 * s
        var rows: [CGRect] = []
        var bottom = front.minY + 0.42 * front.height
        var rowH = 0.86 * front.height
        while rows.count < 5 {
            let rowTop = bottom - rowH
            if rowTop < top { break }
            rows.append(CGRect(x: 0, y: rowTop, width: l.width, height: bottom - rowTop))
            bottom = rowTop + 0.42 * rowH
            rowH *= 0.86
        }
        for row in rows.reversed() where front.height > 0 {
            CinemaPainter.seats(c, row, s: s * row.height / front.height)
        }
    }
}

/// The posters in their scrolling window (Android's ScrollView, with a fading edge when they scroll).
private struct CinemaShelf: View {
    @ObservedObject var game: CinemaGame
    let layout: CinemaLayout

    var body: some View {
        let l = layout
        let scrolls = l.postersHeight > l.shelf.height + 0.5
        ScrollViewReader { reader in
            ScrollView(.vertical, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    Color.clear.frame(width: l.shelf.width, height: 0).id("top")
                    ForEach(Array(game.films.enumerated()), id: \.element.film.id) { index, entry in
                        if index < l.posters.count {
                            poster(entry, index: index, box: l.posters[index])
                        }
                    }
                }
                .frame(width: l.shelf.width, height: l.postersHeight, alignment: .topLeading)
            }
            .scrollDisabled(!scrolls)
            .mask {
                if scrolls {
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: min(0.5, 16 / max(1, l.shelf.height))),
                        .init(color: .black, location: max(0.5, 1 - 16 / max(1, l.shelf.height))),
                        .init(color: .clear, location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                } else {
                    Color.black
                }
            }
            .onChange(of: game.shelfReset) { _, _ in reader.scrollTo("top", anchor: .top) }
        }
        .cinemaPlace(l.shelf)
    }

    private func poster(_ entry: CinemaFilmEntry, index: Int, box: CinemaBox) -> some View {
        let name = entry.film.name[game.contentLanguage]
        let done = game.completed.contains(entry.film.id)
        return Button { if game.stage == .select { game.startFilm(entry) } } label: { Color.clear }
            .buttonStyle(CinemaPosterStyle(
                image: CinemaImages.image(entry.file(entry.film.poster), maxPixels: 640),
                name: name, colorIndex: index, completed: done, rtl: layout.rtl
            ))
            .cinemaPlace(box)
            .accessibilityLabel(Text(verbatim: done ? "\(name). \(game.copy.goldStar)" : name))
    }
}

/// The cinema screen: the film's first picture under the film (until its first frame), the film (16:9, fitted), the
/// play button over it when it is not playing, and the feedback or closing message on it.
private struct CinemaScreenView: View {
    @ObservedObject var game: CinemaGame
    let layout: CinemaLayout
    let date: Date

    var body: some View {
        let l = layout
        let radius = 7 * l.scale
        ZStack {
            ZStack {
                CinemaColors.hex(0x1E1640)
                if let entry = game.current, let first = entry.film.pictures.first,
                   let still = CinemaImages.image(entry.file(first), maxPixels: 960) {
                    Image(uiImage: still)
                        .resizable()
                        .scaledToFill()
                        .frame(width: l.screen.width, height: l.screen.height)
                        .clipped()
                }
                CinemaVideoSurface(player: game.player.player)
            }
            .frame(width: l.screen.width, height: l.screen.height)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .circular))
            .accessibilityHidden(true)

            Canvas { context, size in
                guard game.showPlay else { return }
                let w = size.width
                let h = size.height
                let r = 0.16 * min(w, 1.6 * h)
                let cx = w / 2
                let cy = h / 2
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(CinemaColors.argb(60, 0, 0, 0)))
                context.fill(CinemaPainter.circle(cx, cy, r), with: .color(.white))
                context.fill(CinemaPainter.circle(cx, cy, 0.86 * r), with: .color(CinemaColors.purple))
                var triangle = Path()
                triangle.move(to: CGPoint(x: cx - 0.3 * r, y: cy - 0.42 * r))
                triangle.addLine(to: CGPoint(x: cx + 0.46 * r, y: cy))
                triangle.addLine(to: CGPoint(x: cx - 0.3 * r, y: cy + 0.42 * r))
                triangle.closeSubpath()
                context.fill(triangle, with: .color(.white))
            }
            .contentShape(Rectangle())
            .onTapGesture { game.tapScreen() }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: game.screenLabel))
            .accessibilityAddTraits(.isButton)
            .accessibilityHidden(!game.showPlay && !game.playing)

            if game.stage == .emotion, let caption = game.caption {
                CinemaCaption(text: caption)
                    .opacity(Double(game.captionAlpha.value(at: date)))
                    .contentShape(Rectangle())
                    .onTapGesture {}
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: caption))
            }
        }
        .frame(width: l.screen.width, height: l.screen.height)
        .position(x: l.screen.centerX, y: l.screen.centerY)
    }
}

/// The video surface (an AVPlayerLayer, fitted, never cropped), as the Toy Store's intro shows its clip.
private struct CinemaVideoSurface: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> CinemaVideoView {
        let view = CinemaVideoView()
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: CinemaVideoView, context: Context) {
        if uiView.playerLayer.player !== player { uiView.playerLayer.player = player }
    }

    static func dismantleUIView(_ uiView: CinemaVideoView, coordinator: ()) {
        uiView.playerLayer.player = nil
    }
}

@MainActor
private final class CinemaVideoView: UIView {
    nonisolated override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

/// Android ScreenCaptionView: a cream card with a gold rim over the film's picture, the words as big as fit (from 30
/// points down, d0821e4).
private struct CinemaCaption: View {
    let text: String

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            guard w > 0, h > 0 else { return }
            let rim = max(2, 0.018 * h)
            context.fill(CinemaPainter.roundRect(CGRect(origin: .zero, size: size), 0.05 * h), with: .color(CinemaColors.argb(150, 20, 10, 50)))
            let inset = 0.05 * h
            let card = CGRect(x: inset, y: inset, width: w - 2 * inset, height: h - 2 * inset)
            CinemaPainter.sign(context, card, rim: rim, face: CinemaColors.pillFace)
            let boxW = card.width - 2 * 0.06 * w
            let boxH = card.height - 2 * 0.08 * h
            let block = Self.fitted(text, boxW: boxW, boxH: boxH)
            context.fill(block.path(centerX: card.midX, centerY: card.midY), with: .color(CinemaColors.purple))
        }
    }

    /// The text at the biggest size whose lines fit the card (never a word broken), from 30 points down.
    static func fitted(_ text: String, boxW: CGFloat, boxH: CGFloat) -> CinemaTextBlock {
        var size = min(30, 0.2 * boxH)
        let smallest: CGFloat = 9
        while true {
            let lines = max(1, Int(boxH / (1.25 * size)))
            let block = CinemaTextBlock.fit(text, maxWidth: boxW, maxLines: lines, maxSize: size, minSize: size)
            if (block.lines.count <= lines && block.height <= boxH) || size <= smallest { return block }
            size = max(smallest, size - max(0.5, 0.05 * size))
        }
    }
}

/// A story picture on the tray or in its place (Android StoryCardView): dragged, or tapped to choose it.
private struct CinemaStoryCard: View {
    @ObservedObject var game: CinemaGame
    let picture: Int
    let box: CinemaBox
    let entry: CinemaFilmEntry
    let rtl: Bool
    let label: String
    let date: Date
    @GestureState private var pressing = false

    var body: some View {
        let pose = game.pose(picture)
        let placed = game.standsInPlace(picture)
        let chosen = game.chosen == picture
        let image = CinemaImages.image(entry.file(entry.film.pictures[picture]), maxPixels: 480)
        Canvas { context, size in
            Self.draw(context, size: size, image: image.map { context.resolve(Image(uiImage: $0)) },
                      chosen: chosen, badge: placed ? picture + 1 : nil, rtl: rtl)
        }
        .contentShape(Rectangle())
        .rotationEffect(.degrees(Double(pose.rotation.value(at: date))))
        .scaleEffect(pose.scale.value(at: date))
        .offset(x: pose.x.value(at: date), y: pose.y.value(at: date))
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named(CinemaView.space))
                .updating($pressing) { _, state, _ in state = true }
                .onChanged { value in game.dragChanged(picture, translation: value.translation) }
                .onEnded { _ in game.dragEnded(picture) },
            including: placed ? .none : .all
        )
        .onChange(of: pressing) { _, isPressing in
            guard !isPressing else { return }
            // A touch that ends without onEnded was cancelled (Android ACTION_CANCEL).
            let id = picture
            Task { @MainActor in game.dragCancelled(id) }
        }
        .cinemaPlace(box)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: placed ? "\(label), \(game.copy.place(picture + 1))" : label))
        .accessibilityAddTraits(placed ? [] : .isButton)
        .accessibilityAction { game.tapCard(picture) }
    }

    static func draw(_ c: GraphicsContext, size: CGSize, image: GraphicsContext.ResolvedImage?, chosen: Bool, badge: Int?, rtl: Bool) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let m = min(w, h)
        let r = 0.1 * m
        let glow = chosen ? 0.06 * m : 0
        if chosen {
            c.fill(CinemaPainter.roundRect(CGRect(x: 0, y: 0, width: w, height: h), r + glow), with: .color(CinemaColors.star))
        } else {
            c.fill(CinemaPainter.roundRect(CGRect(x: 0, y: 2, width: w, height: h - 2), r), with: .color(CinemaColors.argb(60, 30, 0, 60)))
        }
        let face = CinemaPainter.rect(glow, glow, w - glow, h - glow - (chosen ? 0 : 2))
        c.fill(CinemaPainter.roundRect(face, r), with: .color(badge != nil ? CinemaColors.hex(0xE9FBE4) : .white))
        let border = max(2.5, 0.045 * m)
        if let image {
            CinemaPainter.drawCover(c, image, face.insetBy(dx: border, dy: border), radius: r - border / 2)
        }
        if let badge {
            let br = min(0.2 * h, 13)
            let cx = rtl ? w - br * 0.85 : br * 0.85
            CinemaPainter.badge(c, cx: cx, cy: br * 0.85, r: br, number: String(badge))
        }
    }
}

/// A film's poster (Android PosterView): its picture, its name under it, and a gold star once the child finished it.
private struct CinemaPosterStyle: ButtonStyle {
    let image: UIImage?
    let name: String
    let colorIndex: Int
    let completed: Bool
    let rtl: Bool

    static let rims: [UInt32] = [0xF7B733, 0xB48CF2, 0x6EC1F5, 0x7BD389, 0xF59AC0, 0xFF9F5A]

    func makeBody(configuration: Configuration) -> some View {
        Canvas { context, size in
            draw(context, size: size, image: image.map { context.resolve(Image(uiImage: $0)) })
        }
        .scaleEffect(configuration.isPressed ? 0.97 : 1)
        .contentShape(Rectangle())
    }

    private func draw(_ c: GraphicsContext, size: CGSize, image: GraphicsContext.ResolvedImage?) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let r = 0.09 * w
        let rim = CinemaColors.hex(Self.rims[colorIndex % Self.rims.count])
        // Shadow, rim, white inside.
        c.fill(CinemaPainter.roundRect(CinemaPainter.rect(0, 4, w, h), r), with: .color(CinemaColors.argb(70, 30, 0, 60)))
        c.fill(CinemaPainter.roundRect(CinemaPainter.rect(0, 0, w, h - 3), r), with: CinemaPainter.vertical([.white, rim], 0, h))
        let pad = 0.045 * w
        c.fill(CinemaPainter.roundRect(CinemaPainter.rect(pad, pad, w - pad, h - 3 - pad), r - pad / 2), with: .color(.white))
        // The picture: a square at the top.
        let inner = 0.03 * w
        let pic = CinemaPainter.rect(pad + inner, pad + inner, w - pad - inner, pad + inner + (w - 2 * pad - 2 * inner))
        if let image { CinemaPainter.drawCover(c, image, pic, radius: r - pad) }
        // The name, in a label under the picture (one or two lines, never a word broken).
        let label = CinemaPainter.rect(pic.minX, pic.maxY + inner, pic.maxX, h - 3 - pad - inner)
        guard label.height > 0 else { return }
        let labelPath = CinemaPainter.roundRect(label, 0.3 * label.height)
        c.fill(labelPath, with: .color(CinemaColors.hex(0xFFF6DE)))
        c.stroke(labelPath, with: .color(rim), lineWidth: 2)
        let block = CinemaTextBlock.fit(name, maxWidth: label.width - 0.12 * w, maxLines: 2, maxSize: 0.4 * label.height, minSize: 0.22 * label.height)
        c.fill(block.path(centerX: label.midX, centerY: label.midY), with: .color(CinemaColors.purple))
        if completed {
            let sr = 0.13 * w
            CinemaPainter.star(c, rtl ? pad + 0.75 * sr : w - pad - 0.75 * sr, pad + 0.75 * sr, sr, fill: CinemaColors.star, edge: CinemaColors.goldDark)
        }
    }
}

/// One answer of a feeling question (Android EmotionCardView): the feeling's picture and its name.
private struct CinemaEmotionStyle: ButtonStyle {
    let image: UIImage?
    let label: String
    let right: Bool

    func makeBody(configuration: Configuration) -> some View {
        Canvas { context, size in
            draw(context, size: size, image: image.map { context.resolve(Image(uiImage: $0)) })
        }
        .scaleEffect(configuration.isPressed ? 0.97 : 1)
        .contentShape(Rectangle())
    }

    private func draw(_ c: GraphicsContext, size: CGSize, image: GraphicsContext.ResolvedImage?) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let r = 0.1 * w
        c.fill(CinemaPainter.roundRect(CinemaPainter.rect(0, 3, w, h), r), with: .color(CinemaColors.argb(70, 30, 0, 60)))
        c.fill(CinemaPainter.roundRect(CinemaPainter.rect(0, 0, w, h - 3), r), with: .color(right ? CinemaColors.green : .white))
        let pad = 0.05 * w
        // The picture keeps the bank's 3:4; the name takes the rest of the card.
        let picH = min((w - 2 * pad) / CinemaGeometry.emotionAspect, 0.8 * (h - 3))
        let pic = CinemaPainter.rect(pad, pad, w - pad, pad + picH)
        if let image { CinemaPainter.drawCover(c, image, pic, radius: r - pad) }
        let labelBox = CinemaPainter.rect(pad, pic.maxY, w - pad, h - 3 - pad / 2)
        if labelBox.height > 0 {
            let block = CinemaTextBlock.fit(label, maxWidth: labelBox.width - 4, maxLines: 1, maxSize: 0.62 * labelBox.height, minSize: 0.36 * labelBox.height)
            c.fill(block.path(centerX: labelBox.midX, centerY: labelBox.midY), with: .color(right ? .white : CinemaColors.purple))
        }
        if right { CinemaPainter.check(c, cx: w - 0.16 * w, cy: 0.16 * w, r: 0.12 * w) }
    }
}

/// The cinema's buttons (Android CinemaButtonView): "Watch again" (white, with a replay arrow) and the success
/// screen's two buttons.
struct CinemaButtonStyle: ButtonStyle {
    enum Kind { case watchAgain, primary, secondary }

    let style: Kind
    let label: String
    let rtl: Bool

    func makeBody(configuration: Configuration) -> some View {
        Canvas { context, size in
            draw(context, size: size, pressed: configuration.isPressed)
        }
        .contentShape(Rectangle())
    }

    private func draw(_ c: GraphicsContext, size: CGSize, pressed: Bool) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let lip = 0.09 * h
        let lift = pressed ? 0.6 * lip : 0
        let r = (h - lip) / 2
        let colors: (face: Color, edge: Color, ink: Color) = switch style {
        case .watchAgain, .secondary: (.white, CinemaColors.purple, CinemaColors.purple)
        case .primary: (CinemaColors.hex(0xFFC93C), CinemaColors.goldDark, CinemaColors.purpleDark)
        }
        let face = colors.face
        let edge = colors.edge
        let ink = colors.ink
        // The lip under the face, then the face with its rim.
        c.fill(CinemaPainter.roundRect(CinemaPainter.rect(0, lip, w, h), r), with: .color(edge))
        let outer = CinemaPainter.rect(0, lift, w, h - lip + lift)
        c.fill(CinemaPainter.roundRect(outer, r), with: .color(edge))
        let rect = outer.insetBy(dx: 0.06 * h, dy: 0.06 * h)
        if style == .primary {
            c.fill(CinemaPainter.roundRect(rect, rect.height / 2), with: CinemaPainter.vertical([CinemaColors.hex(0xFFE27A), face], rect.minY, rect.maxY))
        } else {
            c.fill(CinemaPainter.roundRect(rect, rect.height / 2), with: .color(face))
        }
        // The replay arrow at the start (Watch again), then the label: both centred together on the face.
        let watch = style == .watchAgain
        let iconW = watch ? 0.5 * rect.height : 0
        let gap = watch ? 0.22 * rect.height : 0
        let maxTextW = rect.width - 0.7 * rect.height - iconW - gap
        let block = CinemaTextBlock.fit(label, maxWidth: maxTextW, maxLines: 1, maxSize: 0.42 * rect.height, minSize: 0.26 * rect.height)
        let textW = block.width
        let total = iconW + gap + textW
        let startX = rect.midX - total / 2
        let iconCx = rtl ? startX + total - iconW / 2 : startX + iconW / 2
        let textCx = rtl ? startX + textW / 2 : startX + iconW + gap + textW / 2
        if watch { replayIcon(c, cx: iconCx, cy: rect.midY, r: iconW / 2, color: ink) }
        c.fill(block.path(centerX: textCx, centerY: rect.midY), with: .color(ink))
    }

    /// A circular arrow: three quarters of a ring with an arrow head.
    private func replayIcon(_ c: GraphicsContext, cx: CGFloat, cy: CGFloat, r: CGFloat, color: Color) {
        let ring = 0.78 * r
        var arc = Path()
        // Android drawArc(-60, sweep 290): clockwise on the screen (angles grow downwards).
        arc.addArc(center: CGPoint(x: cx, y: cy), radius: ring, startAngle: .degrees(-60), endAngle: .degrees(230), clockwise: false)
        c.stroke(arc, with: .color(color), style: StrokeStyle(lineWidth: 0.3 * r, lineCap: .round))
        // The head at the arc's start (upper right), pointing down the arc.
        let a = -60.0 * Double.pi / 180
        let hx = cx + ring * CGFloat(cos(a))
        let hy = cy + ring * CGFloat(sin(a))
        var head = Path()
        head.move(to: CGPoint(x: hx - 0.5 * r, y: hy - 0.05 * r))
        head.addLine(to: CGPoint(x: hx + 0.28 * r, y: hy - 0.45 * r))
        head.addLine(to: CGPoint(x: hx + 0.22 * r, y: hy + 0.42 * r))
        head.closeSubpath()
        c.fill(head, with: .color(color))
    }
}

/// Success (Android cinemaSuccessLayer): a dim layer over the cinema with the panel (it pops in), Minik jumping for
/// joy, "Well done!" and the two buttons.
private struct CinemaSuccessLayer: View {
    @ObservedObject var game: CinemaGame
    let layout: CinemaLayout
    let texts: CinemaScreenTexts
    let insets: EdgeInsets
    let date: Date

    var body: some View {
        let l = layout
        let copy = game.copy
        let look = game.successAppearance(at: date)
        let hop = game.minikHop(at: date, height: l.successMinik.height)
        let minikCenterY = l.successMinik.centerY - l.successPanel.top
        ZStack(alignment: .topLeading) {
            CinemaColors.argb(0x99, 0x20, 0x0A, 0x40)
                .frame(width: l.width, height: l.height + insets.top + insets.bottom)
                .position(x: l.width / 2, y: (l.height + insets.bottom - insets.top) / 2)
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
            Canvas { context, size in
                Self.drawPanel(context, size: size, minikCenterY: minikCenterY)
            }
            .scaleEffect(look.scale)
            .cinemaPlace(l.successPanel)
            .accessibilityHidden(true)
            if let library = game.library,
               let minik = CinemaImages.image(library.root.appendingPathComponent("minik_plus_success2.webp"), maxPixels: 700) {
                Image(uiImage: minik)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(x: hop.scaleX, y: hop.scaleY)
                    .offset(y: hop.y)
                    .cinemaPlace(l.successMinik)
                    .accessibilityHidden(true)
            }
            Canvas { context, size in
                context.fill(texts.wellDone.path(centerX: size.width / 2, centerY: size.height / 2), with: .color(CinemaColors.purple))
            }
            .cinemaPlace(l.successTitle)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: copy.wellDone))
            .accessibilityAddTraits(.isHeader)
            Button { game.playAgain() } label: { Color.clear }
                .buttonStyle(CinemaButtonStyle(style: .primary, label: copy.playAgain, rtl: l.rtl))
                .cinemaPlace(l.playAgain)
                .accessibilityLabel(Text(verbatim: copy.playAgain))
            Button { game.chooseAnotherFilm() } label: { Color.clear }
                .buttonStyle(CinemaButtonStyle(style: .secondary, label: copy.anotherFilm, rtl: l.rtl))
                .cinemaPlace(l.anotherFilm)
                .accessibilityLabel(Text(verbatim: copy.anotherFilm))
        }
        .opacity(Double(look.alpha))
    }

    /// Android SuccessPanelView: a cream card with a gold rim, marquee bulbs and soft rays behind Minik.
    static func drawPanel(_ c: GraphicsContext, size: CGSize, minikCenterY: CGFloat) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }
        let s = min(w / 320, 1.8)
        CinemaPainter.sign(c, CGRect(origin: .zero, size: size), rim: 7 * s, face: CinemaColors.cream)
        CinemaPainter.bulbs(c, CGRect(x: 3.5 * s, y: 3.5 * s, width: w - 7 * s, height: h - 7 * s), radius: 2.4 * s, spacing: 18 * s)
        let cy = minikCenterY > 0 ? minikCenterY : 0.3 * h
        c.fill(CinemaPainter.circle(w / 2, cy, 0.48 * w), with: CinemaPainter.radial(
            CinemaColors.argb(170, 255, 214, 90), CinemaColors.argb(0, 255, 214, 90), w / 2, cy, 0.48 * w))
        CinemaPainter.star(c, 0.16 * w, cy - 0.1 * w, 0.07 * w)
        CinemaPainter.star(c, 0.84 * w, cy - 0.12 * w, 0.08 * w)
        CinemaPainter.star(c, 0.24 * w, cy + 0.14 * w, 0.05 * w)
        CinemaPainter.star(c, 0.78 * w, cy + 0.12 * w, 0.05 * w)
    }
}
