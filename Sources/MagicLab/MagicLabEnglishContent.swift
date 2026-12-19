import Foundation

// The English Magic Lab's course (the owner's doc, part B, 2026-12-16): phonics from the letters' two forms to
// reading sentences. Android magiclab/english/EnContent.kt (Minik 1.25.0, f322517). The engine and the look are the
// Hebrew lab's; only the content, the order and the kinds of tasks are English. Every word the child reads is checked
// by EnPhonics: a reading task never asks for a pattern the lab has not taught yet (unless it is a sight word).

enum EnTopic: Int, CaseIterable, Hashable, Sendable {
    /// Upper and lower case: big to small, small to big, then mixed with the look-alikes (b d p q, m n, i l, M W, E F).
    case letterCase
    /// A letter's sound (not its name): hear it, choose the letter.
    case letterSounds
    /// The picture that starts with a letter's sound: letter and sound, letter alone, sound alone, both cases.
    case beginning
    /// The letter of a word's last sound.
    case ending
    /// The five short vowels: a, e, i, o, u.
    case shortVowels
    /// c - a - t: blending the sounds of a three-letter word.
    case blending
    /// Word families: _at, _en, _ig... a new first letter makes a new word.
    case families
    /// Reading words in three levels: short words, look-alike choices, consonant blends.
    case words
    /// sh, ch, th (both sounds), ck, ng.
    case digraphs
    /// Words read by sight (the, see, you...).
    case hfw
    /// Magic E: cap - cape, kit - kite (the long vowels).
    case magicE
    /// Vowel teams: ee, ea, ai, oa, and the two sounds of oo.
    case vowelTeams
    /// ar, or, er, and longer words.
    case rVowels
    /// Reading sentences in five levels.
    case sentences
    case challenge

    var ordinal: Int { rawValue }

    /// Stored in the child's progress: never rename it.
    var key: String {
        switch self {
        case .letterCase: return "case"
        case .letterSounds: return "sounds"
        case .beginning: return "begin"
        case .ending: return "end"
        case .shortVowels: return "vowels"
        case .blending: return "blend"
        case .families: return "families"
        case .words: return "words"
        case .digraphs: return "digraphs"
        case .hfw: return "hfw"
        case .magicE: return "magic_e"
        case .vowelTeams: return "teams"
        case .rVowels: return "r_vowels"
        case .sentences: return "sentences"
        case .challenge: return "challenge"
        }
    }

    var stages: Int {
        switch self {
        case .letterCase, .shortVowels, .words, .digraphs: return 3
        case .beginning: return 4
        case .sentences: return 5
        case .challenge: return 1
        default: return 2
        }
    }

    var hasLevels: Bool { self == .words || self == .sentences }

    static func byKey(_ key: String) -> EnTopic? { allCases.first { $0.key == key } }
}

/// A place on the path: a topic's stage. Compared in the path's order.
struct EnPlace: Hashable, Comparable, Sendable {
    let topic: EnTopic
    let stage: Int

    static func < (l: EnPlace, r: EnPlace) -> Bool {
        l.topic.ordinal != r.topic.ordinal ? l.topic.ordinal < r.topic.ordinal : l.stage < r.stage
    }
}

/// A word with its picture (an image asset's name).
struct EnWord: Hashable, Sendable {
    let text: String
    let picture: String
}

/// A sentence, the drawing that shows it and two alike drawings that do not. `level` 1 to 5.
struct EnSentence: Hashable, Sendable {
    let text: String
    let picture: String
    let others: [String]
    let level: Int

    init(_ text: String, _ picture: String, _ others: [String], _ level: Int) {
        self.text = text
        self.picture = picture
        self.others = others
        self.level = level
    }
}

/// The speech of the English content: parts said one after another, split by "|". A part "♪x" is the bundled phonics
/// clip of sound x (LanguageMedia/en_ph_x.mp3, EnClips); any other part is said by the English voice.
/// "The letter B makes the|♪b|sound."
enum EnSay {
    static let clipMark: Character = "♪"

    static func clip(_ sound: String) -> String { "\(clipMark)\(sound)" }

    static func join(_ parts: String?...) -> String { join(parts) }

    static func join(_ parts: [String?]) -> String {
        parts.compactMap { $0 }.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: "|")
    }

    static func parts(_ say: String) -> [String] {
        say.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    static func isClip(_ part: String) -> Bool { part.first == clipMark }

    /// The text a part shows or says, for the length of the voice's wait: a clip counts as a short word.
    static func spokenLength(_ say: String) -> Int {
        parts(say).reduce(0) { $0 + (isClip($1) ? 4 : $1.utf16.count + 1) }
    }
}

