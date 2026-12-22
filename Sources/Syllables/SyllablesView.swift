import SwiftUI
import UIKit

/// Clap the Syllables ("חלוקה להברות"), a Minik Plus game: a picture and its word; the child answers how many claps
/// (syllables) the word has. Android SyllablesFragment (2f22350 and the fixes up to f322517).
///
/// The hub shows it full screen. `language` is the learned language (Hebrew words when it is Hebrew, English words
/// otherwise; English Only passes English). `onAttempt` reports every answer (points, streak, Progress & Statistics:
/// SyllablesProgressReporting); `onExit` closes the game. The level is kept per child and per learning language
/// (SyllablesStoredKeys).
struct SyllablesView: View {
    @StateObject private var game: SyllablesGame
    private let onExit: () -> Void

    init(
        language: LanguageIdentifier,
        store: SyllablesStore? = nil,
        onAttempt: @escaping (SyllablesAttempt) -> Void = { _ in },
        onExit: @escaping () -> Void
    ) {
        let learning = SyllablesLanguage(learnedLanguage: language)
        _game = StateObject(wrappedValue: SyllablesGame(
            language: learning,
            store: store ?? SyllablesUserDefaultsStore(language: learning),
            onAttempt: onAttempt
        ))
        self.onExit = onExit
    }

    var body: some View {
        SyllablesScreen(game: game, onExit: onExit)
    }
}

/// The screen of a game: the sky, the top bar, the panel with the title and the instruction, the picture card with
/// Minik, the word, the answers and the star pill, then the confetti and the level-up message over them. Every place
/// comes from SyllablesGeometry for the screen's size.
struct SyllablesScreen: View {
    @ObservedObject private var game: SyllablesGame
    private let onExit: () -> Void
    /// Called once, when the first word is on the screen (the QA screens set their state then).
    private let onReady: (() -> Void)?

    @Environment(\.interfaceLocaleID) private var interfaceLocaleID
    // Android sets the texts in sp, which follow the system text size; here they follow Dynamic Type, up to 1.3
    // times (SyllablesGeometryTests checks the layout at 1.3).
    @ScaledMetric(relativeTo: .body) private var textPercent: CGFloat = 100
    @State private var isReady = false
    @State private var isClosing = false

    init(game: SyllablesGame, onExit: @escaping () -> Void, onReady: (() -> Void)? = nil) {
        _game = ObservedObject(wrappedValue: game)
        self.onExit = onExit
        self.onReady = onReady
    }

    private var textScale: CGFloat {
        min(max(textPercent / 100, 0.85), 1.3)
    }

    private var title: String {
        interfaceLocaleID.text("plusMenu.title.syllables")
    }

    private var instruction: String {
        interfaceLocaleID.text(SyllablesCopy.instructionKey(guided: game.showsGuidedInstruction))
    }

