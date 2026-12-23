import SwiftUI
import UIKit

// Android CatchGameFragment (f322517): the tasks, the flying Minik and their float, the taps, the progress, the
// panels ("continue or start over", a level's end, a focused round's end), the sounds and the speech. CatchGameView
// draws what this model holds. Learning Progress's focused round (a560ac0): CatchRules.focusedTask, six tasks that
// never touch the child's level or progress.

/// The title and the instruction, styled at the layout's scale (Android catchTitle and catchInstruction).
struct CatchScreenTexts: Equatable {
    var title: ToyStoreStyledText
    var instruction: ToyStoreStyledText
    /// The widths the texts are drawn at (Android's balanced line breaks), centred in their boxes.
    var titleWidth: CGFloat
    var instructionWidth: CGFloat
    /// A text moved so its letters' body is in the middle of its box (UI rule 1, measured by TextInk).
    var titleOffset: CGFloat
    var instructionOffset: CGFloat
}

/// The games' texts as fragment_catch_game.xml and the panels set them: Fredoka, centred, includeFontPadding off.
enum CatchTextStyle {
    static func color(_ value: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }

    static func styled(_ string: String, font: UIFont, color: UIColor, lineSpacing: CGFloat = 0, rtl: Bool) -> ToyStoreStyledText {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.baseWritingDirection = rtl ? .rightToLeft : .leftToRight
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineSpacing = lineSpacing
        return ToyStoreStyledText(attributed: NSAttributedString(string: string, attributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ]))
    }

    /// The sign's title: Fredoka Bold 23 sp, #4A2C9A.
    static func title(_ string: String, scale: CGFloat, fontScale: CGFloat, rtl: Bool) -> ToyStoreStyledText {
        styled(string, font: ToyStoreFonts.bold(23 * scale * fontScale), color: color(0x4A2C9A), rtl: rtl)
    }

    /// The bubble's instruction: Fredoka Bold 18 sp, #3D4380, lineSpacingExtra 2 dp.
    static func instruction(_ string: String, scale: CGFloat, fontScale: CGFloat, rtl: Bool) -> ToyStoreStyledText {
        styled(string, font: ToyStoreFonts.bold(18 * scale * fontScale), color: color(0x3D4380), lineSpacing: 2, rtl: rtl)
    }

    /// A panel's heading: Fredoka Bold 24 sp, #2E2A6B.
    static func heading(_ string: String, scale: CGFloat, fontScale: CGFloat, rtl: Bool) -> ToyStoreStyledText {
        styled(string, font: ToyStoreFonts.bold(24 * scale * fontScale), color: color(0x2E2A6B), rtl: rtl)
    }

    /// "Or choose a level:": Fredoka Medium 17 sp, #3D4380.
    static func label(_ string: String, scale: CGFloat, fontScale: CGFloat, rtl: Bool) -> ToyStoreStyledText {
        styled(string, font: ToyStoreFonts.medium(17 * scale * fontScale), color: color(0x3D4380), rtl: rtl)
    }
}

/// One flying Minik: the card it carries, its flying thing and its picture of Minik.
struct CatchFlyer: Identifiable, Equatable {
    /// Its index in the task's choices.
    let id: Int
    let item: CatchItem
    let vehicle: CatchVehicle
    let variant: Int
    let picture: String
    /// Set when the Minik gets its place: it looks towards the middle of the sky.
    var facingLeft = false
}

/// Where and how a flyer is drawn at one moment (its centre, in the play area's points).
struct CatchFlyerMotion: Equatable {
    let x: CGFloat
    let y: CGFloat
    let scale: CGFloat
    let alpha: CGFloat
    /// Degrees.
    let rotation: CGFloat
}

/// Android SparkleView.burst: `stars` stars fly `radius` out from (`x`, `y`).
struct CatchSparkleBurst: Hashable {
    let x: CGFloat
    let y: CGFloat
    let radius: CGFloat
    let stars: Int
    let start: Date
}

struct CatchConfetti: Hashable {
    let start: Date
    let seconds: Double
}

/// The progress bar's fill, growing smoothly (650 ms, decelerating) after a right answer, and the level badge.
struct CatchProgressBar: Equatable {
    var from: CGFloat = 0
    var to: CGFloat = 0
    var start: Date?
    var level = CatchRules.minLevel

    func fraction(at date: Date) -> CGFloat {
        guard let start else { return to }
        let t = min(1, max(0, date.timeIntervalSince(start) / CatchGame.progressSeconds))
        return from + (to - from) * CGFloat(1 - (1 - t) * (1 - t))
    }
}

