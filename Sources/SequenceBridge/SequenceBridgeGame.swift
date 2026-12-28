import AVFoundation
import Combine
import CoreGraphics
import Foundation

/// A brick already on the bridge (a cell that is not missing): it can be tapped (it pulses, and a number is
/// said) and it lights up in the hint after a wrong brick. Android's givenViews of SequenceBridgeFragment.
struct SequenceBridgeGivenBrick: Identifiable, Equatable {
    /// The cell, left to right.
    let id: Int
    let label: String
    var scale: LetterBridgeChannel = .fixed(1)
}

/// One visit to the Number Bridge or the Shape Bridge: the bridges, the dragging, the hint after a wrong brick,
/// the finished bridge (the glow, then a short praise, or "Well done!" and Minik's video for the bridge that
/// fills the star pill) and the level. Android SequenceBridgeFragment (ff0c637, 4b834e9). The screen
/// (SequenceBridgeView) draws it with the Letter Bridge's scene, bricks and pieces.
@MainActor
final class SequenceBridgeGame: ObservableObject {
    static let snapDuration: TimeInterval = 0.23
    static let returnDuration: TimeInterval = 0.26
    /// The hint lights the bricks leading to the gap one by one, this far apart (1.4 times when slow).
    static let hintStep: TimeInterval = 0.52
    /// Android SLOW_SPEECH_RATE of the sequence bridges: the hint's numbers said slowly after a few tries.
    static let slowRate: Float = 0.6
    /// A tray brick that moved less than this was tapped, not dragged: a number brick says its number.
    static let tapSlop: CGFloat = 8

    let kind: SequenceBridgeKind
    let language: LetterBridgeLanguage

    @Published private(set) var progress: LetterBridgeProgress
    @Published private(set) var round: SequenceBridgeRound?
    @Published private(set) var bricks: [LetterBridgeBrick] = []
    @Published private(set) var given: [SequenceBridgeGivenBrick] = []
    @Published private(set) var filled: [Bool] = []
    @Published private(set) var hovered = -1
    @Published private(set) var sparkle: LetterBridgeSparkle?
    @Published private(set) var glow: LetterBridgeChannel = .fixed(0)
    @Published private(set) var pillStars = 0
    @Published private(set) var pillPop: LetterBridgePillPop?
    @Published private(set) var videoShowing = false
    /// The new level, while the level-up message is open.
    @Published var levelUpLevel: Int?
    @Published private(set) var draggingID: Int?
    /// Something moves: the screen draws every frame until it stops.
    @Published private(set) var isAnimating = false

    let videoPlayer: AVPlayer?
    /// The interface language. The video speaks it: Hebrew only for a Hebrew interface (LetterBridgeVideo).
    var interfaceLocale: InterfaceLocaleID = .english {
        didSet {
            guard interfaceLocale != oldValue else { return }
            LetterBridgeVideo.load(videoPlayer, interfaceLocale: interfaceLocale)
        }
    }
    /// The parents' "encouragement messages" (Android selectedUserShouldPlayGesture): off, a finished bridge
    /// says nothing (the video still plays for a new level).
    var encouragementEnabled = true
    var onAttempt: (SequenceBridgeAttempt) -> Void

    private(set) var layout: LetterBridgeLayout?
    private let store: SequenceBridgeStore
    private var generator: LetterBridgeRandom
    private let speech: LetterBridgeSpeech?
    private let sounds: LetterBridgeSounds?
    private var recent: [String]
    /// 5 cells on a narrow phone, 6 on wider screens (SequenceBridgeRules.maxCells).
    private var maxCells = 6
    private var wrongOnSlot: [Int] = []
    private var wrongDrops = 0
    private var finishing = false
    private var pendingResult: LetterBridgeProgress.Result?
    private var dragOrigin = CGPoint.zero
    /// The instruction is said in full at the start, on a new level and when the number of gaps changes.
    private var instructions = LetterBridgeInstructionMemory()
    private var lastPraise = -1
    private var nextBridgeWait: LetterBridgeAfterSpeech?
    private var started = false
    private var bridgeTasks: [Task<Void, Never>] = []
    private var instructionTask: Task<Void, Never>?
    private var animationUntil = Date.distantPast
    private var animationTask: Task<Void, Never>?

