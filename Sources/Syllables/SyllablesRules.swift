import Foundation

/// Clap the Syllables ("מחלקים מילים להברות"), a Minik Plus game copied from the website course he26: a picture,
/// its word said, and the child answers how many claps (syllables) it has. Level 1: Minik claps each part with the
/// child (each part is said and lights up), then the child answers 1, 2 or 3. Level 2: only the word is said; the
/// parts are clapped after the answer. Level 3: words of up to 4 parts. After level 3, a mix of 1 to 4 parts.
/// Android syllables/SyllableRules.kt (2f22350, with the owner's word decisions of 4c7c1b2 and b3349dc).
enum SyllablesLanguage: CaseIterable, Hashable, Sendable {
    case hebrew
    case english

    /// Android: Hebrew when the child learns Hebrew (never in English Only, which passes English).
    init(learnedLanguage: LanguageIdentifier) {
        self = learnedLanguage == .hebrew ? .hebrew : .english
    }

    var learnedLanguage: LanguageIdentifier {
        self == .hebrew ? .hebrew : .english
    }

    /// "he" / "en": the progress keys and the item ids.
    var code: String {
        self == .hebrew ? "he" : "en"
    }
}

/// A word: `picture` is the picture's asset (Android's drawable name), `parts` the syllables as written (joined they
/// make the word; Hebrew with vowel marks, like the website course), `say` how Android's phone voice says each part on
/// its own and `sayWord` how it says the whole word (the owner's decisions for Google's voice).
///
/// iOS says Hebrew with the recorded clips (Hila): `spokenWord` is the word as the vocabulary writes it (its approved
/// clip, the same the other games say), and `partClipKeys` the clip of each part ("syllables part ke", recorded by
/// tools/hebrew-speech; a one-part word's part is the word's own clip). When a clip is missing the device's voice
/// says `say` instead. English has no clips: the device's voice says `sayWord` and `say`, as on Android.
struct SyllablesWord: Hashable, Sendable {
    let picture: String
    let parts: [String]
    let say: [String]
    let sayWord: String
    let language: SyllablesLanguage
    let spokenWord: String
    let partClipKeys: [String]?

    var count: Int { parts.count }
    /// The word as shown: the parts joined.
    var text: String { parts.joined() }

    /// The clip key of a Hebrew part sound ("ke" -> "syllables part ke").
    static func partClipKey(_ sound: String) -> String {
        "syllables part \(sound)"
    }
}

enum SyllablesWords {
    /// "picture|part-part-part", "picture|part-part|say,say" (only the parts the voice needs written differently), and
    /// "picture|part-part|say,say|word" or "picture|part-part||word" when the whole word is said differently too
    /// (Android SyllableWords.parse).
    static func parse(_ line: String, language: SyllablesLanguage) -> SyllablesWord {
        let fields = line.components(separatedBy: "|")
        let parts = fields[1].components(separatedBy: "-")
        let say = fields.count > 2 && !fields[2].isEmpty ? fields[2].components(separatedBy: ",") : parts
        let sayWord = fields.count > 3 ? fields[3] : parts.joined()
        precondition(!parts.isEmpty && say.count == parts.count, "\(fields[0]): \(parts.count) parts, \(say.count) spoken")
        let picture = fields[0]
        switch language {
        case .english:
            return SyllablesWord(
                picture: picture, parts: parts, say: say, sayWord: sayWord, language: .english,
                spokenWord: sayWord, partClipKeys: nil
            )
        case .hebrew:
            let speech = hebrewSpeech[picture]
            let spokenWord = speech?.word ?? sayWord
            let keys: [String]?
            if parts.count == 1 {
                keys = [spokenWord]
            } else if let sounds = speech?.sounds, sounds.count == parts.count {
                keys = sounds.map(SyllablesWord.partClipKey)
            } else {
                keys = nil
            }
            return SyllablesWord(
                picture: picture, parts: parts, say: say, sayWord: sayWord, language: .hebrew,
                spokenWord: spokenWord, partClipKeys: keys
            )
        }
    }

    static func forLanguage(_ language: SyllablesLanguage) -> [SyllablesWord] {
        language == .hebrew ? hebrew : english
    }

