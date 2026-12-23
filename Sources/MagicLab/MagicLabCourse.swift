import Foundation

// The two courses of the Magic Lab behind one screen. Android has two fragments, MagicLabFragment (Hebrew, the nikud
// to first reading) and MagicLabEnglishFragment (English phonics), that differ only in their content, their voice and
// a few texts; here one game (MagicLabGame) runs either course through MagicLabCourse.

/// Which course the lab runs. Android ButtonsMenuFragment: the English lab for the English-only apps and for a child
/// who learns English, the Hebrew lab for a child who learns Hebrew.
enum MagicLabCourseKind: String, Hashable, Sendable {
    case hebrew
    case english

    static func forLearner(englishOnly: Bool, learned: LanguageIdentifier?) -> MagicLabCourseKind {
        englishOnly || learned == .english ? .english : .hebrew
    }
}

/// The end of a unit, from either course (UnitEnd, EnUnitEnd).
struct LabUnitResult: Hashable, Sendable {
    let passed: Bool
    let topic: Int
    let stageUp: Bool
    let topicDone: Bool
    let challengeWon: Bool
    let stars: Int
    let size: Int
}

/// What the level-up video brings up from the cauldron when a task was the unit's last: a picture and its text.
struct LabRisen: Hashable, Sendable {
    var picture: String?
    var text: String?
}

/// A task as the game and the screen need it, from either course: what is shown, what each choice does, and what
/// is said when.
struct LabScreenTask {
    let topic: Int
    let stage: Int
    let instruction: String
    let guided: Bool
    /// The stage pill: the stage is the one with the sound said (LabRules.guided / EnRules.guided), and the topic
    /// has levels (words and sentences).
    let stageGuided: Bool
    let hasLevels: Bool
    let targetKind: TargetKind
    let bottles: Bool
    let options: [LabOption]
    let correct: Set<Int>
    /// The big text as the task starts ("" when there is none).
    let target: String
    /// English content reads left to right ("pe_", "_at", "I see a cat."), Hebrew right to left.
    let targetLTR: Bool
    let targetAccessibility: String
    let picture: String?
    /// Picture options with names (shown with "names under pictures", and a speaker badge).
    let namedPictures: Bool
    let sentence: Bool
    let key: String
    /// The content said as the task appears, and from the speaker.
    let autoContent: LabSay?
    let buttonContent: LabSay?
    /// The speaker gives what the child should work out alone: pressing it counts as help.
    let buttonHelps: Bool
    /// Said again with the hint.
    let hint: LabSay?
    /// For each option: the bottle's result on the target, and what is said for it.
    let bottleMade: [String?]
    let bottleSay: [LabSay?]
    /// For each option: what is said when it is right, and when a card is wrong.
    let answerSay: [LabSay?]
    let wrongSay: [LabSay?]
    /// A picture card's speaker badge says its name.
    let badgeSay: [LabSay?]
    let risen: [LabRisen]
    /// For Learning Progress (wired later): the answer of option `i`, first try or not, helped or not.
    let learning: (Int, Bool, Bool) -> MagicLabLearningAnswer?

    var answer: Int { correct.min() ?? 0 }
    var cardCount: Int { bottles ? 3 : min(max(options.count, 1), 3) }
    var bottleCount: Int { bottles ? options.count : 3 }
}

/// What a step of Minik's lesson does to the picture card.
enum LabLessonPicture: Hashable, Sendable {
    case keep
    case hide
    /// The picture, its name under it (`names`), and the word said when the card is tapped. `pops`: it pops in.
    case show(picture: String, name: String, names: Bool, word: LabSay?, pops: Bool)
}

/// One step of Minik's lesson, from either course (LessonStep, EnStep).
struct LabLessonStep: Hashable, Sendable {
    /// Minik's sentence (a catalog key); the rest is unused.
    var line: String?
    var picture: LabLessonPicture = .keep
    /// The letter card: shown, then (with `full`) the new part drops in; `animate` plays the drop.
    var letter: String?
    var full: String?
    var animate = false
    var wand = false
    var glow = false
    var sound: LabSay?
    /// No letter or picture of its own but the sound of the picture step (Hebrew `.picture`).
    var touchesLetter: Bool { letter != nil }
}

