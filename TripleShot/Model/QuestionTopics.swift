import Foundation

// Port of model/QuestionTopics.kt (Android 35474fa), statement by statement. Android cfa656a / fd25703 / 22118f6 added
// Bagrut's seven new topics, Psychometric and SAT, the home button names of topics that share a name
// (`buttonLabelFor`), `listsTopics`, `choosesAll` and the saved "every topic" setting of `savedSelection`. Android
// 3f61e74 / 57034b1 added the "New AI fields" heading under Programming (ProgrammingGroup.AI_JOBS, the last heading)
// and its seven topics after "AI coding tools", each with its own bank and saved level.
// - Kotlin `object QuestionTopicCatalog` -> an enum with static members; `data class QuestionTopic` -> a Hashable struct
//   (the data-class equality and hash of every property); `data class Selection` -> a Hashable struct.
// - Kotlin `Set<String>` / `Set<QuestionCategory>` are insertion-ordered KLinkedSets (LinkedHashSet / `toSet()`), compared
//   as sets; Kotlin `List` is an Array. `Collection<T>` parameters accept any Sequence of T (an Array, a KLinkedSet);
//   the nullable `Collection<String>?` ones (bundle arguments, saved settings, room lists) are `[String]?`.
// - `QuestionCategory.valueOf(name)` in a runCatching is `QuestionCategory(rawValue:)`.
// - QuestionTopicRotation draws from Kotlin's `Random(seed)` (AndroidKit KotlinRandom) with Kotlin's `shuffled(random)`
//   (`kShuffled`), so a seed gives the same order as on Android.
// Every function has the labelled form (the Kotlin parameter names) and the positional form.

private func isEnglish(_ languageCode: String) -> Bool {
    return languageCode.lowercased() == "en"
}

/** Headings the topic picker shows above Programming's topics. A topic may sit under two of them. */
enum ProgrammingGroup: String, KotlinEnum {
    case WEB
    case MOBILE
    case SERVER
    case SCRIPTS
    case GAMES
    case GENERAL
    case AI_JOBS

    private var hebrewLabel: String {
        switch self {
        case .WEB: return "פיתוח אתרים"
        case .MOBILE: return "מובייל"
        case .SERVER: return "שרת"
        case .SCRIPTS: return "סקריפטים"
        case .GAMES: return "משחקים"
        case .GENERAL: return "כללי"
        case .AI_JOBS: return "תחומי בינה מלאכותית חדשים"
        }
    }

    private var englishLabel: String {
        switch self {
        case .WEB: return "Web"
        case .MOBILE: return "Mobile"
        case .SERVER: return "Server"
        case .SCRIPTS: return "Scripts"
        case .GAMES: return "Games"
        case .GENERAL: return "General"
        case .AI_JOBS: return "New AI fields"
        }
    }

    func labelFor(languageCode: String) -> String {
        return isEnglish(languageCode) ? englishLabel : hebrewLabel
    }

    /// Kotlin positional call form `labelFor(languageCode)`.
    func labelFor(_ languageCode: String) -> String {
        return labelFor(languageCode: languageCode)
    }
}

/**
 * A sub-subject a player can pick on its own, for example Java under Programming. It has its own question bank
 * and its own adaptive level; its questions carry [category] for stats, bots, leaderboards and online rooms.
 */
struct QuestionTopic: Hashable {
    /** Stable id, saved in settings and online rooms. Topic banks prefix their question ids with it. */
    let key: String
    let category: QuestionCategory
    /// Kotlin `private val` (read only by `labelFor`).
    let hebrewLabel: String?
    /// Kotlin `private val` (read only by `labelFor`).
    let englishLabel: String?
    /** Headings under Programming; Java and Python are listed under two. */
    let groups: [ProgrammingGroup]
    /** Bank path under assets in Hebrew (the app's default language). */
    let hebrewAsset: String
    let englishAsset: String
    /** The adaptive level is saved as `<difficultyKey>_level` and `<difficultyKey>_cal`. */
    let difficultyKey: String
    /** Learn English in Hebrew asks from the shared word list instead of a question bank. */
    let hebrewAssetIsWordList: Bool
    /** The home topic button's name, for a topic whose own name other topics share ("English" is in two exams). */
    /// Kotlin `private val` (read only by `buttonLabelFor`).
    let hebrewButtonLabel: String?
    /// Kotlin `private val` (read only by `buttonLabelFor`).
    let englishButtonLabel: String?

