import SwiftUI
import UIKit

// Android ToyStoreFragment (6052005): the rounds, the two stages (counting, then paying or change),
// the drag and tap of the toys, the coins, the checks, the celebration, the progress and the speech.
// ToyStoreView draws what this model holds.

/// The four texts of the screen for one stage, styled at the layout's scale.
struct ToyStoreScreenTexts: Equatable {
    var title: ToyStoreStyledText
    var headline: ToyStoreStyledText
    var instruction: ToyStoreStyledText
    var label: ToyStoreStyledText
    /// The widths the texts are drawn at (Android's balanced line breaks), centred in their boxes.
    var titleWidth: CGFloat
    var headlineWidth: CGFloat
    var instructionWidth: CGFloat
    var labelWidth: CGFloat
    /// One-line title and counting instruction: moved so the letters' body is in the middle (UI rule 1).
    var titleOffset: CGFloat
    var instructionOffset: CGFloat
}

@MainActor
final class ToyStoreGame: ObservableObject {
    /// Android's MOVE_MS, NEXT_STAGE_MS and NEXT_ROUND_MS.
    static let moveSeconds: Double = 0.24
    static let nextStageSeconds: Double = 1.3
    static let nextRoundSeconds: Double = 3.2
    /// The longest waits for the praise to be said, if the voice never reports its end (Android a4bbf98).
    static let nextStageMaxWaitSeconds: Double = 4.5
    static let nextRoundMaxWaitSeconds: Double = 9
    /// Android ViewConfiguration's touch slop (8 dp): a smaller move is a tap.
    static let touchSlop: CGFloat = 8
    static let sparkleSeconds: Double = 0.7
    static let jumpSeconds: Double = 1.1

    struct ShelfToy: Identifiable, Hashable {
        let id: Int
        let toy: ToyStoreToy
        /// Which of its kind it is (the drawn doll's colours).
        let variant: Int
        var inBasket = false
    }

    struct Flight: Identifiable, Hashable {
        let id = UUID()
        let value: Int
        let from: ToyStoreBox
        let to: ToyStoreBox
    }

    struct Sparkle: Hashable {
        let x: CGFloat
        let y: CGFloat
        let radius: CGFloat
        let start: Date
    }

    enum WobbleTarget: Hashable {
        case orderLine(Int)
        case toy(Int)
        case equation
    }

    struct StarPop: Hashable {
        let index: Int
        let start: Date
    }

    struct Confetti: Hashable {
        let start: Date
        let seconds: Double
    }

    // The round and the screen.
    @Published private(set) var round: ToyStoreRound?
    @Published private(set) var stage: ToyStoreStage = .count
    @Published private(set) var layout: ToyStoreLayout?
    @Published private(set) var texts: ToyStoreScreenTexts?
    @Published private(set) var progress: ToyStoreProgress
    @Published private(set) var toys: [ShelfToy] = []
    /// The toys in the basket (indexes into `toys`), in the order they went in.
    @Published private(set) var basket: [Int] = []
    @Published private(set) var dragging: Int?
    @Published private(set) var dragTranslation: CGSize = .zero
    @Published private(set) var dragLifted = false
    @Published private(set) var paid: [Int] = []
    /// What the equation shows: the paid coins once each has landed in its slot.
    @Published private(set) var equationValues: [Int] = []
    @Published private(set) var flights: [Flight] = []
    @Published private(set) var wobbles: [WobbleTarget: Double] = [:]
    @Published private(set) var sparkles: [Sparkle] = []
    @Published private(set) var jumpStart: Date?
    @Published private(set) var pillStars = 0
    @Published private(set) var starPop: StarPop?
    @Published private(set) var confetti: Confetti?
    @Published private(set) var introShowing = false
    /// plus_game_level_up for the new level, while the level-up window is open.
    @Published private(set) var levelUpMessage: String?
    @Published private(set) var busy = false

