import Combine
import CoreGraphics
import Foundation

/// The message over the game after a level (Android LevelUpDialogFragment.show with plus_game_level_up or
/// syllables_finished).
enum SyllablesCelebration: Hashable, Sendable {
    /// "Awesome! You're moving up to level N!"
    case levelUp(Int)
    /// The last level is done: "Amazing! You finished all the levels!", then the mix.
    case finished
}

/// The newest star of the pill pops in (Android BseStarPillView.setStars(animateNew = true)).
struct SyllablesPillPop: Equatable {
    let index: Int
    let scale: LetterBridgeChannel
}

/// A confetti shower (Android ConfettiRectView.start(seconds), ToyStoreConfettiView on iOS).
struct SyllablesConfetti: Equatable {
    let start: Date
    let seconds: Double
}

/// One visit to Clap the Syllables: the words, the speech and claps, the answers, the stars and the levels. Android
/// SyllablesFragment (2f22350, 90e94c1). The screen (SyllablesView) draws it.
@MainActor
final class SyllablesGame: ObservableObject {
    // Android SyllablesFragment's timings, in seconds.
    static let clapToSpeech: TimeInterval = 0.11
    static let partGap: TimeInterval = 0.22
    static let partGapSlow: TimeInterval = 0.42
    static let partMaxWait: TimeInterval = 2.4
    static let wordMaxWait: TimeInterval = 3.5
    static let instructionMaxWait: TimeInterval = 8
    static let nextWordDelay: TimeInterval = 1.1
    static let speechDelay: TimeInterval = 0.45
    static let clapsDelay: TimeInterval = 0.28
    static let afterInstruction: TimeInterval = 0.25
    static let afterDialog: TimeInterval = 0.3
    static let triedDelay: TimeInterval = 0.7

    let language: SyllablesLanguage
    let words: [SyllablesWord]

    @Published private(set) var progress: SyllablesProgress
    @Published private(set) var word: SyllablesWord?
    /// Counts the words shown: a new card each time (Android adds a new PictureCardView for each word).
    @Published private(set) var wordNumber = 0
    /// The answers on the screen (3 or 4): built again with each word, from the level at that time.
    @Published private(set) var answerStates: [SyllablesPieces.AnswerState] = []
    @Published private(set) var answerScales: [LetterBridgeChannel] = []
    @Published private(set) var answerRotations: [LetterBridgeChannel] = []
    /// The instruction shown: the guided one at level 1 (set with each word, as Android's instruction text).
    @Published private(set) var showsGuidedInstruction = true
    @Published private(set) var cardScale: LetterBridgeChannel = .fixed(1)
    @Published private(set) var cardOpacity: LetterBridgeChannel = .fixed(1)
    /// 0 = the word joined, 1 = split into its parts.
    @Published private(set) var split: LetterBridgeChannel = .fixed(0)
    /// The part being clapped (-1 for none).
    @Published private(set) var lit = -1
    @Published private(set) var burst: LetterBridgeChannel = .fixed(1)
    /// Minik's hop at each clap: up by this part of his height, and his scale.
    @Published private(set) var minikLift: LetterBridgeChannel = .fixed(0)
    @Published private(set) var minikScale: LetterBridgeChannel = .fixed(1)
    @Published private(set) var pillStars = 0
    @Published private(set) var pillPop: SyllablesPillPop?
    @Published private(set) var confetti: SyllablesConfetti?
    @Published private(set) var celebration: SyllablesCelebration?
    /// Something moves: the screen draws every frame until it stops.
    @Published private(set) var isAnimating = false

    var interfaceLocale: InterfaceLocaleID = .english
    var onAttempt: (SyllablesAttempt) -> Void