/// The panels over the game: "continue or start over" when a child who has played opens it, a level's end, and the
/// end of a Learning Progress focused round (Android Panel.FOCUS_END).
enum CatchPanelKind: Equatable {
    case resume
    case levelEnd(finished: Int)
    case focusEnd
}

struct CatchPanelButton: Equatable, Identifiable {
    enum Action: Equatable {
        case continueLevel
        case startOver
        case nextLevel
        case playAgain
        /// The focused round's end: practise the letters again, or go on with the child's own level.
        case focusAgain
        case focusContinue
    }

    let action: Action
    let label: String
    let face: UInt32
    let lip: UInt32
    let box: CatchBox

    var id: String { label }
}

/// The panel's places (Android layoutPanel): the card, Minik over its top, the heading, the buttons, "or choose a
/// level" and the five level bubbles in reading order.
struct CatchPanelLayout: Equatable {
    let card: CatchBox
    let radius: CGFloat
    let minik: CatchBox
    let picture: String
    let heading: ToyStoreStyledText
    let headingBox: CatchBox
    let headingWidth: CGFloat
    let headingOffset: CGFloat
    let buttons: [CatchPanelButton]
    let label: ToyStoreStyledText
    let labelBox: CatchBox
    let labelWidth: CGFloat
    let labelOffset: CGFloat
    /// Level n's bubble at index n - 1.
    let bubbles: [CatchBox]
}

@MainActor
final class CatchGame: ObservableObject {
    /// Android NEXT_TASK_MS, LEVEL_END_MS, POP_IN_MS, POP_IN_STAGGER_MS and FIRST_SPEECH_MS.
    static let nextTaskSeconds: Double = 2.6
    static let levelEndSeconds: Double = 1.7
    static let popInSeconds: Double = 0.65
    static let popInStaggerSeconds: Double = 0.11
    static let firstSpeechSeconds: Double = 0.45
    /// A panel speaks 250 ms after it opens.
    static let panelSpeechSeconds: Double = 0.25
    static let progressSeconds: Double = 0.65
    /// FlyerView.WOBBLE_MS and SparkleView.LIFE_MS.
    static let wobbleSeconds: Double = 0.48
    static let sparkleSeconds: Double = 0.9
    static let levelConfettiSeconds: Double = 2.5
    /// A focused round's end: confetti.start(2f).
    static let focusConfettiSeconds: Double = 2

    let kind: CatchGameKind
    let mode: CatchMode
    let learnsHebrew: Bool

    @Published private(set) var progress: CatchProgress
    @Published private(set) var task: CatchTask?
    @Published private(set) var layout: CatchLayout?
    @Published private(set) var texts: CatchScreenTexts?
    @Published private(set) var flyers: [CatchFlyer] = []
    @Published private(set) var paths: [CatchFlyerPath] = []
    @Published private(set) var flyerSide: CGFloat = 0
    @Published private(set) var taskStart = Date()
    @Published private(set) var busy = false
    /// The right Minik and when it was tapped (it grows and comes back; the others fade).
    @Published private(set) var rightTap: (index: Int, start: Date)?
    @Published private(set) var wobbles: [Int: Date] = [:]
    @Published private(set) var sparkles: [CatchSparkleBurst] = []
    @Published private(set) var confetti: CatchConfetti?
    @Published private(set) var panel: CatchPanelKind?
    @Published private(set) var panelLayout: CatchPanelLayout?
    @Published private(set) var shownInstruction: CatchInstruction
    @Published private(set) var progressBar = CatchProgressBar()
    /// A Learning Progress focused round (the letter, or the pair the child mixes up): its tasks never touch
    /// `progress`. Nil for the game as usual, and after "continue" or a level bubble at its end.
    @Published private(set) var focus: LearningFocus? = nil
    /// The focused round's tasks done, of CatchRules.focusTasks.
    @Published private(set) var focusDone = 0
    /// QA screens only: the animations stop once the scene is set. A still picture is all a screenshot needs, and
    /// the flying Minik at 60 frames a second kept the CI simulators (drawing without a GPU) too busy to answer:
    /// catch scenes took minutes each on the iPad and runs hit their time limit (50458994743, 50469892242).
    @Published private(set) var stillForQA = false

    var onAnswer: (CatchGameAnswer) -> Void
    /// The parents' "encouragement messages" (the hub's languageEncouragementEnabled): off, a right answer says only
    /// what was found.
    var encouragement = true
    /// Called once, when the game first has its screen (the QA screens set their state then).
    var onReady: (@MainActor (CatchGame) -> Void)?

