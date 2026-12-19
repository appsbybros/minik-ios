import Foundation

// Letter Bridge ("גשר האותיות של מיניק"), a Minik Plus game: the child drags each picture's last letter
// onto the bridge under it. Android letterbridge/LetterBridgeRules.kt (commit 6052005). Everything here is
// plain Swift (no UI), so the round rules are unit tested (Tests/ProductConfigurationTests/LetterBridge*Tests.swift).

/// The language of the bridge's words: Hebrew when the child learns Hebrew, English otherwise (Android:
/// `!englishOnly && learnedLanguage == "he"`).
enum LetterBridgeLanguage: CaseIterable, Hashable, Sendable {
    case hebrew
    case english

    init(learnedLanguage: LanguageIdentifier) {
        self = learnedLanguage == .hebrew ? .hebrew : .english
    }

    var learnedLanguage: LanguageIdentifier {
        self == .hebrew ? .hebrew : .english
    }
}

/// A picture word. `text` is the word in the learning language as the vocabulary has it; `picture` is its
/// image (Android's drawable name, the iOS catalogue's asset key).
struct LetterBridgeWord: Hashable, Sendable {
    let text: String
    let picture: String
    let language: LetterBridgeLanguage
    /// The letter the child drags: the last letter, Hebrew final forms kept (בלון -> ן), English in lower case.
    let lastLetter: String
    /// Hebrew: a final form (ם ן ף ץ ך). English: an r ending or a vowel ending. These fill levels 4 and 5.
    let isFocus: Bool
    /// The last letter is a vowel (קיווי, monkey, window): only from level 4.
    let isVowelEnding: Bool

    init(text: String, picture: String, language: LetterBridgeLanguage) {
        self.text = text
        self.picture = picture
        self.language = language
        let last = LetterBridgeRules.lastLetter(text, language: language)
        lastLetter = last
        isFocus = LetterBridgeRules.isFocusLetter(last, language: language)
        isVowelEnding = LetterBridgeRules.isVowelLetter(last, language: language)
    }
}

/// The pictures of the game: only words with a clear picture and a clearly heard last sound (Android
/// BridgeWords; LetterBridgeWordsTests checks each one against the iOS catalogue and its pictures).
enum LetterBridgeWords {
    // Left out on purpose: pictures with a second common name that ends in another letter
    // (מטוס/אווירון, תרנגולת/תרנגול, טיל/חללית, ארנב/ארנבון/שפן), and Taxi, whose picture shows the word.
    private static let hebrewPairs: [(String, String)] = [
        // ב
        ("כלב", "dog"), ("דוב", "bear"), ("לב", "heart"), ("צב", "turtle"), ("כוכב", "star"),
        // ג ד ט
        ("דג", "fish"),
        ("יד", "hand"), ("ילד", "boy"), ("שוקולד", "chocolate"),
        ("עט", "pen"), ("רובוט", "robot"),
        // ל
        ("פיל", "elephant"), ("חתול", "cat"), ("דגל", "flag"), ("גלגל", "wheel"), ("סרגל", "ruler"), ("מנעול", "lock"),
        // ס ק ר
        ("סוס", "horse"), ("אננס", "pineapple"), ("תירס", "corn"), ("אוטובוס", "bus"),
        ("אגס", "pear"),
        ("תיק", "bag"), ("בקבוק", "bottle"), ("מרק", "soup"), ("תינוק", "baby"),
        ("גזר", "carrot"), ("נמר", "tiger"), ("ספר", "book"), ("כתר", "crown"), ("ציפור", "bird"),
        ("חזיר", "pig"), ("עכבר", "mouse"), ("כינור", "violin"), ("רמזור", "traffic_light"),
        // ש ת
        ("שמש", "sun"), ("נחש", "snake"), ("כריש", "shark"), ("משולש", "triangle"),
        ("רכבת", "train"), ("צלחת", "plate"), ("דלת", "door"), ("תות", "strawberry"), ("בית", "house"),
        ("משאית", "truck"), ("טבעת", "ring"), ("דלעת", "pumpkin"),
        // ז ח
        ("תפוז", "orange"), ("ברווז", "duck"), ("עז", "goat"),
        ("תפוח", "apple"), ("ירח", "moon"), ("מפתח", "key"),
        // Final forms (levels 3-5): ם ן ף ץ ך
        ("שום", "garlic"), ("ענבים", "grapes"), ("מספריים", "scissors"), ("אופניים", "bicycle"), ("יהלום", "diamond"),
        ("בלון", "balloon"), ("לימון", "lemon"), ("שעון", "clock"), ("חלון", "window"), ("שולחן", "table"),
        ("דולפין", "dolphin"), ("עיפרון", "pencil"), ("טלפון", "phone"), ("עין", "eye"), ("אוזן", "ear"),
        ("תנין", "alligator"), ("דרקון", "dragon"), ("מלפפון", "cucumber"),
        ("תוף", "drum"), ("קוף", "monkey"),
        ("עץ", "tree"), ("מיץ", "juice"), ("חץ", "arrow"),
        ("מלך", "king"),
        // A vowel ending (levels 4-5), as the owner's list puts דובי and דלי
        ("קיווי", "kiwi")
    ]

