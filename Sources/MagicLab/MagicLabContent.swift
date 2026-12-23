import Foundation

// The Magic Lab's Hebrew content: words with pictures, lessons, reading levels and sentences. Android
// magiclab/LabContent.kt (Minik 1.25.0, f322517), word for word.

/// A word the Magic Lab shows with a picture. `pointed` carries full nikud (checked against the dictionary forms;
/// hataf vowels and kamatz katan are never used, as they are never taught). `picture` is an image asset.
struct LabWord: Hashable, Sendable, CustomStringConvertible {
    let pointed: String
    let picture: String

    init(_ pointed: String, _ picture: String) {
        self.pointed = LabNikud.normalize(pointed)
        self.picture = picture
    }

    var plain: String { LabNikud.strip(pointed) }
    var first: LabSyllable? { LabNikud.firstSyllable(pointed) }
    var vowels: [LabVowel] { LabNikud.vowels(pointed) }

    /// A shva anywhere but under a final ך (Android: SHVA in pointed.replace("ךְ", "ך")).
    var hasShva: Bool {
        let scalars = LabNikud.scalars(pointed)
        for (i, c) in scalars.enumerated() where c == LabNikud.shva {
            if i > 0 && scalars[i - 1] == "\u{05DA}" { continue }
            return true
        }
        return false
    }

    /// True when reading the word needs the dagesh rule (taught in topic 8): a ב כ פ without a dagesh (v, kh, f),
    /// or a dagesh in ב כ פ anywhere but the first letter. Final ך and ף are always rafe.
    var needsDagesh: Bool {
        for (i, part) in LabNikud.clusterScalars(pointed).enumerated() {
            let letter = part[0]
            if letter == "\u{05DA}" || letter == "\u{05E3}" { return true }
            if "בכפ".unicodeScalars.contains(letter) && (!part.contains(LabNikud.dagesh) || i > 0) { return true }
        }
        return false
    }

    /// Words the child can read once the five vowels are known: no shva and no dagesh rule.
    var simple: Bool { !hasShva && !needsDagesh }

    /// The dot of a first ש: shinDot (שׁ, on the right) or sinDot (שׂ, on the left); nil for other letters.
    var firstDot: Unicode.Scalar? {
        guard let c = LabNikud.clusterScalars(pointed).first, c.first == "\u{05E9}" else { return nil }
        if c.contains(LabNikud.sinDot) { return LabNikud.sinDot }
        if c.contains(LabNikud.shinDot) { return LabNikud.shinDot }
        return nil
    }

    /// A שׂ anywhere in the word (read as ס: taught in the shin and sin part).
    var hasSin: Bool { LabNikud.contains(pointed, LabNikud.sinDot) }

    var description: String { "LabWord(\(pointed), \(picture))" }
}

/// A sentence and its picture; `others` are pictures that differ from it only in the detail it names.
struct LabSentence: Hashable, Sendable {
    let pointed: String
    let scene: String
    let others: [String]
    let level: Int

    init(_ pointed: String, _ scene: String, _ others: [String], _ level: Int) {
        self.pointed = LabNikud.normalize(pointed)
        self.scene = scene
        self.others = others
        self.level = level
    }

    var words: Int { pointed.trimmingCharacters(in: .whitespaces).split(separator: " ", omittingEmptySubsequences: false).count }
}

/// The topics, in the plan's order. `key` is stored in the child's progress: never rename it.
enum LabTopic: Int, CaseIterable, Hashable, Sendable {
    case vowelA, vowelI, vowelO, vowelE, vowelU, mixed, potions, dagesh, shva
    /// The shin and sin dots (the owner, 2026-12-14), right after the shva. Saved progress moves past it.
    case shin
    case words, sentences, challenge

    var ordinal: Int { rawValue }

    var key: String {
        switch self {
        case .vowelA: return "a"
        case .vowelI: return "i"
        case .vowelO: return "o"
        case .vowelE: return "e"
        case .vowelU: return "u"
        case .mixed: return "mix"
        case .potions: return "pot"
        case .dagesh: return "dag"
        case .shva: return "shva"
        case .shin: return "shin"
        case .words: return "words"
        case .sentences: return "sent"
        case .challenge: return "chal"
        }
    }