    private let store: CatchProgressStoring
    private let random: CatchRandom
    private let speaks: Bool
    private let resumes: Bool
    private let autoAdvance: Bool
    private let learnedVoiceTag: String
    private let voice = CatchGameVoiceOutput()
    private let sounds = CatchGameSounds()
    private let instructions = CatchInstructionMemory()
    private var wrongTaps = 0
    private var tryAgainIndex = 0
    private var finishedLevel = CatchRules.minLevel
    private var heldWobble: Int?
    /// Every task and panel gets a new number; a delayed step of an older one does nothing.
    private var generation = 0
    private var pending: [Task<Void, Never>] = []
    private var started = false
    private var size: CGSize = .zero
    private var fontScale: CGFloat = 1
    private(set) var locale: InterfaceLocaleID = .english
    private(set) var speech: CatchGameSpeech

    /// `learnedLanguage`: the language the child learns (Hebrew letters and Hebrew numbers and shapes when it is
    /// Hebrew; English otherwise; Minik Plus English passes English). `seed` repeats the tasks (QA screens);
    /// `speaks` false keeps the game quiet; `resumes` false skips "continue or start over"; `autoAdvance` false
    /// keeps a right answer on the screen (QA screens). `focus`: a Learning Progress suggestion's focused round, taken
    /// only by Catch the Letters, for letters of the language the child learns (Android ARG_FOCUS).
    init(
        kind: CatchGameKind,
        learnedLanguage: LanguageIdentifier,
        store: CatchProgressStoring = CatchUserDefaultsProgressStore(),
        seed: UInt64? = nil,
        speaks: Bool = true,
        resumes: Bool = true,
        autoAdvance: Bool = true,
        focus: LearningFocus? = nil,
        onAnswer: @escaping (CatchGameAnswer) -> Void = { _ in }
    ) {
        let hebrew = learnedLanguage == .hebrew
        self.kind = kind
        self.mode = CatchMode.of(kind, learnsHebrew: hebrew)
        self.learnsHebrew = hebrew
        self.store = store
        self.random = CatchRandom(seed: seed ?? UInt64.random(in: 1...UInt64.max))
        self.speaks = speaks
        self.resumes = resumes
        self.autoAdvance = autoAdvance
        self.onAnswer = onAnswer
        self.learnedVoiceTag = LearningSpeechVoiceLocale.identifier(for: learnedLanguage)
        let mode = CatchMode.of(kind, learnsHebrew: hebrew)
        let saved = CatchProgress.parse(store.load(kind, learnsHebrew: hebrew), mode: mode)
        self.progress = saved
        self.shownInstruction = CatchGameCopy.defaultInstruction(mode)
        self.speech = CatchGameSpeech(screen: .english, learnsHebrew: hebrew, learnedVoiceTag: LearningSpeechVoiceLocale.identifier(for: learnedLanguage))
        self.focus = Self.acceptedFocus(focus, kind: kind, mode: mode, level: saved.level)
    }

    var copy: CatchGameCopy { CatchGameCopy(locale: locale) }
    var isRTL: Bool { locale.layoutDirection == .rightToLeft }

    /// Android onViewCreated: only Catch the Letters takes a focus, a CATCH_LETTERS one with a letter of `mode`.
    static func acceptedFocus(_ focus: LearningFocus?, kind: CatchGameKind, mode: CatchMode, level: Int) -> LearningFocus? {
        guard let focus, kind == .letters, focus.game == .catchLetters,
              CatchRules.focusedTask(mode, level: level, focus: focus.items, known: focus.known, index: 0,
                                     random: CatchRandom(seed: 1)) != nil else { return nil }
        return focus
    }

    // MARK: The screen

    /// The play area's size (inside the safe area), the device's text size and the screen's language.
    func update(size: CGSize, fontScale: CGFloat, locale: InterfaceLocaleID) {
        let localeChanged = locale != self.locale
        guard size != self.size || fontScale != self.fontScale || localeChanged || !started else { return }
        self.size = size
        self.fontScale = fontScale
        if localeChanged || !started {
            self.locale = locale
            speech = CatchGameSpeech(screen: locale, learnsHebrew: learnsHebrew, learnedVoiceTag: learnedVoiceTag)
        }
        guard size.width > 0, size.height > 0 else { return }
        if !started {
            started = true
            // Android doOnLayout: a child who has played chooses to continue or start over (not in a focused round).
            if focus == nil && resumes && progress.hasPlayed {
                showPanel(.resume)
            } else {
                startTask()
            }
            onReady?(self)
            onReady = nil
        } else {
            applyLayout()
        }
    }

    /// Android onDestroyView: the timers, the speech and the sounds stop.
    func stop() {
        pending.forEach { $0.cancel() }
        pending.removeAll()
        voice.stop()
        sounds.stop()
    }

