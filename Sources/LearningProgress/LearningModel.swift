import Foundation

// Learning Progress (מעקב התקדמות), Android progress/LearningModel.kt (856ec95, part 2 03112d5): every answer a
// child gives in a game is kept with what was asked, so the parents' screen can say what the child knows and what
// to practise. Plain Swift, no UI: the rules are unit tested (LearningProgressModelTests). See `LearningRules` for
// how it is judged and `LearningStore` for where it is kept.

/// The six areas of the parents' screen. The raw value is stored: never rename it.
enum LearningArea: String, CaseIterable, Hashable, Sendable {
    /// Hebrew letters (in Minik Plus English: the English letters).
    case letters
    case words
    /// Nikud and first reading (the Magic Lab).
    case reading
    case math
    /// What a child does while the learning language is English (Minik Plus only), and numbers or shapes heard in
    /// English.
    case english
    /// Feelings and the order of events (Minik's Cinema).
    case feelings

    var key: String { rawValue }

    static func byKey(_ key: String) -> LearningArea? { LearningArea(rawValue: key) }
}

/// What a game practises. The values are stored: never rename them.
enum LearningSkill {
    /// A letter said aloud: catch the Minik that carries it.
    static let letterByEar = "letter_by_ear"
    /// Hebrew print and cursive letters.
    static let printCursive = "print_cursive"
    /// English UPPER and lower case.
    static let upperLower = "upper_lower"
    /// A number said aloud.
    static let numberByEar = "number_by_ear"
    /// Count the objects and find their number.
    static let count = "count"
    static let shapes = "shapes"
    /// Bigger, smaller or equal (Big · Small · Equal); the item is the kind: objects, numbers to 10 or to 20.
    static let compare = "compare"
    /// The Magic Lab: a vowel's sound (the item is the vowel), the dagesh, the shva, shin and sin, words, sentences.
    static let vowels = "vowels"
    static let dagesh = "dagesh"
    static let shva = "shva"
    static let shinSin = "shin_sin"
    static let readWords = "read_words"
    static let readSentences = "read_sentences"

    // Part 2: the other games (the owner's table, 2026-12-16).
    /// First Letter Pictures: a letter is shown, the child picks the picture that starts with it.
    static let firstLetterPicture = "first_letter_picture"
    /// First Letter Choices: a picture is shown, the child picks its first letter.
    static let firstLetter = "first_letter"
    /// Letter Pairs: two cards that start with the same letter (the item is the letter).
    static let sameFirstLetter = "same_first_letter"
    /// Letter Bridge: the word's last letter (final forms included).
    static let lastLetter = "last_letter"
    /// Answers with Words: a picture, the child picks its written word.
    static let readWord = "read_word"
    /// Answers with Pictures: a written word, the child picks its picture.
    static let wordPicture = "word_picture"
    /// Build with Letters: the word's letters put in place one by one (the item is the word).
    static let buildWord = "build_word"
    /// Letter Tower and Letters Soccer: a word's letters in their order (the item is the word).
    static let letterOrder = "letter_order"
    /// Opposites and Odd One Out count in Words (the owner, 2026-12-16).
    static let opposites = "opposites"
    static let oddOneOut = "odd_one_out"
    /// Clap the Syllables: how many syllables a word has (the item is the word's number of syllables).
    static let syllables = "syllables"
    static let rhymes = "rhymes"
    /// Number Bridge: the missing number when counting by one (items "1-10", "11-20", "21+", "down" when counting
    /// down), and counting by 2, 5 or 10 (items "2", "5", "10").
    static let numberOrder = "number_order"
    static let skipCount = "skip_count"
    /// Shape Bridge: continue the pattern.
    static let patterns = "patterns"
    /// Toy Store: count the toys of the order (item "count"), pay the price with coins (item "pay"), and give the
    /// change (subtraction; item "change"). One item each, so they add up.
    static let storeCount = "store_count"
    static let coins = "coins"
    static let subtraction = "subtraction"
    /// Minik's Cinema, shown as done, without a percent (the owner, 2026-12-16).
    static let feelings = "feelings"
    static let storyOrder = "story_order"
}

/// The games that report answers. The raw value is stored: never rename it.
enum LearningGame: String, CaseIterable, Hashable, Sendable {
    case catchLetters = "catch_letters"
    case letterForms = "letter_forms"
    case catchNumbers = "catch_numbers"
    case catchShapes = "catch_shapes"
    case magicLab = "magic_lab"
    case bigSmallEqual = "big_small_equal"
    case firstLetterPictures = "first_letter_pictures"
    case firstLetterChoices = "first_letter_choices"
    case letterPairs = "letter_pairs"
    case letterBridge = "letter_bridge"
    case pictureToWord = "picture_to_word"
    case wordToPicture = "word_to_picture"
    case buildWord = "build_word"
    case letterTower = "letter_tower"
    case letterSoccer = "letter_soccer"
    case opposites
    case oddOneOut = "odd_one_out"
    case syllables
    case rhymes
    case numberBridge = "number_bridge"
    case shapeBridge = "shape_bridge"
    case toyStore = "toy_store"
    case cinema