    var onAnswer: (ToyStoreAnswer) -> Void = { _ in }

    private let progressStore: ToyStoreProgressStoring
    private var random: ToyStoreSeededRandom
    private let voice = ToyStoreVoice()
    private let sounds = LanguageFeedbackSoundPlayer()
    private let chime = ToyStoreChime()
    private let speaks: Bool
    private var mistakes = 0
    /// Learning Progress: the mistakes before paying, so a payment's first try is told apart (Android).
    private var mistakesBeforePay = 0
    /// A Learning Progress focused round (Android ToyStoreFragment.changeRounds): change rounds only
    /// (subtraction), at the level that gives change; the child's level and stars are neither changed nor saved.
    var changeRounds = false
    /// Android ToyStoreRules.CHANGE_LEVEL: the level whose rounds give change.
    static let changeLevel = 7
    private var lastKinds: [String] = []
    private var lastPrice: Int?
    /// Rounds started on `roundsLevel`: at a change level every third is a paying round (ToyStoreRules.playedLevel).
    private var roundsLevel = 0
    private var roundsAtLevel = 0
    private var moved = false
    private var dragStart: CGSize = .zero
    private var tasks: [Task<Void, Never>] = []
    private var started = false
    private var size: CGSize = .zero
    private var fontScale: CGFloat = 1
    private(set) var locale: InterfaceLocaleID = .english
    private(set) var speech = ToyStoreSpeech(screen: .english, spoken: .english)
    /// Android GameVoice.learnsHebrew: what the store says is in the learned language (f885564), or its
    /// explanations in the screen's language for a Hebrew learner on another screen (ToyStoreSpeech, 1.25.8).
    private var learnsHebrew = false
    /// The parents' encouragement messages (Android selectedUserShouldPlayGesture): off, no praise (a4bbf98).
    private(set) var encouragementEnabled = true
    /// Android InstructionMemory: per stage, the task ("level 3|he") whose whole instruction was said.
    /// Counting and paying take turns, so each stage has its own channel.
    private var instructionsSaid: [ToyStoreStage: String] = [:]
    /// The wait for the praise before the next stage or round (Android AfterSpeech); a new number cancels it.
    private var speechWait = 0

    /// `seed` makes the rounds again (the QA screens); `speaks` false keeps the QA screens quiet.
    init(progressStore: ToyStoreProgressStoring = ToyStoreProgressRepository(), seed: UInt64? = nil, speaks: Bool = true, playsIntro: Bool = true) {
        self.progressStore = progressStore
        self.random = ToyStoreSeededRandom(seed: seed ?? UInt64.random(in: 1...UInt64.max))
        self.speaks = speaks
        self.progress = ToyStoreRules.parseProgress(progressStore.load())
        // The intro plays once each time the game opens; the first order waits behind it.
        self.introShowing = playsIntro
    }

    var copy: ToyStoreCopy { ToyStoreCopy(locale: locale) }
    var isRTL: Bool { locale.layoutDirection == .rightToLeft }

    // MARK: The screen

    /// The play area's size (inside the safe area), the device's text size, the screen's language, the
    /// learned language (`learnsHebrew`: what the store says) and the parents' encouragement switch.
    func update(size: CGSize, fontScale: CGFloat, locale: InterfaceLocaleID, learnsHebrew: Bool = false, encouragement: Bool = true) {
        encouragementEnabled = encouragement
        let localeChanged = locale != self.locale || learnsHebrew != self.learnsHebrew
        guard size != self.size || fontScale != self.fontScale || localeChanged || !started else { return }
        self.size = size
        self.fontScale = fontScale
        if localeChanged || !started {
            self.locale = locale
            self.learnsHebrew = learnsHebrew
            speech = ToyStoreSpeech(screen: locale, learnsHebrew: learnsHebrew)
        }
        guard size.width > 0, size.height > 0 else { return }
        if !started {
            started = true
            startRound()
        } else {
            applyLayout()
        }
    }