    private static let englishTexts: [String] = [
        // Clear consonant endings (all levels)
        "Dog", "Pig", "Flag", "Frog",
        "Cat", "Goat", "Robot", "Rocket", "Carrot", "Helmet", "Basket",
        "Sun", "Pen", "Lemon", "Queen", "Balloon", "Lion", "Train", "Moon", "Dragon", "Dolphin", "Violin", "Chicken",
        "Sheep", "Lollipop",
        "Drum", "Mushroom",
        "Pencil", "Wheel", "Towel",
        "Bed", "Book", "Bus",
        // Harder endings (levels 3-5): r, then vowel endings (levels 4-5)
        "Car", "Star", "Door", "Tiger", "Bear", "Chair",
        "Monkey", "Key", "Baby", "Window", "Arrow", "Cow", "Kiwi", "Mango", "Zebra", "Pizza"
    ]

    /// Android's whole list for the language.
    static func all(for language: LetterBridgeLanguage) -> [LetterBridgeWord] {
        switch language {
        case .hebrew:
            return hebrewPairs.map { LetterBridgeWord(text: $0.0, picture: $0.1, language: .hebrew) }
        case .english:
            return englishTexts.map {
                LetterBridgeWord(text: $0, picture: LetterBridgeRules.pictureName($0), language: .english)
            }
        }
    }

    /// The words the game plays: Android's whole list, as every word has its picture in the iOS catalogue
    /// (LetterBridgeWordsTests). A word whose picture went missing from the catalogue would be left out
    /// rather than shown without a picture.
    static func playable(
        for language: LetterBridgeLanguage,
        hasPicture: (String) -> Bool = LetterBridgeWords.hasIOSPicture
    ) -> [LetterBridgeWord] {
        all(for: language).filter { hasPicture($0.picture) }
    }

    /// The vocabulary pictures this build has (the catalogue's iOS-ready images).
    static func hasIOSPicture(_ picture: String) -> Bool {
        guard !picture.isEmpty else { return false }
        return LanguageWordCatalog.currentIOSReadyImageAssets.contains(AssetReference(rawValue: picture))
    }
}

/// What a level asks for. Levels 1-5 follow the owner's spec (section 8).
struct LetterBridgeLevel: Hashable, Sendable {
    let level: Int
    let pictures: Int
    let distractors: Int
    /// Words ending in a focus letter (Hebrew final forms; English r and vowel endings).
    let minFocus: Int
    let maxFocus: Int
    let maxVowelEndings: Int

    var bricks: Int { pictures + distractors }
}

enum LetterBridgeRules {
    static let minLevel = 1
    static let maxLevel = 5

    /// Good bridges (at most `goodMaxWrong` wrong drops) at a level that move the child up: the 3 stars of the pill.
    static let starsToLevelUp = 3
    static let goodMaxWrong = 1

    /// Hard bridges in a row (at least as many wrong drops as pictures) that move the child one level down.
    static let hardBridgesToLevelDown = 2

    /// After this many wrong drops on one picture its word is said slowly.
    static let wrongTriesBeforeSlowWord = 2

    /// How many recent pictures a new bridge avoids when it can.
    static let recentWords = 12

