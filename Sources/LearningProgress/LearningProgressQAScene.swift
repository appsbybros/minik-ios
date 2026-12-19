import SwiftUI

/// QA captures of Learning Progress: launch with `-MinikScreenshotScene minikqa.learningprogress[.<state>][.en]`.
/// RootView shows the screen over the hub, with two made-up children (Noa learns Hebrew, Adam English) and a
/// made-up record in a temporary folder; nothing real is read or changed. States:
/// - (none): Noa's screen with three suggestions, the small cards and the area cards;
/// - `empty`: a child without answers ("Minik is still getting to know ..."); `allgood`: nothing to strengthen;
/// - `area.<letters|words|reading|math|english|feelings>[.patterns]`: an area's details (Letters: כ chosen on the
///   board); `.patterns` opens them scrolled to "Areas to practice";
/// - `switch`: Adam's screen and the question before practising as him, in English; `charts`: the charts tab.
/// `.en` starts on Adam. The intro's switch and button need no scene: any `minikqa.home` launch shows the intro.
enum LearningProgressQAScene {
    static let prefix = "minikqa.learningprogress"

    struct State: Hashable {
        var kind = "main"
        var area: LearningArea?
        var scrollsToPatterns = false
        var startsOnEnglishChild = false
    }

    static var current: State? {
        guard let name = StoreScreenshotScene.name else { return nil }
        if name == prefix { return State() }
        guard let rest = StoreScreenshotScene.value(after: prefix) else { return nil }
        var parts = rest.split(separator: ".").map(String.init)
        var state = State()
        if parts.last == "en" {
            state.startsOnEnglishChild = true
            parts.removeLast()
        }
        if let first = parts.first { state.kind = first }
        if state.kind == "area" {
            guard parts.count > 1, let area = LearningArea.byKey(parts[1]) else { return nil }
            state.area = area
            state.scrollsToPatterns = parts.count > 2 && parts[2] == "patterns"
        }
        return state
    }
}

@MainActor
struct LearningProgressQAScreen: View {
    let state: LearningProgressQAScene.State
    let configuration: ProductConfiguration

    var body: some View {
        let data = LearningProgressQAData.prepare(state, configuration: configuration)
        LearningProgressView(
            configuration: configuration,
            childProfiles: data.profiles,
            learnedLanguage: data.activeLanguage,
            onPractice: { _ in },
            onClose: {},
            initialLearner: data.startLearner,
            qaArea: state.area,
            qaItem: state.area == .letters ? "כ" : nil,
            qaSwitch: state.kind == "switch",
            qaCharts: state.kind == "charts",
            qaPatterns: state.scrollsToPatterns
        )
    }
}

/// The made-up children and record of the QA captures (prepared once per launch).
@MainActor
enum LearningProgressQAData {
    struct Prepared {
        let profiles: ChildProfileStore
        let activeLanguage: LanguageIdentifier
        let startLearner: ChildProfileLearner
    }

    private static var prepared: Prepared?

    static func prepare(_ state: LearningProgressQAScene.State, configuration: ProductConfiguration) -> Prepared {
        if let prepared { return prepared }
        let suite = "minikqa.learningprogress"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let product = configuration.variant
        let profiles = ChildProfileStore(product: product, userDefaults: defaults)
        let languages = LearnedLanguageRepository(userDefaults: defaults)
        _ = profiles.addChild(named: "Adam")
        languages.save(.english, for: configuration)
        let adam = profiles.selectedChildID
        _ = profiles.addChild(named: "Noa")
        languages.save(product == .minikPlusEnglish ? .english : .hebrew, for: configuration)
        let noa = profiles.selectedChildID

        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("learning-progress-qa-\(UUID().uuidString)")
        let store = LearningStore(folder: folder)
        LearningRecorder.store = store
        if let noa, state.kind != "empty" {
            seed(store, childID: noa.uuidString, allGood: state.kind == "allgood", english: product == .minikPlusEnglish)
        }
        if let adam {
            seed(store, childID: adam.uuidString, allGood: false, english: true)
        }
        let startsOnAdam = state.startsOnEnglishChild || state.kind == "switch"
        let result = Prepared(
            profiles: profiles,
            activeLanguage: product == .minikPlusEnglish ? .english : .hebrew,
            startLearner: startsOnAdam ? adam.map { .child($0) } ?? .guest : noa.map { .child($0) } ?? .guest
        )
        prepared = result
        return result
    }

