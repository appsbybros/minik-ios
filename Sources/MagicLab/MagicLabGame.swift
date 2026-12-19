import AVFoundation
import SwiftUI
import UIKit

// The Magic Lab's screen behind the view: Android MagicLabFragment and MagicLabEnglishFragment (the same screen, two
// courses): the entry, My Magic Book, Minik's lessons, the tasks with their cards and potion bottles, the end of a
// unit, the level-up video with the last thing made rising from the cauldron, the speech and the progress.
// MagicLabView draws what this model holds.

/// One text of the screen, styled at the layout's scale, with the box it is drawn in.
struct LabLabel: Equatable {
    var text: ToyStoreStyledText
    var box: LabBox
    /// Moves a one-line text so its letters (or, for the target, all its ink) sit in the middle (UI rule 1).
    var offset: CGFloat = 0
}

struct LabScreenTexts: Equatable {
    var title: LabLabel
    var stage: LabLabel?
    var instruction: LabLabel?
    var target: LabLabel?
}

/// The boxes of the panels' buttons and rows (Android placeEntry, placeTeach and placeUnitPanel).
struct LabPanels: Equatable {
    var entryButtons: [LabBox] = []
    var namesRow: LabBox?
    var replay: LabBox?
    var go: LabBox?
    var unit: LabBox?
    var unitTitle: LabBox?
    var unitStars: LabBox?
    var unitMessage: LabBox?
    var unitContinue: LabBox?
    var unitFinish: LabBox?
}

/// The texts of the Magic Lab in one language: the catalogue's "magicLab.*" and "magicLabEn.*" keys.
struct LabCopy {
    let locale: InterfaceLocaleID

    func text(_ key: String) -> String { locale.text(String.LocalizationValue(key)) }
    func levelOf(_ level: Int, _ of: Int) -> String { locale.text("magicLab.levelOf \(level) \(of)") }
    func stageLevel(_ level: Int) -> String { locale.text("magicLab.stageLevel \(level)") }
    func nextLevel(_ level: Int) -> String { locale.text("magicLab.nextLevel \(level)") }
    func levelUp(_ topic: String) -> String { locale.text("magicLab.levelUp \(topic)") }
    func progress(_ done: Int, _ of: Int) -> String { locale.text("magicLab.progress \(done) \(of)") }
}

/// Fredoka text as the lab's TextViews set it (centred, includeFontPadding off).
enum LabTextStyle {
    static let title = UIColor(red: 0x4A / 255, green: 0x2C / 255, blue: 0x9A / 255, alpha: 1)
    static let stage = UIColor(red: 0x5A / 255, green: 0x3F / 255, blue: 0xB8 / 255, alpha: 1)
    static let instruction = UIColor(red: 0x3D / 255, green: 0x43 / 255, blue: 0x80 / 255, alpha: 1)
    static let wrong = UIColor(red: 0xF0 / 255, green: 0x8A / 255, blue: 0x8A / 255, alpha: 1)
    static let status = UIColor(red: 0x6A / 255, green: 0x5F / 255, blue: 0xA0 / 255, alpha: 1)

    static func styled(
        _ string: String, size: CGFloat, bold: Bool, color: UIColor, rtl: Bool, lineSpacing: CGFloat = 0,
        alignment: NSTextAlignment = .center
    ) -> ToyStoreStyledText {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.baseWritingDirection = rtl ? .rightToLeft : .leftToRight
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineSpacing = lineSpacing
        let font = bold ? ToyStoreFonts.bold(max(size, 1)) : ToyStoreFonts.medium(max(size, 1))
        return ToyStoreStyledText(attributed: NSAttributedString(string: string, attributes: [
            .font: font, .foregroundColor: color, .paragraphStyle: paragraph
        ]))
    }

    /// Android LabInk: the pointed text's marks that reach past the font's line box (the lowest dots of segol and
    /// kubutz, a holam over ל, a sin dot) get room above and below; the reference covers marks that come later.
    static let inkReference = LabNikud.normalize("סֻסֶקֻלֹשׂ")

    static func inkPadding(_ text: String, font: UIFont) -> (top: CGFloat, bottom: CGFloat) {
        var ink = ToyStoreGlyphs(inkReference, font: font).bounds
        if !text.isEmpty {
            let own = ToyStoreGlyphs(text, font: font).bounds
            if !own.isNull { ink = ink.isNull ? own : ink.union(own) }
        }
        guard !ink.isNull else { return (0, 0) }
        let margin = max(1, 0.03 * font.pointSize)
        let top = max(0, -font.ascender - ink.minY)
        let bottom = max(0, ink.maxY + font.descender)
        return (ceil(top + margin), ceil(bottom + margin))
    }

    /// Android breakStrategy="balanced" (the title, the instruction, the target and the unit's texts): the box
    /// narrowed about its middle to the narrowest width that keeps the text's number of lines, so the lines come out
    /// about as long as each other (no word left alone on the last line).
    @MainActor
    static func balanced(_ text: ToyStoreStyledText, _ box: LabBox) -> LabBox {
        let width = ToyStoreTextMeasure.balancedWidth(text, width: box.width)
        guard width < box.width - 0.5 else { return box }
        let inset = (box.width - width) / 2
        return LabBox(left: box.left + inset, top: box.top, right: box.right - inset, bottom: box.bottom)
    }
}

@MainActor
final class MagicLabGame: ObservableObject {
    enum Mode: Equatable {
        case entry, book, teach, task, unitEnd
    }

    /// Android RIGHT_HOLD_MS, FLY_MS, NEXT_MS, AFTER_VOICE_MS, WRONG_MS, VIDEO_DELAY_MS and OBJECT_RISE_AT_MS.
    static let rightHold = 0.45
    static let flySeconds = 0.56
    static let nextSeconds = 1.7
    static let afterVoice = 0.25
    static let wrongSeconds = 0.65
    static let videoDelay = 0.9
    static let objectRiseAt = 2.3
    static let riseSeconds = 1.3
    /// The level-up video's frames (576 x 1024, 5.5 s).
    static let videoSize = CGSize(width: 576, height: 1024)
    static let videoSeconds = 5.5
    static let popSeconds = 0.32
    static let dropSeconds = 0.75
    static let touchSlop: CGFloat = 8

    /// An answer card or a bottle.
    struct Piece: Equatable {
        var state: LabCardState = .normal
        var enabled = true
        var track = LabTrack()
        var shakeStart: Date?
    }

    struct TeachLetter: Equatable {
        var bare = ""
        var full = ""
        var dropStart: Date?
        var glow = false
        var shown = false
        var track = LabTrack()

        func drop(at date: Date) -> CGFloat {
            guard let dropStart else { return 1 }
            return CGFloat(LabCurve.decelerate.value(date.timeIntervalSince(dropStart) / MagicLabGame.dropSeconds))
        }
    }

    struct TeachPicture: Equatable {
        var option: LabOption?
        var names = false
        var word: LabSay?
        var track = LabTrack()

