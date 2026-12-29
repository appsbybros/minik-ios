import AVFoundation
import Combine
import CoreGraphics
import Foundation

/// A brick dropped on a slot: what the hub turns into points, the streak and Progress & Statistics
/// (Android scoreCorrect / scoreWrong and incDailyOutcome). A brick let go away from the bridge, or on a
/// slot that is already full, is no attempt: it just goes back to the tray.
struct LetterBridgeAttempt: Hashable, Sendable {
    /// The picture above the slot.
    let word: LetterBridgeWord
    /// The brick's letter.
    let letter: String
    let isCorrect: Bool
    /// 1 for the first brick dropped on this slot in this bridge, then 2, 3 ...
    let attemptIndex: Int
    let level: Int
}

/// A letter brick of the tray. Its place is its box in the layout's tray; `x`, `y`, `scale` and `rotation`
/// move it from there (Android's translation, scale and rotation of BrickView).
struct LetterBridgeBrick: Identifiable, Equatable {
    let id: Int
    let letter: String
    /// The slot it was put in (it stays there).
    var slot: Int?
    /// When it takes the stone look on the bridge: the end of the snap (Android withEndAction { placed = true }).
    var stoneFrom: Date?
    var x: LetterBridgeChannel = .fixed(0)
    var y: LetterBridgeChannel = .fixed(0)
    var scale: LetterBridgeChannel = .fixed(1)
    var rotation: LetterBridgeChannel = .fixed(0)
    /// Being dragged: drawn above everything (Android translationZ 16 dp).
    var lifted = false

    func pose(at date: Date) -> LetterBridgeBrickPose {
        LetterBridgeBrickPose(
            x: x.value(at: date),
            y: y.value(at: date),
            scale: scale.value(at: date),
            rotation: rotation.value(at: date)
        )
    }

    func looksPlaced(at date: Date) -> Bool {
        guard let stoneFrom else { return false }
        return date >= stoneFrom
    }

    var animationEnd: Date {
        [x.end, y.end, scale.end, rotation.end, stoneFrom ?? .distantPast].max() ?? .distantPast
    }
}

struct LetterBridgeSparkle: Equatable {
    let slot: Int
    let progress: LetterBridgeChannel
}

/// The newest star of the pill pops in (Android StarPillView.setStars(animateNew = true)).
struct LetterBridgePillPop: Equatable {
    let index: Int
    let scale: LetterBridgeChannel
}

/// One visit to Letter Bridge: the bridges, the dragging, the finished bridge (the glow, then a short praise,
/// or "Well done!" and Minik's video for the bridge that fills the star pill) and the level. Android
/// LetterBridgeFragment (4b834e9). The screen (LetterBridgeView) draws it.
@MainActor
final class LetterBridgeGame: ObservableObject {
    static let snapDuration: TimeInterval = 0.23
    static let returnDuration: TimeInterval = 0.26
    /// The video starts at the latest this long after the bridge is finished, if "Well done!" never ends.
    static let messageMaxWait: TimeInterval = 4.5
    /// A bridge that is not the pill's last: the next one comes after the short praise, not before this,
    /// and at the latest after `nextBridgeMaxWait` (Android NEXT_BRIDGE_MS, NEXT_BRIDGE_MAX_WAIT_MS).
    static let nextBridgeDelay: TimeInterval = 1.7
    static let nextBridgeMaxWait: TimeInterval = 4.0
    /// The pill's last bridge with the encouragement messages off: the video after the bridge's glow.
    static let quietVideoDelay: TimeInterval = 0.9

    let language: LetterBridgeLanguage
    let words: [LetterBridgeWord]

    @Published private(set) var progress: LetterBridgeProgress
    @Published private(set) var round: LetterBridgeRound?
    @Published private(set) var bricks: [LetterBridgeBrick] = []
    @Published private(set) var filled: [Bool] = []
    @Published private(set) var hovered = -1
    @Published private(set) var pictureScales: [LetterBridgeChannel] = []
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
    /// The words cannot make a bridge (never with the game's lists; the tests check every level).
    @Published private(set) var isUnplayable = false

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
    var onAttempt: (LetterBridgeAttempt) -> Void

    private(set) var layout: LetterBridgeLayout?
    private let store: LetterBridgeStore
    private var generator: LetterBridgeRandom
    private let speech: LetterBridgeSpeech?
    private let sounds: LetterBridgeSounds?
    private var recent: [String]
    private var wrongOnSlot: [Int] = []
    private var wrongDrops = 0
    private var finishing = false
    private var pendingResult: LetterBridgeProgress.Result?
    private var dragOrigin = CGPoint.zero
    /// The instruction is said in full at the start and on a new level; the speaker says it whenever asked.
    private var instructions = LetterBridgeInstructionMemory()
    private var lastPraise = -1
    private var nextBridgeWait: LetterBridgeAfterSpeech?
    private var started = false
    private var bridgeTasks: [Task<Void, Never>] = []
    private var instructionTask: Task<Void, Never>?
    private var animationUntil = Date.distantPast
    private var animationTask: Task<Void, Never>?