    /// - Parameters:
    ///   - language: the learned language (the numbers are said in it).
    ///   - playsMedia: false for the QA screens and the tests: no speech or sounds, and no video unless
    ///     `loadsVideo` asks for it.
    init(
        kind: SequenceBridgeKind,
        language: LetterBridgeLanguage,
        store: SequenceBridgeStore,
        generator: LetterBridgeRandom = LetterBridgeRandom(),
        playsMedia: Bool = true,
        loadsVideo: Bool? = nil,
        onAttempt: @escaping (SequenceBridgeAttempt) -> Void = { _ in }
    ) {
        self.kind = kind
        self.language = language
        self.store = store
        self.generator = generator
        self.onAttempt = onAttempt
        progress = store.loadProgress()
        recent = store.loadRecent()
        speech = playsMedia ? LetterBridgeSpeech() : nil
        sounds = playsMedia ? LetterBridgeSounds() : nil
        // The Letter Bridge's video of Minik crossing the bridge, loaded now so it starts at once; the screen sets the
        // interface language before the first bridge, and with it the video's language.
        videoPlayer = (loadsVideo ?? playsMedia) ? LetterBridgeVideo.player(interfaceLocale: .english) : nil
        pillStars = progress.stars
    }

    // MARK: - Texts

    /// The title's catalog key.
    var titleKey: String {
        kind == .numbers ? "sequenceBridge.numbers.title" : "sequenceBridge.shapes.title"
    }

    /// The instruction's catalog key: one missing brick or more (Android instructionText()).
    var instructionKey: String {
        let many = (round?.gaps.count ?? 1) > 1
        switch kind {
        case .numbers:
            return many ? "sequenceBridge.numbers.instructionMany" : "sequenceBridge.numbers.instructionOne"
        case .shapes:
            return many ? "sequenceBridge.shapes.instructionMany" : "sequenceBridge.shapes.instructionOne"
        }
    }

    // MARK: - Rounds

    /// The first bridge, once the screen knows its width (a narrow phone gets 5 cells at most).
    func startIfNeeded(boardWidth: CGFloat) {
        guard !started else { return }
        started = true
        maxCells = SequenceBridgeRules.maxCells(screenWidth: boardWidth)
        startRound()
    }

    private func startRound() {
        cancelBridgeTasks()
        let next = SequenceBridgeRules.pickRound(
            kind: kind, level: progress.level, recent: recent, maxCells: maxCells, using: &generator
        )
        round = next
        recent = SequenceBridgeRules.rememberRecent(recent, round: next)
        store.saveRecent(recent)

        filled = next.cells.indices.map { !next.isGap($0) }
        wrongOnSlot = Array(repeating: 0, count: next.cells.count)
        wrongDrops = 0
        finishing = false
        draggingID = nil
        hovered = -1
        sparkle = nil
        glow = .fixed(0)
        given = next.cells.enumerated().compactMap { cell, label in
            next.isGap(cell) ? nil : SequenceBridgeGivenBrick(id: cell, label: label)
        }
        bricks = next.bricks.enumerated().map { LetterBridgeBrick(id: $0.offset, letter: $0.element) }
        pillStars = progress.stars
        pillPop = nil

        // The instruction at the start, and again on a new level or when the number of missing bricks changes.
        if instructions.sayFull("level \(progress.level)|\(instructionKey)") {
            instructionTask?.cancel()
            instructionTask = after(0.45) { [weak self] in
                guard let self, !self.finishing else { return }
                self.speakInstruction()
            }
        }
    }

    /// The screen's layout for the current size; a new size puts the placed bricks on their slots at once.
    func updateLayout(_ newLayout: LetterBridgeLayout) {
        let changed = layout != newLayout
        layout = newLayout
        guard changed else { return }
        for index in bricks.indices {
            if let slot = bricks[index].slot {
                let target = slotPose(brick: index, slot: slot, layout: newLayout)
                bricks[index].x = .fixed(target.x)
                bricks[index].y = .fixed(target.y)
                bricks[index].scale = .fixed(target.scale)
                if bricks[index].stoneFrom == nil { bricks[index].stoneFrom = Date() }
            } else if bricks[index].id != draggingID {
                bricks[index].x = .fixed(0)
                bricks[index].y = .fixed(0)
            }
        }
    }