    /// A record of about two weeks: letters, words, reading, numbers and the films' questions.
    private static func seed(_ store: LearningStore, childID: String, allGood: Bool, english: Bool) {
        let lang = english ? "en" : "he"
        let letterArea: LearningArea = english ? .english : .letters
        let letters = english ? ["b", "d", "m", "s", "n"] : ["ב", "כ", "ד", "ה", "מ"]
        var answers: [LearningAnswer] = []
        func add(
            _ game: LearningGame, _ areas: [LearningArea], _ skill: String, _ item: String, right: Int, of all: Int,
            chosen: String? = nil, helped: Bool = false, language: String? = nil
        ) {
            for index in 0 ..< all {
                // 7 shares no factor with these counts, so the wrong answers are spread and exactly `right` are right.
                let isRight = index * 7 % all < right
                answers.append(LearningAnswer(
                    game: game, areas: areas, skill: skill, item: item, right: isRight, firstTry: true,
                    helped: helped && index % 3 == 0, lang: language ?? lang, chosen: isRight ? nil : chosen,
                    level: 2, responseMs: 1600
                ))
            }
        }
        add(.catchLetters, [letterArea], LearningSkill.letterByEar, letters[0], right: 10, of: 10)
        add(.catchLetters, [letterArea], LearningSkill.letterByEar, letters[1], right: allGood ? 10 : 4, of: 10, chosen: letters[0])
        add(.catchLetters, [letterArea], LearningSkill.letterByEar, letters[2], right: allGood ? 9 : 7, of: 10, chosen: letters[0])
        add(.catchLetters, [letterArea], LearningSkill.letterByEar, letters[3], right: 2, of: 3)
        add(.firstLetterPictures, [letterArea], LearningSkill.firstLetterPicture, letters[4], right: allGood ? 9 : 8, of: 10)
        let words = english ? ["dog", "cat", "house"] : ["כלב", "חתול", "בית"]
        add(.buildWord, [.words], LearningSkill.buildWord, words[0], right: allGood ? 6 : 3, of: 6)
        add(.buildWord, [.words], LearningSkill.buildWord, words[1], right: 6, of: 6)
        add(.pictureToWord, [.words], LearningSkill.readWord, words[2], right: allGood ? 6 : 4, of: 6, chosen: words[1])
        if !english {
            add(.magicLab, [.reading], LearningSkill.vowels, "i", right: allGood ? 6 : 4, of: 6, chosen: "e", helped: true)
            add(.magicLab, [.reading], LearningSkill.dagesh, "dagesh", right: 5, of: 5)
        }
        add(.toyStore, [.math], LearningSkill.storeCount, "count", right: 8, of: 8)
        add(.toyStore, [.math], LearningSkill.subtraction, "change", right: allGood ? 6 : 3, of: 6)
        add(.bigSmallEqual, [.math], LearningSkill.compare, "numbers", right: 6, of: 6)
        add(.cinema, [.feelings], LearningSkill.feelings, "happy", right: 4, of: 4)
        add(.cinema, [.feelings], LearningSkill.storyOrder, "film1", right: 1, of: 1)

        let now = LearningStore.now()
        let step: Int64 = 40 * 60 * 1000
        for (index, answer) in answers.enumerated() {
            store.add(answer, childID: childID, time: now - Int64(answers.count - index) * step)
        }
        let calendar = Calendar.current
        for daysAgo in [0, 1, 2, 4, 5, 7, 8, 11, 13] {
            guard let date = calendar.date(byAdding: .day, value: -daysAgo, to: Date()) else { continue }
            let day = LearningStore.dayKey(date)
            for answer in 0 ..< 24 {
                store.addToDay(childID: childID, day: day, right: allGood || answer % 6 != 0, seconds: 0)
            }
            store.addToDay(childID: childID, day: day, right: nil, seconds: Double(540 + 60 * daysAgo))
        }
    }
}