    private func after(_ seconds: Double, _ action: @escaping @MainActor (CatchGame) -> Void) {
        let task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
        pending.removeAll { $0.isCancelled }
        pending.append(task)
    }

    /// Android applyLayout: CatchGeometry for the size, the task's prompt and its Minik, measuring the real texts.
    private func applyLayout() {
        guard size.width > 0, size.height > 0 else { return }
        let rtl = isRTL
        let copy = self.copy
        let titleString = copy.title(mode)
        let instructionString = copy.instruction(shownInstruction)
        let fontScale = self.fontScale
        var cache: [CGFloat: (title: ToyStoreStyledText, instruction: ToyStoreStyledText)] = [:]
        func styles(_ scale: CGFloat) -> (title: ToyStoreStyledText, instruction: ToyStoreStyledText) {
            if let cached = cache[scale] { return cached }
            let made = (
                title: CatchTextStyle.title(titleString, scale: scale, fontScale: fontScale, rtl: rtl),
                instruction: CatchTextStyle.instruction(instructionString, scale: scale, fontScale: fontScale, rtl: rtl)
            )
            cache[scale] = made
            return made
        }
        let t = task
        let characters = t?.choices.count ?? CatchRules.level(mode, progress.level).characters
        let l = CatchGeometry.layout(
            width: size.width,
            height: size.height,
            rtl: rtl,
            prompt: CatchPromptShape(t?.prompt),
            count: t?.count ?? 0,
            characters: characters
        ) { kind, width, scale in
            let all = styles(scale)
            switch kind {
            case .title: return ToyStoreTextMeasure.height(all.title, width: width)
            case .instruction: return ToyStoreTextMeasure.height(all.instruction, width: width)
            }
        }
        let chosen = styles(l.scale)
        let titleWidth = ToyStoreTextMeasure.balancedWidth(chosen.title, width: l.title.width)
        let instructionWidth = ToyStoreTextMeasure.balancedWidth(chosen.instruction, width: l.instruction.width)
        texts = CatchScreenTexts(
            title: chosen.title,
            instruction: chosen.instruction,
            titleWidth: titleWidth,
            instructionWidth: instructionWidth,
            titleOffset: TextInk.bodyOffset(chosen.title.attributed, width: titleWidth, height: l.title.height),
            instructionOffset: TextInk.bodyOffset(chosen.instruction.attributed, width: instructionWidth, height: l.instruction.height)
        )
        let previousPlay = layout?.play
        layout = l
        // A new sky (another size, or texts of another height): the Minik get new cells in it.
        if let t, previousPlay != l.play || paths.count != flyers.count {
            placeFlyers(l, t)
        }
        if panel != nil { layoutPanel() }
    }

    // MARK: Tasks

    /// Android startTask: the next task of the level (or of the focused round), its Minik popping in, its words after
    /// 450 ms.
    func startTask() {
        startTask(picking: { game in
            if let f = game.focus,
               let focused = CatchRules.focusedTask(game.mode, level: game.progress.level, focus: f.items, known: f.known,
                                                    index: game.focusDone, random: game.random) {
                return focused
            }
            return CatchRules.pickTask(game.mode, game.progress, game.random)
        })
    }

    private func startTask(picking pick: (CatchGame) -> CatchTask) {
        hidePanel()
        generation += 1
        let next = pick(self)
        task = next
        wrongTaps = 0
        busy = false
        rightTap = nil
        wobbles = [:]
        heldWobble = nil
        shownInstruction = CatchInstruction.of(next)
        if focus != nil {
            setProgress(done: focusDone, tasks: CatchRules.focusTasks, level: progress.level, animate: false)
        } else {
            let spec = CatchRules.level(mode, progress.level)
            setProgress(done: progress.done, tasks: spec.tasks, level: progress.level, animate: false)
        }
        flyers = makeFlyers(next)
        paths = []
        applyLayout()
        let current = generation
        after(Self.firstSpeechSeconds) { game in
            guard game.generation == current, game.panel == nil else { return }
            game.speakTask()
        }
    }

    /// One Minik per choice, each on another flying thing, the pictures of Minik taking turns.
    private func makeFlyers(_ t: CatchTask) -> [CatchFlyer] {
        let vehicles = random.shuffled(CatchVehicle.allCases)
        let pictures = CatchPainter.minikPictures
        let pictureStart = random.nextInt(max(1, pictures.count))
        var made: [CatchFlyer] = []
        for (i, item) in t.choices.enumerated() {
            made.append(CatchFlyer(
                id: i,
                item: item,
                vehicle: vehicles[i % vehicles.count],
                variant: random.nextInt(3),
                picture: pictures[(pictureStart + i) % max(1, pictures.count)]
            ))
        }
        return made
    }