/// The patterns a word needs, and where the lab teaches each one.
enum EnPattern: Hashable, Sendable, CaseIterable {
    case consonant, shortVowel
    /// Joining sounds into a word.
    case decode
    /// Two consonants together (fr, st, mp...): reading level 3.
    case blend
    case digraph, magicE, team, rVowel
    /// Two syllables.
    case longer

    var place: EnPlace {
        switch self {
        case .consonant: return EnPlace(topic: .letterSounds, stage: 0)
        case .shortVowel: return EnPlace(topic: .shortVowels, stage: 0)
        case .decode: return EnPlace(topic: .blending, stage: 0)
        case .blend: return EnPlace(topic: .words, stage: 2)
        case .digraph: return EnPlace(topic: .digraphs, stage: 0)
        case .magicE: return EnPlace(topic: .magicE, stage: 0)
        case .team: return EnPlace(topic: .vowelTeams, stage: 0)
        case .rVowel: return EnPlace(topic: .rVowels, stage: 0)
        case .longer: return EnPlace(topic: .rVowels, stage: 1)
        }
    }
}

/// Which patterns a word needs. Words with a pattern the lab never teaches (the, two, ball, yellow, table) come back
/// nil: the child may read them only once they are taught as words to know by sight (EnContent.hfw1/hfw2).
enum EnPhonics {
    private static let vowels: [Character] = ["a", "e", "i", "o", "u"]
    static let digraphs = ["sh", "ch", "th", "ck", "ng"]
    static let teams = ["ee", "ea", "ai", "oa", "oo"]
    static let rVowels = ["ar", "or", "er"]
    /// Spellings the lab does not teach.
    private static let untaught = [
        "all", "air", "ear", "wa", "qu", "wh", "ph", "kn", "wr", "gh", "ow", "ew", "aw", "ou", "oi", "oy", "ay",
        "ie", "ue", "ui", "au", "ey",
    ]

    /// Kotlin trim { !it.isLetter() }.
    static func trimNonLetters(_ s: String) -> String {
        guard let start = s.firstIndex(where: \.isLetter), let end = s.lastIndex(where: \.isLetter) else { return "" }
        return String(s[start ... end])
    }

    static func patterns(_ word: String) -> Set<EnPattern>? {
        let w = Array(trimNonLetters(word.lowercased()))
        if w.isEmpty || w.contains(where: { !("a" ... "z").contains($0) }) { return nil }
        var out: Set<EnPattern> = [.decode]
        var i = 0
        var vowelCount = 0
        var run = 0
        func consonant() {
            run += 1
            if run >= 2 { out.insert(.blend) }
        }
        while i < w.count {
            let rest = String(w[i...])
            let c = w[i]
            if untaught.contains(where: { rest.hasPrefix($0) }) {
                return nil
            } else if digraphs.contains(where: { rest.hasPrefix($0) }) {
                out.insert(.digraph)
                // "ck" after a vowel is one sound; any other pair after a consonant is a blend (thr, shr).
                consonant()
                i += 2
            } else if teams.contains(where: { rest.hasPrefix($0) }) {
                out.insert(.team); vowelCount += 1; run = 0; i += 2
            } else if rVowels.contains(where: { rest.hasPrefix($0) }) {
                out.insert(.rVowel); vowelCount += 1; run = 0; i += 2
            } else if vowels.contains(c) {
                if i + 2 == w.count - 1 && !vowels.contains(w[i + 1]) && !"rwy".contains(w[i + 1]) && w[i + 2] == "e" {
                    out.insert(.magicE); out.insert(.consonant); vowelCount += 1; i += 3; run = 0
                } else if i == w.count - 1 {
                    return nil // an open vowel at the end: he, go, the
                } else {
                    out.insert(.shortVowel); vowelCount += 1; run = 0; i += 1
                }
            } else if c == "y" && i > 0 {
                return nil // y as a vowel: my, happy
            } else if c == "c" && i + 1 < w.count && "eiy".contains(w[i + 1]) {
                return nil // soft c
            } else if c == "x" && i == 0 {
                return nil
            } else {
                out.insert(.consonant)
                consonant()
                // A double letter is one sound (ll, ss, ff, zz, tt).
                i += i + 1 < w.count && w[i + 1] == c ? 2 : 1
            }
        }
        if vowelCount == 0 { return nil }
        if vowelCount >= 2 { out.insert(.longer) }
        return out
    }

    /// Where a word can first be read: its last pattern's place; a sight word from where it is taught.
    static func readableAt(_ word: String) -> EnPlace? {
        let w = trimNonLetters(word)
        let sight = EnContent.sightPlace(w)
        let decoded = patterns(w)?.map(\.place).max()
        return [sight, decoded].compactMap { $0 }.min()
    }