    // MARK: - The bricks on the bridge

    /// A brick that was on the bridge from the start was tapped: it pulses, and a number is said.
    func tapGiven(_ cell: Int) {
        guard let index = given.firstIndex(where: { $0.id == cell }) else { return }
        pulseGiven(index)
        if kind == .numbers {
            speakNumbers(given[index].label, slow: false)
        }
    }

    /// Android pulse: 1.12 times in 130 ms, then back in 150 ms. It always comes back to the brick's resting
    /// size (Android started from the size it had, so a pulse during a pulse left the brick bigger).
    private func pulseGiven(_ index: Int) {
        guard given.indices.contains(index) else { return }
        let now = Date()
        let current = given[index].scale.value(at: now)
        given[index].scale = .steps(from: current, start: now, steps: [
            LetterBridgeStep(to: 1.12, duration: 0.13, easing: .accelerateDecelerate),
            LetterBridgeStep(to: 1, duration: 0.15, easing: .accelerateDecelerate)
        ])
        animate(until: given[index].scale.end)
    }

    /// A tray brick placed on the bridge pulses around its size there.
    private func pulsePlaced(_ index: Int) {
        guard bricks.indices.contains(index), let slot = bricks[index].slot, let layout else { return }
        let rest = slotPose(brick: index, slot: slot, layout: layout).scale
        let now = Date()
        let current = bricks[index].scale.value(at: now)
        bricks[index].scale = .steps(from: current, start: now, steps: [
            LetterBridgeStep(to: rest * 1.12, duration: 0.13, easing: .accelerateDecelerate),
            LetterBridgeStep(to: rest, duration: 0.15, easing: .accelerateDecelerate)
        ])
        animate(until: bricks[index].scale.end)
    }

    /// The brick shown on the bridge at `cell`: one that was there, or one the child placed.
    private func pulseCell(_ cell: Int) {
        if let index = given.firstIndex(where: { $0.id == cell }) {
            pulseGiven(index)
        } else if let index = bricks.firstIndex(where: { $0.slot == cell }) {
            pulsePlaced(index)
        }
    }

    // MARK: - Dragging

    /// A finger came down on a tray brick. False when the brick cannot be dragged: it is on the bridge, the
    /// bridge is finished, or another brick is being dragged.
    func beginDrag(_ id: Int) -> Bool {
        guard !finishing, draggingID == nil, let index = brickIndex(id), bricks[index].slot == nil else { return false }
        let now = Date()
        let pose = bricks[index].pose(at: now)
        draggingID = id
        dragOrigin = CGPoint(x: pose.x, y: pose.y)
        // Taken from wherever it is; a running return and wobble stop (as LetterBridgeGame.beginDrag).
        bricks[index].x = .fixed(pose.x)
        bricks[index].y = .fixed(pose.y)
        bricks[index].scale = .tween(from: pose.scale, to: 1.1, start: now, duration: 0.09, easing: .accelerateDecelerate)
        bricks[index].rotation = .tween(from: pose.rotation, to: 0, start: now, duration: 0.09, easing: .accelerateDecelerate)
        bricks[index].lifted = true
        animate(until: bricks[index].animationEnd)
        return true
    }

    /// The finger moved by `translation` since it came down. The brick's middle stays on the screen.
    func drag(_ id: Int, translation: CGSize) {
        guard draggingID == id, let index = brickIndex(id), let layout, layout.bricks.indices.contains(index) else { return }
        let home = layout.bricks[index]
        let x = min(max(dragOrigin.x + translation.width, -home.centerX), layout.width - home.centerX)
        let y = min(max(dragOrigin.y + translation.height, -home.centerY), layout.height - home.centerY)
        bricks[index].x = .fixed(x)
        bricks[index].y = .fixed(y)
        let target = targetSlot(index) ?? -1
        if target != hovered { hovered = target }
    }

