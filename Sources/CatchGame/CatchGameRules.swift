import CoreGraphics
import Foundation

// Android catchgame/CatchRules.kt (f322517): the "flying Minik" games of the owner's plan of
// 2026-12-10. Minik characters float in the sky, each carrying one letter, number or shape, and the
// child taps the one that was asked for. One engine, four games: Catch the Letters, the letter forms
// (Hebrew print and cursive, English UPPER and lower case), Catch the Numbers and Catch the Shapes.
// Plain Swift, so the rules are unit tested (CatchRulesTests).

/// The four games (Android CatchGame).
enum CatchGameKind: String, CaseIterable, Hashable, Sendable {
    case letters
    case forms
    case numbers
    case shapes
}

/// A game with its content: letters and forms follow the language the child learns (Android CatchMode).
enum CatchMode: String, CaseIterable, Hashable, Sendable {
    case hebrewLetters
    case englishLetters
    case hebrewForms
    case englishForms
    case numbers
    case shapes

    var game: CatchGameKind {
        switch self {
        case .hebrewLetters, .englishLetters: return .letters
        case .hebrewForms, .englishForms: return .forms
        case .numbers: return .numbers
        case .shapes: return .shapes
        }
    }

    /// The letters are Hebrew (numbers and shapes have no letters: false, as on Android).
    var hebrew: Bool {
        self == .hebrewLetters || self == .hebrewForms
    }

    /// Android's saved-progress family ("catchLettersHe_<slot>"), for the record.
    var androidKey: String {
        switch self {
        case .hebrewLetters: return "catchLettersHe"
        case .englishLetters: return "catchLettersEn"
        case .hebrewForms: return "letterFormsHe"
        case .englishForms: return "letterFormsEn"
        case .numbers: return "catchNumbers"
        case .shapes: return "catchShapes"
        }
    }

    static func of(_ game: CatchGameKind, learnsHebrew: Bool) -> CatchMode {
        switch game {
        case .letters: return learnsHebrew ? .hebrewLetters : .englishLetters
        case .forms: return learnsHebrew ? .hebrewForms : .englishForms
        case .numbers: return .numbers
        case .shapes: return .shapes
        }
    }
}

/// How a card shows its item: Hebrew print or cursive, English UPPER or lower case, a number, a shape.
enum CatchGlyph: String, Hashable, Sendable {
    case print
    case cursive
    case upper
    case lower
    case number
    case shape
}

/// What one card shows. `id` is what the child is asked for: a Hebrew letter (finals are their own
/// letters), an English letter in lower case, a number ("29") or a shape's name ("circle"). A shape
/// also has a colour (an index into the painter's colours), a turn in degrees and a stretch.
struct CatchItem: Hashable, Sendable {
    let id: String
    let glyph: CatchGlyph
    var color: Int = 0
    var rotation: CGFloat = 0
    var stretch: CGFloat = 1

    /// The text on the card (letters and numbers).
    var text: String { glyph == .upper ? id.uppercased() : id }

    func with(glyph newGlyph: CatchGlyph) -> CatchItem {
        CatchItem(id: id, glyph: newGlyph, color: color, rotation: rotation, stretch: stretch)
    }
}

/// How a task asks. byEar: the name is only said (never written). shown: one card at the top shows the
/// letter in the other form. meet: the introduction of the letter forms, both forms at the top.
/// count: objects at the top.
enum CatchPrompt: String, Hashable, Sendable {
    case byEar
    case shown
    case meet
    case count
}

struct CatchTask: Hashable, Sendable {
    var mode: CatchMode
    let level: Int
    let prompt: CatchPrompt
    /// The id that is right.
    let target: String
    /// One per flying Minik; the ids are all different, so exactly one Minik is right.
    var choices: [CatchItem]
    /// shown: the card at the top; meet: both forms (print and cursive, or UPPER and lower).
    var shown: [CatchItem] = []
    /// count: how many objects are shown, and which kind of object (an index into the painter's objects).
    var count: Int = 0
    var countKind: Int = 0

    /// A Minik is right when it carries the asked letter, number or shape, in whichever form it is written.
    func isRight(_ index: Int) -> Bool {
        index >= 0 && index < choices.count && choices[index].id == target
    }

    var rightIndices: [Int] { choices.indices.filter { isRight($0) } }
}

/// One level: how many Minik fly, how many tasks fill the progress bar, and how fast they float (1 = slowest).
struct CatchLevel: Hashable, Sendable {
    let level: Int
    let characters: Int
    let tasks: Int
    let speed: CGFloat
}