    init(
        key: String,
        category: QuestionCategory,
        hebrewLabel: String?,
        englishLabel: String?,
        groups: [ProgrammingGroup],
        hebrewAsset: String,
        englishAsset: String,
        difficultyKey: String,
        hebrewAssetIsWordList: Bool = false,
        hebrewButtonLabel: String? = nil,
        englishButtonLabel: String? = nil
    ) {
        self.key = key
        self.category = category
        self.hebrewLabel = hebrewLabel
        self.englishLabel = englishLabel
        self.groups = groups
        self.hebrewAsset = hebrewAsset
        self.englishAsset = englishAsset
        self.difficultyKey = difficultyKey
        self.hebrewAssetIsWordList = hebrewAssetIsWordList
        self.hebrewButtonLabel = hebrewButtonLabel
        self.englishButtonLabel = englishButtonLabel
    }

    /** A subject that has only this topic shows the subject's own name. */
    func labelFor(languageCode: String) -> String {
        return (isEnglish(languageCode) ? englishLabel : hebrewLabel) ?? category.labelFor(languageCode)
    }

    /// Kotlin positional call form `labelFor(languageCode)`.
    func labelFor(_ languageCode: String) -> String {
        return labelFor(languageCode: languageCode)
    }

    /** The name on the home topic button, where the topic is named without its subject. */
    func buttonLabelFor(languageCode: String) -> String {
        return (isEnglish(languageCode) ? englishButtonLabel : hebrewButtonLabel) ?? labelFor(languageCode)
    }

    /// Kotlin positional call form `buttonLabelFor(languageCode)`.
    func buttonLabelFor(_ languageCode: String) -> String {
        return buttonLabelFor(languageCode: languageCode)
    }

    func assetFor(languageCode: String) -> String {
        return isEnglish(languageCode) ? englishAsset : hebrewAsset
    }

    /// Kotlin positional call form `assetFor(languageCode)`.
    func assetFor(_ languageCode: String) -> String {
        return assetFor(languageCode: languageCode)
    }

    /// Kotlin data-class `copy(...)` of the properties the catalog changes (a nil argument keeps the value; the
    /// catalog never sets a label back to null).
    func copy(
        hebrewLabel: String? = nil,
        englishLabel: String? = nil,
        hebrewAsset: String? = nil,
        hebrewAssetIsWordList: Bool? = nil,
        hebrewButtonLabel: String? = nil,
        englishButtonLabel: String? = nil
    ) -> QuestionTopic {
        return QuestionTopic(
            key: key, category: category, hebrewLabel: hebrewLabel ?? self.hebrewLabel,
            englishLabel: englishLabel ?? self.englishLabel, groups: groups,
            hebrewAsset: hebrewAsset ?? self.hebrewAsset, englishAsset: englishAsset, difficultyKey: difficultyKey,
            hebrewAssetIsWordList: hebrewAssetIsWordList ?? self.hebrewAssetIsWordList,
            hebrewButtonLabel: hebrewButtonLabel ?? self.hebrewButtonLabel,
            englishButtonLabel: englishButtonLabel ?? self.englishButtonLabel
        )
    }
}

/** Every topic in display order, and the rules that turn saved or received selections into topics. */
enum QuestionTopicCatalog {
    private static let BANKS = "question_banks"

    /**
     * A subject's bank from before topics existed: it keeps the subject's key, its bank and its saved level key (the
     * old question mode). It shows the subject's name unless it is given its own (Bagrut's maths).
     */
    private static func whole(_ category: QuestionCategory, _ file: String, _ difficultyKey: String) -> QuestionTopic {
        return QuestionTopic(
            key: category.name.lowercased(), category: category, hebrewLabel: nil, englishLabel: nil,
            groups: [], hebrewAsset: "\(BANKS)/\(file)", englishAsset: "\(BANKS)/en/\(file)",
            difficultyKey: difficultyKey
        )
    }

    private static func topic(
        _ key: String,
        _ category: QuestionCategory,
        _ english: String,
        _ hebrew: String,
        _ groups: [ProgrammingGroup] = []
    ) -> QuestionTopic {
        return QuestionTopic(
            key: key, category: category, hebrewLabel: hebrew, englishLabel: english, groups: groups,
            hebrewAsset: "\(BANKS)/topics/\(key).xml", englishAsset: "\(BANKS)/en/topics/\(key).xml", difficultyKey: key
        )
    }