    /// Hebrew: the website course's 8 words, and more from the app's pictures, split as taught in kindergarten and
    /// first grade (כַּ-דּוּר, עִ-פָּ-רוֹן). Words whose parts are unclear in speech are left out: a שווא נע at the
    /// start (סְפִינָה, מְכוֹנִית), a פתח גנובה (תַּפּוּחַ, אֲבַטִּיחַ). Android's `say` spellings are for Google's
    /// voice (an open part gets a silent ה or י, a closed part loses its shva, "vet" and "wi" in Latin: the owner's
    /// pages of 2026-12-12 and 13); on iOS they are only the fallback of a missing clip.
    static let hebrew: [SyllablesWord] = [
        // 1 part
        "fish|דָּג", "horse|סוּס", "bear|דֹּב|דּוֹב", "elephant|פִּיל", "strawberry|תּוּת", "tree|עֵץ", "monkey|קוֹף",
        "hand|יָד", "turtle|צָב", "drum|תֹּף|תּוֹף", "rocket|טִיל",
        // 2 parts
        "dog|כֶּ-לֶב|כֶּה,לֶב", "cat|חָ-תוּל|חָה,תוּל", "ball|כַּ-דּוּר|כָּה,דּוּר", "balloon|בַּ-לּוֹן|בָּה,לוֹן",
        "carrot|גֶּ-זֶר|גֶּה,זֶר", "lemon|לִי-מוֹן", "rabbit|אַר-נָב", "zebra|זֶבְּ-רָה", "tiger|נָ-מֵר|נָה,מֵר",
        "mango|מַנְ-גּוֹ|מַן,גּוֹ", "kiwi|קִי-וִי|קִי,wi|kiwi", "robot|רוֹ-בּוֹט", "pizza|פִּי-צָה",
        "clock|שָׁ-עוֹן|שָׁה,עוֹן", "book|סֵ-פֶר|סֶה,פֶר", "table|שֻׁלְ-חָן|שׁוּל,חָן", "chair|כִּ-סֵּא|כִּי,סֵא",
        "boat|סִי-רָה", "mouse|עַכְ-בָּר|עַךְ,בָּר", "lion|אַרְ-יֵה", "snake|נָ-חָשׁ|נָה,חָשׁ", "cow|פָּ-רָה|פָּא,רָה",
        "duck|בַּרְ-וָז|בַּרְ,ווָז", "star|כּוֹ-כָב|כּוֹ,חָב", "sun|שֶׁ-מֶשׁ|שֶׁה,מֶשׁ", "cake|עוּ-גָה", "fox|שׁוּ-עָל",
        "window|חַ-לּוֹן|חָה,לוֹן", "door|דֶּ-לֶת|דֶּה,לֶת", "bed|מִ-טָּה|מִי,טָה", "house|בַּ-יִת|בָּה,יִת",
        "castle|טִי-רָה||טִירָא", "bottle|בַּקְ-בּוּק|בַּק,בּוּק", "alligator|תַּ-נִּין|תָּה,נִין",
        "orange|תַּ-פּוּז|תָּה,פּוּז", "computer|מַחְ-שֵׁב|מַח,שֵׁב", "pig|חֲ-זִיר|חָה,זִיר", "sheep|כִּבְ-שָׂה|כִּב,שָׂה",
        "violin|כִּ-נּוֹר|כִּי,נוֹר", "dolphin|דּוֹלְ-פִין|דּוֹל,פִין", "pear|אַ-גָּס|אָה,גָּס",
        // 3 parts
        "banana|בָּ-נָ-נָה|בָּה,נָה,נָה", "chocolate|שׁוֹ-קוֹ-לָד", "pencil|עִ-פָּ-רוֹן|אִי,פָּה,רוֹן",
        "kangaroo|קֶנְ-גּוּ-רוּ", "pineapple|אֲ-נָ-נָס|אָה,נָה,נָס", "papaya|פַּ-פָּא-יָה|פָּא,פָּא,יָה",
        "train|רַ-כֶּ-בֶת|רָה,כֶּה,vet", "bus|אוֹ-טוֹ-בּוּס", "cookie|עוּ-גִ-יָּה|עוּ,גִי,יָה",
        // 4 parts
        "avocado|אָ-בוֹ-קָ-דוֹ|אָה,ווֹ,קָה,דוֹ", "television|טֶ-לֶ-וִיזְ-יָה|טֶה,לֶה,וִיז,יָה",
        "bicycle|אוֹ-פַ-נַּ-יִם|אוֹ,פָה,נָה,יִים", "tomato|עַגְ-בָ-נִ-יָּה|עַג,וָה,נִי,יָה"
    ].map { SyllablesWords.parse($0, language: .hebrew) }

