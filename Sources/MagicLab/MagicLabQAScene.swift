import SwiftUI

/// QA captures of the Magic Lab: launch with `-MinikScreenshotScene minikqa.magiclab.<scene>` (and
/// `-AppleLanguages (he)` or `(en)`). RootView shows the scene over the hub; normal launches never set the argument.
/// The tasks are seeded, the lab is quiet, the endless bubbles are off and no child's progress is read or changed.
/// They follow Android's device QA run of the lab (8cce0fc: MagicLabDeviceTest's entry, book, lesson, each kind of
/// task, the hint, the unit's end and the level-up video). "en-" scenes run the English lab.
enum MagicLabQAScene: String, CaseIterable {
    /// The entry of a child on the path (two topics done): Continue, Practise again, My Magic Book, the names switch.
    case entry
    /// The entry of a new child: Start.
    case start
    /// My Magic Book: two topics done, the third the current one, the rest locked.
    case book
    /// Minik's lesson of kamatz and patach: the letter with its mark and a word with its picture.
    case teach
    /// The lesson of the shin and sin dots (the dot dropped in).
    case teachShin
    /// The first vowel's tasks with the sound (three pictures with their names and speaker badges).
    case sound
    /// The vowel read alone.
    case alone
    /// The potion bottles on the shelf, a bare letter (and a picture) in the bubble.
    case potion
    /// The dagesh: bottles with and without a dot.
    case dagesh
    /// The shva.
    case shva
    /// The shin and sin.
    case shin
    /// Reading a word in its yellow frame.
    case word
    /// Reading a sentence (two lines in the frame).
    case sentence
    /// The big challenge (eight stars in the pill).
    case challenge
    /// Two wrong answers: the right one glows as the hint.
    case hint
    /// Two wrong bottles: the right bottle glows.
    case hintBottle
    /// The end of a unit that moves the child on.
    case unit
    /// The level-up video's object risen from the cauldron (without the video).
    case risen
    /// The menu card's picture and title.
    case card
    // The English lab.
    case enEntry = "en-entry"
    case enBook = "en-book"
    case enTeach = "en-teach"
    case enCase = "en-case"
    case enSounds = "en-sounds"
    case enBegin = "en-begin"
    case enVowels = "en-vowels"
    case enBlend = "en-blend"
    case enFamilies = "en-families"
    case enDigraphs = "en-digraphs"
    case enHfw = "en-hfw"
    case enSentence = "en-sentence"
    case enHint = "en-hint"
    case enUnit = "en-unit"
    case enCard = "en-card"

    static let prefix = "minikqa.magiclab"

    static var current: MagicLabQAScene? {
        StoreScreenshotScene.value(after: prefix).flatMap { MagicLabQAScene(rawValue: $0) }
    }

    var course: MagicLabCourseKind { rawValue.hasPrefix("en-") ? .english : .hebrew }

    /// The topic and stage the child is at for the scene.
    var place: (topic: Int, stage: Int) {
        switch self {
        case .entry, .book, .unit, .risen: return (LabTopic.vowelO.ordinal, 0)
        case .start, .card, .enCard: return (0, 0)
        case .teach, .sound, .hint: return (LabTopic.vowelA.ordinal, 0)
        case .alone: return (LabTopic.vowelA.ordinal, 1)
        case .teachShin, .shin: return (LabTopic.shin.ordinal, 0)
        case .potion, .hintBottle: return (LabTopic.potions.ordinal, 1)
        case .dagesh: return (LabTopic.dagesh.ordinal, 1)
        case .shva: return (LabTopic.shva.ordinal, 1)
        case .word: return (LabTopic.words.ordinal, 0)
        case .sentence: return (LabTopic.sentences.ordinal, 2)
        case .challenge: return (LabTopic.challenge.ordinal, 0)
        case .enEntry, .enBook, .enUnit: return (EnTopic.ending.ordinal, 0)
        case .enTeach, .enBlend: return (EnTopic.blending.ordinal, 0)
        case .enCase, .enHint: return (EnTopic.letterCase.ordinal, 1)
        case .enSounds: return (EnTopic.letterSounds.ordinal, 1)
        case .enBegin: return (EnTopic.beginning.ordinal, 0)
        case .enVowels: return (EnTopic.shortVowels.ordinal, 1)
        case .enFamilies: return (EnTopic.families.ordinal, 1)
        case .enDigraphs: return (EnTopic.digraphs.ordinal, 1)
        case .enHfw: return (EnTopic.hfw.ordinal, 0)
        case .enSentence: return (EnTopic.sentences.ordinal, 1)
        }
    }
}

