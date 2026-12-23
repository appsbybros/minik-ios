import SwiftUI
import UIKit

/// Minik's Toy Store ("חנות הצעצועים של מיניק"), the Minik Plus game of Android ToyStoreFragment
/// (6052005). The intro video plays when the game opens; then every round has two stages:
/// counting (put the ordered number of each toy in the basket, then Done) and paying (tap coins
/// that add up to the price, then Pay; from level 6 there is a coin of 10 and prices go to 20),
/// and a celebration. At levels 7 and 8 the second stage is change instead: Minik pays 10 or 20, and the
/// child taps the coin Minik gets back (20 - 15 = 5); every third round there is a level-6 paying round, so
/// the child keeps adding too (ToyStoreRules.playedLevel).
///
/// The screen's texts follow the app's interface language (`\.interfaceLocaleID`); what the store
/// says follows the language the child learns (`learnsHebrew`, Android f885564: Hebrew for a child
/// who learns Hebrew, English for every other). With the parents' encouragement messages off
/// (`\.languageEncouragementEnabled`) it gives no praise (a4bbf98). `onAnswer` reports every Done
/// and Pay for the points and the streak (ToyStoreRewardMapper); `onExit` closes the game.
struct ToyStoreView: View {
    static let space = "toyStore"

    private let onAnswer: (ToyStoreAnswer) -> Void
    private let onExit: () -> Void
    private let learnsHebrew: Bool
    @StateObject private var game: ToyStoreGame
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.languageEncouragementEnabled) private var encouragementEnabled

    /// `changeRounds`: a Learning Progress focused round (change rounds only, the level and stars untouched).
    init(
        progressStore: ToyStoreProgressStoring = ToyStoreProgressRepository(),
        learnsHebrew: Bool = false,
        changeRounds: Bool = false,
        onAnswer: @escaping (ToyStoreAnswer) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        self.onAnswer = onAnswer
        self.onExit = onExit
        self.learnsHebrew = learnsHebrew
        _game = StateObject(wrappedValue: {
            let game = ToyStoreGame(progressStore: progressStore)
            game.changeRounds = changeRounds
            return game
        }())
    }

    /// A prepared game (the QA screens): it speaks the screen's language when that is Hebrew.
    init(game: @autoclosure @escaping () -> ToyStoreGame, learnsHebrew: Bool = false, onExit: @escaping () -> Void) {
        self.onAnswer = { _ in }
        self.onExit = onExit
        self.learnsHebrew = learnsHebrew
        _game = StateObject(wrappedValue: game())
    }

    var body: some View {
        GeometryReader { outer in
            ZStack(alignment: .topLeading) {
                MinikSkyBackground()
                GeometryReader { inner in
                    ToyStorePlayArea(game: game, bottomInset: outer.safeAreaInsets.bottom, onClose: { close() })
                        .frame(width: inner.size.width, height: inner.size.height)
                        .onAppear { update(inner.size) }
                        .onChange(of: inner.size) { _, size in update(size) }
                }
                if let confetti = game.confetti {
                    ToyStoreConfettiView(startedAt: confetti.start, seconds: confetti.seconds)
                        .id(confetti.start)
                        .ignoresSafeArea()
                }
                if game.introShowing {
                    ToyStoreIntroView(onFinish: { game.finishIntro() })
                        .transition(.opacity)
                }
                if let message = game.levelUpMessage {
                    ToyStoreLevelUpView(message: message, onClose: { game.closeLevelUp() })
                }
            }
        }
        .onAppear { game.onAnswer = onAnswer }
        .onChange(of: interfaceLocaleID) { _, _ in update(nil) }
        .onChange(of: encouragementEnabled) { _, _ in update(nil) }
        .onChange(of: dynamicTypeSize) { _, _ in update(nil) }
        .onDisappear { game.stop() }
    }

    @State private var lastSize: CGSize = .zero

    private func update(_ size: CGSize?) {
        if let size { lastSize = size }
        game.update(
            size: lastSize,
            fontScale: Self.fontScale,
            locale: interfaceLocaleID,
            learnsHebrew: learnsHebrew,
            encouragement: encouragementEnabled
        )
    }

    /// Android's sp: the texts follow the device's text size (up to twice the normal size).
    static var fontScale: CGFloat {
        min(2, max(0.8, UIFontMetrics.default.scaledValue(for: 100) / 100))
    }

    private func close() {
        game.stop()
        onExit()
    }
}

private extension View {
    /// Puts the view on `box` (in the play area's points).
    func toyStorePlace(_ box: ToyStoreBox) -> some View {
        frame(width: max(0, box.width), height: max(0, box.height))
            .position(x: box.centerX, y: box.centerY)
    }
}