/// One course: its topics, the child's progress in it, its tasks and its lessons.
@MainActor
protocol MagicLabCourse: AnyObject {
    var kind: MagicLabCourseKind { get }
    var topicCount: Int { get }
    var challengeTopic: Int { get }
    var firstTopic: Int { get }
    var hintAfter: Int { get }
    /// The practice unit's size (Android config.unitSize).
    var baseUnitSize: Int { get }
    var namesUnderPictures: Bool { get set }
    var started: Bool { get }
    var finished: Bool { get }
    var current: Int? { get }
    var stage: Int { get }
    var unitTasks: Int { get }
    var doneTopics: [Int] { get }
    func isDone(_ t: Int) -> Bool
    func isTaught(_ t: Int) -> Bool
    func reached(_ t: Int) -> Bool
    func stats(_ t: Int) -> TopicStats
    func stages(_ t: Int) -> Int
    func hasLevels(_ t: Int) -> Bool
    func unitSize(_ t: Int) -> Int
    func topicNameKey(_ t: Int) -> String
    func markTaught(_ t: Int)
    func task(topic: Int, practice: Bool, index: Int) -> LabScreenTask
    /// A practice task's record (the path does not move); `onPath`: the topic's own record too (catching up).
    func recordPractice(_ o: TaskOutcome, topic: Int, onPath: Bool)
    func practiceEnd(topic: Int, alone: Int, size: Int, catchUp: Bool) -> LabUnitResult
    func afterTask(_ o: TaskOutcome) -> LabUnitResult?
    func lesson(_ t: Int) -> [LabLessonStep]
    func save()
    /// The texts that differ between the courses.
    var welcomeKey: String { get }
    var aloneKey: String { get }
    var nextAloneKey: String { get }
    /// A Hebrew host line as the device's Hebrew voice is given it (Hila's clips need no help).
    func hebrewSpeech(_ text: String) -> String
    /// QA and tests: the child's place on the path at `topic` and `stage`, as if the topics before were done.
    func jump(to topic: Int, stage: Int, taught: Bool)
}

// MARK: Storage

/// Where a course keeps the child's progress (one string, Android's format).
protocol MagicLabProgressStoring: AnyObject {
    func load() -> String?
    func save(_ value: String)
}

/// Android saves "magicLab_<child slot>" (the Hebrew lab) and "magicLabEn_<child slot>" (the English lab), apart from
/// each other. Here each key is swapped per child by ChildProfileStore (ChildProfileStoredKey.learnerKeys lists them).
final class MagicLabProgressRepository: MagicLabProgressStoring {
    static let hebrewKey = "minik.magic-lab.progress.v1"
    static let englishKey = "minik.magic-lab-en.progress.v1"

    static func key(for course: MagicLabCourseKind) -> String { course == .english ? englishKey : hebrewKey }

    private let userDefaults: UserDefaults
    private let key: String

    init(course: MagicLabCourseKind, userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        key = Self.key(for: course)
    }

    func load() -> String? { userDefaults.string(forKey: key) }

    func save(_ value: String) { userDefaults.set(value, forKey: key) }
}

/// A store that forgets: the QA screens and the tests, so they never change a child's progress.
final class MagicLabMemoryProgressStore: MagicLabProgressStoring {
    private(set) var value: String?

    init(_ value: String? = nil) {
        self.value = value
    }

    func load() -> String? { value }

    func save(_ value: String) { self.value = value }
}

// MARK: The Hebrew course

@MainActor
final class HebrewLabCourse: MagicLabCourse {
    let kind = MagicLabCourseKind.hebrew
    private let config = LabConfig()
    private let maker: LabTaskMaker
    private var random: MagicLabRandom
    private let store: MagicLabProgressStoring
    private(set) var progress: LabProgress

    init(store: MagicLabProgressStoring, random: MagicLabRandom = MagicLabRandom()) {
        self.store = store
        var seed = random
        maker = LabTaskMaker(random: MagicLabRandom(seed: seed.next()))
        self.random = seed
        progress = LabProgress.parse(store.load())
    }

    var topicCount: Int { LabTopic.allCases.count }
    var challengeTopic: Int { LabTopic.challenge.ordinal }
    var firstTopic: Int { LabTopic.vowelA.ordinal }
    var hintAfter: Int { config.hintAfter }
    var baseUnitSize: Int { config.unitSize }
    var namesUnderPictures: Bool {
        get { progress.namesUnderPictures }
        set { progress.namesUnderPictures = newValue }
    }
    var started: Bool { progress.started }
    var finished: Bool { progress.finished }
    var current: Int? { progress.current?.ordinal }
    var stage: Int { progress.stage }
    var unitTasks: Int { progress.unitTasks }
    var doneTopics: [Int] { progress.done.map(\.ordinal).sorted() }

