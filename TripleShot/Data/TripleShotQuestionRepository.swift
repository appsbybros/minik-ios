import Foundation

// Port of data/TripleShotQuestionRepository.kt (TripleShotGame 2ba5512). Spec 04 §4.1-4.10.
// Not ported (DESIGN 3: the iOS app has no debug launch extras): Android 2ba5512's debug-only `qaQuestionIds`
// (TripleShotDemoActivity's "qaQuestionIds" extra; release builds force it empty) and `qaQuestion`, so every list entry
// is generated as in a release build. Android 2ba5512's plural Hebrew intro message ("התשובות שלכם") is ported.
//
// - Main thread only (Kotlin `@Synchronized` on `shuffledTopics`, `generate` and `shippedTopicKeys`; every caller is
//   UI code).
// - Every QuestionTopic has its own QuestionEngine (one generator) and its own saved adaptive level
//   ("<difficultyKey>_level", "<difficultyKey>_cal"; subjects that are still one topic keep their old question-mode
//   keys). A session holds one KotlinRandom(seed) shared by every engine and generator of the match, and builds a
//   topic's engine the first time that topic is asked; QuestionTopicRotation decides which topic asks each index.
// - `shuffledTopics` returns an AdaptiveQuestionList: Kotlin's anonymous lazy AbstractList of 4096 entries. An entry
//   is generated the first time its index is read, at the difficulty level of that moment.
// - Kotlin `runCatching` around building a topic's engine: the iOS failures it can see are the ones that throw here
//   (a missing bank: AResources.FileNotFoundException; an invalid bank: QuestionsIllegalArgumentException; an empty
//   or mixed-mode bank: RepositoryError). The question library's own `require`s stay preconditions (never reached
//   with the packaged banks, which the unit tests read).
// - Parsed banks are cached by "<language>:<path>" and words.xml once (Kotlin `bankCache` / `wordsCache`).
// - `context.assets.list(folder)` is AResources.listAssets (AKitAdditionsCore.swift).
// - Preferences "triple_shot_question_difficulty_v2" (AndroidKit ASharedPreferences).
// - The language follows `ConfigurationCompat.getLocales(context.resources.configuration)[0]`; AndroidKit gives
//   every context the app window's configuration (first iOS preferred language, DESIGN 2.7).

/**
 * Thin compatibility adapter: TripleShot keeps its existing TripleShotQuestion API while all
 * content/difficulty now comes from questionenginelib + XML assets.
 *
 * Every [QuestionTopic] has its own engine and adaptive level, saved as `<difficultyKey>_level` /
 * `<difficultyKey>_cal` (the subjects that are still one topic keep their old question-mode keys).
 */
enum TripleShotQuestionRepository {
    private static let TAG = "TripleShotQuestions"
    private static let PREFS = "triple_shot_question_difficulty_v2"
    private static let ADAPTIVE_LIST_SIZE = 4096
    private static let INTRO_SHOWN_KEY = "adaptive_intro_shown"
    nonisolated(unsafe) private static var appContext: AContext? = nil
    nonisolated(unsafe) private static var questionLanguage = "en"

    /** One match's questions: an engine per topic, built the first time that topic is asked. */
    private final class Session {
        let random: KotlinRandom
        /// Kotlin `HashMap<String, QuestionEngine?>`: a topic that could not be built is stored as nil.
        var engines: [String: QuestionEngine?] = [:]

        init(seed: Int64) {
            random = KotlinRandom(seed: seed)
        }
    }

    private struct Origin {
        let question: Question
        let engine: QuestionEngine
        let topic: QuestionTopic
    }

    /// Kotlin `error(...)` (IllegalStateException) inside the `runCatching` of `engineFor`.
    private struct RepositoryError: Error, CustomStringConvertible {
        let message: String
        var description: String { return "java.lang.IllegalStateException: \(message)" }
    }

    nonisolated(unsafe) private static var originByQuestionId: [String: Origin] = [:]
    nonisolated(unsafe) private static var lastSession: Session? = nil

    /** Parsed banks by language and asset path; the packaged banks never change while the app runs. */
    nonisolated(unsafe) private static var bankCache: [String: [Question]] = [:]
    nonisolated(unsafe) private static var wordsCache: [WordEntry]? = nil
    /// Kotlin `private var shippedTopicKeys: Set<String>?` (renamed: Swift would not tell it from the function).
    nonisolated(unsafe) private static var shippedTopicKeysCache: Set<String>? = nil