    /// English: split the way children clap them (ba-na-na); the voice says each part as it sounds in the word. A part
    /// the voice reads as letters or a short word is respelled ("ap" -> "app", "mun" -> "munn"); each part sounds like
    /// what is written (the owner's second page): papaya "pah, pah, yah", avocado a-vo-ca-do, television "vee, shun".
    static let english: [SyllablesWord] = [
        // 1 part
        "dog|dog", "cat|cat", "fish|fish", "ball|ball", "horse|horse", "bear|bear", "tree|tree", "hand|hand",
        "duck|duck", "star|star", "sun|sun", "car|car", "bus|bus", "cake|cake", "fox|fox", "cow|cow", "pig|pig",
        "sheep|sheep", "pear|pear", "clock|clock", "book|book", "chair|chair", "boat|boat", "mouse|mouse",
        "train|train", "drum|drum", "door|door", "bed|bed", "house|house", "frog|frog",
        // 2 parts
        "monkey|mon-key|munn,key", "apple|ap-ple|app,pull", "lemon|lem-on|lem,un", "carrot|car-rot|care,rut",
        "rabbit|rab-bit", "pencil|pen-cil|pen,sill", "zebra|ze-bra|zee,bruh", "tiger|ti-ger|tie,gur",
        "rocket|rock-et|rock,it", "mango|man-go", "kiwi|ki-wi|key,wee", "robot|ro-bot|row,bot",
        "pizza|piz-za|peet,sah", "turtle|tur-tle|tur,tull", "balloon|bal-loon|buh,loon", "table|ta-ble|tay,bull",
        "cookie|cook-ie|cook,key", "bottle|bot-tle|bot,tull", "window|win-dow|win,doe", "castle|cas-tle|cass,sull",
        "dolphin|dol-phin|doll,fin", "cherry|cher-ry|chair,ree",
        // 3 parts
        "banana|ba-na-na|buh,nah,nuh", "elephant|el-e-phant|el,uh,funt", "strawberry|straw-ber-ry|straw,bear,ree",
        "tomato|to-ma-to|tuh,may,toe", "potato|po-ta-to|puh,tay,toe", "kangaroo|kan-ga-roo|can,guh,roo",
        "pineapple|pine-ap-ple|pine,app,pull", "computer|com-pu-ter|come,pew,ter", "bicycle|bi-cy-cle|bye,sick,kull",
        "papaya|pa-pa-ya|pah,pah,yah", "violin|vi-o-lin|vye,oh,lin", "lollipop|lol-li-pop|loll,lee,pop",
        // 4 parts
        "avocado|a-vo-ca-do|ah,voe,kah,doe", "watermelon|wa-ter-mel-on|wah,ter,mel,un",
        "television|tel-e-vi-sion|tell,eh,vee,shun", "alligator|al-li-ga-tor|al,lih,gay,ter"
    ].map { SyllablesWords.parse($0, language: .english) }

    struct HebrewSpeech: Hashable, Sendable {
        /// The vocabulary's word: its approved clip says the whole word.
        let word: String
        /// The sound of each part (a clip "syllables part <sound>"); empty for a one-part word.
        let sounds: [String]
    }