    private func topic(_ t: Int) -> LabTopic { LabTopic(rawValue: t) ?? .challenge }

    func isDone(_ t: Int) -> Bool { progress.done.contains(topic(t)) }
    func isTaught(_ t: Int) -> Bool { progress.taught.contains(topic(t)) }
    func reached(_ t: Int) -> Bool { progress.reached(topic(t)) }
    func stats(_ t: Int) -> TopicStats { progress.stats(topic(t)) }
    func stages(_ t: Int) -> Int { topic(t).stages }
    func hasLevels(_ t: Int) -> Bool { topic(t).hasLevels }
    func unitSize(_ t: Int) -> Int { config.unitSize(topic(t)) }

    func topicNameKey(_ t: Int) -> String {
        switch topic(t) {
        case .vowelA: return "magicLab.topicA"
        case .vowelI: return "magicLab.topicI"
        case .vowelO: return "magicLab.topicO"
        case .vowelE: return "magicLab.topicE"
        case .vowelU: return "magicLab.topicU"
        case .mixed: return "magicLab.topicMixed"
        case .potions: return "magicLab.topicPotions"
        case .dagesh: return "magicLab.topicDagesh"
        case .shva: return "magicLab.topicShva"
        case .shin: return "magicLab.topicShin"
        case .words: return "magicLab.topicWords"
        case .sentences: return "magicLab.topicSentences"
        case .challenge: return "magicLab.topicChallenge"
        }
    }

    static func instructionKey(_ i: LabInstruction) -> String {
        switch i {
        case .findSound: return "magicLab.findSound"
        case .findAlone: return "magicLab.findAlone"
        case .wordPicture: return "magicLab.wordPicture"
        case .listenWord: return "magicLab.listenWord"
        case .chunks: return "magicLab.chunks"
        case .sentence: return "magicLab.sentence"
        case .potionSound: return "magicLab.potionSound"
        case .potionPicture: return "magicLab.potionPicture"
        case .dageshSound: return "magicLab.dageshSound"
        case .dageshPicture: return "magicLab.dageshPicture"
        case .findShva: return "magicLab.findShva"
        case .shinListen: return "magicLab.shinListen"
        case .shinPicture: return "magicLab.shinPicture"
        }
    }

    static func lineKey(_ line: LessonLine) -> String {
        switch line {
        case .intro: return "magicLab.teachIntro"
        case .same: return "magicLab.teachSame"
        case .vav: return "magicLab.teachVav"
        case .yourTurn: return "magicLab.teachYourTurn"
        case .dagesh: return "magicLab.teachDagesh"
        case .withoutDot: return "magicLab.teachWithoutDot"
        case .withDot: return "magicLab.teachWithDot"
        case .shva: return "magicLab.teachShva"
        case .mixed: return "magicLab.teachMixed"
        case .potions: return "magicLab.teachPotions"
        case .words: return "magicLab.teachWords"
        case .sentences: return "magicLab.teachSentences"
        case .challenge: return "magicLab.teachChallenge"
        case .shin: return "magicLab.teachShin"
        case .dotRight: return "magicLab.teachDotRight"
        case .dotLeft: return "magicLab.teachDotLeft"
        }
    }

    var welcomeKey: String { "magicLab.welcome" }
    var aloneKey: String { "magicLab.stageAlone" }
    var nextAloneKey: String { "magicLab.nextAlone" }

    func hebrewSpeech(_ text: String) -> String { LabSpeech.hebrewInstruction(text) }

    func markTaught(_ t: Int) {
        guard !isTaught(t) else { return }
        progress.taught.insert(topic(t))
        save()
    }

    func task(topic t: Int, practice: Bool, index: Int) -> LabScreenTask {
        let raw = practice ? maker.practice(topic(t), progress, index: index) : maker.next(topic(t), stage: progress.stage, progress, index: index)
        return Self.screenTask(raw)
    }

    func recordPractice(_ o: TaskOutcome, topic t: Int, onPath: Bool) {
        progress = LabRules.record(progress, topic: topic(t), o, config: config, onPath: onPath)
    }