    /// The finger was lifted: a number brick that hardly moved was tapped and says its number; any other
    /// brick is dropped.
    func endDrag(_ id: Int) {
        guard draggingID == id, let index = brickIndex(id) else { return }
        draggingID = nil
        hovered = -1
        let pose = bricks[index].pose(at: Date())
        if kind == .numbers && hypot(pose.x, pose.y) < Self.tapSlop {
            returnHome(index)
            speakNumbers(bricks[index].letter, slow: false)
        } else {
            drop(index)
        }
    }

    /// The touch was taken away (a system gesture): the brick goes home.
    func cancelDrag(_ id: Int) {
        guard draggingID == id, let index = brickIndex(id) else { return }
        draggingID = nil
        hovered = -1
        returnHome(index)
    }

    /// The empty slot a brick is dropped on: anywhere near it counts; the nearest one wins.
    private func targetSlot(_ index: Int) -> Int? {
        guard let layout, layout.bricks.indices.contains(index) else { return nil }
        let home = layout.bricks[index]
        let pose = bricks[index].pose(at: Date())
        let x = home.centerX + pose.x
        let y = home.centerY + pose.y
        var best: Int?
        var bestScore = CGFloat.greatestFiniteMagnitude
        for (i, slot) in layout.slots.enumerated() {
            if !filled.indices.contains(i) || filled[i] { continue }
            let score = hypot(x - slot.centerX, y - slot.centerY) / (1.1 * slot.width)
            if score < bestScore {
                bestScore = score
                best = i
            }
        }
        return bestScore <= 1 ? best : nil
    }

    private func drop(_ index: Int) {
        guard let round, let slot = targetSlot(index), filled.indices.contains(slot), !filled[slot] else {
            returnHome(index)
            return
        }
        if round.cells[slot] == bricks[index].letter {
            correctDrop(index, slot: slot, round: round)
        } else {
            wrongDrop(index, slot: slot, round: round)
        }
    }

    private func correctDrop(_ index: Int, slot: Int, round: SequenceBridgeRound) {
        guard let layout else { return }
        let now = Date()
        filled[slot] = true
        let pose = bricks[index].pose(at: now)
        let target = slotPose(brick: index, slot: slot, layout: layout)
        bricks[index].slot = slot
        bricks[index].lifted = false
        bricks[index].x = .tween(from: pose.x, to: target.x, start: now, duration: Self.snapDuration, easing: .overshoot(1.3))
        bricks[index].y = .tween(from: pose.y, to: target.y, start: now, duration: Self.snapDuration, easing: .overshoot(1.3))
        bricks[index].scale = .tween(from: pose.scale, to: target.scale, start: now, duration: Self.snapDuration, easing: .overshoot(1.3))
        bricks[index].stoneFrom = now.addingTimeInterval(Self.snapDuration)
        sparkle = LetterBridgeSparkle(
            slot: slot,
            progress: .tween(from: 0, to: 1, start: now, duration: 0.65, easing: .decelerate)
        )
        animate(until: max(bricks[index].animationEnd, now.addingTimeInterval(0.65)))
        sounds?.play(.brick)
        onAttempt(SequenceBridgeAttempt(
            round: round,
            language: language,
            slot: slot,
            label: bricks[index].letter,
            isCorrect: true,
            attemptIndex: wrongOnSlot[slot] + 1
        ))
        let complete = filled.allSatisfy { $0 }
        if kind == .numbers && !complete {
            speakNumbers(bricks[index].letter, slow: false)
        }
        if complete {
            completeBridge()
        }
    }