    private(set) var layout: SyllablesLayout?
    private let store: SyllablesStore
    private var generator: LetterBridgeRandom
    private let speech: SyllablesSpeech?
    private let sounds: SyllablesSounds?
    /// False for the QA screens and the tests: nothing is said and no speech-and-claps run starts by itself.
    private let speaks: Bool
    private let chain = SyllablesSpeechChain()
    private var recent: [String]
    private var bag: [Int] = []
    private var lastCount: Int?
    private var wrongTries = 0
    private var answered = false
    /// Speech waits while the level-up message is open; it starts when the message closes.
    private var speakAfterDialog = false
    private var spokeInstruction = false
    private var started = false
    private var stopped = false
    private var tasks: [Int: Task<Void, Never>] = [:]
    private var nextTaskID = 0
    private var animationUntil = Date.distantPast
    private var animationTask: Task<Void, Never>?

    /// - Parameter playsMedia: false for the QA screens and the tests: no speech, sounds or speech-and-claps runs.
    init(
        language: SyllablesLanguage,
        store: SyllablesStore,
        words: [SyllablesWord]? = nil,
        generator: LetterBridgeRandom = LetterBridgeRandom(),
        playsMedia: Bool = true,
        onAttempt: @escaping (SyllablesAttempt) -> Void = { _ in }
    ) {
        self.language = language
        self.store = store
        self.words = words ?? SyllablesWords.forLanguage(language)
        self.generator = generator
        self.onAttempt = onAttempt
        speaks = playsMedia
        progress = store.loadProgress()
        recent = store.loadRecent()
        speech = playsMedia ? SyllablesSpeech() : nil
        sounds = playsMedia ? SyllablesSounds() : nil
        pillStars = progress.stars
    }

    /// The first word, when the screen opens.
    func startIfNeeded() {
        guard !started, !stopped else { return }
        started = true
        nextWord(speak: true)
    }

    func updateLayout(_ newLayout: SyllablesLayout) {
        layout = newLayout
    }

    // MARK: - Words

    private func nextWord(speak: Bool) {
        guard !stopped else { return }
        stopChain()
        let next = SyllablesRules.nextCount(bag: bag, last: lastCount, maxCount: progress.maxCount, using: &generator)
        bag = next.bag
        lastCount = next.count
        let picked = SyllablesRules.pickWord(words: words, count: next.count, recent: recent, using: &generator)
        word = picked
        wordNumber += 1
        recent = SyllablesRules.rememberRecent(recent, word: picked)
        store.saveRecent(recent)
        wrongTries = 0
        answered = false

        split = .fixed(0)
        lit = -1
        let answers = progress.maxCount
        answerStates = Array(repeating: .normal, count: answers)
        answerScales = Array(repeating: .fixed(1), count: answers)
        answerRotations = Array(repeating: .fixed(0), count: answers)
        setPill(progress.stars, animateNew: false)
        showsGuidedInstruction = progress.guided

        // The new card: from 85% and transparent to full, 260 ms, OvershootInterpolator(1.4).
        let now = Date()
        cardScale = .tween(from: 0.85, to: 1, start: now, duration: 0.26, easing: .overshoot(1.4))
        cardOpacity = .tween(from: 0, to: 1, start: now, duration: 0.26, easing: .overshoot(1.4))
        animate(until: now.addingTimeInterval(0.26))

        if speak && speaks {
            let withInstruction = !spokeInstruction
            spokeInstruction = true
            // iOS: tied to this word's chain. On Android this step was not, so a right answer within 0.45 s had its
            // claps cancelled by it and the game waited for ever (no next word).
            let step = chain.guarded { [weak self] in self?.speakWord(withInstruction: withInstruction) }
            after(Self.speechDelay) { _ in step() }
        }
    }

    // MARK: - Taps

    /// The picture or the word: the word again, without claps.
    func tapWord() {
        speakWord(withInstruction: false, claps: false)
    }

    /// The speaker: the instruction, the word, and at level 1 its claps.
    func tapSpeaker() {
        speakWord(withInstruction: true)
    }