    func practiceEnd(topic t: Int, alone: Int, size: Int, catchUp: Bool) -> LabUnitResult {
        let (p, e) = LabRules.practiceEnd(progress, topic: topic(t), alone: alone, size: size, config: config, catchUp: catchUp)
        progress = p
        return Self.result(e)
    }

    func afterTask(_ o: TaskOutcome) -> LabUnitResult? {
        let (p, e) = LabRules.afterTask(progress, o, config: config)
        progress = p
        return e.map(Self.result)
    }

    func save() { store.save(progress.serialize()) }

    func jump(to t: Int, stage: Int, taught: Bool) {
        let before = Set(LabTopic.allCases.filter { $0.ordinal < t })
        progress.topic = t
        progress.stage = stage
        progress.unitTasks = 0
        progress.unitAlone = 0
        progress.done = before
        progress.taught = before.union(taught ? [topic(t)] : [])
    }

    private static func result(_ e: UnitEnd) -> LabUnitResult {
        LabUnitResult(passed: e.passed, topic: e.topic.ordinal, stageUp: e.stageUp, topicDone: e.topicDone,
                      challengeWon: e.challengeWon, stars: e.stars, size: e.size)
    }

    /// MagicLabFragment.showTask, right, wrong, showHint, rememberObject and speakTask for one task.
    static func screenTask(_ t: LabTask) -> LabScreenTask {
        let kind: TargetKind
        switch t.kind {
        case .soundPicture: kind = .syllable
        case .wordPicture, .chunksPicture: kind = .word
        case .sentencePicture: kind = .sentence
        case .potion, .dageshPotion: kind = t.picture != nil ? .letterPicture : .syllable
        case .pictureSyllable: kind = .picture
        case .soundSyllable, .findShva: kind = .none
        }
        let shown: String
        switch t.kind {
        case .soundSyllable, .pictureSyllable, .findShva: shown = ""
        default: shown = t.target
        }
        let say = t.targetSay.map { LabSay.hebrew($0) }
        let made = t.options.map { t.made($0) }
        let bottleSay = made.map { $0.map { LabSay.hebrew(LabSpeech.syllable($0)) } }
        let answerSay: [LabSay?] = t.options.indices.map { i in
            if t.bottles { return bottleSay[i] }
            switch t.kind {
            case .soundPicture: return t.options[i].say.map { .hebrew($0) }
            case .wordPicture, .chunksPicture, .sentencePicture, .pictureSyllable, .soundSyllable: return say
            default: return nil
            }
        }
        let wrongSay: [LabSay?] = t.options.map { o in
            switch t.kind {
            case .soundPicture: return o.say.map { .hebrew($0) }
            case .soundSyllable, .pictureSyllable: return LabSpeech.syllable(o.text).map { .hebrew($0) }
            default: return nil
            }
        }
        let risen: [LabRisen] = t.options.indices.map { i in
            let o = t.options[i]
            switch t.kind {
            case .soundPicture: return LabRisen(picture: o.picture, text: o.say)
            case .wordPicture, .chunksPicture: return LabRisen(picture: o.picture, text: t.targetSay)
            case .sentencePicture: return LabRisen(picture: o.picture, text: nil)
            case .soundSyllable, .findShva: return LabRisen(picture: nil, text: o.text)
            case .pictureSyllable: return LabRisen(picture: t.picture, text: t.pictureWord)
            case .potion, .dageshPotion: return LabRisen(picture: t.picture, text: t.picture != nil ? t.pictureWord : made[i]?.text)
            }
        }
        return LabScreenTask(
            topic: t.topic.ordinal, stage: t.stage, instruction: instructionKey(t.instruction), guided: t.guided,
            stageGuided: LabRules.guided(t.topic, t.stage), hasLevels: t.topic.hasLevels,
            targetKind: kind, bottles: t.bottles, options: t.options, correct: t.correct, target: shown, targetLTR: false,
            targetAccessibility: t.targetSay ?? t.target, picture: t.picture, namedPictures: t.namedPictures,
            sentence: t.kind == .sentencePicture, key: t.key,
            autoContent: t.guided ? say : nil, buttonContent: say, buttonHelps: !t.guided && say != nil, hint: say,
            bottleMade: made.map { $0?.text }, bottleSay: bottleSay, answerSay: answerSay, wrongSay: wrongSay,
            badgeSay: t.options.map { o in o.say.map { .hebrew($0) } }, risen: risen,
            learning: { i, firstTry, helped in MagicLabLearning.hebrew(t, option: i, firstTry: firstTry, helped: helped, level: t.stage) }
        )
    }