    static func initialize(context: AContext) {
        let app = context.applicationContext
        appContext = app
        questionLanguage = ["he", "iw"].contains((AConfigurationCompat.getLocales(context.resources.configuration)[0] ?? ALocale.getDefault()).language) ? "he" : "en"
        let prefs = app.getSharedPreferences(PREFS, MODE_PRIVATE)
        if !prefs.getBoolean(INTRO_SHOWN_KEY, false) {
            let he = ["he", "iw"].contains((AConfigurationCompat.getLocales(app.resources.configuration)[0] ?? ALocale.getDefault()).language)
            let message: String
            if he {
                message = "מתחילים ברמה בינונית. הרמה תותאם אוטומטית לפי התשובות שלכם."
            } else {
                message = "You start at a medium level. Difficulty will adjust automatically from your answers."
            }
            AToast.makeText(message, AToast.LENGTH_LONG).show()
            prefs.edit().putBoolean(INTRO_SHOWN_KEY, true).apply()
        }
    }

    /**
     * Topics whose Hebrew and English banks are both packaged, in display order. A topic whose bank is not
     * written yet is left out (the picker does not offer it and matches skip it).
     */
    static func availableTopics(context: AContext) -> [QuestionTopic] {
        let shipped = shippedTopicKeys(context: context.applicationContext)
        return QuestionTopicCatalog.all.filter { shipped.contains($0.key) }
    }

    /** Every topic of [categories] (all subjects when empty); kept for callers that think in subjects. */
    static func shuffled(seed: Int64, categories: KLinkedSet<QuestionCategory>) -> AdaptiveQuestionList {
        return shuffledTopics(
            seed: seed,
            topics: QuestionTopicCatalog.topicsOf(categories.isEmpty ? KLinkedSet(QuestionCategory.allCases) : categories)
        )
    }

    /**
     * Backward-compatible List API with adaptive internals.
     * Existing game code can keep using questions[index]. A question is generated only the first
     * time that index is requested, so after recordAnswer() the *next* index immediately uses the
     * newly adjusted level instead of waiting for the next match. Subjects take turns, and the
     * selected topics of a subject take turns ([QuestionTopicRotation]).
     */
    static func shuffledTopics<C: Sequence>(seed: Int64, topics: C) -> AdaptiveQuestionList where C.Element == QuestionTopic {
        guard let context = appContext else {
            preconditionFailure("TripleShotQuestionRepository.initialize(context) must be called first")
        }
        let shipped = shippedTopicKeys(context: context)
        let requested = Array(topics)
        let active = QuestionTopicCatalog.playable(requested.isEmpty ? QuestionTopicCatalog.all : requested) {
            shipped.contains($0.key)
        }
        precondition(!active.isEmpty, "No question topics are packaged")
        let session = Session(seed: seed)
        lastSession = session
        let rotation = QuestionTopicRotation(active, seed)

        return AdaptiveQuestionList(size: ADAPTIVE_LIST_SIZE) { index in
            generate(context: context, session: session, rotation: rotation, index: index)
        }
    }

    /** Call once when the human commits an answer. The next generated question reflects the change. */
    static func recordAnswer(questionId: String, selectedAnswerIndex: Int, responseTimeMs: Int64 = -1) {
        guard let origin = originByQuestionId[questionId] else { return }
        let result = origin.engine.recordAnswer(question: origin.question, answerIndex: selectedAnswerIndex,
                                                responseTimeMs: responseTimeMs)
        persist(difficultyKey: origin.topic.difficultyKey, s: result.state)
    }

    static func currentLevel(topic: QuestionTopic) -> Int? {
        let engine: QuestionEngine? = lastSession?.engines[topic.key] ?? nil
        if let engine = engine, let mode = engine.registeredModes().first,
           let level = engine.getDifficultyState(mode: mode)?.level {
            return level
        }
        return load(difficultyKey: topic.difficultyKey)?.level
    }

    static func currentLevel(category: QuestionCategory) -> Int? {
        guard let topic = QuestionTopicCatalog.topicsOf(category).first else { return nil }
        return currentLevel(topic: topic)
    }

    // Unlabelled forms of the calls above (Kotlin positional arguments).
    static func initialize(_ context: AContext) { initialize(context: context) }
    static func availableTopics(_ context: AContext) -> [QuestionTopic] { return availableTopics(context: context) }
    static func shuffled(_ seed: Int64, _ categories: KLinkedSet<QuestionCategory>) -> AdaptiveQuestionList {
        return shuffled(seed: seed, categories: categories)
    }
    static func shuffledTopics<C: Sequence>(_ seed: Int64, _ topics: C) -> AdaptiveQuestionList where C.Element == QuestionTopic {
        return shuffledTopics(seed: seed, topics: topics)
    }
    static func recordAnswer(_ questionId: String, _ selectedAnswerIndex: Int, _ responseTimeMs: Int64 = -1) {
        recordAnswer(questionId: questionId, selectedAnswerIndex: selectedAnswerIndex, responseTimeMs: responseTimeMs)
    }
    static func currentLevel(_ topic: QuestionTopic) -> Int? { return currentLevel(topic: topic) }
    static func currentLevel(_ category: QuestionCategory) -> Int? { return currentLevel(category: category) }