    /// How iOS says each Hebrew word: the vocabulary's word (Resources/Vocabulary, its Hila clip) and one recorded
    /// sound per part. Parts that sound the same share a clip (the ba of בַּ-לּוֹן and of בָּ-נָ-נָה). The kiwi's second
    /// part is "vi", as Hila says קיווי (Android's Latin "wi" matched Google's English "kiwi").
    static let hebrewSpeech: [String: HebrewSpeech] = [
        "fish": HebrewSpeech(word: "דג", sounds: []),
        "horse": HebrewSpeech(word: "סוס", sounds: []),
        "bear": HebrewSpeech(word: "דוב", sounds: []),
        "elephant": HebrewSpeech(word: "פיל", sounds: []),
        "strawberry": HebrewSpeech(word: "תות", sounds: []),
        "tree": HebrewSpeech(word: "עץ", sounds: []),
        "monkey": HebrewSpeech(word: "קוף", sounds: []),
        "hand": HebrewSpeech(word: "יד", sounds: []),
        "turtle": HebrewSpeech(word: "צב", sounds: []),
        "drum": HebrewSpeech(word: "תוף", sounds: []),
        "rocket": HebrewSpeech(word: "טיל", sounds: []),
        "dog": HebrewSpeech(word: "כלב", sounds: ["ke", "lev"]),
        "cat": HebrewSpeech(word: "חתול", sounds: ["cha", "tul"]),
        "ball": HebrewSpeech(word: "כדור", sounds: ["ka", "dur"]),
        "balloon": HebrewSpeech(word: "בלון", sounds: ["ba", "lon"]),
        "carrot": HebrewSpeech(word: "גזר", sounds: ["ge", "zer"]),
        "lemon": HebrewSpeech(word: "לימון", sounds: ["li", "mon"]),
        "rabbit": HebrewSpeech(word: "ארנב", sounds: ["ar", "nav"]),
        "zebra": HebrewSpeech(word: "זברה", sounds: ["zeb", "ra"]),
        "tiger": HebrewSpeech(word: "נמר", sounds: ["na", "mer"]),
        "mango": HebrewSpeech(word: "מנגו", sounds: ["man", "go"]),
        "kiwi": HebrewSpeech(word: "קיווי", sounds: ["ki", "vi"]),
        "robot": HebrewSpeech(word: "רובוט", sounds: ["ro", "bot"]),
        "pizza": HebrewSpeech(word: "פיצה", sounds: ["pi", "tsa"]),
        "clock": HebrewSpeech(word: "שעון", sounds: ["sha", "on"]),
        "book": HebrewSpeech(word: "ספר", sounds: ["se", "fer"]),
        "table": HebrewSpeech(word: "שולחן", sounds: ["shul", "chan"]),
        "chair": HebrewSpeech(word: "כיסא", sounds: ["ki", "se"]),
        "boat": HebrewSpeech(word: "סירה", sounds: ["si", "ra"]),
        "mouse": HebrewSpeech(word: "עכבר", sounds: ["ach", "bar"]),
        "lion": HebrewSpeech(word: "אריה", sounds: ["ar", "ye"]),
        "snake": HebrewSpeech(word: "נחש", sounds: ["na", "chash"]),
        "cow": HebrewSpeech(word: "פרה", sounds: ["pa", "ra"]),
        "duck": HebrewSpeech(word: "ברווז", sounds: ["bar", "vaz"]),
        "star": HebrewSpeech(word: "כוכב", sounds: ["ko", "chav"]),
        "sun": HebrewSpeech(word: "שמש", sounds: ["she", "mesh"]),
        "cake": HebrewSpeech(word: "עוגה", sounds: ["u", "ga"]),
        "fox": HebrewSpeech(word: "שועל", sounds: ["shu", "al"]),
        "window": HebrewSpeech(word: "חלון", sounds: ["cha", "lon"]),
        "door": HebrewSpeech(word: "דלת", sounds: ["de", "let"]),
        "bed": HebrewSpeech(word: "מיטה", sounds: ["mi", "ta"]),
        "house": HebrewSpeech(word: "בית", sounds: ["ba", "yit"]),
        "castle": HebrewSpeech(word: "טירה", sounds: ["ti", "ra"]),
        "bottle": HebrewSpeech(word: "בקבוק", sounds: ["bak", "buk"]),
        "alligator": HebrewSpeech(word: "תנין", sounds: ["ta", "nin"]),
        "orange": HebrewSpeech(word: "תפוז", sounds: ["ta", "puz"]),
        "computer": HebrewSpeech(word: "מחשב", sounds: ["mach", "shev"]),
        "pig": HebrewSpeech(word: "חזיר", sounds: ["cha", "zir"]),
        "sheep": HebrewSpeech(word: "כבשה", sounds: ["kiv", "sa"]),
        "violin": HebrewSpeech(word: "כינור", sounds: ["ki", "nor"]),
        "dolphin": HebrewSpeech(word: "דולפין", sounds: ["dol", "fin"]),
        "pear": HebrewSpeech(word: "אגס", sounds: ["a", "gas"]),
        "banana": HebrewSpeech(word: "בננה", sounds: ["ba", "na", "na"]),
        "chocolate": HebrewSpeech(word: "שוקולד", sounds: ["sho", "ko", "lad"]),
        "pencil": HebrewSpeech(word: "עיפרון", sounds: ["i", "pa", "ron"]),
        "kangaroo": HebrewSpeech(word: "קנגורו", sounds: ["ken", "gu", "ru"]),
        "pineapple": HebrewSpeech(word: "אננס", sounds: ["a", "na", "nas"]),
        "papaya": HebrewSpeech(word: "פפאיה", sounds: ["pa", "pa", "ya"]),
        "train": HebrewSpeech(word: "רכבת", sounds: ["ra", "ke", "vet"]),
        "bus": HebrewSpeech(word: "אוטובוס", sounds: ["o", "to", "bus"]),
        "cookie": HebrewSpeech(word: "עוגייה", sounds: ["u", "gi", "ya"]),
        "avocado": HebrewSpeech(word: "אבוקדו", sounds: ["a", "vo", "ka", "do"]),
        "television": HebrewSpeech(word: "טלוויזיה", sounds: ["te", "le", "viz", "ya"]),
        "bicycle": HebrewSpeech(word: "אופניים", sounds: ["o", "fa", "na", "yim"]),
        "tomato": HebrewSpeech(word: "עגבנייה", sounds: ["ag", "va", "ni", "ya"])
    ]