    /// Android onDestroyView: timers, speech and sounds stop.
    func stop() {
        speechWait += 1
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        voice.stop()
        sounds.stop()
        chime.stop()
    }

    private func after(_ seconds: Double, _ action: @escaping @MainActor (ToyStoreGame) -> Void) {
        let task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
        tasks.append(task)
        tasks.removeAll { $0.isCancelled }
    }

    // MARK: Rounds

    func startRound() {
        // A focused round (Learning Progress: subtraction) gives change only; the levels 7 and 8 mix in paying rounds.
        let played: Int
        if changeRounds {
            played = Self.changeLevel
        } else {
            if progress.level != roundsLevel {
                roundsLevel = progress.level
                roundsAtLevel = 0
            }
            played = ToyStoreRules.playedLevel(progress.level, roundsAtLevel: roundsAtLevel)
            roundsAtLevel += 1
        }
        let next = ToyStoreRules.pickRound(
            level: played, random: &random, avoid: lastKinds, lastPrice: lastPrice
        )
        round = next
        lastKinds = next.order.map { $0.toy.id }
        lastPrice = next.price
        mistakes = 0
        busy = false
        dragging = nil
        dragLifted = false
        basket = []
        paid = []
        equationValues = []
        flights = []
        wobbles = [:]
        var shelfToys: [ShelfToy] = []
        for kind in next.shelf {
            for k in 0..<kind.count {
                shelfToys.append(ShelfToy(id: shelfToys.count, toy: kind.toy, variant: k))
            }
        }
        toys = shelfToys
        pillStars = progress.stars
        starPop = nil
        showStage(.count)
        if !introShowing {
            after(0.4) { $0.speakTaskInstruction() }
        }
    }

    private func showStage(_ next: ToyStoreStage) {
        stage = next
        applyLayout()
    }

    /// The texts of the stage, at `scale`.
    private func styledTexts(scale: CGFloat) -> (title: ToyStoreStyledText, headline: ToyStoreStyledText, instruction: ToyStoreStyledText, label: ToyStoreStyledText) {
        let copy = self.copy
        let rtl = isRTL
        func styled(_ string: String, _ kind: ToyStoreText, chips: [String] = []) -> ToyStoreStyledText {
            ToyStoreTextStyle.styled(string, as: kind, scale: scale, fontScale: fontScale, rtl: rtl, chips: chips)
        }
        let title = styled(copy.title, .title)
        guard let round else {
            return (title, styled(copy.help, .headline), styled(copy.place, .instruction), styled(copy.youSelected, .label))
        }
        switch stage {
        case .count:
            return (title, styled(copy.help, .headline), styled(copy.place, .instruction), styled(copy.youSelected, .label))
        case .pay:
            let price = String(round.price)
            return (title, styled(copy.costs(price), .headline, chips: [price]), styled(copy.tapCoins, .instruction), styled(copy.youSelected, .label))
        case .change:
            let paidWith = String(round.paidWith ?? 0)
            let price = String(round.price)
            return (
                title,
                styled(copy.paidWith(paidWith, price), .headline, chips: [paidWith, price]),
                styled(copy.tapChange, .instruction),
                styled(copy.changeLabel, .label)
            )
        }
    }