    private static let hebrewFinalForms: Set<String> = ["ם", "ן", "ף", "ץ", "ך"]
    private static let hebrewVowelLetters: Set<String> = ["י", "ו", "ה", "א"]
    private static let englishVowelLetters: Set<String> = ["a", "e", "i", "o", "u", "y", "w"]

    /// Letters that sound the same at the end of a word: never two of them in one bridge (answers or distractors).
    private static let hebrewSoundGroups: [[String]] = [["ט", "ת"], ["ח", "ך", "כ"], ["ב", "ו"], ["א", "ע", "ה"]]
    private static let englishSoundGroups: [[String]] = [["c", "k", "q"], ["s", "z"], ["i", "y"], ["o", "w"]]

    static func level(_ level: Int) -> LetterBridgeLevel {
        switch min(max(level, minLevel), maxLevel) {
        case 1:
            return LetterBridgeLevel(level: 1, pictures: 2, distractors: 0, minFocus: 0, maxFocus: 0, maxVowelEndings: 0)
        case 2:
            return LetterBridgeLevel(level: 2, pictures: 3, distractors: 0, minFocus: 0, maxFocus: 0, maxVowelEndings: 0)
        case 3:
            return LetterBridgeLevel(level: 3, pictures: 4, distractors: 0, minFocus: 0, maxFocus: 1, maxVowelEndings: 0)
        case 4:
            return LetterBridgeLevel(level: 4, pictures: 4, distractors: 0, minFocus: 2, maxFocus: 3, maxVowelEndings: 2)
        default:
            return LetterBridgeLevel(level: 5, pictures: 4, distractors: 2, minFocus: 2, maxFocus: 3, maxVowelEndings: 2)
        }
    }

    static func lastLetter(_ word: String, language: LetterBridgeLanguage) -> String {
        let letters = word.trimmingCharacters(in: .whitespacesAndNewlines).filter(\.isLetter)
        guard let last = letters.last else {
            preconditionFailure("No letters in \"\(word)\"")
        }
        return language == .english ? String(last).lowercased() : String(last)
    }

    static func isFocusLetter(_ letter: String, language: LetterBridgeLanguage) -> Bool {
        switch language {
        case .hebrew:
            return hebrewFinalForms.contains(letter)
        case .english:
            return letter == "r" || isVowelLetter(letter, language: language)
        }
    }

    static func isVowelLetter(_ letter: String, language: LetterBridgeLanguage) -> Bool {
        switch language {
        case .hebrew:
            return hebrewVowelLetters.contains(letter)
        case .english:
            return englishVowelLetters.contains(letter)
        }
    }

    /// The sound a last letter makes; letters that sound alike share it.
    static func soundGroup(_ letter: String, language: LetterBridgeLanguage) -> String {
        let groups = language == .hebrew ? hebrewSoundGroups : englishSoundGroups
        return groups.first { $0.contains(letter) }?.first ?? letter
    }

    /// The picture name of an English word, as Android's WordItemLoader names pictures.
    static func pictureName(_ english: String) -> String {
        var name = english.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        name = name.replacingOccurrences(of: "\\s+", with: "_", options: .regularExpression)
        name = name.replacingOccurrences(of: "é", with: "e").replacingOccurrences(of: "-", with: "_")
        name = name.replacingOccurrences(of: "[^a-z0-9_]", with: "", options: .regularExpression)
        return name.trimmingCharacters(in: CharacterSet(charactersIn: "_"))
    }

    static func allowedAtLevel(_ word: LetterBridgeWord, level: LetterBridgeLevel) -> Bool {
        if word.isVowelEnding { return level.maxVowelEndings > 0 }
        if word.isFocus { return level.maxFocus > 0 }
        return true
    }

    /// Letters a distractor brick may show: the consonant endings of the game's words.
    static func distractorPool(_ words: [LetterBridgeWord]) -> [String] {
        var seen: Set<String> = []
        var pool: [String] = []
        for word in words where !word.isVowelEnding && seen.insert(word.lastLetter).inserted {
            pool.append(word.lastLetter)
        }
        return pool
    }