        var shown: Bool { option != nil }
    }

    struct Splash: Equatable {
        let start: Date
        let seed: UInt64
        let right: Bool
    }

    struct Confetti: Equatable {
        let start: Date
        let seconds: Double
    }

    struct StarPop: Equatable {
        let index: Int
        let start: Date
    }

    struct UnitPanel: Equatable {
        var title: String
        var message: String?
        var stars: Int
    }

    struct BookRow: Identifiable, Equatable {
        let id: Int
        let name: String
        let status: String?
        let done: Bool
        let current: Bool
        let reached: Bool
        let stars: Int?
    }

    // The screen.
    @Published private(set) var mode: Mode = .entry
    @Published private(set) var layout: LabLayout?
    @Published private(set) var texts: LabScreenTexts?
    @Published private(set) var panels = LabPanels()
    @Published private(set) var task: LabScreenTask?
    @Published private(set) var targetText = ""
    @Published private(set) var cards = Array(repeating: Piece(), count: 3)
    @Published private(set) var bottles = Array(repeating: Piece(), count: 5)
    @Published private(set) var dragging: Int?
    @Published private(set) var dragOffset: CGSize = .zero
    @Published private(set) var hintStart: Date?
    @Published private(set) var pillCount = 6
    @Published private(set) var pillStars = 0
    @Published private(set) var starPop: StarPop?
    @Published private(set) var teachLetter = TeachLetter()
    @Published private(set) var teachPicture = TeachPicture()
    @Published private(set) var teachDone = false
    @Published private(set) var teachTopic: Int?
    @Published private(set) var unitPanel: UnitPanel?
    @Published private(set) var bookShake: (topic: Int, start: Date)?
    @Published private(set) var splash: Splash?
    @Published private(set) var wandStart: Date?
    @Published private(set) var confetti: Confetti?
    @Published private(set) var videoLayer = false
    @Published private(set) var videoFade = LabTrack()
    @Published private(set) var risen: LabRisen?
    @Published private(set) var riseStart: Date?
    @Published private(set) var levelUpMessage: String?
    /// Something moves: the pieces' TimelineView runs.
    @Published private(set) var animating = false
    @Published private(set) var namesOn = true

    var onAnswer: (MagicLabAnswer) -> Void = { _ in }
    /// Learning Progress (wired later): each answer as Android records it.
    var onLearning: (MagicLabLearningAnswer) -> Void = { _ in }
    /// The parent's setting: Minik's "Well done!" at a unit's end.
    var encourage = true
    /// QA only (MagicLabQAScene): the first layout shows the scene's state instead of the entry, in the same pass, so
    /// a screenshot never catches the entry first.
    var startForQA: (@MainActor (MagicLabGame) -> Void)?

    let course: MagicLabCourse
    let videoPlayer: AVPlayer?
    let ambient: Bool
    /// When the screen opened: the cauldron's endless bubbles are worked out from it.
    let epoch = Date()
    private let voice: MagicLabVoice?
    private let sounds: MagicLabSounds?
    private var random: MagicLabRandom
    private let memory = LabInstructionMemory<Int, String>()
    private var tasks: [Task<Void, Never>] = []
    private var animationEnd = Date.distantPast
    private var size: CGSize = .zero
    private var fontScale: CGFloat = 1
    private var started = false
    private(set) var locale: InterfaceLocaleID = .english

    // The task on screen.
    private var wrongTries = 0
    private var helped = false
    private var solved = false
    private var busy = false
    private var moved = false
    private var afterAnswer: WhenAllDone?

    // Practising again (the main path does not move): one topic, or every topic done (nil).
    private var practice = false
    private var practiceTopic: Int?
    /// A Learning Progress focused round (the Hebrew lab): practice of one topic that changes nothing saved.
    private var focusRound = false
    private let focusTopic: Int?
    private var practiceTasks = 0
    private var practiceAlone = 0

    // Minik's lesson.
    private var teachSteps: [LabLessonStep] = []
    private var teachIndex = 0
    private var teachToken = 0
    private var teachThen: (() -> Void)?
    private var instructionKey: String?
    /// The sentence Minik said last in the lesson (the speaker says it again).
    private var sayLine: String?

    // The end of a unit and the level-up video.
    private var unitEnd: LabUnitResult?
    private var unitSpeech = LabHostLine(text: "", english: "")
    private var lastObject = LabRisen()
    private(set) var videoShowing = false
    /// The unit's panel is up and the video starts in a moment: nothing is said until it has ended.
    private(set) var videoPending = false
    private var afterVideo: (() -> Void)?

    /// `speaks` and `playsMedia` false keep the QA screens quiet; `ambient` false stops the endless bubbles for
    /// still pictures; `focusTopic` opens a Learning Progress round of that topic (if the child has reached it).
    init(
        course: MagicLabCourse, seed: UInt64? = nil, speaks: Bool = true, playsMedia: Bool = true, ambient: Bool = true,
        focusTopic: Int? = nil
    ) {
        self.course = course
        random = MagicLabRandom(seed: seed ?? UInt64.random(in: 1 ... UInt64.max))
        voice = speaks ? MagicLabVoice() : nil
        sounds = playsMedia ? MagicLabSounds() : nil
        videoPlayer = playsMedia
            ? Bundle.main.url(forResource: "magic_lab_level_up", withExtension: "mp4").map { AVPlayer(url: $0) }
            : nil
        self.ambient = ambient
        self.focusTopic = focusTopic.flatMap { course.reached($0) ? $0 : nil }
        namesOn = course.namesUnderPictures
    }

    var copy: LabCopy { LabCopy(locale: locale) }
    var isRTL: Bool { locale.layoutDirection == .rightToLeft }
    var english: Bool { course.kind == .english }

    // MARK: The screen

    /// The play area's size, the device's text size (Android sp) and the screen's language.
    func update(size: CGSize, fontScale: CGFloat, locale: InterfaceLocaleID) {
        guard size.width > 0, size.height > 0 else { return }
        guard size != self.size || fontScale != self.fontScale || locale != self.locale || !started else { return }
        self.size = size
        self.fontScale = fontScale
        self.locale = locale
        if !started {
            started = true
            if let startForQA {
                startForQA(self)
            } else if let focusTopic {
                // Straight into the topic's tasks (no entry, no lesson): the parents chose what to practise.
                focusRound = true
                startPractice(focusTopic)
            } else {
                showEntry()
                after(0.45) { game in
                    if game.mode == .entry { game.speakHost(game.hostLine(game.course.welcomeKey)) }
                }
            }
            return
        }
        relayout()
    }

    func stop() {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        teachToken += 1
        afterAnswer?.cancel()
        voice?.stop()
        sounds?.stop()
        videoPlayer?.pause()
    }

    /// The app went to the background, or came back: the video waits.
    func setActive(_ active: Bool) {
        guard videoShowing, let videoPlayer else { return }
        if active { videoPlayer.play() } else { videoPlayer.pause() }
    }