    private static func generate(context: AContext, session: Session, rotation: QuestionTopicRotation, index: Int) -> TripleShotQuestion {
        // A bank that cannot be read is skipped: the next topic in the rotation asks instead.
        for step in kuntil(0, rotation.period) {
            let topic = rotation.topicAt(index + step)
            guard let engine = engineFor(context: context, session: session, topic: topic) else { continue }
            let q = engine.nextQuestion(mode: engine.registeredModes().first!)
            originByQuestionId[q.id] = Origin(question: q, engine: engine, topic: topic)
            return q.toTripleShot(category: topic.category)
        }
        preconditionFailure("None of the selected question banks can be read")
    }

    private static func engineFor(context: AContext, session: Session, topic: QuestionTopic) -> QuestionEngine? {
        if session.engines.index(forKey: topic.key) != nil { return session.engines[topic.key] ?? nil }
        var engine: QuestionEngine? = nil
        do {
            let generator = try generatorFor(context: context, topic: topic, random: session.random)
            // No saved evidence -> library's true middle level. Saved evidence -> continue from there.
            let e = QuestionEngine(generators: [generator], random: session.random)
            if let saved = load(difficultyKey: topic.difficultyKey) { e.restoreDifficultyState(mode: generator.mode, state: saved) }
            engine = e
        } catch {
            ALog.w(TAG, "Skipping topic \(topic.key)", error)
        }
        // updateValue keeps a nil engine as an entry (a subscript assignment of nil would remove the key).
        session.engines.updateValue(engine, forKey: topic.key)
        return engine
    }

    /// `context.assets.open(...)` is AResources.openAsset on iOS (the app's Res/assets folder); the context only
    /// keeps the Kotlin shape.
    private static func generatorFor(context: AContext, topic: QuestionTopic, random: KotlinRandom) throws -> QuestionGenerator {
        let language = questionLanguage
        if language == "he" && topic.hebrewAssetIsWordList {
            let words: [WordEntry]
            if let cached = wordsCache {
                words = cached
            } else {
                words = WordsXmlParser.parse(input: try AResources.openAsset(topic.hebrewAsset))
                wordsCache = words
            }
            return LocalizedEnglishQuestionGenerator(words: words, sourceLanguageCode: "he", targetLanguageCode: "en", random: random)
        }
        let path = topic.assetFor(language)
        let cacheKey = "\(language):\(path)"
        let questions: [Question]
        if let cached = bankCache[cacheKey] {
            questions = cached
        } else {
            questions = try AndroidQuestionBankParser.parse(input: try AResources.openAsset(path), preferredLanguage: language)
            bankCache[cacheKey] = questions
        }
        guard let mode = questions.first?.mode else { throw RepositoryError(message: "Bank \(path) is empty") }
        try QuestionsKotlin.require(questions.allSatisfy { $0.mode == mode }, "Bank \(path) mixes question modes")
        return XmlQuestionGenerator(mode: mode, questions: questions, random: random)
    }

    private static func shippedTopicKeys(context: AContext) -> Set<String> {
        if let cached = shippedTopicKeysCache { return cached }
        var listings: [String: Set<String>] = [:]
        func packaged(_ path: String) -> Bool {
            // Kotlin substringBeforeLast('/') / substringAfterLast('/'): the whole path when it has no '/'.
            let slash = path.lastIndex(of: "/")
            let folder = slash.map { String(path[..<$0]) } ?? path
            let name = slash.map { String(path[path.index(after: $0)...]) } ?? path
            let files: Set<String>
            if let listed = listings[folder] {
                files = listed
            } else {
                files = Set(AResources.listAssets(folder) ?? [])
                listings[folder] = files
            }
            return files.contains(name)
        }
        let keys = Set(QuestionTopicCatalog.all
            .filter { packaged($0.hebrewAsset) && packaged($0.englishAsset) }
            .map { $0.key })
        shippedTopicKeysCache = keys
        return keys
    }

    private static func persist(difficultyKey: String, s: DifficultyState) {
        guard let p = appContext?.getSharedPreferences(PREFS, MODE_PRIVATE) else { return }
        p.edit()
            .putInt("\(difficultyKey)_level", s.level)
            .putInt("\(difficultyKey)_cal", s.calibrationAnswers)
            .apply()
    }

    private static func load(difficultyKey: String) -> DifficultyState? {
        guard let p = appContext?.getSharedPreferences(PREFS, MODE_PRIVATE) else { return nil }
        let key = "\(difficultyKey)_level"
        if !p.contains(key) { return nil }
        return DifficultyState(
            level: p.getInt(key, 1),
            calibrationAnswers: p.getInt("\(difficultyKey)_cal", 0)
        )
    }