    /// Android applyLayout: StoreGeometry for the current size, stage and round, measuring the real texts.
    private func applyLayout() {
        guard let round, size.width > 0, size.height > 0 else { return }
        var cache: [CGFloat: (title: ToyStoreStyledText, headline: ToyStoreStyledText, instruction: ToyStoreStyledText, label: ToyStoreStyledText)] = [:]
        func stylesAt(_ scale: CGFloat) -> (title: ToyStoreStyledText, headline: ToyStoreStyledText, instruction: ToyStoreStyledText, label: ToyStoreStyledText) {
            if let cached = cache[scale] { return cached }
            let made = styledTexts(scale: scale)
            cache[scale] = made
            return made
        }
        let l = ToyStoreGeometry.layout(
            width: size.width,
            height: size.height,
            stage: stage,
            rtl: isRTL,
            shelf: round.shelf.map { $0.count },
            orderLines: round.order.count,
            slots: round.slots,
            widths: round.shelf.map { $0.toy.width },
            coins: round.coins.count
        ) { kind, width, scale in
            let all = stylesAt(scale)
            switch kind {
            case .title: return ToyStoreTextMeasure.height(all.title, width: width)
            case .headline: return ToyStoreTextMeasure.height(all.headline, width: width)
            case .instruction: return ToyStoreTextMeasure.height(all.instruction, width: width)
            case .label: return ToyStoreTextMeasure.height(all.label, width: width)
            }
        }
        let chosen = stylesAt(l.scale)
        let labelWidth = l.label?.width ?? l.instruction.width
        let titleWidth = ToyStoreTextMeasure.balancedWidth(chosen.title, width: l.title.width)
        let instructionWidth = ToyStoreTextMeasure.balancedWidth(chosen.instruction, width: l.instruction.width)
        texts = ToyStoreScreenTexts(
            title: chosen.title,
            headline: chosen.headline,
            instruction: chosen.instruction,
            label: chosen.label,
            titleWidth: titleWidth,
            headlineWidth: ToyStoreTextMeasure.balancedWidth(chosen.headline, width: l.headline.width),
            instructionWidth: instructionWidth,
            labelWidth: labelWidth,
            titleOffset: ToyStoreTextMeasure.bodyOffset(chosen.title, width: titleWidth, height: l.title.height),
            instructionOffset: l.instructionPill == nil
                ? 0
                : ToyStoreTextMeasure.bodyOffset(chosen.instruction, width: instructionWidth, height: l.instruction.height)
        )
        layout = l
    }

    // MARK: Counting: toys to the basket and back

    /// Where toy `index` is drawn: moved from its shelf place by `offset` and scaled by `scale`.
    func placement(of index: Int) -> (offset: CGSize, scale: CGFloat) {
        if dragging == index {
            return (dragTranslation, dragLifted ? 1.12 : restingPlacement(of: index).scale)
        }
        return restingPlacement(of: index)
    }

    private func restingPlacement(of index: Int) -> (offset: CGSize, scale: CGFloat) {
        guard let l = layout, index >= 0, index < l.toys.count, index < toys.count, toys[index].inBasket,
              let position = basket.firstIndex(of: index) else { return (.zero, 1) }
        let items = l.basketItems(basket.map { toys[$0].toy.width })
        guard position < items.count else { return (.zero, 1) }
        let home = l.toys[index]
        let target = items[position]
        return (
            CGSize(width: target.centerX - home.centerX, height: target.centerY - home.centerY),
            home.height > 0 ? target.height / home.height : 1
        )
    }