    private func after(_ seconds: Double, _ action: @escaping @MainActor (MagicLabGame) -> Void) {
        let task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
        tasks.append(task)
        tasks.removeAll { $0.isCancelled }
    }

    /// The pieces' TimelineView runs until `end` (and stops after it).
    private func animate(until end: Date) {
        if end > animationEnd { animationEnd = end }
        if !animating { animating = true }
        let wait = animationEnd.timeIntervalSinceNow + 0.05
        after(wait) { game in
            if Date() >= game.animationEnd { game.animating = false }
        }
    }

    // MARK: Modes

    func showEntry() {
        mode = .entry
        teachToken += 1
        task = nil
        relayout()
    }

    func showBook() {
        mode = .book
        teachToken += 1
        voice?.stop()
        relayout()
        speakHost(hostLine("magicLab.bookHint"))
    }

    var mainButtonKey: String {
        if course.finished { return "magicLab.practiceAgain" }
        return course.started ? "magicLab.continue" : "magicLab.start"
    }

    var showsPracticeButton: Bool { !course.doneTopics.isEmpty && !course.finished }

    func mainPressed() {
        // Entering the tasks: the first task's instruction is said in full again.
        memory.reset()
        if course.finished { startPractice(nil) } else { startPath() }
    }

    func practicePressed() { startPractice(nil) }

    func setNames(_ on: Bool) {
        course.namesUnderPictures = on
        namesOn = on
        course.save()
    }

    /// The main path: the current topic's lesson the first time, then its tasks.
    func startPath() {
        practice = false
        practiceTopic = nil
        guard let topic = course.current else {
            startPractice(nil)
            return
        }
        if course.isTaught(topic) { beginTasks() } else { startTeach(topic) { $0.beginTasks() } }
    }

    /// Practising again: `topic` (from the book), or a mix of every topic done.
    private func startPractice(_ topic: Int?) {
        memory.reset()
        practice = true
        practiceTopic = topic
        practiceTasks = 0
        practiceAlone = 0
        beginTasks()
    }

    private func beginTasks() {
        mode = .task
        teachToken += 1
        nextTask()
    }

    // MARK: Layout

    private func relayout() {
        guard size.width > 0, size.height > 0 else { return }
        let rtl = isRTL
        let t = mode == .task ? task : nil
        let screen: LabScreen = mode == .task ? .task : mode == .teach ? .teach : .panel
        let kind = t?.targetKind ?? .none
        let bottleCount = t.map { $0.bottles ? $0.options.count : 3 } ?? 3
        let cardCount = t.map { $0.bottles ? 3 : min(max($0.options.count, 1), 3) } ?? 3
        let titleString = titleText()
        let stageString = t.map(stageText) ?? ""
        let instructionString = instructionText()
        let target = targetText
        var l = LabGeometry.layout(
            width: size.width, height: size.height, rtl: rtl, screen: screen, target: kind, bottles: bottleCount,
            stars: pillCount, cards: cardCount
        ) { text, width, scale in
            switch text {
            case .title: return self.measure(self.titleStyled(titleString, scale), width)
            case .stage: return self.measure(self.stageStyled(stageString, scale), width)
            case .instruction: return self.measure(self.instructionStyled(instructionString, scale), width)
            case .target: return self.targetHeight(target, kind: kind, scale: scale, width: width, ltr: t?.targetLTR ?? false)
            }
        }
        let s = l.scale
        let title = titleStyled(titleString, s)
        var result = LabScreenTexts(title: label(title, l.title))
        var p = LabPanels()
        switch mode {
        case .entry:
            let placed = placeEntry(&l, instructionString)
            p = placed.0
            result.instruction = placed.1
        case .book:
            break
        case .unitEnd:
            p = placeUnitPanel(l)
        case .teach:
            result.instruction = label(instructionStyled(instructionString, s), l.instruction)
            p = placeTeach(l)
        case .task:
            result.instruction = label(instructionStyled(instructionString, s), l.instruction)
            let stageBox = LabBox(left: l.stagePill.left + 14 * s, top: l.stagePill.top, right: l.stagePill.right - 14 * s, bottom: l.stagePill.bottom)
            result.stage = label(stageStyled(stageString, s), stageBox, balanced: false)
            if kind != .none && kind != .picture {
                result.target = targetLabel(target, wrong: false, box: l.target, scale: s)
            }
        }
        layout = l
        panels = p
        texts = result
    }

    private func label(_ text: ToyStoreStyledText, _ full: LabBox, balanced: Bool = true) -> LabLabel {
        let box = balanced ? LabTextStyle.balanced(text, full) : full
        return LabLabel(text: text, box: box, offset: ToyStoreTextMeasure.bodyOffset(text, width: box.width, height: box.height))
    }

    private func measure(_ text: ToyStoreStyledText, _ width: CGFloat) -> CGFloat {
        // An empty text keeps one line's height, as an empty TextView does.
        if text.attributed.length == 0 {
            let font = ToyStoreFonts.medium(16)
            return ceil(font.lineHeight)
        }
        return ToyStoreTextMeasure.height(text, width: width)
    }

    private func titleStyled(_ string: String, _ s: CGFloat) -> ToyStoreStyledText {
        LabTextStyle.styled(string, size: 23 * s * fontScale, bold: true, color: LabTextStyle.title, rtl: isRTL)
    }

    private func stageStyled(_ string: String, _ s: CGFloat) -> ToyStoreStyledText {
        LabTextStyle.styled(string, size: 13 * s * fontScale, bold: true, color: LabTextStyle.stage, rtl: isRTL)
    }

    private func instructionStyled(_ string: String, _ s: CGFloat) -> ToyStoreStyledText {
        LabTextStyle.styled(string, size: 16 * s * fontScale, bold: false, color: LabTextStyle.instruction, rtl: isRTL, lineSpacing: 2)
    }

    private func targetFont(_ kind: TargetKind, _ s: CGFloat) -> UIFont { ToyStoreFonts.bold(max(kind.size, 1) * s * fontScale) }

    private func targetStyled(_ string: String, kind: TargetKind, scale s: CGFloat, wrong: Bool, ltr: Bool) -> ToyStoreStyledText {
        LabTextStyle.styled(string, size: max(kind.size, 1) * s * fontScale, bold: true,
                            color: wrong ? LabTextStyle.wrong : LabTextStyle.title, rtl: !ltr, lineSpacing: 6)
    }

    private func targetHeight(_ string: String, kind: TargetKind, scale s: CGFloat, width: CGFloat, ltr: Bool) -> CGFloat {
        let text = targetStyled(string.isEmpty ? " " : string, kind: kind, scale: s, wrong: false, ltr: ltr)
        let pads = LabTextStyle.inkPadding(string, font: targetFont(kind, s))
        return ToyStoreTextMeasure.height(text, width: max(1, width)) + pads.top + pads.bottom
    }