    /** Product and language names are the same in Hebrew. */
    private static func prog(_ key: String, _ name: String, _ groups: ProgrammingGroup..., hebrew: String? = nil) -> QuestionTopic {
        return topic(key, .PROGRAMMING, name, hebrew ?? name, groups)
    }

    private static func sci(_ key: String, _ english: String, _ hebrew: String) -> QuestionTopic {
        return topic(key, .SCIENCE, english, hebrew)
    }

    private static func bagrut(_ key: String, _ english: String, _ hebrew: String) -> QuestionTopic {
        return topic(key, .MATRICULATION_MATH, english, hebrew)
    }

    private static func psy(_ key: String, _ english: String, _ hebrew: String) -> QuestionTopic {
        return topic(key, .PSYCHOMETRIC, english, hebrew)
    }

    private static func sat(_ key: String, _ english: String, _ hebrew: String) -> QuestionTopic {
        return topic(key, .SAT, english, hebrew)
    }

    static let all: [QuestionTopic] = [
        whole(.GENERAL_KNOWLEDGE, "general_knowledge.xml", "GENERAL_KNOWLEDGE"),
        prog("prog_html", "HTML", .WEB),
        prog("prog_css", "CSS", .WEB),
        prog("prog_javascript", "JavaScript", .WEB),
        prog("prog_typescript", "TypeScript", .WEB),
        prog("prog_react", "React", .WEB),
        prog("prog_angular", "Angular", .WEB),
        prog("prog_vue", "Vue", .WEB),
        prog("prog_svelte", "Svelte", .WEB),
        prog("prog_kotlin", "Kotlin", .MOBILE),
        prog("prog_swift", "Swift", .MOBILE),
        prog("prog_java", "Java", .MOBILE, .SERVER),
        prog("prog_flutter", "Flutter", .MOBILE),
        prog("prog_react_native", "React Native", .MOBILE),
        prog("prog_csharp", "C#", .SERVER),
        prog("prog_cpp", "C++", .SERVER),
        prog("prog_nodejs", "Node.js", .SERVER),
        prog("prog_python", "Python", .SERVER, .SCRIPTS),
        prog("prog_sql", "SQL", .SERVER),
        prog("prog_bash", "Bash", .SCRIPTS),
        prog("prog_unity", "Unity", .GAMES),
        prog("prog_threejs", "Three.js", .GAMES),
        prog("prog_blender", "Blender", .GAMES),
        prog("prog_basics", "Programming basics & interviews", .GENERAL, hebrew: "יסודות תכנות וראיונות"),
        prog("prog_ai_coding", "AI coding tools", .GENERAL, hebrew: "כלי AI לתכנות"),
        // The new AI fields (owner, 2026-12-05): each is a topic of its own, "they are big professions", named as a
        // field rather than a job title. The keys keep their first names, so saved choices and progress stay valid.
        prog("prog_aijob_orchestrator", "AI orchestration", .AI_JOBS, hebrew: "תזמור סוכני AI"),
        prog("prog_aijob_guardian", "AI control and evals", .AI_JOBS, hebrew: "בקרה והערכה של AI"),
        prog("prog_aijob_inference_economics", "Token economics", .AI_JOBS, hebrew: "כלכלת טוקנים"),
        prog("prog_aijob_physical_ai", "Physical AI", .AI_JOBS, hebrew: "בינה מלאכותית פיזית"),
        prog("prog_aijob_loop_engineer", "Agent loops", .AI_JOBS, hebrew: "לולאות סוכנים (Loop)"),
        prog("prog_aijob_gtm_engineer", "GTM engineering", .AI_JOBS, hebrew: "הנדסת GTM"),
        prog("prog_aijob_fde", "Forward deployed engineering", .AI_JOBS, hebrew: "הנדסת FDE"),
        sci("sci_physics", "Physics", "פיזיקה"),
        sci("sci_chemistry", "Chemistry", "כימיה"),
        sci("sci_biology", "Biology", "ביולוגיה"),
        sci("sci_astronomy", "Astronomy", "אסטרונומיה"),
        sci("sci_physics_paradoxes", "Physics paradoxes", "פרדוקסים בפיזיקה"),
        sci("sci_math_paradoxes", "Math paradoxes", "פרדוקסים במתמטיקה"),
        sci("sci_thought_paradoxes", "Thought paradoxes", "פרדוקסים של מחשבה"),
        whole(.AI, "artificial_intelligence.xml", "ARTIFICIAL_INTELLIGENCE"),
        whole(.HISTORY, "history.xml", "HISTORY"),
        whole(.ENGLISH, "english.xml", "ENGLISH").copy(
            hebrewAsset: "\(BANKS)/words.xml", hebrewAssetIsWordList: true
        ),
        whole(.KIDS_ARITHMETIC, "arithmetic.xml", "ARITHMETIC"),
        whole(.MATH, "mathematics.xml", "MATHEMATICS"),
        // Bagrut was only maths: that topic keeps the subject's key, bank and saved level key.
        whole(.MATRICULATION_MATH, "bagrut_mathematics.xml", "BAGRUT_MATHEMATICS").copy(
            hebrewLabel: "מתמטיקה", englishLabel: "Math",
            hebrewButtonLabel: "מתמטיקה לבגרות", englishButtonLabel: "Bagrut math"
        ),
        bagrut("bagrut_english", "English", "אנגלית").copy(
            hebrewButtonLabel: "אנגלית לבגרות", englishButtonLabel: "Bagrut English"
        ),
        bagrut("bagrut_hebrew", "Hebrew language", "לשון"),
        bagrut("bagrut_literature", "Literature", "ספרות"),
        bagrut("bagrut_bible", "Bible", "תנ״ך"),
        bagrut("bagrut_history", "History", "היסטוריה").copy(
            hebrewButtonLabel: "היסטוריה לבגרות", englishButtonLabel: "Bagrut history"
        ),
        bagrut("bagrut_civics", "Civics", "אזרחות"),
        bagrut("bagrut_geography", "Geography", "גיאוגרפיה"),
        psy("psy_verbal", "Verbal reasoning", "חשיבה מילולית"),
        psy("psy_quantitative", "Quantitative reasoning", "חשיבה כמותית"),
        psy("psy_english", "English", "אנגלית").copy(
            hebrewButtonLabel: "אנגלית לפסיכומטרי", englishButtonLabel: "Psychometric English"
        ),
        sat("sat_math", "Math", "מתמטיקה").copy(
            hebrewButtonLabel: "מתמטיקה ל-SAT", englishButtonLabel: "SAT math"
        ),
        sat("sat_reading_writing", "Reading and writing", "קריאה וכתיבה")
    ]