    var stages: Int {
        switch self {
        case .words, .sentences: return 5
        case .challenge: return 1
        default: return 2
        }
    }

    var vowel: LabVowel? {
        switch self {
        case .vowelA: return .a
        case .vowelI: return .i
        case .vowelO: return .o
        case .vowelE: return .e
        case .vowelU: return .u
        default: return nil
        }
    }

    /// Levels (words and sentences) rather than "with the sound" and "reading alone".
    var hasLevels: Bool { self == .words || self == .sentences }

    static func byKey(_ key: String) -> LabTopic? { allCases.first { $0.key == key } }

    /// The vowels taught before `topic` starts (inclusive of the topic's own vowel).
    static func vowelsKnown(in topic: LabTopic) -> Set<LabVowel> {
        Set(allCases.filter { $0.ordinal <= topic.ordinal }.compactMap(\.vowel))
    }
}

/// One example in Minik's lesson: the syllable, and the word with a picture that starts with it.
struct TeachExample: Hashable, Sendable {
    let syllable: String
    let word: LabWord
    let sameSound: Bool
    let onVav: Bool

    init(_ syllable: String, _ word: LabWord, sameSound: Bool = false, onVav: Bool = false) {
        self.syllable = LabNikud.normalize(syllable)
        self.word = word
        self.sameSound = sameSound
        self.onVav = onVav
    }
}

struct LabPair: Hashable, Sendable {
    let syllable: String
    let word: LabWord
}

enum LabContent {
    private static func w(_ pointed: String, _ picture: String) -> LabWord { LabWord(pointed, picture) }