    /// The question language of the session ("he" or "en"), read by `toTripleShot`.
    fileprivate static var currentQuestionLanguage: String { return questionLanguage }
}

private extension Question {
    /**
     * Every quiz screen (practice, challenge, HORSE, live, 1v1, team, results and explanations) shows these texts,
     * so the Hebrew ones are made right-to-left safe here, once: code and Latin runs are isolated so "p.getX()"
     * never shows as "()p.getX" ([QuestionBidi]). The bank files stay as written; English is unchanged.
     */
    func toTripleShot(category: QuestionCategory) -> TripleShotQuestion {
        let rtl = TripleShotQuestionRepository.currentQuestionLanguage == "he"
        func display(_ text: String) -> String { return QuestionBidi.forDisplay(text, rtl) }
        return TripleShotQuestion(
            id: id,
            category: category,
            prompt: display(prompt),
            answers: answers.enumerated().map {
                AnswerOption(text: display($0.element), qualityPercent: $0.offset == correctAnswerIndex ? 100 : 0)
            },
            explanation: display(explanation ?? "")
        )
    }
}

/// The Kotlin `List<TripleShotQuestion>` of `TripleShotQuestionRepository.shuffledTopics`: an anonymous lazy
/// `AbstractList` with `size` 4096 and a private `HashMap<Int, TripleShotQuestion>` cache. `get(index)` requires
/// `0 <= index < size`, then generates the entry on its first read (`cache.getOrPut(index) { ... }`).
/// `AdaptiveQuestionList()` / `.emptyList()` stand for Kotlin's `emptyList()` on screens without questions.
///
/// Deliberately NOT a Swift Sequence or Collection: `Array(list)`, `map`, `for in`, `reversed()` or `contains`
/// would generate all 4096 entries and consume random draws. Only the List members the callers use exist, under
/// their Kotlin names (`size`, `get`, `getOrNull`, `firstOrNull`, `first()`, `isNotEmpty()`, `indices`) and their
/// Swift Array names (`count`, `subscript`, `isEmpty`, `first(where:)`).
final class AdaptiveQuestionList {
    /// Kotlin `size`.
    let size: Int
    private let generator: ((Int) -> TripleShotQuestion)?
    private var cache: [Int: TripleShotQuestion] = [:]

    /// Kotlin `emptyList()`.
    init() {
        size = 0
        generator = nil
    }

    fileprivate init(size: Int, generator: @escaping (Int) -> TripleShotQuestion) {
        self.size = size
        self.generator = generator
    }

    /// Kotlin `emptyList<TripleShotQuestion>()`.
    static func emptyList() -> AdaptiveQuestionList { return AdaptiveQuestionList() }

    /// Swift name of `size`.
    var count: Int { return size }
    /// Kotlin `isEmpty()`.
    var isEmpty: Bool { return size == 0 }
    /// Kotlin `isNotEmpty()`.
    func isNotEmpty() -> Bool { return size != 0 }
    /// Kotlin `indices` (0 until size).
    var indices: Range<Int> { return 0..<size }

    /// Kotlin `get(index)`; an index outside 0 until size crashes as on Android ("Failed requirement.").
    func get(_ index: Int) -> TripleShotQuestion {
        precondition(index >= 0 && index < size, "Failed requirement.")
        if let cached = cache[index] { return cached }
        let q = generator!(index)
        cache[index] = q
        return q
    }

    /// Kotlin `list[index]`.
    subscript(index: Int) -> TripleShotQuestion { return get(index) }

    /// Kotlin `getOrNull(index)`.
    func getOrNull(_ index: Int) -> TripleShotQuestion? {
        return index >= 0 && index < size ? get(index) : nil
    }

    /// Kotlin `firstOrNull { predicate }`: reads index 0, 1, ... in order and stops at the first match.
    func firstOrNull(_ predicate: (TripleShotQuestion) -> Bool) -> TripleShotQuestion? {
        var index = 0
        while index < size {
            let element = get(index)
            if predicate(element) { return element }
            index += 1
        }
        return nil
    }

    /// Swift name of `firstOrNull { predicate }`.
    func first(where predicate: (TripleShotQuestion) -> Bool) -> TripleShotQuestion? { return firstOrNull(predicate) }

    /// Kotlin `firstOrNull()`.
    func firstOrNull() -> TripleShotQuestion? { return size == 0 ? nil : get(0) }

    /// Kotlin `first()`: NoSuchElementException("List is empty.") on an empty list.
    func first() -> TripleShotQuestion {
        precondition(size != 0, "List is empty.")
        return get(0)
    }
}