    private func wrongDrop(_ index: Int, slot: Int, round: SequenceBridgeRound) {
        let now = Date()
        wrongOnSlot[slot] += 1
        wrongDrops += 1
        onAttempt(SequenceBridgeAttempt(
            round: round,
            language: language,
            slot: slot,
            label: bricks[index].letter,
            isCorrect: false,
            attemptIndex: wrongOnSlot[slot]
        ))
        // A gentle wobble back to the tray, then the hint.
        let pose = bricks[index].pose(at: now)
        bricks[index].lifted = false
        bricks[index].x = .tween(from: pose.x, to: 0, start: now, duration: Self.returnDuration, easing: .decelerate)
        bricks[index].y = .tween(from: pose.y, to: 0, start: now, duration: Self.returnDuration, easing: .decelerate)
        bricks[index].scale = .tween(from: pose.scale, to: 1, start: now, duration: Self.returnDuration, easing: .decelerate)
        bricks[index].rotation = .keyframes(
            values: [0, -7, 7, -4, 4, 0],
            start: now.addingTimeInterval(Self.returnDuration),
            duration: 0.38,
            easing: .accelerateDecelerate
        )
        animate(until: bricks[index].animationEnd)
        hint(slot, slow: wrongOnSlot[slot] >= LetterBridgeRules.wrongTriesBeforeSlowWord)
    }

    /// After a wrong brick: the bricks leading to the gap light up one by one, the way a child counts them
    /// (and the numbers are said), then the gap itself.
    private func hint(_ slot: Int, slow: Bool) {
        guard let round else { return }
        let filledNow = filled
        let cells = SequenceBridgeRules.hintCells(round, gap: slot) { filledNow.indices.contains($0) && filledNow[$0] }
        let step = slow ? Self.hintStep * 1.4 : Self.hintStep
        for (k, cell) in cells.enumerated() {
            bridgeTasks.append(after(Self.returnDuration + Double(k) * step) { [weak self] in
                self?.pulseCell(cell)
            })
        }
        bridgeTasks.append(after(Self.returnDuration + Double(cells.count) * step) { [weak self] in
            guard let self, !self.finishing else { return }
            self.hovered = slot
            self.bridgeTasks.append(self.after(0.6) { [weak self] in
                guard let self, self.draggingID == nil else { return }
                self.hovered = -1
            })
        })
        if kind == .numbers && !cells.isEmpty {
            speakNumbers(cells.map { round.cells[$0] }.joined(separator: ", "), slow: slow)
        }
    }

    private func returnHome(_ index: Int) {
        let now = Date()
        let pose = bricks[index].pose(at: now)
        bricks[index].lifted = false
        bricks[index].x = .tween(from: pose.x, to: 0, start: now, duration: Self.returnDuration, easing: .decelerate)
        bricks[index].y = .tween(from: pose.y, to: 0, start: now, duration: Self.returnDuration, easing: .decelerate)
        bricks[index].scale = .tween(from: pose.scale, to: 1, start: now, duration: Self.returnDuration, easing: .decelerate)
        animate(until: bricks[index].animationEnd)
    }

    /// The move and scale that put brick `brick` into `slot`.
    private func slotPose(brick: Int, slot: Int, layout: LetterBridgeLayout) -> LetterBridgeBrickPose {
        guard layout.bricks.indices.contains(brick), layout.slots.indices.contains(slot) else {
            return LetterBridgeBrickPose()
        }
        let home = layout.bricks[brick]
        let target = layout.slots[slot]
        return LetterBridgeBrickPose(
            x: target.centerX - home.centerX,
            y: target.centerY - home.centerY,
            scale: target.width / home.width
        )
    }

    // MARK: - A finished bridge

    private func completeBridge() {
        guard let round else { return }
        finishing = true
        let result = progress.afterBridge(
            wrongDrops: wrongDrops,
            pictures: round.bricks.count,
            maxLevel: kind.maxLevel,
            goodMaxWrong: SequenceBridgeRules.goodMaxWrong(round)
        )
        progress = result.progress
        pendingResult = result
        store.saveProgress(progress)
        if result.earnedStar {
            // The third star moves the child up (or starts a new pill at the top level).
            setPill(progress.stars == 0 ? LetterBridgeRules.starsToLevelUp : progress.stars, animateNew: true)
        }
        bridgeTasks.append(after(Self.snapDuration + 0.06) { [weak self] in
            guard let self, self.finishing else { return }
            let now = Date()
            self.glow = .keyframes(values: [0, 1, 0.6, 1, 0], start: now, duration: 1.4, easing: .accelerateDecelerate)
            self.animate(until: self.glow.end)
            self.sounds?.play(.bridge)
        })
        celebrate(LetterBridgeCelebration.of(result))
    }