    /// Every recorded part sound, each once.
    static var hebrewPartSounds: [String] {
        var seen = Set<String>()
        var sounds: [String] = []
        for word in hebrew {
            for sound in hebrewSpeech[word.picture]?.sounds ?? [] {
                if seen.insert(sound).inserted {
                    sounds.append(sound)
                }
            }
        }
        return sounds
    }
}

/// Where the child is: `level` 1-3, `stars` right answers at it, and `finished` once level 3 is done (then the mix).
/// Android SyllableProgress.
struct SyllablesProgress: Hashable, Sendable {
    enum Change: Hashable, Sendable {
        case none
        case levelUp
        case finished
        case fullPill
    }

    struct Result: Hashable, Sendable {
        let progress: SyllablesProgress
        let change: Change
        let earnedStar: Bool
    }

    let level: Int
    let stars: Int
    let finished: Bool

    init(level: Int = 1, stars: Int = 0, finished: Bool = false) {
        self.level = level
        self.stars = stars
        self.finished = finished
    }

    /// Claps are said with the child (each part lit and said) only at level 1.
    var guided: Bool { !finished && level == 1 }

    /// The answers shown: 1, 2, 3 (levels 1 and 2) or 1 to 4 (level 3 and the mix).
    var maxCount: Int { finished || level >= 3 ? 4 : 3 }

    /// A word answered: a star only for the right answer at the first try (a later right answer just goes on).
    func afterWord(firstTry: Bool) -> Result {
        guard firstTry else { return Result(progress: self, change: .none, earnedStar: false) }
        let full = stars + 1 >= SyllablesRules.rightPerLevel
        if !full {
            return Result(progress: SyllablesProgress(level: level, stars: stars + 1, finished: finished), change: .none, earnedStar: true)
        }
        if finished {
            return Result(progress: SyllablesProgress(level: level, stars: 0, finished: true), change: .fullPill, earnedStar: true)
        }
        if level < SyllablesRules.levels {
            return Result(progress: SyllablesProgress(level: level + 1, stars: 0, finished: false), change: .levelUp, earnedStar: true)
        }
        return Result(progress: SyllablesProgress(level: level, stars: 0, finished: true), change: .finished, earnedStar: true)
    }