    func lesson(_ t: Int) -> [LabLessonStep] {
        let steps = LabLesson.build(topic(t), random: &random)
        return steps.indices.map { i in
            let step = steps[i]
            let clear: LabLessonPicture = LabLesson.pictureAt(steps, i) == nil ? .hide : .keep
            let word = LabLesson.pictureWordAt(steps, i).map { LabSay.hebrew($0) }
            switch step {
            case .say(let line):
                return LabLessonStep(line: Self.lineKey(line), picture: clear)
            case let .letter(bare, full, sound):
                return LabLessonStep(picture: clear, letter: bare, full: full, animate: true, wand: true, glow: true,
                                     sound: sound.map { .hebrew($0) })
            case let .plain(text, sound):
                return LabLessonStep(picture: clear, letter: text, glow: true, sound: sound.map { .hebrew($0) })
            case .picture(let w):
                return LabLessonStep(picture: .show(picture: w.picture, name: w.pointed, names: true, word: word, pops: true),
                                     sound: .hebrew(w.pointed))
            case let .reading(text, picture):
                return LabLessonStep(picture: .show(picture: picture, name: "", names: false, word: word, pops: true),
                                     letter: text, wand: true, sound: .hebrew(text))
            }
        }
    }
}

// MARK: The English course

@MainActor
final class EnglishLabCourse: MagicLabCourse {
    let kind = MagicLabCourseKind.english
    private let config = EnConfig()
    private let maker: EnTaskMaker
    private let store: MagicLabProgressStoring
    private let englishOnly: Bool
    private(set) var progress: EnProgress

    init(store: MagicLabProgressStoring, englishOnly: Bool, random: MagicLabRandom = MagicLabRandom()) {
        self.store = store
        self.englishOnly = englishOnly
        maker = EnTaskMaker(random: random)
        progress = EnProgress.parse(store.load())
    }

    var topicCount: Int { EnTopic.allCases.count }
    var challengeTopic: Int { EnTopic.challenge.ordinal }
    var firstTopic: Int { EnTopic.letterCase.ordinal }
    var hintAfter: Int { config.hintAfter }
    var baseUnitSize: Int { config.unitSize }
    var namesUnderPictures: Bool {
        get { progress.namesUnderPictures }
        set { progress.namesUnderPictures = newValue }
    }
    var started: Bool { progress.started }
    var finished: Bool { progress.finished }
    var current: Int? { progress.current?.ordinal }
    var stage: Int { progress.stage }
    var unitTasks: Int { progress.unitTasks }
    var doneTopics: [Int] { progress.done.map(\.ordinal).sorted() }

    private func topic(_ t: Int) -> EnTopic { EnTopic(rawValue: t) ?? .challenge }

    func isDone(_ t: Int) -> Bool { progress.done.contains(topic(t)) }
    func isTaught(_ t: Int) -> Bool { progress.taught.contains(topic(t)) }
    func reached(_ t: Int) -> Bool { progress.reached(topic(t)) }
    func stats(_ t: Int) -> TopicStats { progress.stats(topic(t)) }
    func stages(_ t: Int) -> Int { topic(t).stages }
    func hasLevels(_ t: Int) -> Bool { topic(t).hasLevels }
    func unitSize(_ t: Int) -> Int { config.unitSize(topic(t)) }

    func topicNameKey(_ t: Int) -> String {
        switch topic(t) {
        case .letterCase: return "magicLabEn.topicCase"
        case .letterSounds: return "magicLabEn.topicSounds"
        case .beginning: return "magicLabEn.topicBegin"
        case .ending: return "magicLabEn.topicEnd"
        case .shortVowels: return "magicLabEn.topicVowels"
        case .blending: return "magicLabEn.topicBlend"
        case .families: return "magicLabEn.topicFamilies"
        case .words: return "magicLab.topicWords"
        case .digraphs: return "magicLabEn.topicDigraphs"
        case .hfw: return "magicLabEn.topicHfw"
        case .magicE: return "magicLabEn.topicMagicE"
        case .vowelTeams: return "magicLabEn.topicTeams"
        case .rVowels: return "magicLabEn.topicR"
        case .sentences: return "magicLab.topicSentences"
        case .challenge: return "magicLab.topicChallenge"
        }
    }