    static let allKeys: KLinkedSet<String> = KLinkedSet(all.map { $0.key })

    /// Kotlin `associateBy { it.key }` (the last topic of a repeated key wins; every key is unique).
    private static let byKey: [String: QuestionTopic] = {
        var map: [String: QuestionTopic] = [:]
        for t in all { map[t.key] = t }
        return map
    }()

    /** The old Astronomy and Paradox subjects are now Science topics. */
    private static let replacedSubjects: [QuestionCategory: [String]] = [
        .ASTRONOMY: ["sci_astronomy"],
        .PARADOX: ["sci_physics_paradoxes", "sci_math_paradoxes", "sci_thought_paradoxes"]
    ]

    /** Subjects in picker order (Astronomy and Paradox are hidden; their topics are under Science). */
    static let pickerSubjects: [QuestionCategory] = QuestionCategory.allCases.filter { $0.inPicker }

    static func find(key: String?) -> QuestionTopic? {
        guard let key = key else { return nil }
        return byKey[key]
    }

    /// Kotlin positional call form `QuestionTopicCatalog.find(key)`.
    static func find(_ key: String?) -> QuestionTopic? {
        return find(key: key)
    }

    static func topicsOf(category: QuestionCategory) -> [QuestionTopic] {
        if let replaced = replacedSubjects[category] { return replaced.compactMap { find($0) } }
        return all.filter { $0.category == category }
    }

    /// Kotlin positional call form `QuestionTopicCatalog.topicsOf(category)`.
    static func topicsOf(_ category: QuestionCategory) -> [QuestionTopic] {
        return topicsOf(category: category)
    }

    static func topicsOf<C: Sequence>(categories: C) -> [QuestionTopic] where C.Element == QuestionCategory {
        return inCatalogOrder(categories.flatMap { topicsOf($0) })
    }

    /// Kotlin positional call form `QuestionTopicCatalog.topicsOf(categories)`.
    static func topicsOf<C: Sequence>(_ categories: C) -> [QuestionTopic] where C.Element == QuestionCategory {
        return topicsOf(categories: categories)
    }