/// A seeded random source (SplitMix64), so the QA scenes and the tests repeat (Android kotlin.random.Random).
final class CatchRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    convenience init() {
        self.init(seed: UInt64.random(in: 1...UInt64.max))
    }

    func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// 0 ..< bound (Android nextInt(bound)).
    func nextInt(_ bound: Int) -> Int {
        guard bound > 1 else { return 0 }
        return Int(next() % UInt64(bound))
    }

    func nextBool() -> Bool {
        next() & 1 == 1
    }

    /// 0 ..< 1.
    func nextDouble() -> Double {
        Double(next() >> 11) / 9_007_199_254_740_992.0
    }

    func shuffled<T>(_ items: [T]) -> [T] {
        var result = items
        guard result.count > 1 else { return result }
        var i = result.count - 1
        while i > 0 {
            let j = nextInt(i + 1)
            if i != j { result.swapAt(i, j) }
            i -= 1
        }
        return result
    }
}

enum CatchRules {
    static let minLevel = 1
    static let maxLevel = 5
    static let tasksPerLevel = 10

    /// The last targets a new task avoids (when there is any other choice), so no letter comes again and again.
    static let recentAvoided = 3

    /// Misses of one target are counted up to this (each makes it this much likelier to be asked again).
    static let maxMisses = 6
    private static let missWeight = 2

    // MARK: Hebrew

    static let hebrew = "אבגדהוזחטיכלמנסעפצקרשת"
    static let hebrewFinals = "ךםןףץ"
    private static let finalOf: [String: String] = ["כ": "ך", "מ": "ם", "נ": "ן", "פ": "ף", "צ": "ץ"]
    private static let baseOfFinal: [String: String] = ["ך": "כ", "ם": "מ", "ן": "נ", "ף": "פ", "ץ": "צ"]

    /// The 27 letters in the order of the learning path ("Getting to know the letters"), each final after its letter.
    static let hebrewAll: [String] = {
        var result: [String] = []
        for letter in letters(hebrew) {
            result.append(letter)
            if let final = finalOf[letter] { result.append(final) }
        }
        return result
    }()

    /// Level 1: the first letters of the learning path, which starts at א.
    static let hebrewFirst = "אבגדהוזחטיכ"

    /// The owner's similar-shape groups (level 3).
    static let hebrewSimilar: [String] = ["דר", "בכ", "החת", "וזן", "מסם"]

    /// Print letters that look alike: never together on levels 1 and 2, and a final's look-alikes on level 4.
    private static let hebrewLookalike: [String] = hebrewSimilar + ["וי", "גנ", "כפ", "עצ", "ךרד", "ףפ", "ץצ", "ןוז", "םס"]

    /// Cursive letters that look alike (Playpen Sans Hebrew, the school cursive).
    private static let cursiveLookalike: [String] = ["וןי", "החת", "גז", "זצ", "סםכ", "טפ", "ךר", "בכ", "ףץ"]

    // MARK: English

    static let english = "abcdefghijklmnopqrstuvwxyz"
    private static let englishSimilarLower = ["bdpq", "mnhu", "iljt", "vwy", "ceo", "ft", "gq", "ar"]
    private static let englishSimilarUpper = ["bdpr", "cogq", "ef", "mnw", "ijlt", "uvy", "kx", "hn"]

    // MARK: Shapes

    /// Level 1 has the first five, level 2 the first seven, levels 3 to 5 all of them. The trapezoid joined
    /// the advanced levels at the owner's note of 2026-12-15; it looks like the square, the rectangle and the diamond.
    static let shapes: [String] = [
        "circle", "square", "triangle", "star", "heart", "rectangle", "oval", "rhombus", "pentagon", "hexagon", "trapezoid"
    ]
    private static let shapeSimilar: [[String]] = [
        ["square", "rectangle", "rhombus", "trapezoid"], ["circle", "oval"], ["pentagon", "hexagon"]
    ]

    /// Colours a shape may take (the painter has as many).
    static let shapeColors = 8

    /// Kinds of objects to count (the painter draws each).
    static let countKinds = 4

    static func letters(_ s: String) -> [String] {
        s.map { String($0) }
    }

    static func level(_ mode: CatchMode, _ number: Int) -> CatchLevel {
        let l = min(max(number, minLevel), maxLevel)
        let characters: [Int]
        switch mode.game {
        case .letters: characters = [3, 4, 5, 4, 5]
        case .forms: characters = [3, 4, 4, 4, 5]
        case .numbers: characters = [3, 4, 4, 5, 5]
        case .shapes: characters = [3, 4, 5, 4, 5]
        }
        let tasks = mode.game == .forms && l == 1 ? introLetters(mode).count : tasksPerLevel
        let speeds: [CGFloat] = [1, 1.15, 1.3, 1.4, 1.5]
        return CatchLevel(level: l, characters: characters[l - 1], tasks: tasks, speed: speeds[l - 1])
    }