    /// Each Minik gets its own cell of the sky (a new arrangement every task) and a gentle float inside it.
    private func placeFlyers(_ l: CatchLayout, _ t: CatchTask) {
        let spec = CatchRules.level(mode, t.level)
        let options = CatchGeometry.bestCells(l.play, flyers.count, l.scale)
        guard !options.isEmpty else {
            paths = []
            return
        }
        let cells = options[random.nextInt(options.count)]
        let order = random.shuffled(Array(cells.cells.indices))
        var made: [CatchFlyerPath] = []
        for i in flyers.indices where i < order.count {
            made.append(CatchGeometry.path(cells.cells[order[i]], cells.side, spec.speed, random))
        }
        var turned = flyers
        for i in turned.indices where i < made.count {
            // A Minik looks towards the middle of the sky.
            let homeX = made[i].homeX
            turned[i].facingLeft = homeX > l.play.centerX + 1 || (homeX >= l.play.centerX - 1 && random.nextBool())
        }
        flyers = turned
        flyerSide = cells.side
        paths = made
        taskStart = Date()
    }

    /// Flyer `index` at `date`: on its float, popping in one after the other at the task's start (alpha, and a scale
    /// from 0.6 that overshoots a little), the right one growing to 1.22 and back, the others fading to 0.45, a
    /// wrong one shaking its head.
    func motion(_ index: Int, at date: Date) -> CatchFlyerMotion? {
        guard index >= 0, index < paths.count else { return nil }
        let p = paths[index]
        let seconds = max(0, date.timeIntervalSince(taskStart))
        let pop = min(1, max(0, (seconds - Double(index) * Self.popInStaggerSeconds) / Self.popInSeconds))
        var alpha = CGFloat(pop)
        var scale = 0.6 + 0.4 * Self.backOut(CGFloat(pop))
        if let rightTap {
            let t = date.timeIntervalSince(rightTap.start)
            if rightTap.index == index {
                if t < 0.22 {
                    scale = 1 + 0.22 * Self.accelerateDecelerate(max(0, t) / 0.22)
                } else if t < 0.48 {
                    scale = 1.22 - 0.22 * Self.accelerateDecelerate((t - 0.22) / 0.26)
                } else {
                    scale = 1
                }
            } else {
                alpha = min(alpha, 1 - 0.55 * Self.accelerateDecelerate(min(1, max(0, t) / 0.3)))
            }
        }
        return CatchFlyerMotion(
            x: p.x(seconds),
            y: p.y(seconds),
            scale: scale,
            alpha: alpha,
            rotation: p.tilt(seconds) + wobbleAngle(index, at: date)
        )
    }

    /// Android FlyerView.wobbleAngle: sin(4πt) · 9° · (1 - t) over 480 ms.
    private func wobbleAngle(_ index: Int, at date: Date) -> CGFloat {
        if heldWobble == index { return CGFloat(sin(0.125 * 4 * Double.pi) * 9 * 0.875) }
        guard let start = wobbles[index] else { return 0 }
        let t = date.timeIntervalSince(start) / Self.wobbleSeconds
        guard t >= 0, t <= 1 else { return 0 }
        return CGFloat(sin(t * 4 * Double.pi) * 9 * (1 - t))
    }

    static func backOut(_ t: CGFloat) -> CGFloat {
        let c: CGFloat = 1.70158
        let u = t - 1
        return 1 + (c + 1) * u * u * u + c * u * u
    }

    /// Android's AccelerateDecelerateInterpolator (ViewPropertyAnimator's default).
    static func accelerateDecelerate(_ t: Double) -> CGFloat {
        CGFloat(cos((min(1, max(0, t)) + 1) * Double.pi) / 2 + 0.5)
    }

    // MARK: Answers