    /// Saved as "level,stars,finished".
    var serialized: String {
        "\(level),\(stars),\(finished ? 1 : 0)"
    }

    /// Android parse: a missing or unreadable level gives a new start; the stars and level are kept in range.
    static func parse(_ value: String?) -> SyllablesProgress {
        guard let value else { return SyllablesProgress() }
        let parts = value.components(separatedBy: ",").map { Int($0.trimmingCharacters(in: .whitespaces)) }
        guard let first = parts.first, let rawLevel = first else { return SyllablesProgress() }
        let level = min(max(rawLevel, 1), SyllablesRules.levels)
        let rawStars = parts.count > 1 ? (parts[1] ?? 0) : 0
        let stars = min(max(rawStars, 0), SyllablesRules.rightPerLevel - 1)
        let finished = (parts.count > 2 ? (parts[2] ?? 0) : 0) == 1
        return SyllablesProgress(level: level, stars: stars, finished: finished)
    }
}

enum SyllablesRules {
    static let levels = 3
    static let rightPerLevel = 6
    /// Words not shown again for a while.
    static let recentWords = 10

    /// The next word's number of parts: the counts 1...maxCount come in shuffled rounds, so they are balanced, and a
    /// round never starts with the count that ended the one before (no count three times in a row). `bag` holds what
    /// is left of the round; returns the count and the bag after it.
    static func nextCount<G: RandomNumberGenerator>(
        bag: [Int],
        last: Int?,
        maxCount: Int,
        using generator: inout G
    ) -> (count: Int, bag: [Int]) {
        let current = bag.filter { (1 ... maxCount).contains($0) }
        var round = current
        if round.isEmpty {
            var fresh = Array(1 ... maxCount).shuffled(using: &generator)
            if fresh.count > 1, fresh.first == last {
                fresh = Array(fresh.dropFirst()) + [fresh[0]]
            }
            round = fresh
        }
        return (round[0], Array(round.dropFirst()))
    }

    /// A word with `count` parts that was not among the `recent` ones (if all were, the one seen longest ago).
    static func pickWord<G: RandomNumberGenerator>(
        words: [SyllablesWord],
        count: Int,
        recent: [String],
        using generator: inout G
    ) -> SyllablesWord {
        let matching = words.filter { $0.count == count }
        let withCount = matching.isEmpty ? words : matching
        let fresh = withCount.filter { !recent.contains($0.picture) }
        if let word = fresh.randomElement(using: &generator) {
            return word
        }
        // Every one was seen lately: the one seen longest ago (the first of `recent`).
        return withCount.min { lhs, rhs in
            (recent.firstIndex(of: lhs.picture) ?? Int.max) < (recent.firstIndex(of: rhs.picture) ?? Int.max)
        } ?? withCount[0]
    }

    /// The recent words, newest last.
    static func rememberRecent(_ recent: [String], word: SyllablesWord) -> [String] {
        Array((recent.filter { $0 != word.picture } + [word.picture]).suffix(recentWords))
    }
}

/// Clap the Syllables runs its speech and claps as a chain of delayed steps (the word, a pause, each part). Every new
/// run (a hint, a right answer, the speaker) starts a new chain; a step made by an older chain does nothing. Android
/// SpeechChain (90e94c1): a right answer during the hint's pause no longer lets the hint's claps start too, which said
/// every part twice ("שו שו, קו קו, לד לד").
final class SyllablesSpeechChain {
    /// The current chain's number.
    private(set) var current = 0

    /// Starts a new chain: every step of the older ones is cancelled. Returns its number.
    @discardableResult
    func next() -> Int {
        current += 1
        return current
    }

    func isCurrent(_ id: Int) -> Bool {
        id == current
    }

    /// `step`, to run later: it runs only if no newer chain started since it was made.
    func guarded(_ step: @escaping () -> Void) -> () -> Void {
        let id = current
        return { [weak self] in
            guard let self, self.current == id else { return }
            step()
        }
    }
}