    /**
     * True when the picker lists the subject's topics under it. A subject with several topics lists them even while
     * only one of them ships (Bagrut with only its maths bank shows "Bagrut" and, under it, "Math").
     */
    static func listsTopics(subject: QuestionCategory) -> Bool {
        return topicsOf(subject).count > 1
    }

    /// Kotlin positional call form `QuestionTopicCatalog.listsTopics(subject)`.
    static func listsTopics(_ subject: QuestionCategory) -> Bool {
        return listsTopics(subject: subject)
    }

    /** Programming topics under one heading, in display order. */
    static func topicsIn(group: ProgrammingGroup) -> [QuestionTopic] {
        return all.filter { $0.groups.contains(group) }
    }

    /// Kotlin positional call form `QuestionTopicCatalog.topicsIn(group)`.
    static func topicsIn(_ group: ProgrammingGroup) -> [QuestionTopic] {
        return topicsIn(group: group)
    }

    static func inCatalogOrder<C: Sequence>(topics: C) -> [QuestionTopic] where C.Element == QuestionTopic {
        let wanted = Set(topics)
        return all.filter { wanted.contains($0) }
    }

    /// Kotlin positional call form `QuestionTopicCatalog.inCatalogOrder(topics)`.
    static func inCatalogOrder<C: Sequence>(_ topics: C) -> [QuestionTopic] where C.Element == QuestionTopic {
        return inCatalogOrder(topics: topics)
    }

    /** Parent subjects, in subject order. */
    static func subjectsOf<C: Sequence>(topics: C) -> KLinkedSet<QuestionCategory> where C.Element == QuestionTopic {
        // Kotlin `sortedBy { it.ordinal }` is a stable sort; equal ordinals are the same subject.
        return KLinkedSet(topics.map { $0.category }.sorted { $0.ordinal < $1.ordinal })
    }

    /// Kotlin positional call form `QuestionTopicCatalog.subjectsOf(topics)`.
    static func subjectsOf<C: Sequence>(_ topics: C) -> KLinkedSet<QuestionCategory> where C.Element == QuestionTopic {
        return subjectsOf(topics: topics)
    }

    /** Known topic keys only (rooms and arguments from other app versions may hold others). */
    static func knownKeys(keys: [String]?) -> KLinkedSet<String> {
        return KLinkedSet((keys ?? []).filter { byKey[$0] != nil })
    }

    /// Kotlin positional call form `QuestionTopicCatalog.knownKeys(keys)`.
    static func knownKeys(_ keys: [String]?) -> KLinkedSet<String> {
        return knownKeys(keys: keys)
    }

    /// `knownKeys` of a set of keys (Kotlin passes any Collection).
    static func knownKeys(_ keys: KLinkedSet<String>) -> KLinkedSet<String> {
        return knownKeys(keys: keys.elements)
    }

    static func parseCategories(names: [String]?) -> KLinkedSet<QuestionCategory> {
        return KLinkedSet((names ?? []).compactMap { QuestionCategory(rawValue: $0) })
    }

    /// Kotlin positional call form `QuestionTopicCatalog.parseCategories(names)`.
    static func parseCategories(_ names: [String]?) -> KLinkedSet<QuestionCategory> {
        return parseCategories(names: names)
    }

    /// `parseCategories` of a set of names (Kotlin passes any Collection).
    static func parseCategories(_ names: KLinkedSet<String>) -> KLinkedSet<QuestionCategory> {
        return parseCategories(names: names.elements)
    }

    /** The known [keys]; when there are none, every topic of [categories] (none when that is empty too). */
    static func resolve<K: Sequence, C: Sequence>(keys: K, categories: C) -> [QuestionTopic]
        where K.Element == String, C.Element == QuestionCategory {
        let chosen = keys.compactMap { find($0) }
        return !chosen.isEmpty ? inCatalogOrder(chosen) : topicsOf(categories)
    }

    /// Kotlin positional call form `QuestionTopicCatalog.resolve(keys, categories)`.
    static func resolve<K: Sequence, C: Sequence>(_ keys: K, _ categories: C) -> [QuestionTopic]
        where K.Element == String, C.Element == QuestionCategory {
        return resolve(keys: keys, categories: categories)
    }

    /** A choice of topics as their keys and their parent subjects (stats, bots and older clients use subjects). */
    struct Selection: Hashable {
        let keys: KLinkedSet<String>
        let categories: KLinkedSet<QuestionCategory>