    /// Every word with a picture (Minik's pictures, drawn ones start with magic_lab_).
    static let words: [LabWord] = [
        // מ
        w("מָטוֹס", "plane"), w("מַפְתֵּחַ", "key"), w("מַחַק", "eraser"), w("מַלְכָּה", "queen"), w("מָרָק", "soup"),
        w("מַגֶּבֶת", "towel"), w("מַיִם", "water"), w("מַצְלֵמָה", "camera"), w("מַשָּׂאִית", "truck"), w("מָלוֹן", "hotel"),
        w("מִטָּה", "bed"), w("מִיץ", "juice"), w("מִסְפָּרַיִם", "scissors"), w("מִטְרִיָּה", "magic_lab_umbrella"),
        w("מֶלֶךְ", "king"), w("מַחְשֵׁב", "computer"),
        // Not מְנוֹרָה or מְכוֹנִית: everyone says "me-no-ra", "me-cho-nit", so their shva sounds like a segol.
        w("מְלָפְפוֹן", "cucumber"),
        // ת
        w("תַּפּוּז", "orange"), w("תַּפּוּחַ", "apple"), w("תַּנִּין", "alligator"), w("תַּנּוּר", "oven"),
        w("תַּרְנְגֹלֶת", "chicken"), w("תִּיק", "bag"), w("תִּינוֹק", "baby"), w("תִּירָס", "corn"),
        w("תּוּת", "strawberry"), w("תּוֹף", "drum"),
        // כ
        w("כַּדּוּר", "ball"), w("כָּרִישׁ", "shark"), w("כָּרִיךְ", "sandwich"), w("כִּסֵּא", "chair"),
        w("כִּנּוֹר", "violin"), w("כִּבְשָׂה", "sheep"), w("כִּיּוֹר", "sink"), w("כּוֹכָב", "star"),
        w("כֶּלֶב", "dog"), w("כֶּתֶר", "crown"), w("כְּרוּב", "cabbage"),
        // ס
        w("סַל", "basket"), w("סַבּוֹן", "soap"), w("סַבָּא", "grandpa"), w("סַפָּה", "sofa"), w("סַרְגֵּל", "ruler"),
        w("סִירָה", "boat"), w("סִיר", "magic_lab_pot"), w("סוּס", "horse"), w("סֻכָּרִיָּה", "candy"),
        w("סֵפֶר", "book"), w("סְפִינָה", "ship"),
        // ר
        w("רַכֶּבֶת", "train"), w("רַמְזוֹר", "traffic_light"), w("רַדְיוֹ", "radio"), w("רִמּוֹן", "pomegranate"),
        w("רִבָּה", "jam"), w("רוֹבּוֹט", "robot"), w("רוֹפֵא", "doctor"), w("רֶגֶל", "leg"),
        // א
        w("אַגָּס", "pear"), w("אָרוֹן", "closet"), w("אַרְנָב", "rabbit"), w("אַרְיֵה", "lion"),
        w("אִי", "island"), w("אִישׁ", "man"), w("אִמָּא", "mom"), w("אִשָּׁה", "woman"),
        w("אוֹטוֹבּוּס", "bus"), w("אוֹפַנַּיִם", "bicycle"), w("אֹזֶן", "ear"), w("אֹרֶז", "rice"),
        // ש
        w("שָׁעוֹן", "clock"), w("שׁוּם", "garlic"), w("שׁוּעָל", "fox"), w("שֻׁלְחָן", "table"),
        w("שׁוֹטֵר", "police_officer"), w("שׁוֹקוֹלָד", "chocolate"), w("שֶׁמֶשׁ", "sun"), w("שִׁיר", "sing"),
        w("שָׁטִיחַ", "rug"), w("שׁוֹפֵט", "judge"), w("שַׁבְּלוּל", "pic_snail"),
        // Not שְׁזִיף (the owner, 2026-12-14: parents may take it for a mistake, and the voice said "she-zif").
        // שׂ: the owner's שְׂמִיכָה (his שִׂמְלָה has no picture yet), an actor and a happy face.
        w("שְׂמִיכָה", "blanket"), w("שַׂחְקָן", "actor"), w("שָׂמֵחַ", "pic_happy"),
        // פ
        w("פִּיל", "elephant"), w("פִּיצָה", "pizza"), w("פִּטְרִיָּה", "mushroom"), w("פִּלְפֵּל", "pepper"),
        w("פָּרָה", "cow"), w("פַּסְטָה", "pasta"),
        // ל
        w("לֵב", "heart"), w("לִימוֹן", "lemon"), w("לוּחַ", "board"), w("לִוְיָתָן", "whale"),
        // ד
        w("דָּג", "fish"), w("דֶּגֶל", "flag"), w("דֶּלֶת", "door"), w("דּוֹב", "bear"), w("דּוֹלְפִין", "dolphin"),
        w("דֻּבְדְּבָן", "cherry"), w("דְּלִי", "sand_bucket"),
        // ג
        w("גַּלְגַּל", "wheel"), w("גִּיר", "chalk"), w("גֶּזֶר", "carrot"), w("גְּלִידָה", "ice_cream"), w("גְּבִינָה", "cheese"),
        // צ
        w("צָב", "turtle"), w("צִפּוֹר", "bird"), w("צַלַּחַת", "plate"), w("צְפַרְדֵּעַ", "frog"),
        // ח
        w("חָתוּל", "cat"), w("חָלָב", "milk"), w("חַלּוֹן", "window"), w("חָצִיל", "eggplant"), w("חֵץ", "arrow"),
        // נ
        w("נָחָשׁ", "snake"), w("נָמֵר", "tiger"), w("נָסִיךְ", "prince"), w("נֵר", "magic_lab_candle"),
        // ע
        w("עוּגָה", "cake"), w("עוּגִיָּה", "cookie"), w("עֵז", "goat"), w("עֵט", "pen"), w("עֵץ", "tree"),
        w("עִפָּרוֹן", "pencil"), w("עַיִן", "eye"), w("עַכְבָּר", "mouse"),
        // ק
        w("קוֹף", "monkey"), w("קוֹסֵם", "wizard"), w("קַסְדָּה", "helmet"), w("קִיוִי", "kiwi"),
        w("קֶנְגּוּרוּ", "kangaroo"), w("קֻבִּיָּה", "cube"),
        // ב
        w("בָּנָנָה", "banana"), w("בָּלוֹן", "balloon"), w("בַּיִת", "house"), w("בַּקְבּוּק", "bottle"), w("בַּרְוָז", "duck"),
        // י
        w("יָד", "hand"), w("יֶלֶד", "boy"), w("יַלְדָּה", "girl"), w("יָרֵחַ", "moon"),
        // ז, ט, ו
        w("זֶבְּרָה", "zebra"), w("טוּשׁ", "marker"), w("טִיל", "rocket"), w("טַבַּעַת", "ring"), w("טֶלֶפוֹן", "phone"),
        w("טִירָה", "castle"), w("וִילוֹן", "curtain"),
    ]