    /// The big text, its ink centred in its box when it is one line (Android centreInk).
    private func targetLabel(_ string: String, wrong: Bool, box full: LabBox, scale s: CGFloat) -> LabLabel {
        let kind = task?.targetKind ?? .syllable
        let ltr = task?.targetLTR ?? false
        let text = targetStyled(string, kind: kind, scale: s, wrong: wrong, ltr: ltr)
        let box = LabTextStyle.balanced(text, full)
        var offset: CGFloat = 0
        let font = targetFont(kind, s)
        if !string.isEmpty, ToyStoreTextMeasure.isOneLine(text, width: box.width) {
            let ink = ToyStoreGlyphs(string, font: font).bounds
            let lineHeight = ToyStoreTextMeasure.height(text, width: 100_000)
            if !ink.isNull {
                let baseline = (box.height - lineHeight) / 2 + font.ascender
                offset = box.height / 2 - (baseline + ink.midY)
            }
        }
        return LabLabel(text: text, box: box, offset: offset)
    }

    private func showTarget(_ string: String, wrong: Bool) {
        targetText = string
        guard var current = texts, let l = layout, current.target != nil else { return }
        current.target = targetLabel(string, wrong: wrong, box: l.target, scale: l.scale)
        texts = current
    }

    private func titleText() -> String {
        switch mode {
        case .entry: return copy.text("magicLab.title")
        case .book: return copy.text("magicLab.book")
        case .teach: return teachTopic.map { copy.text(course.topicNameKey($0)) } ?? ""
        case .task: return task.map { copy.text(course.topicNameKey($0.topic)) } ?? ""
        case .unitEnd: return unitEnd.map { copy.text(course.topicNameKey($0.topic)) } ?? ""
        }
    }

    private func stageText(_ t: LabScreenTask) -> String {
        if practice { return copy.text("magicLab.practicePill") }
        if t.hasLevels { return copy.stageLevel(t.stage + 1) }
        return t.stageGuided ? copy.text("magicLab.stageListen") : copy.text(course.aloneKey)
    }

    private func instructionText() -> String {
        switch mode {
        case .entry: return copy.text(course.welcomeKey)
        case .teach: return instructionKey.map(copy.text) ?? ""
        case .task: return task.map { copy.text($0.instruction) } ?? ""
        case .book, .unitEnd: return ""
        }
    }

    /// The entry: the buttons at the top of the panel, the names switch under them and Minik's welcome in the
    /// bubble just above him (the layout's bubble moves there).
    private func placeEntry(_ l: inout LabLayout, _ instruction: String) -> (LabPanels, LabLabel) {
        let s = l.scale
        let p = l.panel
        let padX = 16 * s
        let textW = p.width - 2 * padX
        let text = instructionStyled(instruction, s)
        let textH = measure(text, textW)
        let tail = 14 * s
        let bubbleH = textH + 24 * s
        let bubble = LabBox.of(p.left, p.bottom - tail - bubbleH, p.width, bubbleH)
        let instructionBox = LabBox.of(p.left + padX, bubble.top + 12 * s, textW, textH)
        let count = showsPracticeButton ? 3 : 2
        let buttonW = min(p.width, 300 * s)
        let namesH = 44 * s
        var gap = 10 * s
        let room = bubble.top - 10 * s - p.top
        var buttonH = min(54 * s, (room - namesH - gap * CGFloat(count)) / CGFloat(count))
        if buttonH < 42 * s {
            gap = 6 * s
            buttonH = (room - namesH - gap * CGFloat(count)) / CGFloat(count)
        }
        let block = CGFloat(count) * (buttonH + gap) + namesH
        var y = p.top + max(0, (room - block) / 2)
        let x = (l.width - buttonW) / 2
        var panels = LabPanels()
        for _ in 0 ..< count {
            panels.entryButtons.append(LabBox.of(x, y, buttonW, max(buttonH, 0)))
            y += buttonH + gap
        }
        panels.namesRow = LabBox.of(x, y, buttonW, namesH)
        l.bubble = bubble
        return (panels, label(text, instructionBox))
    }

    /// The end of a unit: its title, the stars, the message and the two buttons, just above Minik.
    private func placeUnitPanel(_ l: LabLayout) -> LabPanels {
        let s = l.scale
        let p = l.panel
        let pad = 16 * s
        let innerW = p.width - 2 * pad
        let titleH = measure(unitTitleStyled(s), innerW)
        let message = unitMessageStyled(s)
        let messageH = message.map { measure($0, innerW) } ?? 0
        let starsH = 40 * s
        let buttonH = 50 * s
        let gap = 10 * s
        let contentH = pad + titleH + gap + starsH + (messageH > 0 ? gap + messageH : 0) + 1.5 * gap + buttonH + pad
        let h = min(p.height, contentH)
        let panel = LabBox(left: p.left, top: p.bottom - h, right: p.right, bottom: p.bottom)
        var panels = LabPanels()
        panels.unit = panel
        var y = panel.top + pad
        panels.unitTitle = LabBox.of(panel.left + pad, y, innerW, titleH)
        y += titleH + gap
        panels.unitStars = LabBox.of(panel.left + (p.width - 160 * s) / 2, y, 160 * s, starsH)
        y += starsH
        if messageH > 0 {
            y += gap
            panels.unitMessage = LabBox.of(panel.left + pad, y, innerW, messageH)
        }
        let buttonW = (innerW - gap) / 2
        let by = panel.top + h - pad - buttonH
        // The way forward at the end of the line.
        let first = panel.left + pad
        let second = panel.left + pad + buttonW + gap
        panels.unitContinue = LabBox.of(l.rtl ? first : second, by, buttonW, buttonH)
        panels.unitFinish = LabBox.of(l.rtl ? second : first, by, buttonW, buttonH)
        return panels
    }

    func unitTitleStyled(_ s: CGFloat) -> ToyStoreStyledText {
        LabTextStyle.styled(unitPanel?.title ?? "", size: 22 * s * fontScale, bold: true, color: LabTextStyle.title, rtl: isRTL)
    }

    func unitMessageStyled(_ s: CGFloat) -> ToyStoreStyledText? {
        guard let message = unitPanel?.message else { return nil }
        return LabTextStyle.styled(message, size: 16 * s * fontScale, bold: false, color: LabTextStyle.instruction, rtl: isRTL)
    }

    /// Minik's lesson: replay and go side by side once the lesson is over (go at the end), or go (skip) alone.
    private func placeTeach(_ l: LabLayout) -> LabPanels {
        let s = l.scale
        let b = l.teachButtons
        let gap = 12 * s
        var panels = LabPanels()
        let showsGo = teachDone || (teachTopic.map(course.isTaught) ?? false)
        if teachDone {
            let w = (b.width - gap) / 2
            panels.go = LabBox.of(l.rtl ? b.left : b.left + w + gap, b.top, w, b.height)
            panels.replay = LabBox.of(l.rtl ? b.left + w + gap : b.left, b.top, w, b.height)
        } else if showsGo {
            let w = min(b.width, 240 * s)
            panels.go = LabBox.of(b.centerX - w / 2, b.top, w, b.height)
        }
        return panels
    }