    /// As in the Letter Bridge (Android 4b834e9): the long message and the video only for a full pill;
    /// otherwise a short praise and the next bridge. Nothing is said with the encouragement messages off.
    private func celebrate(_ celebration: LetterBridgeCelebration) {
        speech?.stop()
        if celebration == .video {
            if !encouragementEnabled {
                bridgeTasks.append(after(LetterBridgeGame.quietVideoDelay) { [weak self] in self?.playVideo() })
                return
            }
            bridgeTasks.append(after(0.5) { [weak self] in
                guard let self, self.finishing else { return }
                if let speech = self.speech {
                    speech.speakInterface(
                        self.interfaceLocale.text("Well done! You helped Minik finish the bridge!"),
                        english: InterfaceLocaleID.english.text("Well done! You helped Minik finish the bridge!"),
                        locale: self.interfaceLocale
                    ) { [weak self] in
                        self?.playVideo()
                    }
                }
            })
            bridgeTasks.append(after(LetterBridgeGame.messageMaxWait) { [weak self] in self?.playVideo() })
            return
        }
        nextBridgeWait?.cancel()
        let wait = LetterBridgeAfterSpeech(
            minDelay: LetterBridgeGame.nextBridgeDelay,
            maxDelay: LetterBridgeGame.nextBridgeMaxWait,
            schedule: { [weak self] delay, block in
                guard let self else { return }
                self.bridgeTasks.append(self.after(delay, block))
            },
            then: { [weak self] in
                guard let self, self.finishing, !self.videoShowing else { return }
                self.nextBridge()
            }
        )
        nextBridgeWait = wait
        guard encouragementEnabled else {
            wait.spoken()
            return
        }
        lastPraise = LetterBridgeCelebration.shortPraise(after: lastPraise, using: &generator)
        let key = LetterBridgeCelebration.shortPraiseKeys[lastPraise]
        bridgeTasks.append(after(0.5) { [weak self] in
            guard let self, self.finishing else { return }
            guard let speech = self.speech else {
                wait.spoken()
                return
            }
            speech.speakInterface(
                self.interfaceLocale.text(String.LocalizationValue(key)),
                english: InterfaceLocaleID.english.text(String.LocalizationValue(key)),
                locale: self.interfaceLocale
            ) {
                wait.spoken()
            }
        })
    }

    private func nextBridge() {
        pendingResult = nil
        startRound()
    }

    private func setPill(_ stars: Int, animateNew: Bool) {
        let old = pillStars
        pillStars = min(max(stars, 0), LetterBridgeRules.starsToLevelUp)
        if animateNew && pillStars > old {
            let now = Date()
            pillPop = LetterBridgePillPop(
                index: pillStars - 1,
                scale: .tween(from: 0.2, to: 1, start: now, duration: 0.52, easing: .overshoot(3))
            )
            animate(until: now.addingTimeInterval(0.52))
        } else {
            pillPop = nil
        }
    }

    /// The video of Minik crossing the bridge.
    private func playVideo() {
        guard !videoShowing, finishing, round != nil else { return }
        videoShowing = true
        if let videoPlayer {
            videoPlayer.seek(to: .zero)
            videoPlayer.play()
        }
    }

    /// The video ended or was skipped: on to the next bridge (after the level-up message, if any).
    func finishVideo() {
        guard videoShowing else { return }
        videoShowing = false
        videoPlayer?.pause()
        videoPlayer?.seek(to: .zero)
        let result = pendingResult
        pendingResult = nil
        startRound()
        if result?.change == .up {
            levelUpLevel = progress.level
        }
    }

    /// The app went to the background, or came back: Minik goes on crossing where he stopped.
    func setActive(_ active: Bool) {
        guard videoShowing, let videoPlayer else { return }
        if active {
            videoPlayer.play()
        } else {
            videoPlayer.pause()
        }
    }