    static func instructionKey(_ i: EnInstruction) -> String {
        switch i {
        case .caseLower: return "magicLabEn.caseLower"
        case .caseUpper: return "magicLabEn.caseUpper"
        case .soundLetter: return "magicLabEn.soundLetter"
        case .beginListen: return "magicLabEn.beginListen"
        case .beginAlone: return "magicLabEn.beginAlone"
        case .beginSound: return "magicLabEn.beginSound"
        case .endLetter: return "magicLabEn.endLetter"
        case .vowelPicture: return "magicLabEn.vowelPicture"
        case .middleVowel: return "magicLabEn.middleVowel"
        case .vowelSound: return "magicLabEn.vowelSound"
        case .blend: return "magicLabEn.blend"
        case .family: return "magicLabEn.family"
        case .wordPicture: return "magicLab.wordPicture"
        case .wordListen: return "magicLabEn.wordListen"
        case .digraphPicture: return "magicLabEn.digraphPicture"
        case .digraphBottle: return "magicLabEn.digraphBottle"
        case .hfwListen: return "magicLabEn.hfwListen"
        case .sentence: return "magicLab.sentence"
        }
    }

    static func lineKey(_ line: EnLine) -> String {
        switch line {
        case .caseIntro: return "magicLabEn.teachCase"
        case .caseTogether: return "magicLabEn.teachCaseTogether"
        case .soundsIntro: return "magicLabEn.teachSounds"
        case .beginIntro: return "magicLabEn.teachBegin"
        case .endIntro: return "magicLabEn.teachEnd"
        case .vowelsIntro: return "magicLabEn.teachVowels"
        case .blendIntro: return "magicLabEn.teachBlend"
        case .familyIntro: return "magicLabEn.teachFamilies"
        case .words: return "magicLab.teachWords"
        case .digraphIntro: return "magicLabEn.teachDigraphs"
        case .thTwo: return "magicLabEn.teachTh"
        case .hfwIntro: return "magicLabEn.teachHfw"
        case .hfwTricky: return "magicLabEn.teachHfwTricky"
        case .magicEIntro: return "magicLabEn.teachMagicE"
        case .teamsIntro: return "magicLabEn.teachTeams"
        case .ooIntro: return "magicLabEn.teachOo"
        case .rIntro: return "magicLabEn.teachR"
        case .longer: return "magicLabEn.teachLonger"
        case .sentences: return "magicLab.teachSentences"
        case .challenge: return "magicLab.teachChallenge"
        case .yourTurn: return "magicLab.teachYourTurn"
        }
    }

    var welcomeKey: String { "magicLabEn.welcome" }
    var aloneKey: String { "magicLabEn.stageAlone" }
    var nextAloneKey: String { "magicLabEn.nextAlone" }

    func hebrewSpeech(_ text: String) -> String { EnHebrewVoice.say(text) }

    func markTaught(_ t: Int) {
        guard !isTaught(t) else { return }
        progress.taught.insert(topic(t))
        save()
    }

    func task(topic t: Int, practice: Bool, index: Int) -> LabScreenTask {
        let raw = practice ? maker.practice(topic(t), progress, index: index) : maker.next(topic(t), stage: progress.stage, progress, index: index)
        return Self.screenTask(raw, englishOnly: englishOnly)
    }

    func recordPractice(_ o: TaskOutcome, topic t: Int, onPath: Bool) {
        progress = EnRules.record(progress, topic: topic(t), o, config: config, onPath: onPath)
    }

    func practiceEnd(topic t: Int, alone: Int, size: Int, catchUp: Bool) -> LabUnitResult {
        let (p, e) = EnRules.practiceEnd(progress, topic: topic(t), alone: alone, size: size, config: config, catchUp: catchUp)
        progress = p
        return Self.result(e)
    }

    func afterTask(_ o: TaskOutcome) -> LabUnitResult? {
        let (p, e) = EnRules.afterTask(progress, o, config: config)
        progress = p
        return e.map(Self.result)
    }

    func save() { store.save(progress.serialize()) }

    func jump(to t: Int, stage: Int, taught: Bool) {
        let before = Set(EnTopic.allCases.filter { $0.ordinal < t })
        progress.topic = t
        progress.stage = stage
        progress.unitTasks = 0
        progress.unitAlone = 0
        progress.done = before
        progress.taught = before.union(taught ? [topic(t)] : [])
    }