    private static let byPointed: [String: LabWord] = {
        var map: [String: LabWord] = [:]
        for word in words where map[word.pointed] == nil { map[word.pointed] = word }
        return map
    }()

    static func word(_ pointed: String) -> LabWord {
        guard let found = byPointed[LabNikud.normalize(pointed)] else { fatalError("No Magic Lab word \(pointed)") }
        return found
    }

    private static func wordList(_ list: [String]) -> [LabWord] { list.map { word($0) } }

    /// Minik's lesson for each vowel: the first mark's examples, then the second mark ("the same sound").
    static let teach: [LabTopic: [TeachExample]] = [
        .vowelA: [
            TeachExample("מָ", word("מָטוֹס")), TeachExample("כָּ", word("כָּרִישׁ")),
            TeachExample("מַ", word("מַפְתֵּחַ"), sameSound: true), TeachExample("תַּ", word("תַּפּוּחַ")),
        ],
        .vowelI: [
            TeachExample("מִ", word("מִטְרִיָּה")), TeachExample("לִ", word("לִימוֹן")), TeachExample("פִּ", word("פִּיל")),
        ],
        .vowelO: [
            TeachExample("אֹ", word("אֹזֶן")),
            TeachExample("דּוֹ", word("דּוֹב"), sameSound: true, onVav: true), TeachExample("כּוֹ", word("כּוֹכָב")),
        ],
        .vowelE: [
            TeachExample("כֶּ", word("כֶּלֶב")), TeachExample("דֶּ", word("דֶּלֶת")),
            TeachExample("סֵ", word("סֵפֶר"), sameSound: true), TeachExample("לֵ", word("לֵב")),
        ],
        .vowelU: [
            TeachExample("סוּ", word("סוּס"), onVav: true), TeachExample("תּוּ", word("תּוּת")),
            TeachExample("שֻׁ", word("שֻׁלְחָן"), sameSound: true),
        ],
    ]

    /// The dagesh lesson: the letter without the dot, then with it, and a word that starts with it.
    static let dageshTeach: [LabPair] = [
        LabPair(syllable: LabNikud.normalize("בָּ"), word: word("בָּנָנָה")),
        LabPair(syllable: LabNikud.normalize("כַּ"), word: word("כַּדּוּר")),
        LabPair(syllable: LabNikud.normalize("פָּ"), word: word("פָּרָה")),
    ]

    /// The shva lesson's words (the plan's examples that have a clear picture).
    static let shvaTeach: [LabWord] = [word("גְּלִידָה"), word("דְּלִי"), word("מַלְכָּה")]

    /// The shin and sin lesson: a dot on the right, a dot on the left (as ס), twice: שָׁ and שָׂ (the same vowel),
    /// then the owner's examples שׁוֹקוֹלָד and שְׂמִיכָה.
    static let shinTeach: [LabPair] = [
        LabPair(syllable: LabNikud.normalize("שָׁ"), word: word("שָׁעוֹן")),
        LabPair(syllable: LabNikud.normalize("שָׂ"), word: word("שָׂמֵחַ")),
        LabPair(syllable: LabNikud.normalize("שׁוֹ"), word: word("שׁוֹקוֹלָד")),
        LabPair(syllable: LabNikud.normalize("שְׂ"), word: word("שְׂמִיכָה")),
    ]

    /// The shin and sin part: every word that starts with שׁ or שׂ.
    static var shinWords: [LabWord] { words.filter { $0.firstDot != nil } }

    /// Topic 7 (potions): letters whose sound does not change with a dagesh, with a word for each vowel.
    static let potionLetters = "מלסרשנחעאצקטז"

    /// Topic 8: the letters whose sound a dagesh changes.
    static let dageshLetters = "בכפ"

