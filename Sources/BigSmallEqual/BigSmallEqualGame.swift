import SwiftUI
import UIKit

// Android BigSmallEqualFragment (81a1d4d, 60a0d89, at f322517): the exercises, the drag and tap of the signs,
// the right and wrong answers, the levels, the end video, the level-up window, the progress and the speech.
// BigSmallEqualView draws what this model holds.

/// The screen's two texts, styled at the layout's scale (Toy Store's text style: the same fonts and colours).
struct BigSmallEqualScreenTexts: Equatable {
    var title: ToyStoreStyledText
    var instruction: ToyStoreStyledText
    /// The widths the texts are drawn at (Android's balanced line breaks), centred in their boxes.
    var titleWidth: CGFloat
    var instructionWidth: CGFloat
    /// One-line texts moved so the letters' body is in the middle of the sign and the pill (UI rule 1).
    var titleOffset: CGFloat
    var instructionOffset: CGFloat
}

/// Where the things or the numbers of an exercise go in the squares.
struct BigSmallEqualContent: Equatable {
    var leftThings: [BigSmallEqualBox] = []
    var rightThings: [BigSmallEqualBox] = []
    var inkHeight: CGFloat = 0
}

@MainActor
final class BigSmallEqualGame: ObservableObject {
    /// Android's SNAP_MS, RETURN_MS, NEXT_MS and VIDEO_DELAY_MS.
    static let snapSeconds: Double = 0.22
    static let returnSeconds: Double = 0.26
    static let nextSeconds: Double = 1.3
    static let videoDelaySeconds: Double = 0.7
    /// The lift of a dragged sign (scale 1.08 in 90 ms) and the wobble of a wrong one (360 ms).
    static let liftSeconds: Double = 0.09
    static let wobbleSeconds: Double = 0.36
    /// The things' pop-in (0.3 to 1, overshoot 1.6, 380 ms), the slot's glow (0, 1, 0.7, 1 in 700 ms) and the
    /// star pill's new star (0.2 to 1, overshoot 3, 520 ms).
    static let popSeconds: Double = 0.38
    static let glowSeconds: Double = 0.7
    static let starPopSeconds: Double = 0.52
    /// Android ViewConfiguration's touch slop (8 dp): a smaller move is a tap.
    static let touchSlop: CGFloat = 8

    struct StarPop: Hashable {
        let index: Int
        let start: Date
    }

    struct Confetti: Hashable {
        let start: Date
        let seconds: Double
    }

    // The screen.
    @Published private(set) var layout: BigSmallEqualLayout?
    @Published private(set) var texts: BigSmallEqualScreenTexts?
    @Published private(set) var exercise: BigSmallEqualExercise?
    @Published private(set) var content = BigSmallEqualContent()
    @Published private(set) var progress: BigSmallEqualProgress
    // The middle square, the things' pop-in and the sparkles.
    @Published private(set) var slotState: BigSmallEqualPainter.SlotState = .empty
    @Published private(set) var glow: BigSmallEqualChannel = .fixed(0)
    @Published private(set) var pop: BigSmallEqualChannel = .fixed(1)
    @Published private(set) var sparkleStart: Date?
    /// QA: the sparkles stopped this many seconds after they started.
    @Published private(set) var sparkleStill: Double?
    // The signs.
    @Published private(set) var motions: [BigSmallEqualSign: BigSmallEqualSignMotion] = [:]
    @Published private(set) var dragging: BigSmallEqualSign?
    @Published private(set) var pressed: BigSmallEqualSign?
    /// The sign flying to the middle square (drawn over the others, as Android's translationZ).
    @Published private(set) var snapping: BigSmallEqualSign?
    /// The right sign, in the middle square until the next exercise.
    @Published private(set) var placed: BigSmallEqualSign?
    // The star pill, the celebration, the end video and the level-up window.
    @Published private(set) var pillStars = 0
    @Published private(set) var starPop: StarPop?
    @Published private(set) var confetti: Confetti?
    @Published private(set) var videoShowing = false
    /// QA: the end video stopped at this second.
    @Published private(set) var videoStillAt: Double?
    @Published private(set) var levelUpMessage: String?
    @Published private(set) var busy = false
    /// True while something moves: the screen draws every frame only then.
    @Published private(set) var isAnimating = false