    /// A finger on toy `index` moved by `translation` (in points) since it went down.
    func dragChanged(_ index: Int, translation: CGSize) {
        if dragging == nil {
            guard !busy, stage == .count, !introShowing, index < toys.count else { return }
            dragStart = restingPlacement(of: index).offset
            dragTranslation = dragStart
            moved = false
            dragLifted = false
            dragging = index
        }
        guard dragging == index else { return }
        if !moved, hypot(translation.width, translation.height) < Self.touchSlop { return }
        if !moved {
            moved = true
            withAnimation(.easeInOut(duration: 0.09)) { dragLifted = true }
        }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            dragTranslation = CGSize(width: dragStart.width + translation.width, height: dragStart.height + translation.height)
        }
    }

    /// The finger left toy `index`: a tap puts it in or takes it out; a drop over the basket puts it in.
    func dragEnded(_ index: Int, translation: CGSize) {
        guard dragging == index else { return }
        if moved {
            dragTranslation = CGSize(width: dragStart.width + translation.width, height: dragStart.height + translation.height)
        }
        let wasMoved = moved
        let over = overBasket(index)
        withAnimation(ToyStoreMotion.decelerate(Self.moveSeconds)) {
            dragging = nil
            dragLifted = false
            // A Done tapped with another finger made the game busy: the toy only goes back (Android left it in the air).
            guard !busy, stage == .count else { return }
            let inBasket = toys[index].inBasket
            if !wasMoved {
                if inBasket { takeOut(index) } else { putIn(index) }
            } else if over, !inBasket {
                putIn(index)
            } else if !over, inBasket {
                takeOut(index)
            }
        }
    }

    /// The touch was taken away (Android ACTION_CANCEL): the toy goes back to its place.
    func dragCancelled(_ index: Int) {
        guard dragging == index else { return }
        withAnimation(ToyStoreMotion.decelerate(Self.moveSeconds)) {
            dragging = nil
            dragLifted = false
        }
    }

    /// VoiceOver's activate on a toy: as a tap, it goes in or out.
    func toggle(_ index: Int) {
        guard !busy, stage == .count, !introShowing, dragging == nil, index < toys.count else { return }
        withAnimation(ToyStoreMotion.decelerate(Self.moveSeconds)) {
            if toys[index].inBasket { takeOut(index) } else { putIn(index) }
        }
    }

    /// True when the dragged toy's middle is over the basket (generously).
    private func overBasket(_ index: Int) -> Bool {
        guard let l = layout, let basketBox = l.basket, index < l.toys.count else { return false }
        let home = l.toys[index]
        let x = home.centerX + dragTranslation.width
        let y = home.centerY + dragTranslation.height
        let area = l.basketArea ?? basketBox
        return x >= basketBox.left - 0.15 * basketBox.width && x <= basketBox.right + 0.15 * basketBox.width
            && y >= area.top - 0.3 * basketBox.height && y <= basketBox.bottom + 0.2 * basketBox.height
    }

    private func putIn(_ index: Int) {
        toys[index].inBasket = true
        basket.removeAll { $0 == index }
        basket.append(index)
        // Count aloud: how many of this toy are in the basket now (taught: in the learned language).
        let id = toys[index].toy.id
        speakTaught(basket.filter { toys[$0].toy.id == id }.count)
    }

    private func takeOut(_ index: Int) {
        toys[index].inBasket = false
        basket.removeAll { $0 == index }
    }

    /// Done.
    func checkCount() {
        guard let round, !busy, stage == .count else { return }
        if let dragging { dragCancelled(dragging) }
        let check = ToyStoreRules.checkBasket(round, basket: basket.map { toys[$0].toy.id })
        // Learning Progress (Android ToyStoreFragment.checkCount).
        LearningRecorder.record(LearningAnswers.storeCountAnswer(
            right: check.isRight, firstTry: mistakes == 0, level: round.level,
            hebrew: LearningRecorder.learnsHebrew, englishOnly: LearningRecorder.englishOnly
        ))
        if check.isRight {
            busy = true
            onAnswer(.correct)
            sounds.play(.correct)
            if let b = layout?.basket {
                sparkle(x: b.centerX, y: b.top, radius: 0.45 * b.width)
            }
            // "You counted right!" is praise: not said with the encouragement messages off. Paying
            // begins when it was said, not sooner than before (a4bbf98).
            afterSpeaking(
                [InterfaceSpeechSentence(text: speech.rightCount(encouragement: encouragementEnabled))],
                minSeconds: Self.nextStageSeconds,
                maxSeconds: Self.nextStageMaxWaitSeconds
            ) { $0.enterPay() }
            return
        }
        mistakes += 1
        onAnswer(.incorrect)
        // Gently: the lines that are off wobble, toys that were not ordered wobble, the basket stays as it is.
        for line in check.wrongLines {
            wobble(.orderLine(line))
        }
        for index in basket where check.strangers.contains(toys[index].toy.id) {
            wobble(.toy(index))
        }
        speak(speech.wrongCount(round, check: check))
    }

    // MARK: Paying

    private func enterPay() {
        busy = false
        mistakesBeforePay = mistakes
        paid = []
        equationValues = []
        showStage(round?.isChange == true ? .change : .pay)
        speakTaskInstruction()
    }

    /// A coin of the row was tapped.
    func addCoin(_ value: Int) {
        guard let round, !busy, stage != .count else { return }
        speakTaught(value)
        if paid.count >= round.slots {
            if round.slots > 1 {
                wobble(.equation)
                return
            }
            // One slot (change): the new coin takes the old one's place.
            paid = []
            equationValues = []
        }
        let slot = paid.count
        paid.append(value)
        guard let l = layout, slot < l.slots.count, let coinIndex = round.coins.firstIndex(of: value), coinIndex < l.coins.count else {
            equationValues = paid
            return
        }
        // A coin flies from the row to its slot.
        let flight = Flight(value: value, from: l.coins[coinIndex], to: l.slots[slot])
        flights.append(flight)
        let values = paid
        after(Self.moveSeconds) { game in
            game.flights.removeAll { $0.id == flight.id }
            if Array(game.paid.prefix(values.count)) == values {
                game.equationValues = game.paid
            }
        }
    }

    /// A coin in a slot was tapped: it goes back. `point` is in the equation panel's own points.
    func tapEquation(at point: CGPoint) {
        guard let l = layout, let panel = l.equation else { return }
        for i in equationValues.indices where i < l.slots.count {
            let box = l.slots[i].offsetBy(-panel.left, -panel.top).outset(6, 6)
            if point.x >= box.left, point.x <= box.right, point.y >= box.top, point.y <= box.bottom {
                removeCoin(i)
                return
            }
        }
    }

    func removeCoin(_ index: Int) {
        guard !busy, stage != .count, paid.indices.contains(index) else { return }
        paid.remove(at: index)
        equationValues = paid
    }

    /// Pay (or Done in a change round).
    func checkPayment() {
        guard let round, !busy, stage != .count else { return }
        if paid.isEmpty {
            speakInstruction()
            return
        }
        equationValues = paid
        // Learning Progress (Android ToyStoreFragment.checkPayment): paying is addition, change is subtraction.
        LearningRecorder.record(LearningAnswers.storePayAnswer(
            isChange: round.isChange, target: round.target, paid: paid.reduce(0, +),
            firstTry: mistakes == mistakesBeforePay, level: round.level,
            hebrew: LearningRecorder.learnsHebrew, englishOnly: LearningRecorder.englishOnly
        ))
        if ToyStoreRules.isRight(round, coins: paid) {
            busy = true
            onAnswer(.correct)
            celebrate()
            return
        }
        mistakes += 1
        onAnswer(.incorrect)
        wobble(.equation)
        speak([speech.spokenWrongPayment(round, given: paid.reduce(0, +))])
    }

    private func celebrate() {
        // A focused round keeps the child's level and stars as they were (nothing is saved).
        let result = changeRounds
            ? ToyStoreProgress.Result(progress: progress, change: .none, earnedStar: false)
            : ToyStoreRules.afterRound(progress, mistakes: mistakes)
        progress = result.progress
        if !changeRounds { progressStore.save(progress.serialize()) }
        if result.earnedStar {
            let shown = progress.stars == 0 ? ToyStoreRules.starsToLevelUp : progress.stars
            setPillStars(shown, animateNew: true)
        }
        chime.play()
        after(0.35) { $0.sounds.play(.correct) }
        startConfetti(seconds: 2)
        jumpStart = Date()
        after(Self.jumpSeconds) { $0.jumpStart = nil }
        if let gift = layout?.gift {
            sparkle(x: gift.centerX, y: gift.centerY, radius: 0.6 * gift.width)
        }
        // A change round says the subtraction it was (without the praise when the encouragement
        // messages are off); the next round begins when it was said, so the next order is not cut
        // into, and not sooner than before (a4bbf98).
        let said = round.map { speech.celebration($0, encouragement: encouragementEnabled) } ?? ""
        afterSpeaking(
            [InterfaceSpeechSentence(text: said)],
            minSeconds: Self.nextRoundSeconds,
            maxSeconds: Self.nextRoundMaxWaitSeconds
        ) { game in
            game.startRound()
            if result.change == .up {
                game.sounds.play(.streak)
                game.startConfetti(seconds: 2.5)
                game.levelUpMessage = game.copy.levelUp(game.progress.level)
            }
        }
    }

    /// Android afterSpeaking / AfterSpeech: says `sentences` (nothing when blank), then runs `then` once
    /// they were said, not before `minSeconds` and at most after `maxSeconds` (a voice that never
    /// reports its end). A later wait, or closing the game, cancels this one.
    private func afterSpeaking(
        _ sentences: [InterfaceSpeechSentence],
        minSeconds: Double,
        maxSeconds: Double,
        then: @escaping @MainActor (ToyStoreGame) -> Void
    ) {
        speechWait += 1
        let wait = speechWait
        let start = Date()
        let go: @MainActor (ToyStoreGame) -> Void = { game in
            guard game.speechWait == wait else { return }
            game.speechWait += 1
            then(game)
        }
        let said = sentences.filter { !$0.text.isEmpty }
        after(said.isEmpty ? minSeconds : max(minSeconds, maxSeconds), go)
        guard !said.isEmpty else { return }
        speak(said) { [weak self] in
            guard let self, self.speechWait == wait else { return }
            let left = minSeconds - Date().timeIntervalSince(start)
            if left > 0 {
                self.after(left, go)
            } else {
                go(self)
            }
        }
    }

    func closeLevelUp() {
        levelUpMessage = nil
    }

    // MARK: The intro

    func finishIntro() {
        guard introShowing else { return }
        withAnimation(.linear(duration: 0.22)) {
            introShowing = false
        }
        after(0.3) { $0.speakTaskInstruction() }
    }

    // MARK: Effects

    private func wobble(_ target: WobbleTarget) {
        withAnimation(.linear(duration: ToyStoreWobble.duration)) {
            wobbles[target, default: 0] += 1
        }
    }

    private func sparkle(x: CGFloat, y: CGFloat, radius: CGFloat) {
        let now = Date()
        for i in 0..<7 {
            let a = 2 * Double.pi * Double(i) / 7
            sparkles.append(Sparkle(
                x: x + radius * CGFloat(cos(a)),
                y: y + radius * CGFloat(sin(a)),
                radius: radius * 0.22,
                start: now.addingTimeInterval(Double(i) * 0.03)
            ))
        }
        after(Self.sparkleSeconds + 0.25) { game in
            let cutoff = Date().addingTimeInterval(-Self.sparkleSeconds)
            game.sparkles.removeAll { $0.start < cutoff }
        }
    }

    private func setPillStars(_ count: Int, animateNew: Bool) {
        let old = pillStars
        pillStars = min(max(count, 0), ToyStoreRules.starsToLevelUp)
        if animateNew, pillStars > old {
            let pop = StarPop(index: pillStars - 1, start: Date())
            starPop = pop
            after(ToyStoreStarPill.popDuration + 0.05) { game in
                if game.starPop == pop { game.starPop = nil }
            }
        } else {
            starPop = nil
        }
    }

    private func startConfetti(seconds: Double) {
        let burst = Confetti(start: Date(), seconds: seconds)
        confetti = burst
        after(ToyStoreConfettiView.lifetime(seconds: seconds)) { game in
            if game.confetti == burst { game.confetti = nil }
        }
    }

    /// Minik's jump at `date`: how far up the picture is, in points.
    func minikLift(at date: Date) -> CGFloat {
        guard let jumpStart, let l = layout else { return 0 }
        let t = min(1, max(0, date.timeIntervalSince(jumpStart) / Self.jumpSeconds))
        return CGFloat(abs(sin(t * 3 * Double.pi))) * 0.14 * l.minik.height * CGFloat(1 - t * 0.5)
    }

    // MARK: Speech

    /// The speaker button, or Pay with no coin: the whole instruction.
    func speakInstruction() {
        guard let round, !introShowing else { return }
        speak(speech.spokenInstruction(for: round, stage: stage, full: true))
    }

    /// A stage begins (Android speakTaskInstruction, a4bbf98): the whole instruction the first time on
    /// this level in this spoken language, then only the order or the price.
    func speakTaskInstruction() {
        guard let round, !introShowing else { return }
        let task = "level \(progress.level)|\(speech.spoken.rawValue)"
        let full = instructionsSaid[stage] != task
        instructionsSaid[stage] = task
        speak(speech.spokenInstruction(for: round, stage: stage, full: full))
    }

    func speakOrderLine(_ index: Int) {
        guard let round, index < round.order.count else { return }
        let line = round.order[index]
        speak(speech.orderPhrase(line.toy, count: line.count, forSpeech: true))
    }

    private func speak(_ text: String) {
        speak([InterfaceSpeechSentence(text: text)])
    }

    /// A number the child is taught (a toy counted into the basket, a tapped coin), in the learned
    /// language's voice even when the explanations follow the screen (Android 1.25.8).
    private func speakTaught(_ n: Int) {
        speak([InterfaceSpeechSentence(text: speech.taughtNumberWord(n))], in: speech.taught)
    }

    /// Sentences said one after another (ToyStoreSpeech.spokenInstruction), in the explanations' voice
    /// (`speech.spoken`) or `language`'s; `onSaid` runs when the last one was said or cut off (at once
    /// when nothing is said).
    private func speak(
        _ sentences: [InterfaceSpeechSentence],
        in language: InterfaceLocaleID? = nil,
        onSaid: (@MainActor () -> Void)? = nil
    ) {
        let spoken = language ?? speech.spoken
        let said = sentences
            .filter { !$0.text.isEmpty }
            .map { InterfaceSpeechSentence(text: spoken.spokenText(for: $0.text), clipKeys: $0.clipKeys) }
        guard speaks, !said.isEmpty else {
            onSaid?()
            return
        }
        voice.speak(said, interfaceLocale: spoken, onSaid: onSaid)
    }

    // MARK: QA screens (ToyStoreQAScene)

    /// Puts the round's ordered toys in the basket (one too few of the first kind when `short`).
    func qaFillBasket(short: Bool) {
        guard let round else { return }
        for (lineIndex, line) in round.order.enumerated() {
            let wanted = short && lineIndex == 0 ? max(0, line.count - 1) : line.count
            let indexes = toys.filter { $0.toy.id == line.toy.id }.prefix(wanted).map(\.id)
            for index in indexes {
                toys[index].inBasket = true
                basket.append(index)
            }
        }
    }

    /// The paying stage (or change) at once, with `coins` already in their slots.
    func qaEnterPay(coins: [Int]) {
        busy = false
        showStage(round?.isChange == true ? .change : .pay)
        paid = coins
        equationValues = coins
    }

    /// The celebration of a right payment.
    func qaCelebrate() {
        guard let round else { return }
        var coins: [Int] = []
        var left = round.target
        while left > 0, let coin = round.coins.last(where: { $0 <= left }) {
            coins.append(coin)
            left -= coin
        }
        qaEnterPay(coins: coins)
        busy = true
        celebrate()
    }

    func qaShowLevelUp(level: Int) {
        levelUpMessage = copy.levelUp(level)
        startConfetti(seconds: 2.5)
    }
}