    /// Words for the shva topic: a shva the child sees and hears inside the word.
    static let shvaWords: [LabWord] = wordList([
        "גְּלִידָה", "גְּבִינָה", "דְּלִי", "שְׂמִיכָה", "סְפִינָה", "צְפַרְדֵּעַ", "כְּרוּב",
        "מַלְכָּה", "מַפְתֵּחַ", "יַלְדָּה", "אַרְנָב", "עַכְבָּר", "סַרְגֵּל", "קַסְדָּה", "פַּסְטָה", "מַחְשֵׁב",
    ])

    private static let reading1: [String] = [
            "דָּג", "פִּיל", "נֵר", "סוּס", "דּוֹב", "לֵב", "עֵץ", "יָד", "קוֹף", "תּוּת", "חֵץ", "עֵז", "עֵט", "סַל", "צָב",
            "תִּיק", "מִיץ", "גִּיר", "טִיל", "שׁוּם", "אִישׁ", "סִיר", "טוּשׁ", "תּוֹף",
        ]
    private static let reading2: [String] = [
            "חָתוּל", "בָּנָנָה", "לִימוֹן", "תַּפּוּז", "בָּלוֹן", "חַלּוֹן", "שָׁעוֹן", "סִירָה", "עוּגָה", "כַּדּוּר", "מִטָּה",
            "כִּסֵּא", "נָחָשׁ", "נָמֵר", "אָרוֹן", "תִּירָס", "כּוֹכָב", "כֶּלֶב", "סֵפֶר", "מָטוֹס", "שׁוּעָל", "דֶּלֶת",
            "גֶּזֶר", "רֶגֶל", "יֶלֶד", "שֶׁמֶשׁ", "כֶּתֶר", "טִירָה", "חָלָב", "מָרָק", "אַגָּס", "פָּרָה", "צִפּוֹר", "סַבּוֹן",
            "חָצִיל", "רִמּוֹן", "רוֹבּוֹט", "צַלַּחַת", "טַבַּעַת",
        ]
    private static let reading3: [String] = [
            "תִּינוֹק", "שׁוֹקוֹלָד", "אוֹטוֹבּוּס", "עִפָּרוֹן", "טֶלֶפוֹן", "עוּגִיָּה", "סֻכָּרִיָּה", "תַּנּוּר",
            "כִּנּוֹר", "כִּיּוֹר", "מַגֶּבֶת", "רַכֶּבֶת", "אוֹפַנַּיִם", "שׁוֹטֵר", "רוֹפֵא", "קוֹסֵם",
            "תַּפּוּחַ", "כָּרִישׁ", "קֻבִּיָּה", "תַּנִּין", "מַשָּׂאִית",
        ]
    private static let reading5: [String] = [
            "גְּלִידָה", "גְּבִינָה", "שְׂמִיכָה", "מַפְתֵּחַ", "סְפִינָה", "צְפַרְדֵּעַ", "מַלְכָּה", "מַחְשֵׁב",
            "כְּרוּב", "דְּלִי", "מִסְפָּרַיִם", "תַּרְנְגֹלֶת", "סַרְגֵּל", "מַצְלֵמָה", "קַסְדָּה",
            "יַלְדָּה", "אַרְנָב", "אַרְיֵה", "בַּרְוָז", "גַּלְגַּל", "פִּלְפֵּל", "כִּבְשָׂה", "עַכְבָּר", "רַמְזוֹר", "פַּסְטָה",
            "מִטְרִיָּה", "פִּטְרִיָּה", "זֶבְּרָה", "דֻּבְדְּבָן", "שֻׁלְחָן", "בַּקְבּוּק", "מְלָפְפוֹן", "קֶנְגּוּרוּ", "לִוְיָתָן",
        ]

    /// Reading words, levels 1 to 5 (topic 10). Level 4 is the similar spellings: see `similar`.
    static let reading: [Int: [LabWord]] = [
        1: wordList(reading1), 2: wordList(reading2), 3: wordList(reading3), 4: [], 5: wordList(reading5),
    ]