    /// The letters the forms' introduction (level 1) shows, in order.
    static func introLetters(_ mode: CatchMode) -> [String] {
        mode.hebrew ? hebrewAll : letters(english)
    }

    /// Hebrew finals are said "מ' סופית", as in "Getting to know the letters"; English letters as their
    /// capital (Android). The iOS voice reads a lone capital as "Capital M", so CatchGameSpeech hands it
    /// the lower case (LearningSpeechLetterName).
    static func spokenLetter(_ id: String, hebrew: Bool) -> String {
        if hebrew {
            if let base = baseOfFinal[id] { return base + "' סופית" }
            return id
        }
        return id.uppercased()
    }

    static func isFinal(_ id: String) -> Bool {
        baseOfFinal[id] != nil
    }

    static func baseLetter(ofFinal id: String) -> String? {
        baseOfFinal[id]
    }

    // MARK: Look-alikes

    private static func inSameGroup(_ groups: [String], _ a: String, _ b: String) -> Bool {
        groups.contains { $0.contains(a) && $0.contains(b) }
    }

    private static let cases: Set<CatchGlyph> = [.upper, .lower]

    /// UPPER I and lower l are the same stroke.
    static func isIAndL(_ a: CatchItem, _ b: CatchItem) -> Bool {
        Set([a.text, b.text]) == Set(["I", "l"])
    }

    /// True when two items look alike as written (their glyphs decide which look-alike table applies).
    static func lookAlike(_ a: CatchItem, _ b: CatchItem) -> Bool {
        switch (a.glyph, b.glyph) {
        case (.cursive, .cursive):
            return inSameGroup(cursiveLookalike, a.id, b.id)
        case (.print, .print):
            return inSameGroup(hebrewLookalike, a.id, b.id)
        case (.upper, .upper):
            return inSameGroup(englishSimilarUpper, a.id, b.id)
        case (.lower, .lower):
            return inSameGroup(englishSimilarLower, a.id, b.id)
        case (.shape, .shape):
            return shapeSimilar.contains { $0.contains(a.id) && $0.contains(b.id) }
        default:
            // UPPER I and lower l are the same stroke: never on one screen.
            return isIAndL(a, b) || (cases.contains(a.glyph) && cases.contains(b.glyph)
                && (inSameGroup(englishSimilarLower, a.id, b.id) || inSameGroup(englishSimilarUpper, a.id, b.id)))
        }
    }

    private static func distinct(_ items: [String]) -> [String] {
        var seen = Set<String>()
        return items.filter { seen.insert($0).inserted }
    }

    /// The ids that look like `id` in `glyph` (its group mates).
    static func mates(_ id: String, _ glyph: CatchGlyph) -> [String] {
        let groups: [String]
        switch glyph {
        case .cursive: groups = cursiveLookalike
        case .print: groups = hebrewLookalike
        case .upper: groups = englishSimilarUpper
        case .lower: groups = englishSimilarLower
        case .shape:
            return distinct(shapeSimilar.filter { $0.contains(id) }.flatMap { $0 }).filter { $0 != id }
        case .number:
            return []
        }
        return distinct(groups.filter { $0.contains(id) }.flatMap { letters($0) }).filter { $0 != id }
    }

    // MARK: Picking

    /// The next target from `candidates`: never one of the last `recentAvoided` targets when there is another,
    /// and a target the child missed is likelier (each miss adds `missWeight` to its weight of 1).
    static func chooseTarget(_ candidates: [String], _ progress: CatchProgress, _ random: CatchRandom) -> String {
        guard let lastCandidate = candidates.last else { return "" }
        let recent = Array(progress.recent.suffix(recentAvoided))
        var fresh = candidates.filter { !recent.contains($0) }
        if fresh.isEmpty { fresh = candidates }
        let weights = fresh.map { 1 + missWeight * min(max(progress.misses[$0] ?? 0, 0), maxMisses) }
        var r = random.nextInt(weights.reduce(0, +))
        for i in fresh.indices {
            r -= weights[i]
            if r < 0 { return fresh[i] }
        }
        return fresh.last ?? lastCandidate
    }

    /// Fills `start` (the target first) up to `n` items from `pool` in random order. With `avoidLookAlike` no
    /// two items look alike; if the pool cannot give that, the rule is dropped for the last places.
    private static func fill(
        _ start: [CatchItem],
        _ pool: [CatchItem],
        _ n: Int,
        _ random: CatchRandom,
        avoidLookAlike: Bool
    ) -> [CatchItem] {
        var chosen = start
        let shuffled = random.shuffled(pool)
        for item in shuffled {
            if chosen.count >= n { break }
            if chosen.contains(where: { $0.id == item.id }) { continue }
            if avoidLookAlike && chosen.contains(where: { lookAlike($0, item) }) { continue }
            if chosen.contains(where: { isIAndL($0, item) }) { continue }
            chosen.append(item)
        }
        for item in shuffled {
            if chosen.count >= n { break }
            if !chosen.contains(where: { $0.id == item.id }) && !chosen.contains(where: { isIAndL($0, item) }) {
                chosen.append(item)
            }
        }
        return chosen
    }