    private static func result(_ e: EnUnitEnd) -> LabUnitResult {
        LabUnitResult(passed: e.passed, topic: e.topic.ordinal, stageUp: e.stageUp, topicDone: e.topicDone,
                      challengeWon: e.challengeWon, stars: e.stars, size: e.size)
    }

    /// MagicLabEnglishFragment.showTask, right, wrong, showHint, rememberObject and speakTask for one task.
    static func screenTask(_ t: EnTask, englishOnly: Bool) -> LabScreenTask {
        let kind: TargetKind
        switch t.kind {
        case .caseMatch, .vowelPicture, .digraphPicture: kind = .syllable
        case .letterPicture: kind = t.target.isEmpty ? .none : .syllable
        case .soundLetter: kind = t.picture != nil ? .picture : .none
        case .lastLetter, .middleVowel, .familyOnset, .digraphBottle: kind = .letterPicture
        case .vowelSound, .hfwCard: kind = .none
        case .blendPicture, .wordPicture: kind = .word
        case .sentencePicture: kind = .sentence
        }
        let say = t.targetSay.map { LabSay.english($0) }
        let madeSay = t.options.map { t.madeSay($0).map { LabSay.english($0) } }
        let answerSay: [LabSay?] = t.options.indices.map { i in
            if t.bottles { return madeSay[i] }
            let o = t.options[i]
            switch t.kind {
            case .letterPicture, .vowelPicture, .digraphPicture, .blendPicture: return o.say.map { .english($0) }
            case .wordPicture, .sentencePicture: return say
            case .hfwCard: return .english(EnSay.join(o.text, EnContent.hfwExamples[o.text]))
            default: return nil
            }
        }
        let wrongSay: [LabSay?] = t.options.map { o in t.namedPictures ? o.say.map { .english($0) } : nil }
        let risen: [LabRisen] = t.options.map { o in
            if t.kind == .sentencePicture { return LabRisen(picture: o.picture, text: nil) }
            if t.kind == .hfwCard { return LabRisen(picture: nil, text: o.text) }
            if !t.bottles { return LabRisen(picture: o.picture, text: o.text.isEmpty ? nil : o.text) }
            return LabRisen(picture: t.picture, text: t.pictureWord ?? t.made(o))
        }
        return LabScreenTask(
            topic: t.topic.ordinal, stage: t.stage, instruction: instructionKey(t.instruction), guided: t.guided,
            stageGuided: EnRules.guided(t.topic, t.stage), hasLevels: t.topic.hasLevels,
            targetKind: kind, bottles: t.bottles, options: t.options, correct: t.correct, target: t.target, targetLTR: true,
            targetAccessibility: t.target.isEmpty ? (t.pictureWord ?? "") : t.target, picture: t.picture,
            namedPictures: t.namedPictures, sentence: t.kind == .sentencePicture, key: t.key,
            autoContent: t.autoSay ? say : nil, buttonContent: say, buttonHelps: t.sayHelps, hint: say,
            bottleMade: t.options.map { Optional(t.made($0)) }, bottleSay: madeSay, answerSay: answerSay, wrongSay: wrongSay,
            badgeSay: t.options.map { o in o.say.map { .english($0) } }, risen: risen,
            learning: { i, firstTry, helped in MagicLabLearning.english(t, option: i, firstTry: firstTry, helped: helped, englishOnly: englishOnly) }
        )
    }

    func lesson(_ t: Int) -> [LabLessonStep] {
        var shownPicture: String?
        return EnLesson.build(topic(t)).map { step in
            switch step {
            case .say(let line):
                return LabLessonStep(line: Self.lineKey(line))
            case let .show(text, say, picture, from):
                // The picture beside the card is only this step's own example.
                let card: LabLessonPicture
                if let picture {
                    let word = EnContent.pictures.first { $0.value == picture }.map { EnContent.wordText($0.key) } ?? ""
                    card = .show(picture: picture, name: word, names: true, word: .english(word), pops: shownPicture != picture)
                } else {
                    card = .hide
                }
                shownPicture = picture
                return LabLessonStep(picture: card, letter: from ?? text, full: from != nil ? text : nil, animate: from != nil,
                                     wand: from != nil, glow: true, sound: say.map { .english($0) })
            }
        }
    }
}