        init(keys: KLinkedSet<String>, categories: KLinkedSet<QuestionCategory>) {
            self.keys = keys
            self.categories = categories
        }

        /// Kotlin `Selection(topics)`.
        init<C: Sequence>(_ topics: C) where C.Element == QuestionTopic {
            let list = Array(topics)
            self.init(keys: KLinkedSet(list.map { $0.key }), categories: QuestionTopicCatalog.subjectsOf(list))
        }
    }

    /**
     * The topics of an online room or a match's arguments: the topic keys this app knows (rooms made by older
     * clients have none), else every topic of the subjects, else [fallback].
     */
    static func selectionOf(
        topicKeys: [String]?,
        categoryNames: [String]?,
        fallback: [QuestionTopic] = QuestionTopicCatalog.all
    ) -> Selection {
        let resolved = resolve(knownKeys(topicKeys), parseCategories(categoryNames))
        return Selection(resolved.isEmpty ? fallback : resolved)
    }

    /// Kotlin positional call form `QuestionTopicCatalog.selectionOf(topicKeys, categoryNames)` (and `fallback`).
    static func selectionOf(
        _ topicKeys: [String]?,
        _ categoryNames: [String]?,
        _ fallback: [QuestionTopic] = QuestionTopicCatalog.all
    ) -> Selection {
        return selectionOf(topicKeys: topicKeys, categoryNames: categoryNames, fallback: fallback)
    }

    /**
     * What a match can really ask: the [requested] topics whose banks ship ([isAvailable]); when none of them
     * ship yet, the shipped topics of the same subjects; then every shipped topic.
     */
    static func playable<C: Sequence>(requested: C, isAvailable: (QuestionTopic) -> Bool) -> [QuestionTopic]
        where C.Element == QuestionTopic {
        let list = Array(requested)
        let first = inCatalogOrder(list).filter(isAvailable)
        if !first.isEmpty { return first }
        let second = topicsOf(KLinkedSet(list.map { $0.category })).filter(isAvailable)
        if !second.isEmpty { return second }
        return all.filter(isAvailable)
    }

    /// Kotlin positional call form `QuestionTopicCatalog.playable(requested) { ... }`.
    static func playable<C: Sequence>(_ requested: C, _ isAvailable: (QuestionTopic) -> Bool) -> [QuestionTopic]
        where C.Element == QuestionTopic {
        return playable(requested: requested, isAvailable: isAvailable)
    }

    /**
     * Every topic key of the versions before the "every topic" setting (before Bagrut's sub-subjects, Psychometric and
     * SAT). A choice those versions saved that holds all of them meant every topic.
     */
    private static let keysBeforeAllSetting: Set<String> = [
        "general_knowledge",
        "prog_html", "prog_css", "prog_javascript", "prog_typescript", "prog_react", "prog_angular", "prog_vue",
        "prog_svelte", "prog_kotlin", "prog_swift", "prog_java", "prog_flutter", "prog_react_native", "prog_csharp",
        "prog_cpp", "prog_nodejs", "prog_python", "prog_sql", "prog_bash", "prog_unity", "prog_threejs",
        "prog_blender", "prog_basics", "prog_ai_coding",
        "sci_physics", "sci_chemistry", "sci_biology", "sci_astronomy", "sci_physics_paradoxes", "sci_math_paradoxes",
        "sci_thought_paradoxes",
        "ai", "history", "english", "kids_arithmetic", "math", "matriculation_math"
    ]

    /**
     * The picker's saved selection. [savedAll] is the "every topic" setting: true means every topic, including
     * topics added by later versions; false means exactly [savedTopicKeys]; null means the choice was saved by an
     * older version, and then a choice holding every topic of that time means every topic too.
     * [savedTopicKeys] is the "selected_topics" setting. Before it existed, "selected_categories"
     * ([savedCategoryNames]) meant every topic of those subjects (Astronomy and Paradox become their Science topics).
     * Nothing known saved means every topic.
     */
    static func savedSelection(savedTopicKeys: [String]?, savedCategoryNames: [String]?, savedAll: Bool?) -> KLinkedSet<String> {
        if savedAll == true { return allKeys }
        if savedAll == nil, let saved = savedTopicKeys, keysBeforeAllSetting.isSubset(of: saved) { return allKeys }
        let keys: KLinkedSet<String> =
            savedTopicKeys != nil ? knownKeys(savedTopicKeys)
            : KLinkedSet(topicsOf(parseCategories(savedCategoryNames)).map { $0.key })
        return keys.isEmpty ? allKeys : keys
    }