    var fontScaleValue: CGFloat { fontScale }

    // MARK: Tasks

    private func currentTopicForTask() -> Int {
        if !practice { return course.current ?? course.challengeTopic }
        if let practiceTopic { return practiceTopic }
        let done = course.doneTopics
        return done.isEmpty ? course.firstTopic : done[random.int(done.count)]
    }

    private func nextTask() {
        let topic = currentTopicForTask()
        let index = practice ? practiceTasks : course.unitTasks
        showTask(course.task(topic: topic, practice: practice, index: index))
    }

    /// Shows `t` (the QA screens call it with a task of their choice).
    func showTask(_ t: LabScreenTask) {
        mode = .task
        task = t
        wrongTries = 0
        helped = false
        solved = false
        busy = false
        dragging = nil
        dragOffset = .zero
        hintStart = nil
        afterAnswer?.cancel()
        pillCount = course.unitSize(t.topic)
        pillStars = practice ? practiceTasks : course.unitTasks
        starPop = nil
        targetText = t.target
        cards = (0 ..< 3).map { i in Piece(enabled: i < t.options.count && !t.bottles) }
        bottles = (0 ..< 5).map { i in Piece(enabled: i < t.options.count && t.bottles) }
        relayout()
        speakTask(byButton: false)
    }

    var pillDescription: String { copy.progress(pillStars, pillCount) }

    /// The child chose option `i` (a card's tap, a bottle's tap or drop).
    func choose(_ i: Int) {
        guard let t = task, !solved, !busy, !videoShowing, mode == .task, i < t.options.count else { return }
        let piece = t.bottles ? bottles[i] : cards[i]
        guard piece.enabled else { return }
        // Learning Progress: what was asked; reading alone without help shows what the child knows.
        if let answer = t.learning(i, wrongTries == 0, helped) { onLearning(answer) }
        if t.correct.contains(i) { right(i, t) } else { wrong(i, t) }
    }

    private func right(_ i: Int, _ t: LabScreenTask) {
        solved = true
        busy = true
        hintStart = nil
        sounds?.play(.success)
        onAnswer(.correct)
        lastObject = t.risen[i]
        // Only what belongs to the answer is said: the sound made, the tapped word, or the word or sentence read.
        if t.bottles {
            showTarget(t.bottleMade[i] ?? t.target, wrong: false)
            for k in bottles.indices where k < t.options.count {
                bottles[k].state = k == i ? .right : .dim
            }
            pour(i, keep: true)
            after(0.35) { game in game.startSplash(right: true) }
        } else {
            for k in cards.indices where k < t.options.count {
                cards[k].state = k == i ? .right : .dim
            }
            after(Self.rightHold) { game in
                guard game.task?.key == t.key, game.mode == .task else { return }
                game.flyIntoCauldron(i)
            }
        }
        let answerSay = t.answerSay[i]
        let outcome = TaskOutcome(key: t.key, tries: wrongTries + 1, helped: helped)
        var end: LabUnitResult?
        let size = course.baseUnitSize
        if focusRound {
            // Counted here only: the rules are not told, so nothing of the child's path or record changes.
            practiceTasks += 1
            if outcome.alone { practiceAlone += 1 }
            if practiceTasks >= size {
                end = LabUnitResult(passed: true, topic: practiceTopic ?? t.topic, stageUp: false, topicDone: false,
                                    challengeWon: false, stars: practiceAlone, size: size)
                practiceTasks = 0
                practiceAlone = 0
            }
        } else if practice {
            // A topic opened from the book before it was done keeps its record, and is done when a unit has enough
            // right alone.
            let catchUp = practiceTopic == t.topic && !course.isDone(t.topic)
            course.recordPractice(outcome, topic: t.topic, onPath: catchUp)
            practiceTasks += 1
            if outcome.alone { practiceAlone += 1 }
            if practiceTasks >= size {
                end = course.practiceEnd(topic: practiceTopic ?? t.topic, alone: practiceAlone, size: size, catchUp: catchUp)
                practiceTasks = 0
                practiceAlone = 0
            }
        } else {
            end = course.afterTask(outcome)
        }
        if !focusRound { course.save() }
        let shown = end?.size ?? (practice ? practiceTasks : course.unitTasks)
        if shown > pillStars {
            starPop = StarPop(index: shown - 1, start: Date())
            animate(until: Date().addingTimeInterval(0.52))
        }
        pillStars = min(shown, pillCount)
        // The next task (or the unit's end) once the animation is over and the voice has said the answer.
        afterAnswer?.cancel()
        let key = t.key
        let next = WhenAllDone(["time", "voice"]) { [weak self] in
            guard let self, self.task?.key == key, self.mode == .task else { return }
            if let end { self.showUnitEnd(end) } else { self.nextTask() }
        }
        afterAnswer = next
        if let answerSay, sayContent(answerSay, onDone: { [weak self] in
            self?.after(Self.afterVoice) { _ in next.done("voice") }
        }) {
            after(Self.nextSeconds + answerSay.maxSeconds) { _ in next.done("voice") }
        } else {
            next.done("voice")
        }
        after(Self.nextSeconds + (t.sentence ? 0.9 : 0)) { _ in next.done("time") }
    }

    private func wrong(_ i: Int, _ t: LabScreenTask) {
        wrongTries += 1
        onAnswer(.incorrect)
        let key = t.key
        if t.bottles {
            busy = true
            bottles[i].state = .wrong
            pour(i, keep: false)
            // The child sees and hears what that potion makes, then the letter is bare again.
            after(0.38) { game in
                guard game.task?.key == key, let made = t.bottleMade[i] else { return }
                game.showTarget(made, wrong: true)
                if let say = t.bottleSay[i] { game.sayContent(say) }
            }
            after(1.4) { game in
                guard game.task?.key == key, !game.solved else { return }
                game.showTarget(t.target, wrong: false)
                game.bottles[i].state = .dim
                game.bottles[i].enabled = false
                game.busy = false
                if game.wrongTries >= game.course.hintAfter { game.showHint() }
            }
        } else {
            cards[i].state = .wrong
            cards[i].shakeStart = Date()
            animate(until: Date().addingTimeInterval(0.4))
            if let say = t.wrongSay[i] { sayContent(say) }
            after(Self.wrongSeconds) { game in
                guard game.task?.key == key, !game.solved else { return }
                game.cards[i].state = .dim
                game.cards[i].enabled = false
                if game.wrongTries >= game.course.hintAfter { game.showHint() }
            }
        }
    }