    var key: String { rawValue }

    static func byKey(_ key: String) -> LearningGame? { LearningGame(rawValue: key) }
}

/// One thing that can be known: a letter in one skill (ב by ear is not ב in cursive), a number, a vowel, a kind of
/// comparison.
struct LearningItem: Hashable, Sendable {
    let area: LearningArea
    let skill: String
    let item: String
}

/// One answer. `firstTry`: the child's first answer to this question. `helped`: a hint was shown, the answer was
/// said or shown before the child answered, or the task was a guided one. Repeating the question is not help. Only
/// an independent answer counts for what the child knows; the others are kept too. `chosen`: what a wrong answer
/// picked, for mistake patterns. `lang`: the language the question was said in. `responseMs`: saved but not used yet;
/// -1 when not measured. `time`: milliseconds since 1970, as Android's System.currentTimeMillis().
struct LearningAttempt: Hashable, Sendable {
    let time: Int64
    let right: Bool
    let firstTry: Bool
    let helped: Bool
    let game: String
    let lang: String
    var level: Int = 0
    var responseMs: Int64 = -1
    var chosen: String?

    var independent: Bool { firstTry && !helped }
}

/// One answer as a game reports it: it may count for two areas (a number heard in English: Math and English).
struct LearningAnswer: Hashable, Sendable {
    let game: LearningGame
    let areas: [LearningArea]
    let skill: String
    let item: String
    let right: Bool
    let firstTry: Bool
    let helped: Bool
    let lang: String
    var chosen: String?
    var level: Int = 0
    var responseMs: Int64 = -1

    func attempt(time: Int64) -> LearningAttempt {
        LearningAttempt(
            time: time, right: right, firstTry: firstTry, helped: helped, game: game.key, lang: lang,
            level: level, responseMs: responseMs, chosen: right ? nil : chosen
        )
    }

    func keys() -> [LearningItem] {
        var seen: [LearningArea] = []
        for area in areas where !seen.contains(area) { seen.append(area) }
        return seen.map { LearningItem(area: $0, skill: skill, item: item) }
    }
}

/// Per area: the first `LearningConfig.trendFirst` independent answers ever (frozen, for "at first X%") and how many
/// independent answers there were in all.
struct LearningAreaHistory: Hashable, Sendable {
    var firstRight = 0
    var firstTotal = 0
    var independent = 0

    func after(_ attempt: LearningAttempt, config: LearningConfig) -> LearningAreaHistory {
        guard attempt.independent else { return self }
        let inFirst = firstTotal < config.trendFirst
        return LearningAreaHistory(
            firstRight: firstRight + (inFirst && attempt.right ? 1 : 0),
            firstTotal: firstTotal + (inFirst ? 1 : 0),
            independent: independent + 1
        )
    }
}

/// One child's learning record (all areas, both learning languages). Bounded: the last `LearningConfig.keepPerItem`
/// answers per item, plus a `LearningAreaHistory` per area. The items and areas keep the order they first came in,
/// as Android's LinkedHashMap does (the rules' ties and the saved text follow it). A value type: `LearningStore`
/// keeps the stored copy on its own queue.
struct LearningProfile: Hashable, Sendable {
    private(set) var itemOrder: [LearningItem] = []
    private(set) var items: [LearningItem: [LearningAttempt]] = [:]
    private(set) var areaOrder: [LearningArea] = []
    private(set) var areas: [LearningArea: LearningAreaHistory] = [:]

    init() {}

    mutating func add(_ answer: LearningAnswer, time: Int64, config: LearningConfig = .default) {
        let attempt = answer.attempt(time: time)
        for key in answer.keys() {
            append(attempt, to: key, keep: config.keepPerItem)
            setHistory((areas[key.area] ?? LearningAreaHistory()).after(attempt, config: config), for: key.area)
        }
    }

    func attempts(_ item: LearningItem) -> [LearningAttempt] { items[item] ?? [] }

    func itemsOf(_ area: LearningArea) -> [LearningItem] { itemOrder.filter { $0.area == area } }

    var isEmpty: Bool { items.isEmpty }

    // MARK: Building (the codec and the tests)

    mutating func append(_ attempt: LearningAttempt, to key: LearningItem, keep: Int = Int.max) {
        if items[key] == nil {
            itemOrder.append(key)
            items[key] = []
        }
        items[key]?.append(attempt)
        if let count = items[key]?.count, count > keep {
            items[key]?.removeFirst(count - keep)
        }
    }

    /// An item line read back with no answers yet (the codec drops it again if none follow).
    mutating func ensureItem(_ key: LearningItem) {
        if items[key] == nil {
            itemOrder.append(key)
            items[key] = []
        }
    }

    mutating func setHistory(_ history: LearningAreaHistory, for area: LearningArea) {
        if areas[area] == nil { areaOrder.append(area) }
        areas[area] = history
    }

    /// Android's `profile.items.values.removeAll { it.isEmpty() }`.
    mutating func dropEmptyItems() {
        itemOrder.removeAll { items[$0]?.isEmpty ?? true }
        items = items.filter { !$0.value.isEmpty }
    }
}