    /// Leaving the game: every sound, sentence, video and timer stops.
    func stop() {
        cancelBridgeTasks()
        instructionTask?.cancel()
        instructionTask = nil
        animationTask?.cancel()
        speech?.stop()
        sounds?.stop()
        videoPlayer?.pause()
    }

    // MARK: - Speech

    /// The instruction, in the interface language (as the Letter Bridge's).
    func speakInstruction() {
        let key = String.LocalizationValue(instructionKey)
        speech?.speakInterface(
            interfaceLocale.text(key),
            english: InterfaceLocaleID.english.text(key),
            locale: interfaceLocale
        )
    }

    /// Numbers ("4, 5, 6") in the language the child learns, as Catch the Numbers says them (the owner,
    /// 2026-12-15: a child who learns English heard them in Hebrew). The instruction stays in the screen's
    /// language.
    private func speakNumbers(_ text: String, slow: Bool) {
        speech?.speakLearned(text, language: language, rate: slow ? Self.slowRate : 1)
    }

    // MARK: - Helpers

    private func brickIndex(_ id: Int) -> Int? {
        bricks.firstIndex { $0.id == id }
    }

    private func cancelBridgeTasks() {
        nextBridgeWait?.cancel()
        nextBridgeWait = nil
        for task in bridgeTasks { task.cancel() }
        bridgeTasks.removeAll()
    }

    private func after(_ seconds: TimeInterval, _ action: @escaping @MainActor () -> Void) -> Task<Void, Never> {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard !Task.isCancelled else { return }
            action()
        }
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

    // MARK: - QA screens (StoreScreenshotScene)

    /// Puts the next tray brick that belongs on the bridge into its gap at once, without sound or speech.
    func qaPlaceNextBrick() {
        guard let round, let layout else { return }
        for index in bricks.indices where bricks[index].slot == nil {
            guard let slot = round.gaps.first(where: { !filled[$0] && round.cells[$0] == bricks[index].letter }) else {
                continue
            }
            filled[slot] = true
            let target = slotPose(brick: index, slot: slot, layout: layout)
            bricks[index].slot = slot
            bricks[index].x = .fixed(target.x)
            bricks[index].y = .fixed(target.y)
            bricks[index].scale = .fixed(target.scale)
            bricks[index].stoneFrom = .distantPast
            return
        }
    }

    /// Holds the brick of the first gap over it, as a child dragging it (the slot lights up).
    func qaHoverFirstGap() {
        guard let round, let layout, let gap = round.gaps.first,
              let index = bricks.firstIndex(where: { $0.slot == nil && $0.letter == round.cells[gap] }),
              layout.bricks.indices.contains(index), layout.slots.indices.contains(gap) else { return }
        let home = layout.bricks[index]
        let slot = layout.slots[gap]
        bricks[index].x = .fixed(slot.centerX - home.centerX + 0.18 * slot.width)
        bricks[index].y = .fixed(slot.centerY - home.centerY - 0.12 * slot.width)
        bricks[index].scale = .fixed(1.1)
        bricks[index].lifted = true
        hovered = gap
    }

    /// The finished bridge as it looks before the short praise or the video: every brick placed and the star
    /// earned.
    func qaFinishBridge() {
        guard let round else { return }
        while bricks.contains(where: { $0.slot == nil }) && filled.contains(false) {
            let before = filled
            qaPlaceNextBrick()
            if before == filled { break }
        }
        finishing = true
        let result = progress.afterBridge(
            wrongDrops: 0,
            pictures: round.bricks.count,
            maxLevel: kind.maxLevel,
            goodMaxWrong: SequenceBridgeRules.goodMaxWrong(round)
        )
        progress = result.progress
        pendingResult = result
        pillStars = progress.stars == 0 ? LetterBridgeRules.starsToLevelUp : progress.stars
        glow = .fixed(1)
    }

    /// The video, stopped at `seconds` (Minik on the bridge).
    func qaShowVideo(at seconds: Double) {
        qaFinishBridge()
        videoShowing = true
        videoPlayer?.seek(to: CMTime(seconds: seconds, preferredTimescale: 600))
    }

    func qaShowLevelUp(_ level: Int) {
        levelUpLevel = level
    }
}