    var onAttempt: (BigSmallEqualAttempt) -> Void

    private let store: BigSmallEqualProgressStoring
    private let maker: BigSmallEqualExerciseMaker
    private let speechPlayer = InterfaceSpeechPlayer()
    private let sounds = LanguageFeedbackSoundPlayer()
    private let speaks: Bool
    private var wrongTries = 0
    private var moved = false
    private var dragStart = BigSmallEqualPose()
    private var tasks: [Task<Void, Never>] = []
    private var animationUntil = Date.distantPast
    private var animationTask: Task<Void, Never>?
    private var started = false
    private var size: CGSize = .zero
    private var fontScale: CGFloat = 1
    private(set) var locale: InterfaceLocaleID = .english
    private(set) var speech = BigSmallEqualSpeech(screen: .english)

    /// `random` makes the exercises again (the QA screens use a seed); `speaks` false keeps the QA screens quiet.
    init(
        store: BigSmallEqualProgressStoring,
        random: BigSmallEqualRandom = BigSmallEqualRandom(),
        speaks: Bool = true,
        onAttempt: @escaping (BigSmallEqualAttempt) -> Void = { _ in }
    ) {
        self.store = store
        self.maker = BigSmallEqualExerciseMaker(random: random)
        self.speaks = speaks
        self.onAttempt = onAttempt
        self.progress = store.load()
    }

    var copy: BigSmallEqualCopy { BigSmallEqualCopy(locale: locale) }
    var isRTL: Bool { locale.layoutDirection == .rightToLeft }

    // MARK: The screen

    /// The play area's size (inside the safe area), the device's text size and the screen's language.
    func update(size: CGSize, fontScale: CGFloat, locale: InterfaceLocaleID) {
        let localeChanged = locale != self.locale
        guard size != self.size || fontScale != self.fontScale || localeChanged || !started else { return }
        self.size = size
        self.fontScale = fontScale
        if localeChanged || !started {
            self.locale = locale
            speech = BigSmallEqualSpeech(screen: locale)
        }
        guard size.width > 0, size.height > 0 else { return }
        applyLayout()
        if !started {
            started = true
            nextExercise(animate: false)
            after(0.45) { $0.speakInstruction() }
        }
    }

    /// Android onDestroyView: timers, speech and sounds stop.
    func stop() {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        animationTask?.cancel()
        speechPlayer.stop()
        sounds.stop()
    }

    private func after(_ seconds: Double, _ action: @escaping @MainActor (BigSmallEqualGame) -> Void) {
        let task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
        tasks.append(task)
        tasks.removeAll { $0.isCancelled }
    }