    /// Chooses the next bridge: the level's number of pictures with different last sounds, the level's mix of
    /// focus letters, pictures shown lately only when there is no other choice, and distractor bricks whose
    /// sound is none of the answers'. Pictures and bricks are shuffled. Nil only when the words cannot make
    /// the level (Android stops with an error there; the tests show every level can be made).
    static func pickRound<G: RandomNumberGenerator>(
        words: [LetterBridgeWord],
        level levelNumber: Int,
        recent: [String],
        using generator: inout G
    ) -> LetterBridgeRound? {
        guard let language = words.first?.language else { return nil }
        let level = level(levelNumber)
        let recentSet = Set(recent)
        let allowed = words.filter { allowedAtLevel($0, level: level) }
        // Fresh pictures first, recent ones only to fill in; each part in random order.
        let fresh = allowed.filter { !recentSet.contains($0.picture) }.shuffled(using: &generator)
        let stale = allowed.filter { recentSet.contains($0.picture) }.shuffled(using: &generator)
        let ordered = fresh + stale

        var chosen: [LetterBridgeWord] = []
        var usedSounds: Set<String> = []
        func canAdd(_ word: LetterBridgeWord) -> Bool {
            if usedSounds.contains(soundGroup(word.lastLetter, language: language)) { return false }
            if word.isFocus && chosen.filter(\.isFocus).count >= level.maxFocus { return false }
            if word.isVowelEnding && chosen.filter(\.isVowelEnding).count >= level.maxVowelEndings { return false }
            return true
        }
        func add(_ word: LetterBridgeWord) {
            chosen.append(word)
            usedSounds.insert(soundGroup(word.lastLetter, language: language))
        }
        // The level's focus letters first, so they are never crowded out.
        for word in ordered {
            if chosen.filter(\.isFocus).count >= level.minFocus { break }
            if word.isFocus && canAdd(word) { add(word) }
        }
        for word in ordered {
            if chosen.count >= level.pictures { break }
            if !chosen.contains(word) && canAdd(word) { add(word) }
        }
        guard chosen.count == level.pictures else { return nil }

        let pool = distractorPool(words)
            .filter { !usedSounds.contains(soundGroup($0, language: language)) }
            .shuffled(using: &generator)
        var distractors: [String] = []
        for letter in pool {
            if distractors.count >= level.distractors { break }
            let sound = soundGroup(letter, language: language)
            if !distractors.contains(where: { soundGroup($0, language: language) == sound }) {
                distractors.append(letter)
            }
        }
        guard distractors.count == level.distractors else { return nil }

        let pictures = chosen.shuffled(using: &generator)
        let bricks = (pictures.map(\.lastLetter) + distractors).shuffled(using: &generator)
        return LetterBridgeRound(level: level.level, pictures: pictures, bricks: bricks, distractors: distractors)
    }

    /// The recent pictures after a bridge: newest last, at most `recentWords`.
    static func rememberRecent(_ recent: [String], round: LetterBridgeRound) -> [String] {
        let shown = round.pictures.map(\.picture)
        let kept = recent.filter { !shown.contains($0) } + shown
        return Array(kept.suffix(recentWords))
    }
}

struct LetterBridgeRound: Hashable, Sendable {
    let level: Int
    /// Left to right, the picture above each slot of the bridge.
    let pictures: [LetterBridgeWord]
    /// The tray, in order: each picture's last letter plus the distractors.
    let bricks: [String]
    let distractors: [String]

    /// The slot (picture index) a brick letter belongs to, or nil for a distractor.
    func slot(for letter: String) -> Int? {
        pictures.firstIndex { $0.lastLetter == letter }
    }
}

enum LetterBridgeLevelChange: Hashable, Sendable {
    case none
    case up
    case down
}

/// How a finished bridge is celebrated (Letter, Number and Shape Bridge; the owner, 2026-12-15, Android
/// 4b834e9 BridgeCelebration): Minik crosses the bridge in the video, after "Well done! You helped Minik
/// finish the bridge!", only when the star pill is full (the child moves up a level, or fills the pill again
/// at the top level). Any other bridge gets a short word of praise and the next bridge comes.
enum LetterBridgeCelebration: Hashable, Sendable {
    case video
    case short

    /// The short words of praise, in turn: Android way_to_go, awesome and success ("כל הכבוד", "מעולה",
    /// "הצלחה!"), the catalog's existing praise keys (already recorded in Hebrew).
    static let shortPraiseKeys = ["Great job!", "Awesome!", "Success!"]