    /// Answer `count` (1 to 4) tapped.
    func answer(_ count: Int) {
        let index = count - 1
        guard let w = word, !answered, !stopped, answerStates.indices.contains(index) else { return }
        // A tried answer is done; one still red from a wrong tap is the same answer again (Android counted it as
        // another wrong answer: the streak, the daily count and the hint again).
        guard answerStates[index] == .normal else { return }
        stopChain()
        let firstTry = wrongTries == 0
        if count == w.count {
            answered = true
            answerStates[index] = .right
            pop(index)
            sounds?.play(.success)
            onAttempt(SyllablesAttempt(
                word: w, chosen: count, isCorrect: true, attemptIndex: wrongTries + 1,
                level: progress.level, guided: progress.guided
            ))
            let result = progress.afterWord(firstTry: firstTry)
            progress = result.progress
            store.saveProgress(progress)
            if result.earnedStar {
                setPill(result.change == .none ? progress.stars : SyllablesRules.rightPerLevel, animateNew: true)
            }
            let number = wordNumber
            // The parts clapped once more (at level 1 the child just heard them), then what comes next.
            let next: @MainActor (SyllablesGame) -> Void = { game in
                game.after(Self.nextWordDelay) { game in
                    guard game.wordNumber == number else { return }
                    game.afterRight(result.change)
                }
            }
            if split.value(at: Date()) >= 1 {
                next(self)
            } else {
                let step = chain.guarded { [weak self] in
                    self?.claps(slow: false) { game in next(game) }
                }
                after(Self.speechDelay) { _ in step() }
            }
        } else {
            wrongTries += 1
            answerStates[index] = .wrong
            let now = Date()
            answerRotations[index] = .keyframes(values: [0, -8, 8, -5, 5, 0], start: now, duration: 0.38, easing: .accelerateDecelerate)
            animate(until: now.addingTimeInterval(0.38))
            let number = wordNumber
            after(Self.triedDelay) { game in
                guard game.wordNumber == number, !game.answered,
                      game.answerStates.indices.contains(index), game.answerStates[index] == .wrong else { return }
                game.answerStates[index] = .tried
            }
            onAttempt(SyllablesAttempt(
                word: w, chosen: count, isCorrect: false, attemptIndex: wrongTries,
                level: progress.level, guided: progress.guided
            ))
            // The hint: the word, then its parts clapped slowly.
            after(Self.speechDelay) { game in
                guard game.wordNumber == number, !game.answered else { return }
                game.speakWord(withInstruction: false, claps: true, slow: true)
            }
        }
    }

    private func afterRight(_ change: SyllablesProgress.Change) {
        switch change {
        case .none:
            nextWord(speak: true)
        case .fullPill:
            startConfetti(seconds: 2)
            sounds?.play(.levelUp)
            nextWord(speak: true)
        case .levelUp:
            sounds?.play(.levelUp)
            startConfetti(seconds: 2.5)
            nextWord(speak: false)
            speakAfterDialog = true
            celebration = .levelUp(progress.level)
        case .finished:
            // The last level is done: the celebration of a level up (the owner, 2026-12-15: no more dance video),
            // then the mix.
            nextWord(speak: false)
            sounds?.play(.levelUp)
            startConfetti(seconds: 2.5)
            speakAfterDialog = true
            celebration = .finished
        }
    }

    /// The level-up message was closed: the instruction and the word after 0.3 s.
    func closeCelebration() {
        celebration = nil
        guard speakAfterDialog else { return }
        speakAfterDialog = false
        if speaks {
            after(Self.afterDialog) { $0.speakWord(withInstruction: true) }
        }
    }

    /// Android pop: 1.12 in 130 ms, then back in 160 ms.
    private func pop(_ index: Int) {
        guard answerScales.indices.contains(index) else { return }
        let now = Date()
        let current = answerScales[index].value(at: now)
        answerScales[index] = .steps(from: current, start: now, steps: [
            LetterBridgeStep(to: 1.12, duration: 0.13, easing: .accelerateDecelerate),
            LetterBridgeStep(to: 1, duration: 0.16, easing: .accelerateDecelerate)
        ])
        animate(until: answerScales[index].end)
    }

    private func setPill(_ stars: Int, animateNew: Bool) {
        let old = pillStars
        pillStars = min(max(stars, 0), SyllablesRules.rightPerLevel)
        if animateNew && pillStars > old {
            let now = Date()
            pillPop = SyllablesPillPop(
                index: pillStars - 1,
                scale: .tween(from: 0.2, to: 1, start: now, duration: 0.52, easing: .overshoot(3))
            )
            animate(until: now.addingTimeInterval(0.52))
        } else {
            pillPop = nil
        }
    }