    /// Keeps the screen drawing every frame until `end` (and a little after, so the last frame is drawn).
    private func animate(until end: Date) {
        guard end > Date() else { return }
        if !isAnimating { isAnimating = true }
        guard end > animationUntil else { return }
        animationUntil = end
        animationTask?.cancel()
        let wait = end.timeIntervalSinceNow + 0.05
        animationTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, wait) * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            if Date() >= self.animationUntil { self.isAnimating = false }
        }
    }

    /// Android applyLayout: BigSmallEqualGeometry for the current size, measuring the real texts.
    private func applyLayout() {
        guard size.width > 0, size.height > 0 else { return }
        let copy = self.copy
        let rtl = isRTL
        var cache: [CGFloat: (title: ToyStoreStyledText, instruction: ToyStoreStyledText)] = [:]
        func stylesAt(_ scale: CGFloat) -> (title: ToyStoreStyledText, instruction: ToyStoreStyledText) {
            if let cached = cache[scale] { return cached }
            let made = (
                title: ToyStoreTextStyle.styled(copy.title, as: .title, scale: scale, fontScale: fontScale, rtl: rtl),
                instruction: ToyStoreTextStyle.styled(copy.drag, as: .instruction, scale: scale, fontScale: fontScale, rtl: rtl)
            )
            cache[scale] = made
            return made
        }
        let l = BigSmallEqualGeometry.layout(width: size.width, height: size.height, rtl: rtl) { text, width, scale in
            let styles = stylesAt(scale)
            switch text {
            case .title: return ToyStoreTextMeasure.height(styles.title, width: width)
            case .instruction: return ToyStoreTextMeasure.height(styles.instruction, width: width)
            }
        }
        let chosen = stylesAt(l.scale)
        let titleWidth = ToyStoreTextMeasure.balancedWidth(chosen.title, width: l.title.width)
        let instructionWidth = ToyStoreTextMeasure.balancedWidth(chosen.instruction, width: l.instruction.width)
        texts = BigSmallEqualScreenTexts(
            title: chosen.title,
            instruction: chosen.instruction,
            titleWidth: titleWidth,
            instructionWidth: instructionWidth,
            // Centred on the letters' body as drawn (TextInk): the store's measure takes Fredoka's ascender, but
            // Hebrew falls back to the system font, so the Hebrew title sat about 2 pt low (UI rule 1).
            titleOffset: TextInk.bodyOffset(chosen.title.attributed, width: titleWidth, height: l.title.height),
            instructionOffset: TextInk.bodyOffset(chosen.instruction.attributed, width: instructionWidth, height: l.instruction.height)
        )
        layout = l
        // Every sign at home at once, the placed one in the middle square (the dragged one stays under the finger).
        for sign in BigSmallEqualSign.allCases where sign != dragging {
            if sign == placed, let target = slotPose(sign, l) {
                motions[sign] = .at(target)
            } else {
                motions[sign] = BigSmallEqualSignMotion()
            }
        }
        if snapping != nil { snapping = nil }
        placeContent()
    }

    private func placeContent() {
        guard let l = layout, let e = exercise else {
            content = BigSmallEqualContent()
            return
        }
        if let thing = e.thing {
            let boxes = BigSmallEqualGrid.layout(
                left: e.left, right: e.right, aspect: thing.aspect, leftInner: l.leftInner, rightInner: l.rightInner
            )
            content = BigSmallEqualContent(leftThings: boxes.left, rightThings: boxes.right, inkHeight: 0)
        } else {
            content = BigSmallEqualContent(inkHeight: BigSmallEqualPainter.numberInkHeight(e.left, e.right, inner: l.leftInner))
        }
    }

    // MARK: Exercises

    private func nextExercise(animate: Bool) {
        let next = maker.next(progress)
        exercise = next
        busy = false
        wrongTries = 0
        slotState = .empty
        glow = .fixed(0)
        if let placed {
            returnHome(placed)
        }
        placed = nil
        if animate {
            let now = Date()
            pop = .tween(from: 0.3, to: 1, start: now, duration: Self.popSeconds, easing: .overshoot(1.6))
            self.animate(until: pop.end)
        } else {
            pop = .fixed(1)
        }
        setPillStars(progress.correct, animateNew: false)
        placeContent()
    }

    /// The pose that puts `sign`'s button into the middle square.
    private func slotPose(_ sign: BigSmallEqualSign, _ l: BigSmallEqualLayout) -> BigSmallEqualPose? {
        guard let index = BigSmallEqualSign.allCases.firstIndex(of: sign), index < l.buttons.count else { return nil }
        let home = l.buttons[index]
        guard home.width > 0 else { return nil }
        return BigSmallEqualPose(
            x: l.slot.centerX - home.centerX,
            y: l.slot.centerY - home.centerY,
            scale: 0.92 * l.slot.width / home.width,
            rotation: 0
        )
    }

    func home(of sign: BigSmallEqualSign) -> BigSmallEqualBox? {
        guard let l = layout, let index = BigSmallEqualSign.allCases.firstIndex(of: sign), index < l.buttons.count else { return nil }
        return l.buttons[index]
    }

    /// Where `sign` is drawn at `date`.
    func pose(of sign: BigSmallEqualSign, at date: Date) -> BigSmallEqualPose {
        (motions[sign] ?? BigSmallEqualSignMotion()).pose(at: date)
    }

    private func setMotion(_ sign: BigSmallEqualSign, _ motion: BigSmallEqualSignMotion) {
        motions[sign] = motion
        animate(until: motion.end)
    }

    // MARK: Dragging and tapping

    /// A finger on `sign` moved by `translation` (in points) since it went down.
    func dragChanged(_ sign: BigSmallEqualSign, translation: CGSize) {
        if dragging == nil {
            guard !busy, !videoShowing, levelUpMessage == nil, layout != nil else { return }
            dragging = sign
            moved = false
            // The running move stops where it is (Android animate().cancel()); a wobble goes on turning.
            let now = Date()
            dragStart = pose(of: sign, at: now)
            var motion = motions[sign] ?? BigSmallEqualSignMotion()
            motion.x = .fixed(dragStart.x)
            motion.y = .fixed(dragStart.y)
            motion.scale = .fixed(dragStart.scale)
            motions[sign] = motion
            pressed = sign
        }
        guard dragging == sign, let l = layout, let home = self.home(of: sign) else { return }
        if !moved, hypot(translation.width, translation.height) < Self.touchSlop { return }
        var motion = motions[sign] ?? BigSmallEqualSignMotion()
        if !moved {
            moved = true
            pressed = nil
            motion.scale = .tween(from: dragStart.scale, to: 1.08, start: Date(), duration: Self.liftSeconds, easing: .accelerateDecelerate)
        }
        // Keep the sign's middle on the screen.
        let tx = min(max(dragStart.x + translation.width, -home.centerX), l.width - home.centerX)
        let ty = min(max(dragStart.y + translation.height, -home.centerY), l.height - home.centerY)
        motion.x = .fixed(tx)
        motion.y = .fixed(ty)
        setMotion(sign, motion)
        let state: BigSmallEqualPainter.SlotState = overSlot(sign) ? .hover : .empty
        if slotState != state { slotState = state }
    }

    /// The finger left `sign`: a tap places it; a drag places it when it is let go over the middle square.
    func dragEnded(_ sign: BigSmallEqualSign, translation: CGSize) {
        guard dragging == sign else { return }
        dragging = nil
        pressed = nil
        slotState = .empty
        if !moved || overSlot(sign) {
            placeSign(sign)
        } else {
            returnHome(sign)
        }
    }

    /// The touch was taken away (Android ACTION_CANCEL): the sign goes back to its place.
    func dragCancelled(_ sign: BigSmallEqualSign) {
        guard dragging == sign else { return }
        dragging = nil
        pressed = nil
        slotState = .empty
        returnHome(sign)
    }

    /// VoiceOver's activate on a sign button: as a tap, it goes into the middle square.
    func choose(_ sign: BigSmallEqualSign) {
        guard !busy, !videoShowing, levelUpMessage == nil, dragging == nil else { return }
        placeSign(sign)
    }

    /// True when the dragged sign's middle is near the middle square (generously, for small fingers).
    private func overSlot(_ sign: BigSmallEqualSign) -> Bool {
        guard let l = layout, let home = self.home(of: sign) else { return false }
        let p = pose(of: sign, at: Date())
        let x = home.centerX + p.x
        let y = home.centerY + p.y
        let reach = max(1.1 * l.slot.width, 0.75 * home.width)
        return hypot(x - l.slot.centerX, y - l.slot.centerY) <= reach
    }

    /// The sign goes into the middle square; right, it stays there; wrong, it goes back to its place.
    private func placeSign(_ sign: BigSmallEqualSign) {
        guard let l = layout, let e = exercise, let target = slotPose(sign, l) else { return }
        busy = true
        let right = sign == e.answer
        // Points, streak, Progress & Statistics and Learning Progress: which comparison, and which sign.
        onAttempt(BigSmallEqualAttempt(
            exercise: e,
            chosen: sign,
            isCorrect: right,
            attemptIndex: wrongTries + 1,
            stage: progress.stage,
            spokenHebrew: locale == .hebrew
        ))
        let now = Date()
        let current = pose(of: sign, at: now)
        var motion = motions[sign] ?? BigSmallEqualSignMotion()
        motion.x = .tween(from: current.x, to: target.x, start: now, duration: Self.snapSeconds, easing: .overshoot(1.2))
        motion.y = .tween(from: current.y, to: target.y, start: now, duration: Self.snapSeconds, easing: .overshoot(1.2))
        motion.scale = .tween(from: current.scale, to: target.scale, start: now, duration: Self.snapSeconds, easing: .overshoot(1.2))
        snapping = sign
        setMotion(sign, motion)
        after(Self.snapSeconds) { game in
            if right {
                game.rightAnswer(sign)
            } else {
                game.wrongAnswer(sign)
            }
        }
    }

    private func rightAnswer(_ sign: BigSmallEqualSign) {
        placed = sign
        snapping = nil
        let now = Date()
        slotState = .right
        glow = .keyframes([0, 1, 0.7, 1], start: now, duration: Self.glowSeconds, easing: .accelerateDecelerate)
        sparkleStart = now
        animate(until: now.addingTimeInterval(BigSmallEqualPainter.sparkleSeconds + 7 * 0.025))
        sounds.play(.correct)
        let result = BigSmallEqualRules.afterCorrect(progress)
        progress = result.progress
        store.save(progress)
        // The new star shows at once; a finished level shows its last star before the pill starts again.
        setPillStars(result.event == .none ? progress.correct : BigSmallEqualRules.correctPerLevel, animateNew: true)
        switch result.event {
        case .none:
            after(Self.nextSeconds) { $0.nextExercise(animate: true) }
        case .levelUp, .mixedSet:
            after(Self.nextSeconds) { game in
                game.sounds.play(.streak)
                game.startConfetti(seconds: 2.5)
                game.nextExercise(animate: true)
                // A new level says its instruction (the mix keeps going without one).
                if result.event == .levelUp {
                    game.after(0.5) { $0.speakInstruction() }
                }
            }
        case .finishedAll:
            after(Self.nextSeconds) { game in
                game.startConfetti(seconds: 2)
                game.after(Self.videoDelaySeconds) { $0.playVideo() }
            }
        }
    }

    private func wrongAnswer(_ sign: BigSmallEqualSign) {
        wrongTries += 1
        snapping = nil
        // Gently back to its place, with a little wobble; the child tries again.
        let now = Date()
        let current = pose(of: sign, at: now)
        let motion = BigSmallEqualSignMotion(
            x: .tween(from: current.x, to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate),
            y: .tween(from: current.y, to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate),
            scale: .tween(from: current.scale, to: 1, start: now, duration: Self.returnSeconds, easing: .decelerate),
            rotation: .keyframes(
                [0, -8, 8, -4, 4, 0],
                start: now.addingTimeInterval(Self.returnSeconds),
                duration: Self.wobbleSeconds,
                easing: .accelerateDecelerate
            )
        )
        setMotion(sign, motion)
        after(Self.returnSeconds) { game in
            if game.placed == nil { game.busy = false }
        }
    }

    private func returnHome(_ sign: BigSmallEqualSign) {
        let now = Date()
        let current = pose(of: sign, at: now)
        setMotion(sign, BigSmallEqualSignMotion(
            x: .tween(from: current.x, to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate),
            y: .tween(from: current.y, to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate),
            scale: .tween(from: current.scale, to: 1, start: now, duration: Self.returnSeconds, easing: .decelerate),
            rotation: .tween(from: current.rotation, to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate)
        ))
    }

    // MARK: The end: Minik goes to school

    private func playVideo() {
        guard !videoShowing else { return }
        speechPlayer.stop()
        withAnimation(.linear(duration: 0.28)) {
            videoShowing = true
        }
    }

    /// The video ended or was skipped: the level-up window, then the mix of the levels.
    func finishVideo() {
        guard videoShowing else { return }
        withAnimation(.linear(duration: 0.22)) {
            videoShowing = false
        }
        nextExercise(animate: true)
        sounds.play(.streak)
        startConfetti(seconds: 2.5)
        levelUpMessage = copy.finished
    }

    /// The level-up window closed: the mix's instruction.
    func closeLevelUp() {
        guard levelUpMessage != nil else { return }
        levelUpMessage = nil
        if !videoShowing {
            after(0.3) { $0.speakInstruction() }
        }
    }

    // MARK: Effects

    private func setPillStars(_ count: Int, animateNew: Bool) {
        let old = pillStars
        pillStars = min(max(count, 0), BigSmallEqualRules.correctPerLevel)
        if animateNew, pillStars > old {
            let newPop = StarPop(index: pillStars - 1, start: Date())
            starPop = newPop
            animate(until: newPop.start.addingTimeInterval(Self.starPopSeconds))
            after(Self.starPopSeconds + 0.05) { game in
                if game.starPop == newPop { game.starPop = nil }
            }
        } else {
            starPop = nil
        }
    }

    /// The new star's size at `date` (1 for every other star).
    func starPopScale(at date: Date) -> CGFloat {
        guard let starPop else { return 1 }
        let t = min(1, max(0, date.timeIntervalSince(starPop.start) / Self.starPopSeconds))
        return 0.2 + 0.8 * BigSmallEqualEasing.overshoot(3).value(CGFloat(t))
    }

    private func startConfetti(seconds: Double) {
        let burst = Confetti(start: Date(), seconds: seconds)
        confetti = burst
        after(ToyStoreConfettiView.lifetime(seconds: seconds)) { game in
            if game.confetti == burst { game.confetti = nil }
        }
    }

    // MARK: Speech

    /// The stage's instruction: what to compare, then where the sign goes.
    func speakInstruction() {
        guard speaks, !videoShowing else { return }
        let text = speech.spokenInstruction(stage: progress.stage)
        guard !text.isEmpty else { return }
        speechPlayer.speak(text, interfaceLocale: speech.spoken)
    }

    // MARK: QA screens (BigSmallEqualQAScene)

    /// A sign held by a finger at `part` of the way from its button to the middle square, lifted.
    func qaHold(_ sign: BigSmallEqualSign, part: CGFloat) {
        guard let l = layout, let target = slotPose(sign, l) else { return }
        dragging = sign
        moved = true
        motions[sign] = .at(BigSmallEqualPose(x: part * target.x, y: part * target.y, scale: 1.08, rotation: 0))
        slotState = overSlot(sign) ? .hover : .empty
    }

    /// The right sign in the middle square, glowing, with the new star (the moment after a right answer).
    func qaPlaceRight() {
        guard let l = layout, let e = exercise, let target = slotPose(e.answer, l) else { return }
        busy = true
        placed = e.answer
        motions[e.answer] = .at(target)
        slotState = .right
        glow = .fixed(1)
        sparkleStill = 0.3
        let result = BigSmallEqualRules.afterCorrect(progress)
        setPillStars(result.event == .none ? result.progress.correct : BigSmallEqualRules.correctPerLevel, animateNew: false)
    }

    /// A wrong sign as it lands in the middle square, before it goes back.
    func qaLandWrong() {
        guard let l = layout, let e = exercise else { return }
        let wrong = BigSmallEqualSign.allCases.first { $0 != e.answer } ?? .equal
        guard let target = slotPose(wrong, l) else { return }
        busy = true
        snapping = wrong
        motions[wrong] = .at(target)
    }

    /// A sign back home after a wrong answer, mid-wobble (turned -8 degrees).
    func qaWobble() {
        guard let e = exercise else { return }
        let wrong = BigSmallEqualSign.allCases.first { $0 != e.answer } ?? .equal
        motions[wrong] = .at(BigSmallEqualPose(x: 0, y: 0, scale: 1, rotation: -8))
    }

    /// A new level: the confetti over the next exercise (the pill starts again).
    func qaStageUp() {
        sounds.stop()
        startConfetti(seconds: 2.5)
    }

    /// The end video, stopped at `second` (Minik on his way), with Skip.
    func qaShowVideo(at second: Double) {
        videoStillAt = second
        videoShowing = true
    }

    /// The level-up window after the video ("Amazing! You finished all the levels!").
    func qaShowFinished() {
        startConfetti(seconds: 2.5)
        levelUpMessage = copy.finished
    }
}