    /// The next task of `progress`'s level for `mode`.
    static func pickTask(_ mode: CatchMode, _ progress: CatchProgress, _ random: CatchRandom) -> CatchTask {
        let spec = level(mode, progress.level)
        var task: CatchTask
        switch mode.game {
        case .letters:
            task = mode.hebrew ? hebrewLetters(spec, progress, random) : englishLetters(spec, progress, random)
        case .forms:
            task = mode.hebrew ? hebrewForms(spec, progress, random) : englishForms(spec, progress, random)
        case .numbers:
            task = numbers(spec, progress, random)
        case .shapes:
            task = shapes(spec, progress, random)
        }
        task.mode = mode
        task.choices = random.shuffled(task.choices)
        return task
    }

    private static func items(_ ids: [String], _ glyph: CatchGlyph) -> [CatchItem] {
        ids.map { CatchItem(id: $0, glyph: glyph) }
    }

    private static func hebrewLetters(_ spec: CatchLevel, _ progress: CatchProgress, _ random: CatchRandom) -> CatchTask {
        let n = spec.characters
        let print = CatchGlyph.print
        let target: String
        let choices: [CatchItem]
        switch spec.level {
        case 1:
            target = chooseTarget(letters(hebrewFirst), progress, random)
            choices = fill([CatchItem(id: target, glyph: print)], items(letters(hebrewFirst), print), n, random, avoidLookAlike: true)
        case 2:
            target = chooseTarget(letters(hebrew), progress, random)
            choices = fill([CatchItem(id: target, glyph: print)], items(letters(hebrew), print), n, random, avoidLookAlike: true)
        case 3:
            // A letter of the owner's groups, with every letter of its group beside it.
            target = chooseTarget(distinct(hebrewSimilar.flatMap { letters($0) }), progress, random)
            let group = distinct(hebrewSimilar.filter { $0.contains(target) }.flatMap { letters($0) })
            choices = fill(
                items([target] + group.filter { $0 != target }, print), items(letters(hebrew), print), n, random,
                avoidLookAlike: false
            )
        case 4:
            // A final, beside its own letter and a letter or final that looks like it.
            target = chooseTarget(letters(hebrewFinals), progress, random)
            let start = [target, baseOfFinal[target] ?? target]
            let alike = Array(random.shuffled(mates(target, print).filter { !start.contains($0) }).prefix(1))
            choices = fill(
                items(start + alike, print), items(letters(hebrewFinals) + letters(hebrew), print), n, random,
                avoidLookAlike: false
            )
        default:
            target = chooseTarget(hebrewAll, progress, random)
            let alike = random.nextBool() ? Array(random.shuffled(mates(target, print)).prefix(2)) : []
            choices = fill(items([target] + alike, print), items(hebrewAll, print), n, random, avoidLookAlike: false)
        }
        return CatchTask(mode: .hebrewLetters, level: spec.level, prompt: .byEar, target: target, choices: choices)
    }

    private static func englishLetters(_ spec: CatchLevel, _ progress: CatchProgress, _ random: CatchRandom) -> CatchTask {
        let n = spec.characters
        let all = letters(english)
        func mixed(_ ids: [String]) -> [CatchItem] {
            ids.map { CatchItem(id: $0, glyph: random.nextBool() ? .upper : .lower) }
        }
        let target: String
        var choices: [CatchItem]
        switch spec.level {
        case 1:
            target = chooseTarget(all, progress, random)
            choices = fill([CatchItem(id: target, glyph: .upper)], items(all, .upper), n, random, avoidLookAlike: true)
        case 2:
            target = chooseTarget(all, progress, random)
            choices = fill([CatchItem(id: target, glyph: .lower)], items(all, .lower), n, random, avoidLookAlike: true)
        case 3:
            // Both cases together; the voice never says which, so the letter is right in either case.
            target = chooseTarget(all, progress, random)
            choices = fill(mixed([target]), mixed(all), n, random, avoidLookAlike: true)
            if Set(choices.map(\.glyph)).count < 2, let flip = choices.last {
                choices = Array(choices.dropLast()) + [flip.with(glyph: flip.glyph == .upper ? .lower : .upper)]
            }
        case 4:
            // b, d, p, q most of the time; otherwise another lower-case group (m n h u, i l j t...).
            let pool = random.nextInt(10) < 7 ? letters("bdpq") : distinct(englishSimilarLower.dropFirst().flatMap { letters($0) })
            target = chooseTarget(pool, progress, random)
            let group = "bdpq".contains(target)
                ? letters("bdpq").filter { $0 != target }
                : Array(random.shuffled(mates(target, .lower)).prefix(n - 1))
            choices = fill(items([target] + group, .lower), items(all, .lower), n, random, avoidLookAlike: false)
        default:
            target = chooseTarget(all, progress, random)
            let alike = random.nextBool() ? Array(random.shuffled(mates(target, .lower)).prefix(2)) : []
            choices = fill(mixed([target] + alike), mixed(all), n, random, avoidLookAlike: false)
        }
        return CatchTask(mode: .englishLetters, level: spec.level, prompt: .byEar, target: target, choices: noIAndL(choices))
    }