    /// - Parameters:
    ///   - playsMedia: false for the QA screens and the tests: no speech or sounds, and no video unless
    ///     `loadsVideo` asks for it.
    init(
        language: LetterBridgeLanguage,
        store: LetterBridgeStore,
        words: [LetterBridgeWord]? = nil,
        generator: LetterBridgeRandom = LetterBridgeRandom(),
        playsMedia: Bool = true,
        loadsVideo: Bool? = nil,
        onAttempt: @escaping (LetterBridgeAttempt) -> Void = { _ in }
    ) {
        self.language = language
        self.store = store
        self.words = words ?? LetterBridgeWords.playable(for: language)
        self.generator = generator
        self.onAttempt = onAttempt
        progress = store.loadProgress()
        recent = store.loadRecent()
        speech = playsMedia ? LetterBridgeSpeech() : nil
        sounds = playsMedia ? LetterBridgeSounds() : nil
        // Loaded now, so the video starts at once when a bridge is finished (Android prepareImmediately); the screen
        // sets the interface language before the first bridge, and with it the video's language.
        videoPlayer = (loadsVideo ?? playsMedia) ? LetterBridgeVideo.player(interfaceLocale: .english) : nil
        pillStars = progress.stars
    }

    // MARK: - Rounds

    /// The first bridge, once the screen has its size.
    func startIfNeeded() {
        guard !started else { return }
        started = true
        startRound()
    }