    /// Kotlin positional call form `QuestionTopicCatalog.savedSelection(savedTopicKeys, savedCategoryNames, savedAll)`.
    static func savedSelection(_ savedTopicKeys: [String]?, _ savedCategoryNames: [String]?, _ savedAll: Bool?) -> KLinkedSet<String> {
        return savedSelection(savedTopicKeys: savedTopicKeys, savedCategoryNames: savedCategoryNames, savedAll: savedAll)
    }

    /**
     * True when the choice is every topic: every topic the picker offers ([available]) is chosen, as when the home
     * button says "Topics: all". It is saved as the "every topic" setting, so topics added later are chosen too.
     */
    static func choosesAll(selectedKeys: KLinkedSet<String>, available: [QuestionTopic]) -> Bool {
        return available.allSatisfy { selectedKeys.contains($0.key) }
    }

    /// Kotlin positional call form `QuestionTopicCatalog.choosesAll(selectedKeys, available)`.
    static func choosesAll(_ selectedKeys: KLinkedSet<String>, _ available: [QuestionTopic]) -> Bool {
        return choosesAll(selectedKeys: selectedKeys, available: available)
    }

    /**
     * Short names for the home topic button. A subject whose every [available] topic is selected is named by the
     * subject; otherwise its selected topics are named ("Bagrut English" for a name two exams share). Null when every
     * available topic is selected.
     */
    static func summaryNames(selectedKeys: KLinkedSet<String>, available: [QuestionTopic], languageCode: String) -> [String]? {
        let chosen = available.filter { selectedKeys.contains($0.key) }
        if chosen.count == available.count { return nil }
        return pickerSubjects.flatMap { subject -> [String] in
            let offered = available.filter { $0.category == subject }
            let picked = chosen.filter { $0.category == subject }
            if picked.isEmpty { return [] }
            if picked.count == offered.count { return [subject.labelFor(languageCode)] }
            return picked.map { $0.buttonLabelFor(languageCode) }
        }
    }

    /// Kotlin positional call form `QuestionTopicCatalog.summaryNames(selectedKeys, available, languageCode)`.
    static func summaryNames(_ selectedKeys: KLinkedSet<String>, _ available: [QuestionTopic], _ languageCode: String) -> [String]? {
        return summaryNames(selectedKeys: selectedKeys, available: available, languageCode: languageCode)
    }
}

/**
 * The order in which a match asks its topics. Subjects take turns, and within a subject its topics take turns,
 * so picking every topic still mixes the subjects evenly (Programming's many topics do not crowd out the rest),
 * while picking only Java and Python alternates the two. The seed shuffles both orders.
 */
final class QuestionTopicRotation {
    private let subjects: [[QuestionTopic]]

    /** After this many questions every topic has been asked at least once. */
    let period: Int

    init<C: Sequence>(topics: C, seed: Int64) where C.Element == QuestionTopic {
        let list = Array(topics)
        precondition(!list.isEmpty, "A rotation needs at least one topic")
        let random = KotlinRandom(seed: seed)
        // Kotlin `distinct().groupBy { it.category }.values`: groups in the order of each subject's first topic.
        var order: [QuestionCategory] = []
        var groups: [QuestionCategory: [QuestionTopic]] = [:]
        for t in list.kDistinct() {
            if groups[t.category] == nil {
                order.append(t.category)
                groups[t.category] = []
            }
            groups[t.category]!.append(t)
        }
        let shuffled = order.map { groups[$0]!.kShuffled(random) }.kShuffled(random)
        subjects = shuffled
        period = shuffled.count * (shuffled.map { $0.count }.max() ?? 0)
    }

    /// Kotlin positional call form `QuestionTopicRotation(topics, seed)`.
    convenience init<C: Sequence>(_ topics: C, _ seed: Int64) where C.Element == QuestionTopic {
        self.init(topics: topics, seed: seed)
    }

    func topicAt(index: Int) -> QuestionTopic {
        let turn = subjects[index % subjects.count]
        return turn[(index / subjects.count) % turn.count]
    }

    /// Kotlin positional call form `rotation.topicAt(index)`.
    func topicAt(_ index: Int) -> QuestionTopic {
        return topicAt(index: index)
    }
}