    /// The words of a text (a sentence's words without their punctuation).
    static func words(_ text: String) -> [String] {
        text.split(separator: " ", omittingEmptySubsequences: false).map { trimNonLetters(String($0)) }.filter { !$0.isEmpty }
    }

    /// True when every word of `text` can be read at `place`.
    static func readable(_ text: String, at place: EnPlace) -> Bool {
        words(text).allSatisfy { w in readableAt(w).map { $0 <= place } == true }
    }
}

extension KeyValuePairs where Key == String {
    /// The value for `key` (Kotlin getValue on an ordered map).
    func value(_ key: String) -> Value? { first { $0.key == key }?.value }
    var keyList: [String] { map { $0.key } }
}

/// What the lab says and shows.
enum EnContent {

    private static func filtered(_ groups: [[String]]) -> [[String]] {
        groups.map { g in g.filter { pictures[$0] != nil } }.filter { $0.count == 3 }
    }

    /// Every word with its picture: the app's word pictures, and the lab's own drawings (magic_lab_en_) for the rest.
    static let pictures: [String: String] = [
        "cat": "cat", "hat": "pic_hat", "bat": "magic_lab_en_bat", "man": "man", "fan": "magic_lab_en_fan",
        "pan": "magic_lab_en_pan", "jam": "jam", "bag": "bag", "map": "map", "cap": "magic_lab_en_cap",
        "pen": "pen", "ten": "ten", "hen": "magic_lab_en_hen", "net": "magic_lab_en_net", "bed": "bed", "red": "red",
        "leg": "leg", "egg": "magic_lab_en_egg",
        "pig": "pig", "fig": "fig", "six": "six", "lid": "lid", "pin": "magic_lab_en_pin", "igloo": "magic_lab_en_igloo",
        "dog": "dog", "log": "magic_lab_en_log", "fox": "fox", "box": "pic_box", "pot": "magic_lab_pot",
        "hot": "pic_hot", "mop": "magic_lab_en_mop", "top": "magic_lab_en_top", "octopus": "magic_lab_en_octopus",
        "sun": "sun", "run": "run", "bus": "bus", "cup": "cup", "rug": "rug", "bug": "magic_lab_en_bug",
        "mug": "magic_lab_en_mug", "umbrella": "magic_lab_umbrella",
        "apple": "apple", "elephant": "elephant", "sit": "sit", "jump": "jump", "sing": "sing",
        // Blends.
        "frog": "frog", "flag": "flag", "drum": "drum", "crab": "magic_lab_en_crab", "stop": "stop", "lamp": "lamp",
        "plum": "plum", "desk": "desk", "milk": "milk", "hand": "hand",
        // Digraphs.
        "ship": "ship", "fish": "fish", "sheep": "sheep", "shark": "shark", "chick": "magic_lab_en_chick",
        "cheese": "cheese", "cherry": "cherry", "chair": "chair", "three": "three", "bath": "bathtub",
        "duck": "duck", "lock": "lock", "clock": "clock", "truck": "truck", "sock": "magic_lab_en_sock",
        "ring": "ring", "king": "king",
        // Magic E.
        "cake": "cake", "snake": "snake", "plane": "plane", "five": "five", "nine": "nine", "lime": "lime",
        "kite": "magic_lab_en_kite", "rose": "pic_rose", "nose": "nose", "globe": "globe", "stove": "stove",
        "bone": "magic_lab_en_bone", "cube": "cube",
        // Vowel teams and oo.
        "tree": "tree", "bee": "pic_bee", "green": "green", "peach": "peach", "pea": "pea", "bean": "bean",
        "snail": "pic_snail", "train": "train", "boat": "boat", "coat": "pic_coat", "goat": "goat",
        "soap": "soap", "moon": "moon", "spoon": "pic_spoon", "book": "book", "cook": "cook",
        // ar, or, er.
        "car": "car", "star": "star", "park": "park", "corn": "corn", "cork": "cork",
        "farmer": "farmer", "singer": "singer", "silver": "silver", "teacher": "teacher",
        // First sounds.
        "ball": "ball", "banana": "banana", "bear": "bear", "book_b": "book", "moon_m": "moon",
        "mouse": "mouse", "snake_s": "snake", "tiger": "tiger", "table": "table", "turtle": "turtle",
        "corn_c": "corn", "duck_d": "duck", "goat_g": "goat", "horse": "horse", "house": "house",
        "juice": "juice", "key": "key", "kangaroo": "kangaroo", "lemon": "lemon", "nurse": "nurse",
"queen": "queen", "violin": "violin", "watch": "watch", "window": "window",
        "wolf": "wolf", "yogurt": "yogurt", "zebra": "zebra", "girl": "girl", "heart": "heart",
        "rocket": "rocket", "water": "water",
    ]