    /// After repeated mistakes: the right answer glows, and the voice says the target once more.
    private func showHint() {
        guard let t = task, !solved else { return }
        helped = true
        if t.bottles { bottles[t.answer].state = .hint } else { cards[t.answer].state = .hint }
        hintStart = Date()
        animate(until: Date().addingTimeInterval(4.3))
        if let say = t.hint {
            let key = t.key
            after(0.5) { game in
                guard game.task?.key == key, !game.solved else { return }
                game.sayContent(say)
            }
        }
    }

    /// The right card flies into the cauldron, which bubbles over.
    private func flyIntoCauldron(_ i: Int) {
        guard let l = layout, i < l.cards.count else { return }
        let box = l.cards[i]
        let dx = l.cauldron.centerX - box.centerX
        let dy = l.cauldron.top + 0.12 * l.cauldron.height - box.centerY
        var track = LabTrack(at: .rest, from: Date())
        track.then(seconds: Self.flySeconds, curve: .accelerate(1.2)) { pose in
            pose.dx = dx
            pose.dy = dy
            pose.scale = 0.22
            pose.alpha = 0.2
        }
        track.then(seconds: 0, curve: .linear) { $0.alpha = 0 }
        cards[i].track = track
        animate(until: track.end)
        after(Self.flySeconds) { game in game.startSplash(right: true) }
    }

    /// A bottle tips over the letter: right, it empties and fades; wrong, it goes back to the shelf.
    private func pour(_ i: Int, keep: Bool) {
        guard let l = layout, i < l.bottles.count else { return }
        let home = l.bottles[i]
        let kind = task?.targetKind ?? .none
        let aim = kind != .none && kind != .picture ? l.target : l.cauldron
        let dx = aim.centerX + 0.35 * home.width - home.centerX
        let dy = aim.bottom + 0.15 * home.height - home.top
        let now = Date()
        // It pours from where the finger let it go.
        let from = dragging == i || dragOffset != .zero
            ? LabPose(dx: dragOffset.width, dy: dragOffset.height)
            : bottles[i].track.pose(at: now)
        dragOffset = .zero
        var track = LabTrack(at: from, from: now)
        track.then(seconds: 0.33, curve: .decelerate) { pose in
            pose.dx = dx
            pose.dy = dy
            pose.rotation = -38
        }
        if keep {
            track.then(after: 0.52, seconds: 0.32, curve: .decelerate) { $0.alpha = 0 }
        } else {
            track.then(after: 0.65, seconds: 0.3, curve: .decelerate) { pose in
                pose.dx = 0
                pose.dy = 0
                pose.rotation = 0
            }
        }
        bottles[i].track = track
        animate(until: track.end)
    }

    // MARK: Dragging a bottle (or tapping it)

    private func bottleCanMove(_ i: Int) -> Bool {
        guard let t = task, t.bottles, i < t.options.count else { return false }
        return !busy && !solved && !videoShowing && bottles[i].enabled
    }

    func bottleDragChanged(_ i: Int, translation: CGSize) {
        if dragging == nil {
            guard bottleCanMove(i) else { return }
            dragging = i
            moved = false
        }
        guard dragging == i else { return }
        if !moved && hypot(translation.width, translation.height) < Self.touchSlop { return }
        moved = true
        dragOffset = translation
    }

    func bottleDragEnded(_ i: Int, translation: CGSize) {
        guard dragging == i else { return }
        if moved { dragOffset = translation }
        // A tap chooses the bottle; a drag chooses it when it is let go over the letter or the cauldron.
        if !moved || overDropZone(i) {
            choose(i)
            dragging = nil
            dragOffset = .zero
        } else {
            returnBottle(i)
        }
    }

    /// The touch was cancelled (Android ACTION_CANCEL): the bottle goes back.
    func bottleDragCancelled(_ i: Int) {
        guard dragging == i else { return }
        returnBottle(i)
    }

    private func returnBottle(_ i: Int) {
        let now = Date()
        var track = LabTrack(at: LabPose(dx: dragOffset.width, dy: dragOffset.height), from: now)
        track.then(seconds: 0.26, curve: .decelerate) { pose in
            pose.dx = 0
            pose.dy = 0
        }
        bottles[i].track = track
        dragging = nil
        dragOffset = .zero
        animate(until: track.end)
    }

    private func overDropZone(_ i: Int) -> Bool {
        guard let l = layout, i < l.bottles.count else { return false }
        let home = l.bottles[i]
        let x = home.centerX + dragOffset.width
        let y = home.centerY + dragOffset.height
        return [l.bubble, l.cauldron].contains { z in
            x >= z.left && x <= z.right && y >= z.top - 20 * l.scale && y <= z.bottom + 20 * l.scale
        }
    }

    /// A picture card's speaker badge: its name, without choosing it.
    func sayBadge(_ i: Int) {
        guard let t = task, mode == .task, i < t.badgeSay.count, cards[i].enabled, let say = t.badgeSay[i] else { return }
        sayContent(say)
    }

    // MARK: The scene

    private func startSplash(right: Bool) {
        let now = Date()
        splash = Splash(start: now, seed: random.next(), right: right)
        waveWand()
        animate(until: now.addingTimeInterval(LabScene.bubbleLife))
    }

    private func waveWand() {
        let now = Date()
        wandStart = now
        animate(until: now.addingTimeInterval(0.9))
    }

    private func startConfetti(_ seconds: Double) {
        let burst = Confetti(start: Date(), seconds: seconds)
        confetti = burst
        after(ToyStoreConfettiView.lifetime(seconds: seconds)) { game in
            if game.confetti == burst { game.confetti = nil }
        }
    }

    // MARK: The end of a unit

    private func showUnitEnd(_ end: LabUnitResult) {
        unitEnd = end
        task = nil
        mode = .unitEnd
        voice?.stop()
        let stars: Int
        if end.size == 0 {
            stars = 0
        } else if Double(end.stars) >= 0.85 * Double(end.size) {
            stars = 3
        } else if Double(end.stars) >= 0.5 * Double(end.size) {
            stars = 2
        } else {
            stars = 1
        }
        let message: (LabCopy) -> String? = { [course, practice] c in
            if end.challengeWon { return c.text("magicLab.challengeWon") }
            if end.topicDone { return c.levelUp(c.text(course.topicNameKey(end.topic))) }
            if end.stageUp && course.hasLevels(end.topic) { return c.nextLevel(course.stage + 1) }
            if end.stageUp { return c.text(course.nextAloneKey) }
            if practice { return nil }
            return c.text("magicLab.unitMore")
        }
        let shown = message(copy)
        // Without the narrator's encouragement (the parent's setting) only what comes next is said.
        let english = LabCopy(locale: .english)
        unitSpeech = LabHostLine(
            text: LabVoice.unitSpeech(encourage: encourage, wellDone: copy.text("magicLab.unitDone"), next: shown),
            english: LabVoice.unitSpeech(encourage: encourage, wellDone: english.text("magicLab.unitDone"), next: message(english))
        )
        unitPanel = UnitPanel(title: copy.text("magicLab.unitDone"), message: shown, stars: stars)
        relayout()
        sounds?.play(.levelUp)
        startConfetti(end.stageUp ? 2 : 1.2)
        let say = unitSpeech
        if end.stageUp {
            // The cauldron brings up the last thing made; nothing is said until the video has ended.
            videoPending = true
            after(Self.videoDelay) { game in
                game.playLevelUp { game in
                    game.speakHost(say)
                    if end.topicDone { game.levelUpMessage = shown ?? game.copy.text("magicLab.unitDone") }
                }
            }
        } else {
            speakHost(say)
        }
    }