    var body: some View {
        ZStack {
            MinikSkyBackground()
            GeometryReader { geometry in
                if let word = game.word, geometry.size.width > 1, geometry.size.height > 1 {
                    let layout = makeLayout(size: geometry.size)
                    board(layout: layout, word: word)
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
            if let confetti = game.confetti {
                ToyStoreConfettiView(startedAt: confetti.start, seconds: confetti.seconds)
                    .id(confetti.start)
                    .ignoresSafeArea()
                    .zIndex(1)
            }
            if let celebration = game.celebration {
                ToyStoreLevelUpView(message: message(for: celebration)) {
                    game.closeCelebration()
                }
                .zIndex(2)
            }
        }
        .onAppear {
            game.interfaceLocale = interfaceLocaleID
            game.startIfNeeded()
        }
        .onDisappear {
            game.stop()
        }
        .onChange(of: interfaceLocaleID) { _, newLocale in
            game.interfaceLocale = newLocale
        }
    }

    private func message(for celebration: SyllablesCelebration) -> String {
        switch celebration {
        case .levelUp(let level):
            return interfaceLocaleID.text("Awesome! You're moving up to level \(level)!")
        case .finished:
            return interfaceLocaleID.text("syllables.finished")
        }
    }

    // MARK: - Layout

    private func makeLayout(size: CGSize) -> SyllablesLayout {
        let title = self.title
        let instruction = self.instruction
        let scale = textScale
        return SyllablesGeometry.layout(
            width: size.width,
            height: size.height,
            answers: max(game.answerStates.count, 1),
            rtl: interfaceLocaleID.layoutDirection == .rightToLeft
        ) { innerWidth, s in
            LetterBridgeText.blockHeight(title: title, instruction: instruction, width: innerWidth, scale: s, textScale: scale)
        }
    }

    // MARK: - The board

    private func board(layout: SyllablesLayout, word: SyllablesWord) -> some View {
        TimelineView(.animation(minimumInterval: nil, paused: !game.isAnimating)) { timeline in
            boardContent(layout: layout, word: word, date: timeline.date)
        }
        .frame(width: layout.width, height: layout.height)
        // Every place comes from the layout, which already puts the logo, Minik and the close button on the
        // interface language's sides (Android places every view from SyllableGeometry, left to right).
        .environment(\.layoutDirection, .leftToRight)
    }

    private func boardContent(layout: SyllablesLayout, word: SyllablesWord, date: Date) -> some View {
        let panelRadius: CGFloat = min(layout.width, layout.height) >= 600 ? 36 : 28
        return ZStack(alignment: .topLeading) {
            LetterBridgeGlass(cornerRadius: panelRadius)
                .frame(width: layout.panel.width, height: layout.panel.height)
                .position(x: layout.panel.centerX, y: layout.panel.centerY)

            textBlock(layout: layout)

            pictureCard(word: word, box: layout.card, date: date)
                .id(game.wordNumber)

            LetterBridgeGlass(cornerRadius: panelRadius)
                .frame(width: layout.wordPanel.width, height: layout.wordPanel.height)
                .position(x: layout.wordPanel.centerX, y: layout.wordPanel.centerY)

            wordView(word: word, box: layout.word, date: date)

            burst(box: layout.burst, date: date)

            minik(box: layout.minik, date: date)

            MinikLanguageLogo()
                .frame(width: layout.logo.width, height: layout.logo.height)
                .position(x: layout.logo.centerX, y: layout.logo.centerY)

            Button {
                game.tapSpeaker()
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

            ForEach(Array(layout.answers.enumerated()), id: \.offset) { index, box in
                answerButton(index: index, box: box, date: date)
            }

            starPill(layout: layout, date: date)
        }
        .frame(width: layout.width, height: layout.height, alignment: .topLeading)
    }

    private func textBlock(layout: SyllablesLayout) -> some View {
        let titleSize = layout.titleTextSize * textScale
        let instructionSize = layout.instructionTextSize * textScale
        let title = self.title
        let instruction = self.instruction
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

    /// The picture card (Letter Bridge's PictureCardView); tapping it says the word.
    private func pictureCard(word: SyllablesWord, box: LetterBridgeBox, date: Date) -> some View {
        let picture = word.picture
        return Canvas { context, size in
            LetterBridgePieces.drawPictureCard(context, size: size, picture: context.resolve(Image(picture)))
        }
        .frame(width: box.width, height: box.height)
        .scaleEffect(game.cardScale.value(at: date))
        .opacity(Double(min(max(game.cardOpacity.value(at: date), 0), 1)))
        .contentShape(Rectangle())
        .onTapGesture {
            game.tapWord()
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: word.text))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            game.tapWord()
        }
        .position(x: box.centerX, y: box.centerY)
    }

    /// The word in its parts (SyllableWordView); tapping it says the word.
    private func wordView(word: SyllablesWord, box: LetterBridgeBox, date: Date) -> some View {
        let parts = word.parts
        let rtl = word.language == .hebrew
        let split = game.split.value(at: date)
        let lit = game.lit
        return Canvas { context, size in
            SyllablesPieces.drawWord(context, size: size, parts: parts, rtl: rtl, split: split, lit: lit)
        }
        .frame(width: box.width, height: box.height)
        .contentShape(Rectangle())
        .onTapGesture {
            game.tapWord()
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: word.text))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            game.tapWord()
        }
        .position(x: box.centerX, y: box.centerY)
    }

    private func burst(box: LetterBridgeBox, date: Date) -> some View {
        let t = game.burst.value(at: date)
        return Canvas { context, size in
            SyllablesPieces.drawBurst(context, size: size, t: t)
        }
        .frame(width: box.width, height: box.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .position(x: box.centerX, y: box.centerY)
    }

    /// Minik beside the card; he hops at each clap.
    private func minik(box: LetterBridgeBox, date: Date) -> some View {
        Canvas { context, size in
            LetterBridgePainter.drawMinik(context, in: CGRect(origin: .zero, size: size))
        }
        .frame(width: box.width, height: box.height)
        .scaleEffect(game.minikScale.value(at: date))
        .offset(y: game.minikLift.value(at: date) * box.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .position(x: box.centerX, y: box.centerY)
    }

    private func answerButton(index: Int, box: LetterBridgeBox, date: Date) -> some View {
        let count = index + 1
        let state = game.answerStates.indices.contains(index) ? game.answerStates[index] : .normal
        let scale = game.answerScales.indices.contains(index) ? game.answerScales[index].value(at: date) : 1
        let rotation = game.answerRotations.indices.contains(index) ? game.answerRotations[index].value(at: date) : 0
        return Button {
            game.answer(count)
        } label: {
            Canvas { context, size in
                SyllablesPieces.drawAnswer(context, size: size, count: count, state: state)
            }
            .frame(width: box.width, height: box.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .scaleEffect(scale)
        .rotationEffect(.degrees(Double(rotation)))
        .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("syllables.answer \(count)")))
        .position(x: box.centerX, y: box.centerY)
    }

    private func starPill(layout: SyllablesLayout, date: Date) -> some View {
        let stars = game.pillStars
        let pop = game.pillPop
        let popScale = pop?.scale.value(at: date) ?? 1
        return Canvas { context, size in
            SyllablesPieces.drawStarPill(
                context, size: size, stars: stars, count: SyllablesRules.rightPerLevel,
                popIndex: pop?.index ?? -1, pop: popScale,
                rtl: interfaceLocaleID.layoutDirection == .rightToLeft
            )
        }
        .frame(width: layout.pill.width, height: layout.pill.height)
        .accessibilityElement()
        // Android said "of 3" (letter_bridge_stars) though this pill has 6.
        .accessibilityLabel(Text(verbatim: interfaceLocaleID.text("syllables.stars \(stars)")))
        .position(x: layout.pill.centerX, y: layout.pill.centerY)
    }

    private func close() {
        guard !isClosing else { return }
        isClosing = true
        game.stop()
        onExit()
    }
}