    /// Tasks in a Learning Progress focused round (then the round's own panel).
    static let focusTasks = 6

    /// At least this many Minik fly in a focused round: the pair and two or more known letters.
    private static let focusMinCharacters = 4

    /// A task of a Learning Progress focused round (Android a560ac0): the letters of `focus` (one, or the two
    /// the child mixes up) are asked in turn, and the pair always flies together, beside letters the child knows
    /// well (`known`; when there are too few, other letters) that do not look like them. `level` is only the
    /// size of the flock (the child's own level, unchanged). Nil when `focus` has no letter of `mode`.
    static func focusedTask(
        _ mode: CatchMode,
        level: Int,
        focus: [String],
        known: [String],
        index: Int,
        random: CatchRandom
    ) -> CatchTask? {
        let alphabet = mode.hebrew ? hebrewAll : letters(english)
        let asked = distinct(focus.map { mode.hebrew ? $0 : $0.lowercased() }.filter { alphabet.contains($0) })
        guard !asked.isEmpty else { return nil }
        let glyph: CatchGlyph = mode.hebrew ? .print : (level <= 1 ? .upper : .lower)
        let n = max(focusMinCharacters, self.level(mode, level).characters)
        let target = asked[max(0, index) % asked.count]
        let knownPool = distinct(known.map { mode.hebrew ? $0 : $0.lowercased() }.filter { alphabet.contains($0) && !asked.contains($0) })
        // Known letters first; the rest of the alphabet only when the known ones cannot fill the flock.
        let pool = knownPool.count >= n - asked.count
            ? knownPool
            : knownPool + alphabet.filter { !asked.contains($0) && !knownPool.contains($0) }
        let choices = fill(items(asked, glyph), items(pool, glyph), n, random, avoidLookAlike: true)
        var task = CatchTask(mode: mode, level: level, prompt: .byEar, target: target, choices: mode.hebrew ? choices : noIAndL(choices))
        task.choices = random.shuffled(task.choices)
        return task
    }

    /// UPPER I and lower l look the same: an I among them becomes lower i.
    private static func noIAndL(_ choices: [CatchItem]) -> [CatchItem] {
        guard choices.contains(where: { $0.text == "I" }), choices.contains(where: { $0.text == "l" }) else { return choices }
        return choices.map { $0.text == "I" ? $0.with(glyph: .lower) : $0 }
    }

    /// The introduction's group of `index`: letters in threes, in order (the last group borrows from the one before).
    static func introGroup(_ letters: [String], _ index: Int) -> [String] {
        guard letters.count >= 3 else { return letters }
        let start = min(max(0, (index / 3) * 3), letters.count - 1)
        let group = Array(letters[start..<min(start + 3, letters.count)])
        return group.count >= 3 ? group : Array(letters.suffix(3))
    }

    private static func hebrewForms(_ spec: CatchLevel, _ progress: CatchProgress, _ random: CatchRandom) -> CatchTask {
        let n = spec.characters
        let all = hebrewAll
        switch spec.level {
        case 1:
            let target = all[min(max(progress.done, 0), all.count - 1)]
            return CatchTask(
                mode: .hebrewForms, level: 1, prompt: .meet, target: target,
                choices: items(introGroup(all, all.firstIndex(of: target) ?? 0), .cursive),
                shown: [CatchItem(id: target, glyph: .print), CatchItem(id: target, glyph: .cursive)]
            )
        case 2:
            return formsTask(.hebrewForms, spec, .shown, .print, .cursive, chooseTarget(all, progress, random), all, n, random, alike: false)
        case 3:
            return formsTask(.hebrewForms, spec, .shown, .cursive, .print, chooseTarget(all, progress, random), all, n, random, alike: false)
        case 4:
            return formsTask(.hebrewForms, spec, .byEar, nil, .cursive, chooseTarget(all, progress, random), all, n, random, alike: false)
        default:
            // Every kind of task, look-alike letters, and finals more often (about a third of the tasks).
            let pool = random.nextInt(3) == 0 ? letters(hebrewFinals) : all
            let target = chooseTarget(pool, progress, random)
            switch random.nextInt(3) {
            case 0:
                return formsTask(.hebrewForms, spec, .shown, .print, .cursive, target, all, n, random, alike: true)
            case 1:
                return formsTask(.hebrewForms, spec, .shown, .cursive, .print, target, all, n, random, alike: true)
            default:
                return formsTask(.hebrewForms, spec, .byEar, nil, .cursive, target, all, n, random, alike: true)
            }
        }
    }