/// Everything of the screen but the overlays, in Android's drawing order. The geometry already
/// mirrors the screen for Hebrew and Arabic, so the area is laid out left to right.
private struct ToyStorePlayArea: View {
    @ObservedObject var game: ToyStoreGame
    let bottomInset: CGFloat
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let l = game.layout, let round = game.round, let texts = game.texts {
                content(l, round, texts)
            }
        }
        .coordinateSpace(name: ToyStoreView.space)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func content(_ l: ToyStoreLayout, _ round: ToyStoreRound, _ texts: ToyStoreScreenTexts) -> some View {
        let copy = game.copy
        let counting = l.stage == .count
        Group {
            ToyStoreSceneView(game: game, layout: l, round: round, bottomInset: bottomInset)

            textLabel(texts.title, box: l.title, width: texts.titleWidth, offset: texts.titleOffset)
                .accessibilityAddTraits(.isHeader)
            textLabel(texts.headline, box: l.headline, width: texts.headlineWidth, offset: 0)
            textLabel(texts.instruction, box: l.instruction, width: texts.instructionWidth, offset: texts.instructionOffset)

            if !counting, let panel = l.equation {
                Canvas { context, size in
                    ToyStorePainter.drawEquation(context, size: size, layout: l, values: game.equationValues, paidWith: round.paidWith, price: round.price)
                }
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .local) { point in
                    game.tapEquation(at: point)
                }
                .modifier(ToyStoreWobble(progress: game.wobbles[.equation] ?? 0))
                .toyStorePlace(panel)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: equationDescription(round)))
            }
            if !counting, let label = l.label {
                textLabel(texts.label, box: label, width: texts.labelWidth, offset: 0)
            }
        }

        if counting {
            ForEach(Array(round.order.enumerated()), id: \.offset) { index, line in
                if index < l.orderLines.count {
                    Canvas { context, size in
                        ToyStorePainter.drawOrderLine(context, size: size, toy: line.toy, count: line.count, rtl: l.rtl)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { game.speakOrderLine(index) }
                    .modifier(ToyStoreWobble(progress: game.wobbles[.orderLine(index)] ?? 0))
                    .toyStorePlace(l.orderLines[index])
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: game.speech.orderPhrase(line.toy, count: line.count, forSpeech: false)))
                    .accessibilityAddTraits(.isButton)
                }
            }
            ForEach(game.toys) { toy in
                if toy.id < l.toys.count {
                    ToyStoreToyView(game: game, toy: toy, home: l.toys[toy.id], label: toyLabel(toy, copy: copy))
                        .zIndex(game.dragging == toy.id ? 10 : 0)
                }
            }
            if let basket = l.basket {
                Canvas { context, _ in
                    ToyStorePainter.drawBasketFront(context, ToyStoreBox(4, 4, 4 + basket.width, 4 + basket.height))
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .toyStorePlace(basket.outset(4, 4))
            }
            if let done = l.done {
                Button { game.checkCount() } label: { Color.clear }
                    .buttonStyle(ToyStoreGreenButtonStyle(label: copy.done))
                    .toyStorePlace(done)
                    .accessibilityLabel(Text(verbatim: copy.done))
            }
        } else {
            if let pay = l.pay {
                let word = l.stage == .change ? copy.done : copy.pay
                Button { game.checkPayment() } label: { Color.clear }
                    .buttonStyle(ToyStoreGreenButtonStyle(label: word))
                    .toyStorePlace(pay)
                    .accessibilityLabel(Text(verbatim: word))
            }
            ForEach(Array(round.coins.enumerated()), id: \.offset) { index, value in
                if index < l.coins.count {
                    Button { game.addCoin(value) } label: { Color.clear }
                        .buttonStyle(ToyStoreCoinButtonStyle(value: value))
                        .toyStorePlace(l.coins[index])
                        .accessibilityLabel(Text(verbatim: copy.coin(value)))
                }
            }
            ForEach(game.flights) { flight in
                ToyStoreFlyingCoin(flight: flight)
            }
        }

        Group {
            ToyStoreStarPill(stars: game.pillStars, popIndex: game.starPop?.index, popStart: game.starPop?.start, rtl: game.isRTL)
                .toyStorePlace(l.pill)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: copy.stars(game.progress.stars)))

            Image(MinikPretty.Art.languageLogo)
                .resizable()
                .scaledToFit()
                .toyStorePlace(l.logo)
                .accessibilityHidden(true)

            Button { game.speakInstruction() } label: {
                ToyStoreSpeakerFace(diameter: l.speaker.width)
                    .contentShape(Circle())
            }
            .buttonStyle(LanguageSkyPressStyle())
            .toyStorePlace(l.speaker)
            .accessibilityLabel(Text(verbatim: copy.hearInstructions))

            Button { onClose() } label: {
                MinikArtworkImage(name: MinikVisualAsset.close)
                    .padding(3 * l.scale)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .toyStorePlace(l.close)
            .accessibilityLabel(Text(verbatim: copy.close))
        }
    }

    private func textLabel(_ text: ToyStoreStyledText, box: ToyStoreBox, width: CGFloat, offset: CGFloat) -> some View {
        ToyStoreTextLabel(text: text, width: width, height: box.height, offsetY: offset)
            .frame(width: max(0, width), height: max(0, box.height))
            .position(x: box.centerX, y: box.centerY)
            .allowsHitTesting(false)
    }

    private func toyLabel(_ toy: ToyStoreGame.ShelfToy, copy: ToyStoreCopy) -> String {
        let one = game.speech.orderPhrase(toy.toy, count: 1, forSpeech: false)
        return toy.inBasket ? copy.inBasket(one) : one
    }

    private func equationDescription(_ round: ToyStoreRound) -> String {
        if let paidWith = round.paidWith {
            return "\(paidWith) − \(round.price) = ?"
        }
        let values = game.equationValues
        return values.isEmpty ? "?" : values.map(String.init).joined(separator: " + ") + " = \(values.reduce(0, +))"
    }
}