    private func startRound() {
        cancelBridgeTasks()
        var next = LetterBridgeRules.pickRound(words: words, level: progress.level, recent: recent, using: &generator)
        if next == nil {
            // Android stops with an error here; on iOS the first level is tried before giving up.
            next = LetterBridgeRules.pickRound(words: words, level: LetterBridgeRules.minLevel, recent: [], using: &generator)
        }
        guard let next else {
            isUnplayable = true
            return
        }
        round = next
        recent = LetterBridgeRules.rememberRecent(recent, round: next)
        store.saveRecent(recent)

        filled = Array(repeating: false, count: next.pictures.count)
        wrongOnSlot = Array(repeating: 0, count: next.pictures.count)
        wrongDrops = 0
        finishing = false
        draggingID = nil
        hovered = -1
        sparkle = nil
        glow = .fixed(0)
        pictureScales = Array(repeating: .fixed(1), count: next.pictures.count)
        bricks = next.bricks.enumerated().map { LetterBridgeBrick(id: $0.offset, letter: $0.element) }
        pillStars = progress.stars
        pillPop = nil

        if instructions.sayFull("level \(progress.level)") {
            instructionTask?.cancel()
            instructionTask = after(0.45) { [weak self] in self?.speakInstruction() }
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

    // MARK: - Pictures

    func tapPicture(_ index: Int) {
        pulsePicture(index)
        speakWord(index, slow: false)
    }

    /// Android pulse: 1.07 in 120 ms, then back in 140 ms, from wherever the picture is.
    private func pulsePicture(_ index: Int) {
        guard pictureScales.indices.contains(index) else { return }
        let now = Date()
        let current = pictureScales[index].value(at: now)
        pictureScales[index] = .steps(from: current, start: now, steps: [
            LetterBridgeStep(to: 1.07, duration: 0.12, easing: .accelerateDecelerate),
            LetterBridgeStep(to: 1, duration: 0.14, easing: .accelerateDecelerate)
        ])
        animate(until: pictureScales[index].end)
    }

    // MARK: - Dragging

    /// A finger came down on a brick. False when the brick cannot be dragged: it is on the bridge, the
    /// bridge is finished, or another brick is being dragged.
    func beginDrag(_ id: Int) -> Bool {
        guard !finishing, draggingID == nil, let index = brickIndex(id), bricks[index].slot == nil else { return false }
        let now = Date()
        let pose = bricks[index].pose(at: now)
        draggingID = id
        dragOrigin = CGPoint(x: pose.x, y: pose.y)
        // The brick is taken from wherever it is; a running return and wobble stop (Android left them
        // running, so a brick caught on its way back jumped between the finger and the tray).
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

    func endDrag(_ id: Int) {
        guard draggingID == id, let index = brickIndex(id) else { return }
        draggingID = nil
        hovered = -1
        drop(index)
    }

    /// The touch was taken away (a system gesture): the brick goes home.
    func cancelDrag(_ id: Int) {
        guard draggingID == id, let index = brickIndex(id) else { return }
        draggingID = nil
        hovered = -1
        returnHome(index)
    }

    /// The slot a brick is over. Forgiving: anywhere near the slot or near its picture counts; the nearest
    /// one wins.
    private func targetSlot(_ index: Int) -> Int? {
        guard let layout, layout.bricks.indices.contains(index) else { return nil }
        let home = layout.bricks[index]
        let pose = bricks[index].pose(at: Date())
        let x = home.centerX + pose.x
        let y = home.centerY + pose.y
        var best: Int?
        var bestScore = CGFloat.greatestFiniteMagnitude
        for (i, slot) in layout.slots.enumerated() where layout.pictures.indices.contains(i) {
            let bySlot = hypot(x - slot.centerX, y - slot.centerY) / (1.1 * slot.width)
            let picture = layout.pictures[i]
            let byPicture = hypot(x - picture.centerX, y - picture.centerY) / (0.8 * picture.width)
            let score = min(bySlot, byPicture)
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
        if round.pictures[slot].lastLetter == bricks[index].letter {
            correctDrop(index, slot: slot, round: round)
        } else {
            wrongDrop(index, slot: slot, round: round)
        }
    }

    private func correctDrop(_ index: Int, slot: Int, round: LetterBridgeRound) {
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
        onAttempt(LetterBridgeAttempt(
            word: round.pictures[slot],
            letter: bricks[index].letter,
            isCorrect: true,
            attemptIndex: wrongOnSlot[slot] + 1,
            level: round.level
        ))
        if filled.allSatisfy({ $0 }) {
            completeBridge()
        }
    }

    private func wrongDrop(_ index: Int, slot: Int, round: LetterBridgeRound) {
        let now = Date()
        wrongOnSlot[slot] += 1
        wrongDrops += 1
        onAttempt(LetterBridgeAttempt(
            word: round.pictures[slot],
            letter: bricks[index].letter,
            isCorrect: false,
            attemptIndex: wrongOnSlot[slot],
            level: round.level
        ))
        // A gentle wobble back to the tray, and the picture's word again (slowly after a few tries).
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
        pulsePicture(slot)
        speakWord(slot, slow: wrongOnSlot[slot] >= LetterBridgeRules.wrongTriesBeforeSlowWord)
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
        let result = progress.afterBridge(wrongDrops: wrongDrops, pictures: round.pictures.count)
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

    /// The pill's last bridge: "Well done! You helped Minik finish the bridge!", then Minik crosses it. Any
    /// other bridge: a short "כל הכבוד" / "מעולה" / "הצלחה!" (never the same twice in a row), then the next
    /// bridge. With the parents' encouragement messages off nothing is said; the video still plays for a new
    /// level (Android 4b834e9).
    private func celebrate(_ celebration: LetterBridgeCelebration) {
        speech?.stop()
        if celebration == .video {
            if !encouragementEnabled {
                bridgeTasks.append(after(Self.quietVideoDelay) { [weak self] in self?.playVideo() })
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
            bridgeTasks.append(after(Self.messageMaxWait) { [weak self] in self?.playVideo() })
            return
        }
        nextBridgeWait?.cancel()
        let wait = LetterBridgeAfterSpeech(
            minDelay: Self.nextBridgeDelay,
            maxDelay: Self.nextBridgeMaxWait,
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

    /// On to the next bridge without the video (a level down is quiet, as before).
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

    func speakInstruction() {
        speech?.speakInterface(
            interfaceLocale.text("Drag the last letter to the right place on the bridge"),
            english: InterfaceLocaleID.english.text("Drag the last letter to the right place on the bridge"),
            locale: interfaceLocale
        )
    }

    /// Says picture `index`'s word in the learning language.
    private func speakWord(_ index: Int, slow: Bool) {
        guard let round, round.pictures.indices.contains(index) else { return }
        speech?.speakWord(round.pictures[index], slow: slow)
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

    /// Puts the next unplaced brick that belongs on the bridge into its slot at once, without sound or speech.
    func qaPlaceNextBrick() {
        guard let round, let layout else { return }
        for index in bricks.indices where bricks[index].slot == nil {
            guard let slot = round.slot(for: bricks[index].letter), !filled[slot] else { continue }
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

    /// Holds the brick of the first picture over its slot, as a child dragging it.
    func qaHoverFirstSlot() {
        guard let round, let layout, let first = round.pictures.first,
              let index = bricks.firstIndex(where: { $0.slot == nil && $0.letter == first.lastLetter }),
              layout.bricks.indices.contains(index), let slot = layout.slots.first else { return }
        let home = layout.bricks[index]
        bricks[index].x = .fixed(slot.centerX - home.centerX + 0.18 * slot.width)
        bricks[index].y = .fixed(slot.centerY - home.centerY - 0.12 * slot.width)
        bricks[index].scale = .fixed(1.1)
        bricks[index].lifted = true
        hovered = 0
    }

    /// The finished bridge as it looks before the video: every brick placed and the star earned.
    func qaFinishBridge() {
        guard round != nil else { return }
        while bricks.contains(where: { $0.slot == nil }) && filled.contains(false) {
            let before = filled
            qaPlaceNextBrick()
            if before == filled { break }
        }
        finishing = true
        let result = progress.afterBridge(wrongDrops: 0, pictures: round?.pictures.count ?? 0)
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