    private static func englishForms(_ spec: CatchLevel, _ progress: CatchProgress, _ random: CatchRandom) -> CatchTask {
        let n = spec.characters
        let all = letters(english)
        switch spec.level {
        case 1:
            let target = all[min(max(progress.done, 0), all.count - 1)]
            return CatchTask(
                mode: .englishForms, level: 1, prompt: .meet, target: target,
                choices: items(introGroup(all, all.firstIndex(of: target) ?? 0), .lower),
                shown: [CatchItem(id: target, glyph: .upper), CatchItem(id: target, glyph: .lower)]
            )
        case 2:
            return formsTask(.englishForms, spec, .shown, .upper, .lower, chooseTarget(all, progress, random), all, n, random, alike: false)
        case 3:
            return formsTask(.englishForms, spec, .shown, .lower, .upper, chooseTarget(all, progress, random), all, n, random, alike: false)
        case 4:
            return formsTask(.englishForms, spec, .byEar, nil, .lower, chooseTarget(all, progress, random), all, n, random, alike: false)
        default:
            let pool = random.nextBool() ? letters("bdpq") : all
            let target = chooseTarget(pool, progress, random)
            switch random.nextInt(3) {
            case 0:
                return formsTask(.englishForms, spec, .shown, .upper, .lower, target, all, n, random, alike: true)
            case 1:
                return formsTask(.englishForms, spec, .shown, .lower, .upper, target, all, n, random, alike: true)
            default:
                return formsTask(.englishForms, spec, .byEar, nil, .lower, target, all, n, random, alike: true)
            }
        }
    }

    /// A forms task: `target` shown in `shownGlyph` (or said, when nil), the Minik carrying `choiceGlyph`. With
    /// `alike` the target's look-alikes in `choiceGlyph` fly too; without, no two Minik carry look-alikes.
    private static func formsTask(
        _ mode: CatchMode,
        _ spec: CatchLevel,
        _ prompt: CatchPrompt,
        _ shownGlyph: CatchGlyph?,
        _ choiceGlyph: CatchGlyph,
        _ target: String,
        _ pool: [String],
        _ n: Int,
        _ random: CatchRandom,
        alike: Bool
    ) -> CatchTask {
        // The shown card's form must not look like a wrong Minik: a shown "l" never flies beside an "I" (and the reverse).
        let shownText = shownGlyph.map { CatchItem(id: target, glyph: $0).text }
        func clear(_ id: String) -> Bool {
            guard let shownText else { return true }
            return Set([shownText, CatchItem(id: id, glyph: choiceGlyph).text]) != Set(["I", "l"])
        }
        let extra = alike ? Array(random.shuffled(mates(target, choiceGlyph).filter(clear)).prefix(2)) : []
        let choices = fill(items([target] + extra, choiceGlyph), items(pool.filter(clear), choiceGlyph), n, random, avoidLookAlike: !alike)
        let shown = shownGlyph.map { [CatchItem(id: target, glyph: $0)] } ?? []
        return CatchTask(mode: mode, level: spec.level, prompt: prompt, target: target, choices: choices, shown: shown)
    }

    // MARK: Numbers

    /// Numbers that sound or look like `n`: its digits swapped (24, 42), one more or less, ten more or less,
    /// a teen and its unit.
    static func numberMates(_ n: Int) -> [Int] {
        var out: [Int] = []
        if n >= 10 && n % 10 != 0 { out.append((n % 10) * 10 + n / 10) }
        if (13...19).contains(n) { out.append(n - 10) }
        if (3...9).contains(n) { out.append(n + 10) }
        if n == 6 { out.append(9) }
        if n == 9 { out.append(6) }
        out += [n + 1, n - 1, n + 10, n - 10]
        var seen = Set<Int>()
        return out.filter { (1...99).contains($0) && $0 != n && seen.insert($0).inserted }
    }