/// The shop behind the views (StoreSceneView): the painter's drawing, Minik's jump and the sparkles.
private struct ToyStoreSceneView: View {
    @ObservedObject var game: ToyStoreGame
    let layout: ToyStoreLayout
    let round: ToyStoreRound
    let bottomInset: CGFloat

    var body: some View {
        let animating = !game.sparkles.isEmpty || game.jumpStart != nil
        let hebrew = game.locale == .hebrew
        // The register shows the price with ₪ in Hebrew (as in the reference), the number alone elsewhere.
        let price = String(round.price) + (hebrew ? " ₪" : "")
        let tag = String(round.price)
        let sparkles = game.sparkles
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !animating)) { timeline in
            let date = timeline.date
            let lift = game.minikLift(at: date)
            Canvas { context, _ in
                let minik = context.resolve(Image(MinikVisualAsset.success))
                ToyStorePainter.drawShop(
                    context, layout, minik: minik, price: price, tag: tag, minikLift: lift, extraBottom: bottomInset
                )
                for sparkle in sparkles {
                    let elapsed = date.timeIntervalSince(sparkle.start)
                    guard elapsed >= 0, elapsed <= ToyStoreGame.sparkleSeconds else { continue }
                    let t = CGFloat(elapsed / ToyStoreGame.sparkleSeconds)
                    let alpha = Int(255 * (1 - t))
                    ToyStorePainter.drawStar(
                        context, sparkle.x, sparkle.y - 10 * t, sparkle.radius * (0.6 + t),
                        fill: ToyStoreColors.argb(alpha, 255, 214, 64),
                        edge: ToyStoreColors.argb(alpha, 240, 168, 24)
                    )
                }
            }
        }
        .frame(width: layout.width, height: layout.height + bottomInset)
        .position(x: layout.width / 2, y: (layout.height + bottomInset) / 2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A toy on the shelf or in the basket (ToyView): drag it to the basket and back, or tap it.
private struct ToyStoreToyView: View {
    @ObservedObject var game: ToyStoreGame
    let toy: ToyStoreGame.ShelfToy
    let home: ToyStoreBox
    let label: String
    @GestureState private var pressing = false

    var body: some View {
        let placement = game.placement(of: toy.id)
        Canvas { context, size in
            let pad = 0.05 * min(size.width, size.height)
            ToyStorePainter.drawToy(context, toy.toy, in: CGRect(x: pad, y: pad, width: size.width - 2 * pad, height: size.height - 2 * pad), variant: toy.variant)
        }
        .contentShape(Rectangle())
        .modifier(ToyStoreWobble(progress: game.wobbles[.toy(toy.id)] ?? 0))
        .scaleEffect(placement.scale)
        .offset(placement.offset)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named(ToyStoreView.space))
                .updating($pressing) { _, state, _ in state = true }
                .onChanged { value in game.dragChanged(toy.id, translation: value.translation) }
                .onEnded { value in game.dragEnded(toy.id, translation: value.translation) }
        )
        .onChange(of: pressing) { _, isPressing in
            guard !isPressing else { return }
            // A touch that ends without onEnded was cancelled (Android ACTION_CANCEL).
            let id = toy.id
            Task { @MainActor in game.dragCancelled(id) }
        }
        .toyStorePlace(home)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { game.toggle(toy.id) }
    }
}

/// A coin flies from the row to its slot (240 ms, decelerating), growing or shrinking to the slot.
private struct ToyStoreFlyingCoin: View {
    let flight: ToyStoreGame.Flight
    @State private var landed = false

    var body: some View {
        let from = flight.from
        let to = flight.to
        Canvas { context, size in
            ToyStorePainter.drawCoin(context, CGRect(origin: .zero, size: size), value: String(flight.value))
        }
        .frame(width: from.width, height: from.height)
        .scaleEffect(landed && from.width > 0 ? to.width / from.width : 1)
        .position(x: landed ? to.centerX : from.centerX, y: landed ? to.centerY : from.centerY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(ToyStoreMotion.decelerate(ToyStoreGame.moveSeconds)) {
                landed = true
            }
        }
    }
}