    /// Android onFlyerTapped: every tap is reported (points, streak, Progress & Statistics); the right Minik
    /// sparkles, the level's progress moves and is saved, and the next task (or the level's end) follows.
    func tap(_ index: Int) {
        guard let t = task, !busy, panel == nil, index >= 0, index < t.choices.count else { return }
        let now = Date()
        let responseMs = Int(max(0, now.timeIntervalSince(taskStart)) * 1000)
        onAnswer(CatchGameAnswer(
            task: t,
            chosenIndex: index,
            firstTry: wrongTaps == 0,
            attemptIndex: wrongTaps + 1,
            responseMilliseconds: responseMs
        ))
        if t.isRight(index) {
            busy = true
            if speaks { sounds.play(.right) }
            if let m = motion(index, at: now) {
                burst(x: m.x, y: m.y, radius: 0.75 * flyerSide, stars: 12)
            }
            rightTap = (index: index, start: now)
            if focus != nil {
                // A focused round: its own count; the child's level and progress stay as they were.
                focusDone += 1
                setProgress(done: focusDone, tasks: CatchRules.focusTasks, level: t.level, animate: true)
                speakPraise(t)
                let current = generation
                if focusDone >= CatchRules.focusTasks {
                    if autoAdvance {
                        after(Self.levelEndSeconds) { game in
                            guard game.generation == current else { return }
                            game.focusEnd()
                        }
                    }
                } else if autoAdvance {
                    after(Self.nextTaskSeconds) { game in
                        guard game.generation == current, game.panel == nil else { return }
                        game.startTask()
                    }
                }
                return
            }
            let result = progress.afterTask(mode, target: t.target, wrongTaps: wrongTaps)
            progress = result.progress
            save()
            let spec = CatchRules.level(mode, t.level)
            setProgress(done: result.levelDone ? spec.tasks : progress.done, tasks: spec.tasks, level: t.level, animate: true)
            speakPraise(t)
            let current = generation
            if result.levelDone {
                finishedLevel = t.level
                if autoAdvance {
                    after(Self.levelEndSeconds) { game in
                        guard game.generation == current else { return }
                        game.levelDone()
                    }
                }
            } else if autoAdvance {
                after(Self.nextTaskSeconds) { game in
                    guard game.generation == current, game.panel == nil else { return }
                    game.startTask()
                }
            }
            return
        }
        wrongTaps += 1
        wobbles[index] = now
        speakTryAgain(t)
    }

    private func levelDone() {
        if speaks { sounds.play(.levelEnd) }
        startConfetti(seconds: Self.levelConfettiSeconds)
        if let l = layout {
            burst(x: l.width / 2, y: l.height * 0.45, radius: 0.3 * l.width, stars: 16)
        }
        showPanel(.levelEnd(finished: finishedLevel))
    }

    /// Android focusEnd: practise the letters again, or go on with the child's own level.
    private func focusEnd() {
        if speaks { sounds.play(.levelEnd) }
        startConfetti(seconds: Self.focusConfettiSeconds)
        showPanel(.focusEnd)
    }

    private func save() {
        store.save(progress.serialized, game: kind, learnsHebrew: learnsHebrew)
    }

    private func setProgress(done: Int, tasks: Int, level: Int, animate: Bool) {
        let target = tasks <= 0 ? 0 : CGFloat(done) / CGFloat(tasks)
        let now = Date()
        let current = progressBar.fraction(at: now)
        progressBar = CatchProgressBar(from: current, to: target, start: animate ? now : nil, level: level)
        guard animate else { return }
        after(Self.progressSeconds + 0.05) { game in
            guard let start = game.progressBar.start, Date().timeIntervalSince(start) >= Self.progressSeconds else { return }
            game.progressBar.start = nil
        }
    }

    private func burst(x: CGFloat, y: CGFloat, radius: CGFloat, stars: Int) {
        let now = Date()
        sparkles.removeAll { now.timeIntervalSince($0.start) > Self.sparkleSeconds + 0.2 }
        sparkles.append(CatchSparkleBurst(x: x, y: y, radius: radius, stars: stars, start: now))
        after(Self.sparkleSeconds + 0.3) { game in
            let later = Date()
            game.sparkles.removeAll { later.timeIntervalSince($0.start) > Self.sparkleSeconds + 0.2 }
        }
    }

    private func startConfetti(seconds: Double) {
        let start = Date()
        confetti = CatchConfetti(start: start, seconds: seconds)
        after(ToyStoreConfettiView.lifetime(seconds: seconds)) { game in
            if game.confetti?.start == start { game.confetti = nil }
        }
    }

    // MARK: Panels

    /// Android showPanel: the panel over the game (under the top bar); the first task after it says its
    /// instruction in full. On opening, the game behind it shows its instruction and the saved progress.
    func showPanel(_ kind: CatchPanelKind) {
        generation += 1
        panel = kind
        busy = true
        instructions.forget()
        voice.stop()
        if task == nil {
            shownInstruction = CatchGameCopy.defaultInstruction(mode)
            setProgress(done: progress.done, tasks: CatchRules.level(mode, progress.level).tasks, level: progress.level, animate: false)
        }
        applyLayout()
        let current = generation
        after(Self.panelSpeechSeconds) { game in
            guard game.generation == current, game.panel == kind else { return }
            game.speakPanel()
        }
    }

    private func hidePanel() {
        guard panel != nil else { return }
        panel = nil
        panelLayout = nil
    }