    private static func numbers(_ spec: CatchLevel, _ progress: CatchProgress, _ random: CatchRandom) -> CatchTask {
        let n = spec.characters
        let count: Bool
        let range: ClosedRange<Int>
        switch spec.level {
        case 1: count = false; range = 1...5
        case 2: count = random.nextInt(10) < 4; range = 1...10
        case 3: count = random.nextInt(10) < 3; range = 1...20
        case 4: count = false; range = 10...59
        default: count = random.nextInt(4) == 0; range = 10...99
        }
        let countRange: ClosedRange<Int>
        switch spec.level {
        case 2: countRange = 1...5
        case 3: countRange = 1...10
        default: countRange = 6...20
        }
        let targets: ClosedRange<Int>
        if count {
            targets = countRange
        } else if spec.level == 3 && random.nextInt(10) < 6 {
            targets = 11...20
        } else {
            targets = range
        }
        let target = Int(chooseTarget(targets.map { String($0) }, progress, random)) ?? targets.lowerBound
        // Two-digit numbers fly beside their digits swapped (29 and 92) from level 4; the other near ones by chance.
        let swapped: Int? = spec.level >= 4 && target >= 10 && target % 10 != 0 && target / 10 != target % 10
            ? (target % 10) * 10 + target / 10
            : nil
        let others = numberMates(target).filter { $0 != swapped }
        let near = Array(((swapped.map { [$0] } ?? []) + random.shuffled(others)).prefix(spec.level >= 3 ? 2 : 1))
        let pool: ClosedRange<Int>
        switch spec.level {
        case 1: pool = 1...5
        case 2: pool = 1...10
        case 3: pool = 1...21
        default: pool = max(1, target - 25)...min(99, target + 25)
        }
        let start = ([target] + near.filter { spec.level >= 3 || pool.contains($0) }).map { CatchItem(id: String($0), glyph: .number) }
        let choices = fill(start, pool.map { CatchItem(id: String($0), glyph: .number) }, n, random, avoidLookAlike: false)
        return CatchTask(
            mode: .numbers, level: spec.level, prompt: count ? .count : .byEar, target: String(target), choices: choices,
            count: count ? target : 0, countKind: random.nextInt(countKinds)
        )
    }

    // MARK: Shapes

    private static func shapes(_ spec: CatchLevel, _ progress: CatchProgress, _ random: CatchRandom) -> CatchTask {
        let n = spec.characters
        let pool: [String]
        switch spec.level {
        case 1: pool = Array(shapes.prefix(5))
        case 2: pool = Array(shapes.prefix(7))
        default: pool = shapes
        }
        let target = chooseTarget(pool, progress, random)
        let withMates = spec.level == 3 || (spec.level == 5 && random.nextBool())
        let start = [target] + (withMates ? mates(target, .shape) : [])
        let ids = fill(items(start, .shape), items(pool, .shape), n, random, avoidLookAlike: spec.level <= 2).map(\.id)
        let colors = random.shuffled(Array(0..<shapeColors))
        var choices: [CatchItem] = []
        for (i, id) in ids.enumerated() {
            let color = colors[i % colors.count]
            choices.append(spec.level < 4 ? CatchItem(id: id, glyph: .shape, color: color) : turned(id, color, random))
        }
        return CatchTask(mode: .shapes, level: spec.level, prompt: .byEar, target: target, choices: choices)
    }

    /// Levels 4 and 5: shapes turned and stretched, so the child knows a triangle in any position. A square
    /// turns only a little (turned half way it looks like a diamond), and a stretched shape stays its own.
    private static func turned(_ id: String, _ color: Int, _ random: CatchRandom) -> CatchItem {
        let maxTurn: Int
        switch id {
        case "square": maxTurn = 10
        case "circle": maxTurn = 0
        case "rectangle", "oval", "rhombus", "trapezoid": maxTurn = 20
        default: maxTurn = 35
        }
        let rotation: CGFloat = maxTurn == 0 ? 0 : CGFloat(random.nextInt(2 * maxTurn + 1) - maxTurn)
        let stretch: CGFloat
        switch id {
        case "triangle", "rectangle", "oval", "rhombus", "trapezoid":
            stretch = 0.85 + CGFloat(random.nextInt(31)) / 100
        default:
            stretch = 1
        }
        return CatchItem(id: id, glyph: .shape, color: color, rotation: rotation, stretch: stretch)
    }
}

/// The child's place in one game (saved per child and per learned language): the level, the tasks done in
/// it (the progress bar), the levels finished (they can be played again), misses per target (asked more
/// often) and the last targets (not asked again at once).
struct CatchProgress: Hashable, Sendable {
    var level: Int = CatchRules.minLevel
    var done: Int = 0
    var finished: Set<Int> = []
    var misses: [String: Int] = [:]
    var recent: [String] = []

    static let recentKept = 6

    /// True once the child has played: the game then asks "continue or start over".
    var hasPlayed: Bool { level > CatchRules.minLevel || done > 0 || !finished.isEmpty }

    /// A level the child may choose: a finished one, the current one, or the one after the highest finished.
    func isOpen(_ level: Int) -> Bool {
        (CatchRules.minLevel...CatchRules.maxLevel).contains(level)
            && (finished.contains(level) || level <= self.level || level <= (finished.max() ?? 0) + 1)
    }