    private func startConfetti(seconds: Double) {
        let shower = SyllablesConfetti(start: Date(), seconds: seconds)
        confetti = shower
        after(ToyStoreConfettiView.lifetime(seconds: seconds)) { game in
            if game.confetti == shower { game.confetti = nil }
        }
    }

    // MARK: - Speech and claps

    private func stopChain() {
        chain.next()
        speech?.stop()
        if lit != -1 { lit = -1 }
    }

    /// Says one thing, then runs `then` (also if the voice never reports the end, after `maxWait`), unless a newer
    /// chain started meanwhile.
    private func say(
        maxWait: TimeInterval,
        _ start: @MainActor (SyllablesSpeech, @escaping () -> Void) -> Void,
        then: @escaping @MainActor (SyllablesGame) -> Void
    ) {
        let id = chain.current
        let once = SyllablesOnce()
        let next: @MainActor () -> Void = { [weak self] in
            guard let self, !once.done, !self.stopped, self.chain.isCurrent(id) else { return }
            once.done = true
            then(self)
        }
        if let speech {
            start(speech) {
                Task { @MainActor in next() }
            }
        }
        after(maxWait) { _ in next() }
    }

    /// The instruction (interface language) if `withInstruction`, then the word (learning language), then, when
    /// `claps` (by default only at level 1, before the answer), its parts clapped one by one.
    func speakWord(withInstruction: Bool, claps: Bool? = nil, slow: Bool = false) {
        guard let w = word, !stopped else { return }
        let withClaps = claps ?? (progress.guided && !answered)
        stopChain()
        let rate: Float = slow ? SyllablesSpeech.slowRate : 1
        let sayWord: @MainActor (SyllablesGame) -> Void = { game in
            game.say(maxWait: Self.wordMaxWait, { speech, done in
                speech.sayWord(w, rate: rate, completion: done)
            }, then: { game in
                guard withClaps else { return }
                // Tied to this run: a right answer during this pause must not let these claps start too (90e94c1).
                let step = game.chain.guarded { [weak game] in game?.claps(slow: slow) { _ in } }
                game.after(slow ? Self.partGapSlow : Self.partGap) { _ in step() }
            })
        }
        if withInstruction {
            let guided = progress.guided
            let key = SyllablesCopy.instructionKey(guided: guided)
            let locale = interfaceLocale
            say(maxWait: Self.instructionMaxWait, { speech, done in
                speech.sayInterface(locale.text(key), english: InterfaceLocaleID.english.text(key), locale: locale, completion: done)
            }, then: { game in
                // iOS: tied to its chain (on Android this step was not, so a tap in these 0.25 s could have the word
                // and its claps said over the new run).
                let step = game.chain.guarded { [weak game] in
                    if let game { sayWord(game) }
                }
                game.after(Self.afterInstruction) { _ in step() }
            })
        } else {
            sayWord(self)
        }
    }

    /// Minik claps each part: it lights up, a clap sounds, and the part is said.
    private func claps(slow: Bool, then: @escaping @MainActor (SyllablesGame) -> Void) {
        guard let w = word, !stopped else { return }
        let id = chain.current
        setSplit(true)
        after(Self.clapsDelay) { game in
            game.clapPart(0, of: w, chain: id, slow: slow, then: then)
        }
    }

    private func clapPart(_ i: Int, of w: SyllablesWord, chain id: Int, slow: Bool, then: @escaping @MainActor (SyllablesGame) -> Void) {
        guard chain.isCurrent(id), !stopped else { return }
        guard i < w.count else {
            lit = -1
            then(self)
            return
        }
        lit = i
        clap()
        after(Self.clapToSpeech) { game in
            guard game.chain.isCurrent(id) else { return }
            game.say(maxWait: Self.partMaxWait, { speech, done in
                speech.sayPart(w, index: i, rate: slow ? SyllablesSpeech.slowRate : 1, completion: done)
            }, then: { game in
                game.after(slow ? Self.partGapSlow : Self.partGap) { game in
                    game.clapPart(i + 1, of: w, chain: id, slow: slow, then: then)
                }
            })
        }
    }