    private static let similarText: [[String]] = [
        ["דָּג", "דֶּגֶל", "דֶּלֶת"], ["כֶּלֶב", "לֵב", "כֶּתֶר"], ["סִיר", "שִׁיר", "סִירָה"],
        ["עֵז", "עֵץ", "עֵט"], ["חַלּוֹן", "בָּלוֹן", "שָׁעוֹן"], ["אִי", "אִישׁ", "אִשָּׁה"],
        ["טִיל", "טִירָה", "תִּיק"], ["נָמֵר", "נָחָשׁ", "נָסִיךְ"], ["תּוּת", "תּוֹף", "תִּיק"],
        ["סַל", "סוּס", "סִיר"], ["כִּסֵּא", "כִּנּוֹר", "כִּיּוֹר"], ["גִּיר", "גֶּזֶר", "גַּלְגַּל"],
        ["רִמּוֹן", "לִימוֹן", "סַבּוֹן"], ["מִטָּה", "מִיץ", "מֶלֶךְ"], ["חָלָב", "כֶּלֶב", "לֵב"],
    ]

    /// Level 4: words that look alike; the other words of a group are the choices.
    static let similar: [[LabWord]] = similarText.map { wordList($0) }

    /// Reading sentences, levels 1 to 5 (topic 11). Scenes are the images magic_lab_scene_<scene>.
    static let sentences: [LabSentence] = [
        LabSentence("מִינִיק אוֹכֵל.", "eat_red", ["drink_water", "kick"], 1),
        LabSentence("מִינִיק שׁוֹתֶה.", "drink_water", ["eat_red", "kick"], 1),
        LabSentence("מִינִיק בּוֹעֵט.", "kick", ["jump", "eat_red"], 1),
        LabSentence("מִינִיק קוֹפֵץ.", "jump", ["kick", "sit"], 1),
        LabSentence("מִינִיק יוֹשֵׁב.", "sit", ["jump", "kick"], 1),
        LabSentence("מִינִיק בּוֹנֶה.", "build", ["sit", "jump"], 1),

        LabSentence("מִינִיק שׁוֹתֶה מַיִם.", "drink_water", ["drink_milk", "eat_red"], 2),
        LabSentence("מִינִיק שׁוֹתֶה חָלָב.", "drink_milk", ["drink_water", "drink_juice"], 2),
        LabSentence("מִינִיק שׁוֹתֶה מִיץ.", "drink_juice", ["drink_water", "drink_milk"], 2),
        LabSentence("מִינִיק אוֹכֵל תַּפּוּחַ.", "eat_red", ["drink_water", "kick"], 2),
        LabSentence("מִינִיק בּוֹעֵט בַּכַּדּוּר.", "kick", ["eat_red", "jump"], 2),
        LabSentence("מִינִיק בּוֹנֶה מִגְדָּל.", "build", ["sit", "kick"], 2),

        LabSentence("לְמִינִיק יֵשׁ כַּדּוּר אָדֹם.", "ball_red", ["ball_blue", "ball_yellow"], 3),
        LabSentence("לְמִינִיק יֵשׁ כַּדּוּר כָּחֹל.", "ball_blue", ["ball_red", "ball_green"], 3),
        LabSentence("לְמִינִיק יֵשׁ כַּדּוּר צָהֹב.", "ball_yellow", ["ball_green", "ball_red"], 3),
        LabSentence("לְמִינִיק יֵשׁ כַּדּוּר יָרֹק.", "ball_green", ["ball_yellow", "ball_blue"], 3),
        LabSentence("לְמִינִיק יֵשׁ בָּלוֹן אָדֹם.", "balloon_red", ["balloon_blue", "balloon_yellow"], 3),
        LabSentence("לְמִינִיק יֵשׁ בָּלוֹן כָּחֹל.", "balloon_blue", ["balloon_red", "balloon_yellow"], 3),
        LabSentence("לְמִינִיק יֵשׁ בָּלוֹן צָהֹב.", "balloon_yellow", ["balloon_blue", "balloon_red"], 3),
        LabSentence("מִינִיק לוֹבֵשׁ חֻלְצָה כְּחֻלָּה.", "shirt_blue", ["shirt_red", "shirt_green"], 3),
        LabSentence("מִינִיק לוֹבֵשׁ חֻלְצָה יְרֻקָּה.", "shirt_green", ["shirt_blue", "shirt_yellow"], 3),
        LabSentence("מִינִיק לוֹבֵשׁ חֻלְצָה צְהֻבָּה.", "shirt_yellow", ["shirt_green", "shirt_red"], 3),

        LabSentence("הַכַּדּוּר מִתַּחַת לַשֻּׁלְחָן.", "table_ball_under", ["table_ball_on", "table_ball_next"], 4),
        LabSentence("הַכַּדּוּר עַל הַשֻּׁלְחָן.", "table_ball_on", ["table_ball_under", "table_ball_next"], 4),
        LabSentence("הַכַּדּוּר לְיַד הַשֻּׁלְחָן.", "table_ball_next", ["table_ball_on", "table_ball_under"], 4),
        LabSentence("מִינִיק יוֹשֵׁב עַל הַכִּסֵּא.", "minik_on_chair", ["minik_beside_chair", "cat_on_chair"], 4),
        LabSentence("מִינִיק יוֹשֵׁב לְיַד הַכִּסֵּא.", "minik_beside_chair", ["minik_on_chair", "cat_beside_chair"], 4),
        LabSentence("הֶחָתוּל עַל הַכִּסֵּא.", "cat_on_chair", ["cat_under_chair", "cat_beside_chair"], 4),
        LabSentence("הֶחָתוּל מִתַּחַת לַכִּסֵּא.", "cat_under_chair", ["cat_on_chair", "cat_beside_chair"], 4),
        LabSentence("הֶחָתוּל לְיַד הַכִּסֵּא.", "cat_beside_chair", ["cat_on_chair", "cat_under_chair"], 4),

        LabSentence("מִינִיק אוֹכֵל תַּפּוּחַ אָדֹם.", "eat_red", ["eat_green", "eat_yellow"], 5),
        LabSentence("מִינִיק אוֹכֵל תַּפּוּחַ יָרֹק.", "eat_green", ["eat_red", "eat_yellow"], 5),
        LabSentence("מִינִיק אוֹכֵל תַּפּוּחַ צָהֹב.", "eat_yellow", ["eat_green", "eat_red"], 5),
        LabSentence("מִינִיק יוֹשֵׁב עַל כִּסֵּא כָּחֹל.", "minik_on_blue_chair", ["minik_on_red_chair", "minik_beside_blue_chair"], 5),
        LabSentence("מִינִיק יוֹשֵׁב עַל כִּסֵּא אָדֹם.", "minik_on_red_chair", ["minik_on_blue_chair", "minik_beside_blue_chair"], 5),
        LabSentence("לְמִינִיק יֵשׁ שְׁנֵי בָּלוֹנִים.", "balloons_2", ["balloons_3", "balloon_red"], 5),
        LabSentence("לְמִינִיק יֵשׁ שְׁלוֹשָׁה בָּלוֹנִים.", "balloons_3", ["balloons_2", "balloon_blue"], 5),
        LabSentence("הַכַּדּוּר הָאָדֹם עַל הַשֻּׁלְחָן.", "table_red_on", ["table_red_under", "table_ball_on"], 5),
        LabSentence("הַכַּדּוּר הָאָדֹם מִתַּחַת לַשֻּׁלְחָן.", "table_red_under", ["table_red_on", "table_ball_under"], 5),
        LabSentence("הַכַּדּוּר הַכָּחֹל עַל הַשֻּׁלְחָן.", "table_ball_on", ["table_red_on", "table_ball_under"], 5),
    ]

    static func scenePicture(_ scene: String) -> String { "magic_lab_scene_\(scene)" }

    /// The words whose first syllable the child can be asked about: a vowel on the first letter (or its ו).
    static let syllableWords: [LabWord] = words.filter { $0.first != nil }

    /// Words starting with the same letter (and the same shin or sin dot) as `w`, other than `w`.
    static func sameLetter(_ w: LabWord) -> [LabWord] {
        guard let f = w.first else { return [] }
        return syllableWords.filter { o in
            guard o != w, let of = o.first else { return false }
            return of.letter == f.letter && of.dot == f.dot
        }
    }

    /// Words the child can be asked "which starts with `w`'s first sound": two other words with the same first
    /// letter and a different vowel (the plan's rule).
    static func distractors(for w: LabWord) -> [LabWord] {
        guard let f = w.first else { return [] }
        return sameLetter(w).filter { $0.first?.vowel != f.vowel }
    }
}