struct MagicLabQAScreen: View {
    let scene: MagicLabQAScene
    let englishOnly: Bool
    @Environment(\.interfaceLocaleID) private var interfaceLocaleID

    init(scene: MagicLabQAScene, englishOnly: Bool) {
        self.scene = scene
        self.englishOnly = englishOnly
    }

    var body: some View {
        switch scene {
        case .card, .enCard:
            ZStack {
                MinikSkyBackground()
                VStack(spacing: 12) {
                    MagicLabCardArt(made: scene == .enCard ? "Bb" : "מָ")
                        .frame(width: 240)
                    Text(verbatim: LabCopy(locale: interfaceLocaleID).text("magicLab.title"))
                        .font(MinikPretty.titleFont(20))
                        .foregroundStyle(MinikPretty.navy)
                        .multilineTextAlignment(.center)
                }
            }
        default:
            MagicLabView(game: Self.makeGame(scene, englishOnly: englishOnly), onExit: {})
        }
    }

    /// The lab at the scene's place. Its first layout puts it where the scene shows it, in the same pass as the layout
    /// (no entry first and no wait): a scene that set its state after a wait (a fixed 0.4 s, then a poll of the first
    /// layout) still showed the entry in some 8-second captures (runs 50444390717 and 50455047682, English).
    @MainActor
    static func makeGame(_ scene: MagicLabQAScene, englishOnly: Bool) -> MagicLabGame {
        let store = MagicLabMemoryProgressStore()
        let course: MagicLabCourse = scene.course == .english
            ? EnglishLabCourse(store: store, englishOnly: englishOnly, random: MagicLabRandom(seed: 11))
            : HebrewLabCourse(store: store, random: MagicLabRandom(seed: 11))
        if scene != .start {
            course.jump(to: scene.place.topic, stage: scene.place.stage, taught: true)
        }
        let game = MagicLabGame(course: course, seed: 7, speaks: false, playsMedia: false, ambient: false)
        switch scene {
        case .entry, .start, .enEntry, .card, .enCard:
            break // The lab's own start: the entry.
        default:
            game.startForQA = { game in prepare(game, scene) }
        }
        return game
    }

    @MainActor
    private static func prepare(_ game: MagicLabGame, _ scene: MagicLabQAScene) {
        switch scene {
        case .book, .enBook:
            game.showBookForQA()
        case .teach:
            game.showTeachForQA(LabTopic.vowelA.ordinal, steps: 4)
        case .teachShin:
            game.showTeachForQA(LabTopic.shin.ordinal, steps: 4)
        case .enTeach:
            game.showTeachForQA(EnTopic.blending.ordinal, steps: 3)
        case .unit, .enUnit:
            let topic = scene.place.topic
            game.showUnitEndForQA(LabUnitResult(passed: true, topic: topic, stageUp: true, topicDone: false,
                                                challengeWon: false, stars: 5, size: 6))
        case .risen:
            let word = LabContent.words.first { $0.picture.isEmpty == false }
            game.showRisenForQA(LabRisen(picture: word?.picture, text: word?.pointed))
        case .hint, .hintBottle, .enHint:
            game.showTaskForQA()
            Task { @MainActor [weak game] in
                guard let game else { return }
                await chooseTwoWrong(game)
            }
        default:
            game.showTaskForQA()
        }
    }

    /// Two wrong answers, one after the other, then the hint.
    @MainActor
    private static func chooseTwoWrong(_ game: MagicLabGame) async {
        guard let task = game.task else { return }
        let wrong = task.options.indices.filter { !task.correct.contains($0) }
        for i in wrong.prefix(2) {
            try? await Task.sleep(nanoseconds: 300_000_000)
            game.chooseForQA(i)
            try? await Task.sleep(nanoseconds: task.bottles ? 1_600_000_000 : 800_000_000)
        }
    }
}