    /// The clap sound, the burst of rays, and Minik's hop (up 6% of his height and to 104% in 110 ms, back in 170 ms).
    private func clap() {
        sounds?.play(.clap)
        let now = Date()
        burst = .tween(from: 0, to: 1, start: now, duration: 0.42, easing: .decelerate)
        minikLift = .steps(from: 0, start: now, steps: [
            LetterBridgeStep(to: -0.06, duration: 0.11, easing: .accelerateDecelerate),
            LetterBridgeStep(to: 0, duration: 0.17, easing: .accelerateDecelerate)
        ])
        minikScale = .steps(from: minikScale.value(at: now), start: now, steps: [
            LetterBridgeStep(to: 1.04, duration: 0.11, easing: .accelerateDecelerate),
            LetterBridgeStep(to: 1, duration: 0.17, easing: .accelerateDecelerate)
        ])
        animate(until: now.addingTimeInterval(0.42))
    }

    /// The parts move apart (260 ms, decelerating).
    private func setSplit(_ apart: Bool) {
        let target: CGFloat = apart ? 1 : 0
        let now = Date()
        let current = split.value(at: now)
        guard current != target else {
            split = .fixed(target)
            return
        }
        split = .tween(from: current, to: target, start: now, duration: 0.26, easing: .decelerate)
        animate(until: split.end)
    }

    // MARK: - Leaving

    /// Leaving the game: every sound, sentence and timer stops.
    func stop() {
        stopped = true
        chain.next()
        for task in tasks.values { task.cancel() }
        tasks.removeAll()
        animationTask?.cancel()
        speech?.stop()
        sounds?.stop()
    }

    // MARK: - Helpers

    private func after(_ seconds: TimeInterval, _ action: @escaping @MainActor (SyllablesGame) -> Void) {
        guard !stopped else { return }
        nextTaskID += 1
        let id = nextTaskID
        tasks[id] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            self.tasks[id] = nil
            guard !self.stopped else { return }
            action(self)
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

    /// Minik clapping part `part` of the word: the word split, the part lit, the rays out.
    func qaShowClap(part: Int) {
        guard let w = word else { return }
        split = .fixed(1)
        lit = min(max(part, 0), w.count - 1)
        burst = .fixed(0.3)
        minikLift = .fixed(-0.04)
        minikScale = .fixed(1.03)
    }

    /// A wrong answer, still red: the first answer that is not the word's count.
    func qaShowWrong() {
        guard let w = word, let index = answerStates.indices.first(where: { $0 + 1 != w.count }) else { return }
        wrongTries = 1
        answerStates[index] = .wrong
        answerRotations[index] = .fixed(-5)
    }

    /// The right answer: green, the word split, and the new star in the pill.
    func qaShowRight() {
        guard let w = word, answerStates.indices.contains(w.count - 1) else { return }
        answered = true
        answerStates[w.count - 1] = .right
        split = .fixed(1)
        lit = -1
        pillStars = min(progress.stars + 1, SyllablesRules.rightPerLevel)
        pillPop = nil
    }

    /// A full star pill in the mix: the right answer with its confetti.
    func qaShowFullPill() {
        qaShowRight()
        pillStars = SyllablesRules.rightPerLevel
        confetti = SyllablesConfetti(start: Date(), seconds: 2)
    }

    func qaShowCelebration(_ shown: SyllablesCelebration) {
        confetti = SyllablesConfetti(start: Date(), seconds: 2.5)
        celebration = shown
    }
}

/// The game's catalog keys that depend on its state.
enum SyllablesCopy {
    /// Android instructionRes(): the guided instruction at level 1, the other one after it.
    static func instructionKey(guided: Bool) -> String.LocalizationValue {
        guided ? "syllables.instruction.guided" : "syllables.instruction.alone"
    }
}

/// A flag a closure pair shares: the first of "the voice ended" and "the longest wait is over" wins.
final class SyllablesOnce {
    var done = false
}