    struct Result: Hashable {
        let progress: CatchProgress
        let levelDone: Bool
    }

    /// After a task of `mode` whose answer was `target`, found after `wrongTaps` wrong taps: misses go up by the
    /// wrong taps or down by one for a first-try answer; the last task of a level finishes it and opens the next.
    func afterTask(_ mode: CatchMode, target: String, wrongTaps: Int) -> Result {
        let spec = CatchRules.level(mode, level)
        var newMisses = misses
        let old = misses[target] ?? 0
        if wrongTaps > 0 {
            newMisses[target] = min(CatchRules.maxMisses, old + wrongTaps)
        } else if old <= 1 {
            newMisses.removeValue(forKey: target)
        } else {
            newMisses[target] = old - 1
        }
        let newRecent = Array((recent.filter { $0 != target } + [target]).suffix(Self.recentKept))
        if done + 1 >= spec.tasks {
            var next = CatchProgress(level: min(level + 1, CatchRules.maxLevel), done: 0, finished: finished, misses: newMisses, recent: newRecent)
            next.finished.insert(level)
            return Result(progress: next, levelDone: true)
        }
        var next = self
        next.done = done + 1
        next.misses = newMisses
        next.recent = newRecent
        return Result(progress: next, levelDone: false)
    }

    /// Plays `number` from its first task (a finished level again, or the next one).
    func startLevel(_ number: Int) -> CatchProgress {
        var next = self
        next.level = min(max(number, CatchRules.minLevel), CatchRules.maxLevel)
        next.done = 0
        return next
    }

    /// "Start over": level 1 from its first task. Finished levels stay open, and missed letters stay remembered.
    func startOver() -> CatchProgress {
        startLevel(CatchRules.minLevel)
    }

    /// Saved as "1|level|done|finished|misses|recent", e.g. "1|3|4|1.2|ב:2;ם:1|ב,ם,ש" (Android's format; the
    /// misses in the order of their keys, so the text is always the same).
    var serialized: String {
        [
            "1",
            String(level),
            String(done),
            finished.sorted().map(String.init).joined(separator: "."),
            misses.keys.sorted().map { "\($0):\(misses[$0] ?? 0)" }.joined(separator: ";"),
            recent.joined(separator: ",")
        ].joined(separator: "|")
    }

    static func parse(_ value: String?, mode: CatchMode) -> CatchProgress {
        guard let value else { return CatchProgress() }
        let parts = value.components(separatedBy: "|")
        guard parts.count >= 6, parts[0] == "1", let rawLevel = Int(parts[1]) else { return CatchProgress() }
        let level = min(max(rawLevel, CatchRules.minLevel), CatchRules.maxLevel)
        let tasks = CatchRules.level(mode, level).tasks
        let done = min(max(Int(parts[2]) ?? 0, 0), tasks - 1)
        let finished = Set(parts[3].components(separatedBy: ".").compactMap { Int($0) }
            .filter { (CatchRules.minLevel...CatchRules.maxLevel).contains($0) })
        var misses: [String: Int] = [:]
        for entry in parts[4].components(separatedBy: ";") {
            guard let colon = entry.lastIndex(of: ":"), colon > entry.startIndex,
                  let count = Int(entry[entry.index(after: colon)...]) else { continue }
            misses[String(entry[..<colon])] = min(max(count, 1), CatchRules.maxMisses)
        }
        let recent = Array(parts[5].components(separatedBy: ",").filter { !$0.isEmpty }.suffix(recentKept))
        return CatchProgress(level: level, done: done, finished: finished, misses: misses, recent: recent)
    }
}

/// The fixed written instruction of a task. None of them names the answer: the asked letter is only said.
enum CatchInstruction: String, CaseIterable, Hashable, Sendable {
    case listenLetter
    case listenCursive
    case listenLower
    case meetCursive
    case meetLower
    case findCursive
    case findPrint
    case findLower
    case findUpper
    case listenNumber
    case countNumber
    case listenShape

    static func of(_ task: CatchTask) -> CatchInstruction {
        switch task.mode.game {
        case .letters:
            return .listenLetter
        case .numbers:
            return task.prompt == .count ? .countNumber : .listenNumber
        case .shapes:
            return .listenShape
        case .forms:
            switch task.prompt {
            case .meet:
                return task.mode.hebrew ? .meetCursive : .meetLower
            case .shown:
                switch task.choices.first?.glyph {
                case .cursive?: return .findCursive
                case .print?: return .findPrint
                case .lower?: return .findLower
                default: return .findUpper
                }
            default:
                return task.mode.hebrew ? .listenCursive : .listenLower
            }
        }
    }
}