    func panelAction(_ action: CatchPanelButton.Action) {
        guard panel != nil else { return }
        switch action {
        case .continueLevel, .nextLevel:
            break
        case .startOver:
            progress = progress.startOver()
            save()
        case .playAgain:
            progress = progress.startLevel(finishedLevel)
            save()
        case .focusAgain:
            focusDone = 0
        case .focusContinue:
            focus = nil
        }
        startTask()
    }

    /// A level bubble: a finished level, the current one or the next one opens at its first task.
    func chooseLevel(_ level: Int) {
        guard panel != nil, progress.isOpen(level) else { return }
        focus = nil
        progress = progress.startLevel(level)
        save()
        startTask()
    }

    /// Android layoutPanel: centred, as wide as a phone allows, under the instruction bubble when the screen has
    /// room (Minik then hides no text), otherwise as high as the sign.
    private func layoutPanel() {
        guard let kind = panel, let l = layout else {
            panelLayout = nil
            return
        }
        let s = l.scale
        let rtl = isRTL
        let copy = self.copy
        let allDone: Bool
        let headingText: String
        var buttons: [(CatchPanelButton.Action, String, UInt32, UInt32)] = []
        let green: (UInt32, UInt32) = (0x34B864, 0x1F8A47)
        let purple: (UInt32, UInt32) = (0x8C5CF0, 0x5E35B8)
        switch kind {
        case .resume:
            allDone = false
            headingText = copy.welcomeBack
            buttons.append((.continueLevel, copy.continueLevel(progress.level), green.0, green.1))
            buttons.append((.startOver, copy.startOver, purple.0, purple.1))
        case .levelEnd(let finished):
            allDone = finished >= CatchRules.maxLevel
            // The level's number stays on the line of the word before it ("Уровень 1", not "Уровень" / "1 пройден!",
            // iPad, Russian, screenshot run 50443966791): a no-break space, on screen only (the spoken text is unchanged).
            headingText = allDone ? copy.allDone
                : copy.levelDone(String(finished)).replacingOccurrences(of: " \(finished)", with: "\u{00A0}\(finished)")
            if !allDone { buttons.append((.nextLevel, copy.nextLevel, green.0, green.1)) }
            buttons.append((.playAgain, copy.playAgain, purple.0, purple.1))
        case .focusEnd:
            allDone = false
            headingText = copy.focusDone
            buttons.append((.focusAgain, copy.playAgain, green.0, green.1))
            buttons.append((.focusContinue, copy.continueLevel(progress.level), purple.0, purple.1))
        }
        let pw = min(l.width - 40 * s, 340 * s)
        let inner = pw - 40 * s
        let heading = CatchTextStyle.heading(headingText, scale: s, fontScale: fontScale, rtl: rtl)
        let label = CatchTextStyle.label(copy.chooseLevel, scale: s, fontScale: fontScale, rtl: rtl)
        let headingH = ToyStoreTextMeasure.height(heading, width: inner)
        let labelH = ToyStoreTextMeasure.height(label, width: inner)
        let buttonH = 58 * s
        let bubble = min(56 * s, inner / 5)
        let minikH = 118 * s
        let minikW = minikH * CatchGeometry.minikAspect
        let overlap = 0.5 * minikH
        let ph = (overlap + 12 * s) + headingH + 18 * s + CGFloat(buttons.count) * (buttonH + 12 * s)
            + 6 * s + labelH + 10 * s + bubble + 22 * s
        let underBubble = max(l.bubble.bottom, l.bubbleMinik?.bottom ?? 0) + 8 * s + (minikH - overlap)
        let top = underBubble + ph <= l.height - 12 * s
            ? max(underBubble, (l.height - ph) / 2)
            : max(l.sign.top + minikH - overlap, (l.height - ph) / 2 + overlap / 2)
        let left = (l.width - pw) / 2
        var y = top + overlap + 12 * s
        let headingBox = CatchBox.of(left + 20 * s, y, inner, headingH)
        let headingWidth = ToyStoreTextMeasure.balancedWidth(heading, width: inner)
        y += headingH + 18 * s
        var placed: [CatchPanelButton] = []
        for (action, text, face, lip) in buttons {
            placed.append(CatchPanelButton(action: action, label: text, face: face, lip: lip, box: CatchBox.of(left + 20 * s, y, inner, buttonH)))
            y += buttonH + 12 * s
        }
        y += 6 * s
        let labelBox = CatchBox.of(left + 20 * s, y, inner, labelH)
        let labelWidth = ToyStoreTextMeasure.balancedWidth(label, width: inner)
        y += labelH + 10 * s
        let count = CatchRules.maxLevel - CatchRules.minLevel + 1
        let rowW = bubble * CGFloat(count)
        var bubbles: [CatchBox] = []
        for i in 0..<count {
            // Levels go in reading order: 1 at the start (the right in Hebrew and Arabic).
            let k = rtl ? count - 1 - i : i
            bubbles.append(CatchBox.of((l.width - rowW) / 2 + CGFloat(k) * bubble, y, bubble, bubble))
        }
        let pictures = CatchPainter.minikPictures
        let picture = pictures[min(kind == .resume ? 0 : 1, pictures.count - 1)]
        panelLayout = CatchPanelLayout(
            card: CatchBox.of(left, top, pw, ph),
            radius: 30 * s,
            minik: CatchBox.of((l.width - minikW) / 2, top - (minikH - overlap), minikW, minikH),
            picture: picture,
            heading: heading,
            headingBox: headingBox,
            headingWidth: headingWidth,
            headingOffset: TextInk.bodyOffset(heading.attributed, width: headingWidth, height: headingH),
            buttons: placed,
            label: label,
            labelBox: labelBox,
            labelWidth: labelWidth,
            labelOffset: TextInk.bodyOffset(label.attributed, width: labelWidth, height: labelH),
            bubbles: bubbles
        )
    }