    func continueAfterUnit() {
        // Not while the level-up video is about to start: the next lesson would talk over it.
        guard !videoPending, !videoShowing, mode == .unitEnd else { return }
        unitEnd = nil
        unitPanel = nil
        if practice {
            practiceTasks = 0
            practiceAlone = 0
            beginTasks()
        } else {
            startPath()
        }
    }

    func closeLevelUp() {
        levelUpMessage = nil
    }

    // MARK: Level up: the cauldron video, with the last thing made rising from it

    private func playLevelUp(_ then: @escaping (MagicLabGame) -> Void) {
        videoPending = false
        guard !videoShowing else { return }
        videoShowing = true
        afterVideo = { [weak self] in if let self { then(self) } }
        voice?.stop()
        risen = (lastObject.picture != nil || !(lastObject.text ?? "").isEmpty) ? lastObject : nil
        riseStart = nil
        videoLayer = true
        var fade = LabTrack(at: LabPose(alpha: 0), from: Date())
        fade.then(seconds: 0.26, curve: .linear) { $0.alpha = 1 }
        videoFade = fade
        animate(until: fade.end)
        if let videoPlayer {
            videoPlayer.seek(to: .zero)
            videoPlayer.play()
        } else {
            after(Self.videoSeconds) { game in game.finishVideo() }
        }
        after(Self.objectRiseAt) { game in
            guard game.videoShowing else { return }
            game.riseStart = Date()
            game.animate(until: Date().addingTimeInterval(Self.riseSeconds))
            if game.risen != nil { game.sounds?.play(.success) }
        }
    }

    /// The video ended or was skipped.
    func finishVideo() {
        guard videoShowing else { return }
        videoShowing = false
        videoPending = false
        videoPlayer?.pause()
        videoPlayer?.seek(to: .zero)
        var fade = LabTrack(at: videoFade.pose(at: Date()), from: Date())
        fade.then(seconds: 0.22, curve: .linear) { $0.alpha = 0 }
        videoFade = fade
        animate(until: fade.end)
        after(0.22) { game in
            if !game.videoShowing {
                game.videoLayer = false
                game.riseStart = nil
            }
        }
        let then = afterVideo
        afterVideo = nil
        sounds?.play(.levelUp)
        startConfetti(1.5)
        then?()
    }

    /// The level-up video's points on the screen: the video fills the screen, cropped at the sides.
    static func videoPoint(_ fx: CGFloat, _ fy: CGFloat, in size: CGSize) -> CGPoint {
        let sc = max(size.width / videoSize.width, size.height / videoSize.height)
        let ox = (size.width - videoSize.width * sc) / 2
        let oy = (size.height - videoSize.height * sc) / 2
        return CGPoint(x: ox + fx * videoSize.width * sc, y: oy + fy * videoSize.height * sc)
    }

    // MARK: My Magic Book

    var bookRows: [BookRow] {
        (0 ..< course.topicCount).map { t in
            let done = course.isDone(t)
            let current = !course.finished && t == course.current
            let stages = course.stages(t)
            let status: String?
            if current {
                status = copy.text("magicLab.now") + " · " + copy.levelOf(course.stage + 1, stages)
            } else if done {
                status = copy.levelOf(stages, stages)
            } else {
                status = nil
            }
            let stats = course.stats(t)
            return BookRow(
                id: t, name: copy.text(course.topicNameKey(t)), status: status, done: done, current: current,
                reached: course.reached(t), stars: stats.tasks > 0 ? stats.stars : nil
            )
        }
    }

    func openFromBook(_ t: Int) {
        guard mode == .book else { return }
        guard course.reached(t) else {
            speakHost(hostLine("magicLab.locked"))
            let start = Date()
            bookShake = (t, start)
            after(0.4) { game in
                if game.bookShake?.start == start { game.bookShake = nil }
            }
            return
        }
        // A topic done (or open but not the current one): its lesson again (skippable), then practice that does not
        // move the path (a topic added before the child's place becomes done once a unit is passed).
        if course.isDone(t) || t != course.current {
            practice = true
            practiceTopic = t
            practiceTasks = 0
            practiceAlone = 0
        } else {
            practice = false
            practiceTopic = nil
        }
        startTeach(t) { $0.beginTasks() }
    }

    // MARK: Minik's lesson

    private func startTeach(_ topic: Int, then: @escaping (MagicLabGame) -> Void) {
        voice?.stop()
        memory.reset()
        teachToken += 1
        teachTopic = topic
        teachThen = { [weak self] in if let self { then(self) } }
        teachSteps = course.lesson(topic)
        teachIndex = 0
        teachDone = false
        teachPicture = TeachPicture()
        teachLetter = TeachLetter()
        instructionKey = nil
        sayLine = nil
        task = nil
        mode = .teach
        relayout()
        let token = teachToken
        after(0.35) { game in game.nextStep(token) }
    }

    /// Watch the lesson again.
    func replayTeach() {
        guard let topic = teachTopic, mode == .teach else { return }
        let then = teachThen
        startTeach(topic) { _ in then?() }
    }

    /// The lesson is over (or skipped): it counts as seen, and the tasks start.
    func endTeach() {
        guard let topic = teachTopic, mode == .teach else { return }
        teachToken += 1
        voice?.stop()
        course.markTaught(topic)
        let then = teachThen
        teachThen = nil
        if let then { then() } else { beginTasks() }
    }

    var showsTeachCards: Bool { teachTopic != course.challengeTopic }

    private func nextStep(_ token: Int) {
        guard token == teachToken, mode == .teach else { return }
        let index = teachIndex
        teachIndex += 1
        guard index < teachSteps.count else {
            teachDone = true
            relayout()
            return
        }
        let step = teachSteps[index]
        let go: () -> Void = { [weak self] in self?.after(0.25) { game in game.nextStep(token) } }
        applyTeachPicture(step.picture)
        if let line = step.line {
            instructionKey = line
            sayLine = line
            relayout()
            sayThen(host: hostLine(line)) { go() }
            return
        }
        guard let letter = step.letter else {
            if let sound = step.sound { sayThen(content: sound) { go() } } else { go() }
            return
        }
        if step.wand { waveWand() }
        teachLetter.glow = false
        if !teachLetter.shown {
            teachLetter.shown = true
            teachLetter.track = popTrack()
        }
        let animated = step.animate && step.full != nil
        teachLetter.bare = letter
        teachLetter.full = step.full ?? letter
        teachLetter.dropStart = animated ? Date() : nil
        if animated { animate(until: Date().addingTimeInterval(Self.dropSeconds)) }
        let afterDrop: (MagicLabGame) -> Void = { game in
            guard token == game.teachToken else { return }
            if step.glow { game.teachLetter.glow = true }
            let off: () -> Void = { [weak game] in
                game?.teachLetter.glow = false
                go()
            }
            if let sound = step.sound {
                game.sayThen(content: sound) { off() }
            } else {
                game.after(0.7) { _ in off() }
            }
        }
        if animated { after(Self.dropSeconds) { game in afterDrop(game) } } else { afterDrop(self) }
    }