    /// Kotlin substringBefore('_'): "book_b" is the word "book".
    static func wordText(_ key: String) -> String {
        key.split(separator: "_", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? key
    }

    static func word(_ key: String) -> EnWord {
        guard let picture = pictures[key] else { fatalError("No English Magic Lab picture for \(key)") }
        return EnWord(text: wordText(key), picture: picture)
    }

    // MARK: Letters

    static let consonants = ["b", "c", "d", "f", "g", "h", "j", "k", "l", "m", "n", "p", "r", "s", "t", "v", "w", "x", "y", "z"]
    static let vowelLetters = ["a", "e", "i", "o", "u"]

    /// The phonics clip of a letter's sound (c and k share /k/; x is /ks/).
    static func soundOf(_ letter: String) -> String {
        switch letter.lowercased() {
        case "c", "k", "ck": return "k"
        case "x": return "ks"
        case "th": return "th"
        default: return letter.lowercased()
        }
    }

    /// Letters that sound the same: a sound task never offers both.
    static func sameSound(_ a: String, _ b: String) -> Bool { soundOf(a) == soundOf(b) }

    /// Look-alikes: the case task adds them step by step (the owner's list).
    static let lookalikeLower = [["b", "d", "p", "q"], ["m", "n"], ["i", "l"]]
    static let lookalikeUpper = [["M", "W"], ["E", "F"], ["I", "L"]]

    /// Words that start with each letter's sound (never a digraph like "ch" or "sh"), for the first-sound tasks.
    static let firstWords: KeyValuePairs<String, [String]> = [
        "b": ["ball", "banana", "bear", "bed", "bus", "bag"],
        "c": ["cat", "cake", "car", "cup", "corn_c"],
        "d": ["dog", "duck_d", "desk", "drum"],
        "f": ["fish", "fox", "five", "frog", "fig"],
        "g": ["goat_g", "globe", "girl"],
        "h": ["hat", "hand", "horse", "house", "heart"],
        "j": ["jam", "jump", "juice"],
        "k": ["king", "key", "kangaroo"],
        "l": ["lamp", "leg", "lock", "lime", "lemon"],
        "m": ["moon_m", "mouse", "milk", "man", "map"],
        "n": ["nose", "nine", "nurse"],
        "p": ["pig", "pen", "peach", "plane", "plum"],
        "r": ["ring", "rug", "rose", "rocket"],
        "s": ["sun", "snake_s", "sock", "six", "soap"],
        "t": ["tiger", "table", "turtle", "ten", "tree", "train"],
        "v": ["violin"],
        "w": ["watch", "window", "wolf", "water"],
        "y": ["yogurt"],
        "z": ["zebra"],
    ]

    /** Words whose last sound is one letter, for the last-sound task. */
    static let last: [String] = [
        "cat", "hat", "pot", "net", "dog", "pig", "bag", "leg", "rug", "fig", "sun", "pen", "man", "ten", "cup",
        "map", "mop", "bus", "bed", "lid", "jam", "drum", "fox", "box", "six",
    ]
    static let lastLetters: [String] = ["t", "g", "n", "p", "s", "d", "m", "x"]

    /** Short-vowel words by their vowel (pictures; only the first is said as the vowel's example at the start). */
    static let short: KeyValuePairs<String, [String]> = [
        "a": ["apple", "cat", "hat", "man", "bag", "map", "jam", "fan"],
        "e": ["egg", "bed", "pen", "ten", "leg", "hen", "net"],
        "i": ["igloo", "pig", "six", "fig", "lid", "pin"],
        "o": ["octopus", "dog", "fox", "box", "pot", "mop", "top", "log"],
        "u": ["umbrella", "sun", "bus", "cup", "rug", "bug", "mug"],
    ]

    /** Three-letter words to blend (each has a picture). */
    static let cvc: [String] = [
        "cat", "hat", "bat", "man", "fan", "pan", "bag", "map", "jam", "cap", "pen", "ten", "hen", "net", "bed", "leg",
        "pig", "fig", "six", "lid", "pin", "dog", "log", "fox", "box", "pot", "mop", "top", "sun", "bus", "cup", "rug",
        "bug", "mug",
    ]

    /** Word families: the ending, and the words it makes (the first ones have pictures; the rest are only made). */
    static let families: KeyValuePairs<String, [String]> = [
        "at": ["cat", "hat", "bat", "mat", "rat", "sat"],
        "an": ["man", "fan", "pan", "can", "van", "ran"],
        "en": ["pen", "ten", "hen", "den"],
        "et": ["net", "pet", "wet", "vet", "jet"],
        "ed": ["bed", "red", "fed", "led"],
        "ig": ["pig", "fig", "big", "dig", "wig"],
        "in": ["pin", "fin", "tin", "win", "bin"],
        "og": ["dog", "log", "fog", "jog"],
        "op": ["mop", "top", "hop", "pop"],
        "ox": ["box", "fox"],
        "un": ["sun", "run", "fun", "bun"],
        "ug": ["rug", "bug", "mug", "hug", "jug"],
    ]

    

    /** Reading levels: 1 short words, 2 look-alike groups (choices that differ by one letter), 3 blends. */
    static let words1: [String] = ["cat", "dog", "pig", "sun", "hat", "bed", "cup", "pen", "bus", "fox", "box", "map", "jam", "six", "leg", "rug"]
    static let words2: [[String]] = [
        ["cat", "hat", "bat"], ["pen", "hen", "ten"], ["cup", "cap", "cat"], ["pig", "fig", "pin"],
        ["dog", "log", "box"], ["sun", "run", "bus"], ["box", "fox", "top"], ["bed", "red", "leg"],
        ["man", "fan", "pan"], ["rug", "bug", "mug"], ["mop", "top", "pot"], ["net", "pen", "ten"],
        ["map", "cap", "jam"], ["bag", "bat", "hat"],
    ]
    static let words3: [[String]] = [
        ["frog", "flag", "fox"], ["drum", "plum", "rug"], ["crab", "cat", "flag"], ["stop", "pot", "top"],
        ["lamp", "jam", "hand"], ["desk", "bed", "milk"], ["milk", "six", "desk"], ["hand", "lamp", "man"],
        ["plum", "drum", "cup"], ["flag", "frog", "bag"],
    ]

    /** Digraph words for the picture tasks (any picture) and for reading (only words the child can read then). */
    static let digraphWords: KeyValuePairs<String, [String]> = [
        "sh": ["ship", "fish", "sheep", "shark"],
        "ch": ["chick", "cheese", "cherry", "chair"],
        "th": ["three", "bath"],
        "ck": ["duck", "lock", "clock", "truck", "sock"],
        "ng": ["ring", "king", "sing"],
    ]
    static let digraphReading: [[String]] = filtered( [
        ["ship", "fish", "chick"], ["fish", "ship", "dish_no"], ["duck", "lock", "sock"],
        ["lock", "clock", "duck"], ["clock", "lock", "truck"], ["truck", "duck", "clock"],
        ["sock", "lock", "six"], ["ring", "king", "sing"], ["king", "ring", "pig"],
        ["chick", "duck", "ship"], ["bath", "bat", "hat"], ["sing", "ring", "sun"],
    ])

    /** Words to know by sight: the owner's list (stage 1), then the words the sentences need (stage 2). */
    static let hfw1: [String] = ["I", "a", "the", "see", "is", "it", "my", "you", "can", "he", "she", "we", "have", "has", "to"]
    static let hfw2: [String] = ["Minik", "ball", "table", "chair", "apple", "water", "two", "blue", "yellow", "balloon", "balloons"]
    /** Each sight word in a short sentence that shows what it means (the lesson and the speaker). */
    static let hfwExamples: [String: String] = [
        "I": "I can run.", "a": "I see a cat.", "the": "The sun is hot.", "see": "I see a dog.", "is": "It is a pig.",
        "it": "It is a fox.", "my": "My hat is red.", "you": "I see you.", "can": "I can jump.", "he": "He can sit.",
        "she": "She can sing.", "we": "We can run.", "have": "I have a cup.", "has": "Minik has a hat.",
        "to": "Next to the bed.", "Minik": "Minik can jump.", "ball": "A red ball.", "table": "The cup is on the table.",
        "chair": "Minik is on the chair.", "apple": "A red apple.", "water": "Minik is drinking water.",
        "two": "Two balloons.", "blue": "A blue ball.", "yellow": "A yellow ball.", "balloon": "A red balloon.",
        "balloons": "Two balloons.",
    ]
    /** Sight words that look alike: the second stage offers them together. */
    static let hfwAlike: [[String]] = [
        ["the", "he", "she"], ["he", "she", "we"], ["is", "it", "I"], ["see", "she", "the"],
        ["my", "you", "we"], ["can", "has", "have"], ["to", "two", "the"], ["ball", "blue", "balloon"],
        ["table", "apple", "ball"], ["water", "yellow", "Minik"], ["chair", "she", "can"],
        ["balloons", "balloon", "ball"],
    ]

    

    static let magicEWords: [[String]] = filtered( [
        ["cake", "snake", "cap"], ["snake", "cake", "plane"], ["plane", "plum", "cake"],
        ["five", "nine", "fig"], ["nine", "five", "lime"], ["lime", "lid", "nine"],
        ["kite", "cake", "kangaroo_no"], ["rose", "nose", "bone"], ["nose", "rose", "globe"],
        ["globe", "stove", "bone"], ["stove", "globe", "nose"], ["bone", "rose", "box"],
        ["cube", "cup", "cake"],
    ])

    /** Vowel teams and oo, with look-alike choices. */
    static let teamWords: [[String]] = [
        ["tree", "three", "bee"], ["sheep", "ship", "tree"], ["bee", "pea", "tree"], ["green", "tree", "bean"],
        ["peach", "pea", "bean"], ["pea", "bee", "peach"], ["bean", "pea", "green"],
        ["snail", "train", "snake"], ["train", "snail", "tree"],
        ["boat", "goat", "coat"], ["coat", "goat", "boat"], ["goat", "boat", "soap"], ["soap", "boat", "spoon"],
        ["moon", "spoon", "book"], ["spoon", "moon", "soap"], ["book", "cook", "boat"], ["cook", "book", "moon"],
    ]

    /** ar, or (stage 1) and the longer er words (stage 2). */
    static let rWords1: [[String]] = filtered( [
        ["car", "star", "corn"], ["star", "car", "shark"], ["shark", "park", "star"], ["park", "shark", "car"],
        ["corn", "cork", "car"], ["cork", "corn", "fork_no"],
    ])
    static let rWords2: [[String]] = [
        ["farmer", "teacher", "singer"], ["singer", "silver", "farmer"], ["silver", "singer", "star"],
        ["teacher", "farmer", "silver"],
    ]

    /// The family words that have pictures (the ones asked).
    static func familyPictures(_ rime: String) -> [String] { (families.value(rime) ?? []).filter { pictures[$0] != nil } }

    /// Where a sight word is taught, or nil.
    static func sightPlace(_ word: String) -> EnPlace? {
        if hfw1.contains(where: { $0.caseInsensitiveCompare(word) == .orderedSame }) { return EnPlace(topic: .hfw, stage: 0) }
        if hfw2.contains(where: { $0.caseInsensitiveCompare(word) == .orderedSame }) { return EnPlace(topic: .hfw, stage: 1) }
        return nil
    }

    /// Sentences, levels 1 to 5 (the owner's examples, with the lab's drawings).
    static let sentences: [EnSentence] = [
        EnSentence("I see a cat.", "cat", ["dog", "pig"], 1),
        EnSentence("I see a dog.", "dog", ["cat", "fox"], 1),
        EnSentence("I see a pig.", "pig", ["dog", "cat"], 1),
        EnSentence("It is a pig.", "pig", ["fox", "cat"], 1),
        EnSentence("It is a fox.", "fox", ["dog", "pig"], 1),
        EnSentence("I see a bus.", "bus", ["sun", "cup"], 1),
        EnSentence("I can run.", "run", ["sit", "jump"], 1),
        EnSentence("I can sit.", "sit", ["run", "sing"], 1),
        EnSentence("I can jump.", "jump", ["sit", "run"], 1),

        EnSentence("Minik can kick.", "magic_lab_scene_kick", ["magic_lab_scene_jump", "magic_lab_scene_sit"], 2),
        EnSentence("Minik can jump.", "magic_lab_scene_jump", ["magic_lab_scene_kick", "magic_lab_scene_sit"], 2),
        EnSentence("Minik can sit.", "magic_lab_scene_sit", ["magic_lab_scene_jump", "magic_lab_scene_kick"], 2),
        EnSentence("Minik can eat.", "magic_lab_scene_eat_red", ["magic_lab_scene_kick", "magic_lab_scene_jump"], 2),
        EnSentence("I can sing.", "sing", ["run", "sit"], 2),

        EnSentence("Minik has a red ball.", "magic_lab_scene_ball_red", ["magic_lab_scene_ball_blue", "magic_lab_scene_ball_green"], 3),
        EnSentence("Minik has a green ball.", "magic_lab_scene_ball_green", ["magic_lab_scene_ball_red", "magic_lab_scene_ball_yellow"], 3),
        EnSentence("Minik has a blue ball.", "magic_lab_scene_ball_blue", ["magic_lab_scene_ball_green", "magic_lab_scene_ball_red"], 3),
        EnSentence("Minik has a yellow ball.", "magic_lab_scene_ball_yellow", ["magic_lab_scene_ball_red", "magic_lab_scene_ball_blue"], 3),
        EnSentence("Minik has a red balloon.", "magic_lab_scene_balloon_red", ["magic_lab_scene_balloon_blue", "magic_lab_scene_balloon_yellow"], 3),
        EnSentence("Minik has a blue balloon.", "magic_lab_scene_balloon_blue", ["magic_lab_scene_balloon_red", "magic_lab_scene_balloon_yellow"], 3),

        EnSentence("The ball is on the table.", "magic_lab_scene_table_ball_on", ["magic_lab_scene_table_ball_under", "magic_lab_scene_table_ball_next"], 4),
        EnSentence("The ball is under the table.", "magic_lab_scene_table_ball_under", ["magic_lab_scene_table_ball_on", "magic_lab_scene_table_ball_next"], 4),
        EnSentence("The ball is next to the table.", "magic_lab_scene_table_ball_next", ["magic_lab_scene_table_ball_on", "magic_lab_scene_table_ball_under"], 4),
        EnSentence("The cat is on the chair.", "magic_lab_scene_cat_on_chair", ["magic_lab_scene_cat_under_chair", "magic_lab_scene_cat_beside_chair"], 4),
        EnSentence("The cat is under the chair.", "magic_lab_scene_cat_under_chair", ["magic_lab_scene_cat_on_chair", "magic_lab_scene_cat_beside_chair"], 4),
        EnSentence("The cat is next to the chair.", "magic_lab_scene_cat_beside_chair", ["magic_lab_scene_cat_on_chair", "magic_lab_scene_cat_under_chair"], 4),
        EnSentence("Minik is on the chair.", "magic_lab_scene_minik_on_chair", ["magic_lab_scene_minik_beside_chair", "magic_lab_scene_cat_on_chair"], 4),

        EnSentence("Minik is eating a red apple.", "magic_lab_scene_eat_red", ["magic_lab_scene_eat_green", "magic_lab_scene_eat_yellow"], 5),
        EnSentence("Minik is eating a green apple.", "magic_lab_scene_eat_green", ["magic_lab_scene_eat_red", "magic_lab_scene_eat_yellow"], 5),
        EnSentence("Minik is drinking water.", "magic_lab_scene_drink_water", ["magic_lab_scene_drink_milk", "magic_lab_scene_drink_juice"], 5),
        EnSentence("Minik is drinking milk.", "magic_lab_scene_drink_milk", ["magic_lab_scene_drink_water", "magic_lab_scene_drink_juice"], 5),
        EnSentence("Minik has two balloons.", "magic_lab_scene_balloons_2", ["magic_lab_scene_balloons_3", "magic_lab_scene_balloon_red"], 5),
        EnSentence("Minik has three balloons.", "magic_lab_scene_balloons_3", ["magic_lab_scene_balloons_2", "magic_lab_scene_balloon_blue"], 5),
        EnSentence("The red ball is under the table.", "magic_lab_scene_table_red_under", ["magic_lab_scene_table_red_on", "magic_lab_scene_table_ball_under"], 5),
        EnSentence("Minik is on a blue chair.", "magic_lab_scene_minik_on_blue_chair", ["magic_lab_scene_minik_on_red_chair", "magic_lab_scene_minik_beside_blue_chair"], 5),
    ]
}

/// What Minik says in a lesson (each is a string in every language, said by the app's voice).
enum EnLine: Hashable, Sendable, CaseIterable {
    case caseIntro, caseTogether, soundsIntro, beginIntro, endIntro, vowelsIntro, blendIntro
    case familyIntro, words, digraphIntro, thTwo, hfwIntro, hfwTricky, magicEIntro, teamsIntro, ooIntro
    case rIntro, longer, sentences, challenge, yourTurn
}

/// One step of Minik's lesson: a line said in the app's language, or something shown on the big card (`text`; with
/// `from`, the new letters drop in to make it: cap to cape, B to Bb), a picture beside it, and its English speech.
enum EnStep: Hashable, Sendable {
    case say(EnLine)
    case show(text: String, say: String?, picture: String? = nil, from: String? = nil)
}

enum EnLesson {
    private static func pic(_ w: String) -> EnWord { EnContent.word(w) }