    static func of(_ result: LetterBridgeProgress.Result) -> LetterBridgeCelebration {
        result.earnedStar && result.progress.stars == 0 ? .video : .short
    }

    /// The next short praise: any of them but the one said last time (`last`, -1 for none).
    static func shortPraise<G: RandomNumberGenerator>(after last: Int, using generator: inout G) -> Int {
        let choices = shortPraiseKeys.indices.filter { $0 != last }
        return choices.randomElement(using: &generator) ?? 0
    }
}

/// The child's place in the game (saved per child). `stars` are the good bridges at this level, shown in
/// the star pill; the third one moves the child up. Two hard bridges in a row move the child one level
/// down, quietly. A bridge in between changes nothing.
struct LetterBridgeProgress: Hashable, Sendable {
    var level: Int = LetterBridgeRules.minLevel
    var stars: Int = 0
    var hardInRow: Int = 0

    struct Result: Hashable, Sendable {
        let progress: LetterBridgeProgress
        let change: LetterBridgeLevelChange
        let earnedStar: Bool
    }

    /// `maxLevel`: the game's top level. `goodMaxWrong`: the wrong drops a good bridge may have (the Number
    /// Bridge: none when only one brick was missing, Android ff0c637).
    func afterBridge(
        wrongDrops: Int,
        pictures: Int,
        maxLevel: Int = LetterBridgeRules.maxLevel,
        goodMaxWrong: Int = LetterBridgeRules.goodMaxWrong
    ) -> Result {
        let good = wrongDrops <= goodMaxWrong
        let hard = wrongDrops >= pictures
        let fullPill = stars + 1 >= LetterBridgeRules.starsToLevelUp
        if good && fullPill && level < maxLevel {
            return Result(progress: LetterBridgeProgress(level: level + 1, stars: 0, hardInRow: 0), change: .up, earnedStar: true)
        }
        if good && fullPill {
            // At the top level a full pill starts again.
            return Result(progress: LetterBridgeProgress(level: level, stars: 0, hardInRow: 0), change: .none, earnedStar: true)
        }
        if good {
            return Result(progress: LetterBridgeProgress(level: level, stars: stars + 1, hardInRow: 0), change: .none, earnedStar: true)
        }
        if hard && hardInRow + 1 >= LetterBridgeRules.hardBridgesToLevelDown && level > LetterBridgeRules.minLevel {
            return Result(progress: LetterBridgeProgress(level: level - 1, stars: 0, hardInRow: 0), change: .down, earnedStar: false)
        }
        if hard {
            let next = min(hardInRow + 1, LetterBridgeRules.hardBridgesToLevelDown)
            return Result(progress: LetterBridgeProgress(level: level, stars: stars, hardInRow: next), change: .none, earnedStar: false)
        }
        return Result(progress: LetterBridgeProgress(level: level, stars: stars, hardInRow: 0), change: .none, earnedStar: false)
    }

    /// Saved as "level,stars,hardInRow", as Android saves letterBridge_<slot>.
    var serialized: String { "\(level),\(stars),\(hardInRow)" }

    static func parse(_ value: String?, maxLevel: Int = LetterBridgeRules.maxLevel) -> LetterBridgeProgress {
        guard let value else { return LetterBridgeProgress() }
        let parts = value.split(separator: ",", omittingEmptySubsequences: false)
            .map { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard let first = parts.first, let level = first else { return LetterBridgeProgress() }
        let stars = (parts.count > 1 ? parts[1] : nil) ?? 0
        let hard = (parts.count > 2 ? parts[2] : nil) ?? 0
        return LetterBridgeProgress(
            level: min(max(level, LetterBridgeRules.minLevel), maxLevel),
            stars: min(max(stars, 0), LetterBridgeRules.starsToLevelUp - 1),
            hardInRow: min(max(hard, 0), LetterBridgeRules.hardBridgesToLevelDown)
        )
    }
}

/// A random number generator that repeats for a seed: the QA screens and the tests draw the same
/// bridges every time (SplitMix64). The game seeds it from the system's generator.
struct LetterBridgeRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    init() {
        var system = SystemRandomNumberGenerator()
        state = system.next()
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