    private func applyTeachPicture(_ change: LabLessonPicture) {
        switch change {
        case .keep:
            break
        case .hide:
            teachPicture = TeachPicture()
        case let .show(picture, name, names, word, pops):
            var next = TeachPicture(option: LabOption(name, picture: picture, say: name), names: names, word: word)
            next.track = pops || !teachPicture.shown ? popTrack() : teachPicture.track
            teachPicture = next
        }
    }

    /// Android popIn: 0.6 to 1 and transparent to opaque in 320 ms, with an overshoot.
    private func popTrack() -> LabTrack {
        var track = LabTrack(at: LabPose(scale: 0.6, alpha: 0), from: Date())
        track.then(seconds: Self.popSeconds, curve: .overshoot(1.4)) { pose in
            pose.scale = 1
            pose.alpha = 1
        }
        animate(until: track.end)
        return track
    }

    /// The picture beside the letter, tapped: its word.
    func teachPictureTapped() {
        guard mode == .teach, let word = teachPicture.word else { return }
        sayContent(word)
    }

    var teachGoKey: String { teachDone ? "magicLab.letsPractice" : "Skip" }

    // MARK: Speech

    private var voiceHeld: Bool { videoShowing || videoPending }

    /// A host line in the screen's language and in English (for a device without a voice for it).
    func hostLine(_ key: String) -> LabHostLine {
        LabHostLine(text: copy.text(key), english: LabCopy(locale: .english).text(key))
    }

    private func hostParts(_ line: LabHostLine) -> [LabVoicePart] {
        MagicLabVoice.hostParts(line, locale: locale, hebrewSpeech: course.hebrewSpeech)
    }

    private func speakHost(_ line: LabHostLine) {
        guard !voiceHeld, let voice else { return }
        voice.play(hostParts(line), onDone: nil)
    }

    /// Says content; `onDone` when said. False: not said (the video holds the voice, or the screen is quiet).
    @discardableResult
    private func sayContent(_ say: LabSay, onDone: (() -> Void)? = nil) -> Bool {
        guard !voiceHeld, let voice else { return false }
        voice.play(MagicLabVoice.parts(say), onDone: onDone)
        return true
    }

    /// Says a host line or content, then runs `then` once: when the voice is done, or after a time long enough for
    /// it (the voice may be missing on a device, and the lesson must go on).
    private func sayThen(host: LabHostLine? = nil, content: LabSay? = nil, then: @escaping () -> Void) {
        var done = false
        let finish: () -> Void = {
            guard !done else { return }
            done = true
            then()
        }
        let parts = host.map(hostParts) ?? content.map(MagicLabVoice.parts) ?? []
        if !voiceHeld, let voice { voice.play(parts, onDone: finish) }
        let wait = host.map { LabVoice.maxSpeechSeconds($0.text) } ?? content?.maxSeconds ?? 0.7
        after(wait) { _ in finish() }
    }

    /// The task's instruction (in full the first time, LabInstructionMemory), then the target's speech when the
    /// task says it by itself, or from the speaker (where it can count as help).
    private func speakTask(byButton: Bool) {
        guard let t = task, !voiceHeld else { return }
        let mixed = (practice && practiceTopic == nil) || t.topic == course.challengeTopic
        let full = byButton || memory.sayFull(topic: t.topic, instruction: t.instruction, mixed: mixed)
        if byButton && t.buttonHelps && !solved { helped = true }
        // A quiet screen (the QA scenes) has nothing to say: no parts, so no look-up of the device's voices.
        guard let voice else { return }
        var parts: [LabVoicePart] = []
        if full { parts += hostParts(hostLine(t.instruction)) }
        if let content = byButton ? t.buttonContent : t.autoContent { parts += MagicLabVoice.parts(content) }
        if parts.isEmpty { voice.stop() } else { voice.play(parts, onDone: nil) }
    }

    func speakerPressed() {
        guard !voiceHeld else { return }
        switch mode {
        case .task: speakTask(byButton: true)
        case .teach: if let sayLine { speakHost(hostLine(sayLine)) }
        case .entry: speakHost(hostLine(course.welcomeKey))
        case .book: speakHost(hostLine("magicLab.bookHint"))
        case .unitEnd: speakHost(unitSpeech)
        }
    }

    // MARK: QA

    /// The QA screens: the child's place on the path at `topic` and `stage`, as if the topics before were done.
    func jumpForQA(topic: Int, stage: Int, taught: Bool = true) {
        course.jump(to: topic, stage: stage, taught: taught)
        practice = false
        practiceTopic = nil
    }

    /// The QA screens: a task of the current topic, now.
    func showTaskForQA() {
        stop()
        practice = false
        nextTask()
    }

    /// The QA screens: option `i` chosen, then everything stopped `seconds` later (a still in the middle).
    func chooseForQA(_ i: Int) { choose(i) }

    /// The QA screens: the end of a unit, without the video.
    func showUnitEndForQA(_ end: LabUnitResult) {
        stop()
        showUnitEnd(end)
        stop()
        videoPending = false
        confetti = nil
    }

    /// The QA screens: the lesson of `topic` as it stands after its first `steps` steps (no voice, no waiting).
    func showTeachForQA(_ topic: Int, steps: Int) {
        startTeach(topic) { $0.beginTasks() }
        stop()
        for step in teachSteps.prefix(steps) {
            applyTeachPicture(step.picture)
            if let line = step.line {
                instructionKey = line
                sayLine = line
            }
            if let letter = step.letter {
                teachLetter.shown = true
                teachLetter.bare = letter
                teachLetter.full = step.full ?? letter
                teachLetter.dropStart = nil
                teachLetter.glow = step.glow
                teachLetter.track = LabTrack()
            }
        }
        teachPicture.track = LabTrack()
        teachIndex = steps
        teachDone = steps >= teachSteps.count
        relayout()
    }

    /// The QA screens: the level-up video's last frame state (the object risen), without the video.
    func showRisenForQA(_ object: LabRisen) {
        risen = object
        videoLayer = true
        videoFade = LabTrack()
        riseStart = Date().addingTimeInterval(-Self.riseSeconds)
        videoShowing = true
    }

    func showBookForQA() {
        showBook()
        voice?.stop()
    }
}