    // MARK: Speech

    private func speakParts(_ parts: [CatchSpokenPart]) {
        guard speaks else { return }
        voice.speak(parts)
    }

    /// A new task: the instruction in full the first time (and when the level or the kind of task changes), then
    /// only what is asked.
    func speakTask() {
        guard let t = task else { return }
        let full = instructions.sayFull("\(t.level)|\(CatchInstruction.of(t).rawValue)")
        speakParts(speech.taskSpeech(t, full: full))
    }

    /// The speaker button: the whole task again (as often as the child wants), or the panel's words.
    func speakAgain() {
        if panel != nil {
            speakPanel()
        } else if let t = task {
            speakParts(speech.taskSpeech(t, full: true))
        }
    }

    private func speakPraise(_ t: CatchTask) {
        let pick = encouragement ? random.nextInt(4) : 0
        speakParts(speech.praise(t, encouragement: encouragement, pick: pick))
    }

    private func speakTryAgain(_ t: CatchTask) {
        let index = tryAgainIndex
        tryAgainIndex += 1
        speakParts(speech.tryAgain(t, index: index))
    }

    private func speakPanel() {
        switch panel {
        case .resume?:
            speakParts(speech.welcomeBack())
        case .levelEnd(let finished)?:
            speakParts(speech.levelEnd(finished))
        case .focusEnd?:
            speakParts(speech.focusDone())
        case nil:
            break
        }
    }

    // MARK: QA screens (CatchGameQAScene)

    /// A task whose prompt is `prompt` (for example a counting task), from the seeded tasks of the level.
    func qaStartTask(prompt: CatchPrompt) {
        startTask(picking: { game in
            var picked = CatchRules.pickTask(game.mode, game.progress, game.random)
            var tries = 0
            while picked.prompt != prompt && tries < 300 {
                picked = CatchRules.pickTask(game.mode, game.progress, game.random)
                tries += 1
            }
            return picked
        })
    }

    /// A wrong Minik tapped, its head held mid-shake for the capture.
    func qaWrongTap() {
        guard let t = task, let index = t.choices.indices.first(where: { !t.isRight($0) }) else { return }
        tap(index)
        heldWobble = index
    }

    func qaRightTap() {
        guard let t = task, let index = t.rightIndices.first else { return }
        tap(index)
    }

    /// A focused round with `done` of its tasks done, at a new task.
    func qaFocusProgress(done: Int) {
        guard focus != nil else { return }
        focusDone = min(max(0, done), CatchRules.focusTasks - 1)
        startTask()
    }

    /// The end of a focused round (all its tasks done).
    func qaShowFocusEnd() {
        guard focus != nil else { return }
        focusDone = CatchRules.focusTasks
        focusEnd()
    }

    /// Stops the animations for the screenshot (see `stillForQA`).
    func qaHoldStill() {
        stillForQA = true
    }

    /// The end of level `finished` (the last one: "you finished all the levels").
    func qaShowLevelEnd(finished: Int) {
        let level = min(max(finished, CatchRules.minLevel), CatchRules.maxLevel)
        var next = CatchProgress(level: min(level + 1, CatchRules.maxLevel))
        next.finished = Set(CatchRules.minLevel...level)
        progress = next
        finishedLevel = level
        // Behind the panel the bar is full at the finished level, as after the level's last right answer.
        let tasks = CatchRules.level(mode, level).tasks
        setProgress(done: tasks, tasks: tasks, level: level, animate: false)
        levelDone()
    }
}