    private static func example(_ w: String, say: String? = nil) -> EnStep {
        let word = pic(w)
        return .show(text: word.text, say: say ?? word.text, picture: word.picture)
    }

    static func build(_ topic: EnTopic) -> [EnStep] {
        var steps: [EnStep] = []
        func say(_ line: EnLine) { steps.append(.say(line)) }
        func show(_ text: String, _ said: String?, picture: String? = nil, from: String? = nil) {
            steps.append(.show(text: text, say: said, picture: picture, from: from))
        }
        switch topic {
        case .letterCase:
            say(.caseIntro)
            for l in ["A", "B", "M"] {
                show(l, l)
                show(l + l.lowercased(), l, from: l)
            }
            say(.caseTogether)
        case .letterSounds:
            say(.soundsIntro)
            let groups: [(String, [String])] = [
                ("b", ["ball", "banana", "bear"]), ("m", ["moon_m", "mouse", "milk"]),
                ("s", ["sun", "snake_s", "sock"]), ("t", ["tiger", "table", "turtle"]),
            ]
            for (l, words) in groups {
                let up = l.uppercased()
                show(up + l, up)
                show(up + l, EnSay.clip(l))
                for w in words { show(up + l, EnSay.join(EnSay.clip(l), pic(w).text), picture: pic(w).picture) }
            }
        case .beginning:
            say(.beginIntro)
            for (l, w) in [("b", "ball"), ("s", "sun"), ("m", "mouse")] {
                show(l, EnSay.clip(l))
                show(l, EnSay.join(pic(w).text, EnSay.clip(l)), picture: pic(w).picture)
            }
        case .ending:
            say(.endIntro)
            for (w, l) in [("cat", "t"), ("dog", "g"), ("sun", "n")] {
                show(String(w.dropLast()) + "_", w, picture: pic(w).picture)
                show(w, EnSay.join(w, EnSay.clip(l)), picture: pic(w).picture, from: String(w.dropLast()))
            }
        case .shortVowels:
            say(.vowelsIntro)
            for (v, words) in EnContent.short {
                show(v, EnSay.clip(v))
                for w in words.prefix(3) { show(v, EnSay.join(EnSay.clip(v), pic(w).text), picture: pic(w).picture) }
            }
        case .blending:
            say(.blendIntro)
            for w in ["cat", "dog", "pig"] {
                show(spaced(w), EnSay.join(w.map { EnSay.clip(EnContent.soundOf(String($0))) }))
                show(w, w, picture: pic(w).picture)
            }
        case .families:
            say(.familyIntro)
            for (rime, words) in [("at", ["cat", "hat", "bat"]), ("en", ["pen", "ten", "hen"])] {
                show(rime, rime)
                for w in words { show(w, w, picture: pic(w).picture, from: rime) }
            }
        case .words:
            say(.words)
            steps.append(example("cat"))
        case .digraphs:
            say(.digraphIntro)
            for (d, words) in [("sh", ["ship", "fish"]), ("ch", ["chick", "cheese"])] {
                show(d, EnSay.clip(d))
                for w in words { show(d, EnSay.join(EnSay.clip(d), pic(w).text), picture: pic(w).picture) }
            }
            say(.thTwo)
            show("th", EnSay.clip("th"))
            show("th", EnSay.join(EnSay.clip("th"), "three"), picture: pic("three").picture)
            show("th", EnSay.clip("dh"))
            show("this", EnSay.join(EnSay.clip("dh"), "this"))
            for (d, w) in [("ck", "duck"), ("ng", "ring")] {
                show(d, EnSay.clip(EnContent.soundOf(d)))
                show(d, EnSay.join(EnSay.clip(EnContent.soundOf(d)), pic(w).text), picture: pic(w).picture)
            }
        case .hfw:
            say(.hfwIntro)
            for w in ["the", "see", "you", "my"] {
                show(w, w)
                let example = EnContent.hfwExamples[w] ?? w
                show(example, example)
            }
            say(.hfwTricky)
            show("the", "the")
        case .magicE:
            say(.magicEIntro)
            for (short, long) in [("cap", "cake"), ("kit", "kite"), ("cub", "cube"), ("plan", "plane")] {
                show(short, short)
                let target = long == "cake" ? "cape" : long
                show(target, target, picture: long == "cake" ? nil : EnContent.pictures[long], from: short)
            }
        case .vowelTeams:
            say(.teamsIntro)
            for (team, sound, w) in [("ee", "ee", "tree"), ("ea", "ee", "peach"), ("ai", "ay", "train"), ("oa", "oh", "boat")] {
                show(team, EnSay.clip(sound))
                show(team, EnSay.join(EnSay.clip(sound), pic(w).text), picture: pic(w).picture)
            }
            say(.ooIntro)
            show("oo", EnSay.clip("oo"))
            show("oo", EnSay.join(EnSay.clip("oo"), "moon"), picture: pic("moon").picture)
            show("oo", EnSay.clip("uu"))
            show("oo", EnSay.join(EnSay.clip("uu"), "book"), picture: pic("book").picture)
        case .rVowels:
            say(.rIntro)
            for (r, w) in [("ar", "car"), ("or", "corn"), ("er", "farmer")] {
                show(r, EnSay.clip(r))
                show(r, EnSay.join(EnSay.clip(r), pic(w).text), picture: pic(w).picture)
            }
            say(.longer)
            show("farm · er", EnSay.join("farm", "er"))
            show("farmer", "farmer", picture: pic("farmer").picture, from: "farm")
        case .sentences:
            say(.sentences)
            show("I see a cat.", "I see a cat.", picture: pic("cat").picture)
        case .challenge:
            say(.challenge)
        }
        if topic != .challenge { say(.yourTurn) }
        return steps
    }

    /// "c  a  t": a word's letters apart, for blending.
    static func spaced(_ word: String) -> String { word.map(String.init).joined(separator: "  ") }
}
