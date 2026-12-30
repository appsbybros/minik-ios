import Foundation

/// One word of a rhyme family: its picture and the word said for it.
/// `answer` false: the picture could be named otherwise ("run" shows a girl, "צהוב" a yellow splash), so it
/// is only ever the word at the top (said aloud), never a card the child has to recognise.
/// `alsoHeardAs`: rhyme sounds of the picture's other likely names (a rabbit is also "ארנבון", rhyming with
/// בלון); the picture is never a wrong card in a round of those sounds, so a wrong card can never rhyme by
/// accident.
struct RhymeWord: Hashable, Sendable {
    let picture: String
    let word: String
    var answer = true
    var alsoHeardAs: Set<String> = []

    var pictureWord: PictureWord { PictureWord(picture: picture, word: word) }
}

/// Words that all rhyme with each other. `sound` is the rhyme (the stressed vowel and what follows it,
/// said the same way in every word of the family) and `vowel` the stressed vowel alone: a wrong card with
/// the same vowel but another ending ("dog" against "fox") is harder to tell apart, so it comes only at
/// the higher `tier`.
struct RhymeFamily: Hashable, Sendable {
    let sound: String
    let vowel: String
    let tier: Int
    let words: [RhymeWord]
}

/// The rhyme pairs of each language, set in advance (never guessed from the last letters), Android
/// RhymeBank (4241394). Every Hebrew family rhymes when said: the same stressed final syllable (all of
/// them stress the last syllable). Pictures are the app's own word pictures; pic_* were drawn for these
/// games.
enum RhymeBank {
    private static func w(_ picture: String, _ word: String) -> RhymeWord {
        RhymeWord(picture: picture, word: word)
    }

    private static func topOnly(_ picture: String, _ word: String, _ alsoHeardAs: String...) -> RhymeWord {
        RhymeWord(picture: picture, word: word, answer: false, alsoHeardAs: Set(alsoHeardAs))
    }

    private static func alias(_ picture: String, _ word: String, _ alsoHeardAs: String...) -> RhymeWord {
        RhymeWord(picture: picture, word: word, answer: true, alsoHeardAs: Set(alsoHeardAs))
    }

    static let english: [RhymeFamily] = [
        // The owner's examples first (tier 0).
        RhymeFamily(sound: "at", vowel: "a", tier: 0, words: [w("cat", "cat"), w("pic_hat", "hat")]),
        RhymeFamily(sound: "og", vowel: "o", tier: 0, words: [w("dog", "dog"), w("frog", "frog")]),
        RhymeFamily(sound: "un", vowel: "u", tier: 0, words: [w("sun", "sun"), topOnly("run", "run")]),
        RhymeFamily(sound: "ake", vowel: "ay", tier: 0, words: [w("cake", "cake"), w("snake", "snake")]),
        RhymeFamily(sound: "ox", vowel: "o", tier: 0, words: [w("fox", "fox"), w("pic_box", "box")]),
        RhymeFamily(sound: "ee", vowel: "ee", tier: 0, words: [w("pic_bee", "bee"), w("tree", "tree"), w("key", "key")]),
        RhymeFamily(sound: "ouse", vowel: "ow", tier: 0, words: [w("mouse", "mouse"), w("house", "house")]),
        RhymeFamily(sound: "oon", vowel: "oo", tier: 0, words: [
            w("moon", "moon"), w("pic_spoon", "spoon"), w("balloon", "balloon"),
        ]),
        RhymeFamily(sound: "air", vowel: "air", tier: 0, words: [w("bear", "bear"), w("chair", "chair"), w("pear", "pear")]),
        RhymeFamily(sound: "ish", vowel: "i", tier: 0, words: [w("fish", "fish"), w("pic_dish", "dish")]),
        // Tier 1.
        RhymeFamily(sound: "ar", vowel: "ar", tier: 1, words: [w("car", "car"), w("star", "star")]),
        RhymeFamily(sound: "ing", vowel: "i", tier: 1, words: [w("king", "king"), w("ring", "ring")]),
        RhymeFamily(sound: "ock", vowel: "o", tier: 1, words: [w("clock", "clock"), w("lock", "lock")]),
        RhymeFamily(sound: "uck", vowel: "u", tier: 1, words: [w("duck", "duck"), w("truck", "truck")]),
        RhymeFamily(sound: "oat", vowel: "oh", tier: 1, words: [w("boat", "boat"), w("goat", "goat"), w("pic_coat", "coat")]),
        RhymeFamily(sound: "ain", vowel: "ay", tier: 1, words: [w("train", "train"), w("plane", "plane")]),
        // The head picture is a boy's face ("boy" rhymes with "toy").
        RhymeFamily(sound: "ed", vowel: "e", tier: 1, words: [w("bed", "bed"), topOnly("head", "head", "oy")]),
        // Tier 2.
        // The goose could be called a duck.
        RhymeFamily(sound: "oose", vowel: "oo", tier: 2, words: [w("juice", "juice"), alias("goose", "goose", "uck")]),
        RhymeFamily(sound: "ail", vowel: "ay", tier: 2, words: [w("whale", "whale"), w("pic_snail", "snail")]),
        RhymeFamily(sound: "ose", vowel: "oh", tier: 2, words: [w("nose", "nose"), w("pic_rose", "rose")]),
        // The toy is a ring stacker ("rings").
        RhymeFamily(sound: "oy", vowel: "oy", tier: 2, words: [topOnly("toy", "toy", "ing"), w("boy", "boy")]),
        // The cook is a chef.
        RhymeFamily(sound: "ook", vowel: "uu", tier: 2, words: [w("book", "book"), topOnly("cook", "cook")]),
    ]

    static let hebrew: [RhymeFamily] = [
        // Tier 0: the owner's examples (בלון–חלון, חתול–לול, גמל, דוב–צהוב, פיל–מעיל, כפית–חבית, סירה, שעון–ארון).
        RhymeFamily(sound: "on", vowel: "o", tier: 0, words: [
            w("balloon", "בלון"), w("window", "חלון"), w("clock", "שעון"), w("closet", "ארון"), w("lemon", "לימון"),
            w("pencil", "עיפרון"), w("dragon", "דרקון"), w("cucumber", "מלפפון"), w("pomegranate", "רימון"),
        ]),
        RhymeFamily(sound: "ul", vowel: "u", tier: 0, words: [
            w("cat", "חתול"), w("pic_coop", "לול"), w("circle", "עיגול"), w("lock", "מנעול"),
        ]),
        // The soldier is a cat in uniform ("חתול").
        RhymeFamily(sound: "al", vowel: "a", tier: 0, words: [
            w("pic_camel", "גמל"), alias("soldier", "חייל", "ul"), w("wheel", "גלגל"), w("fox", "שועל"),
        ]),
        RhymeFamily(sound: "ov", vowel: "o", tier: 0, words: [w("bear", "דוב"), topOnly("yellow", "צהוב")]),
        RhymeFamily(sound: "il", vowel: "i", tier: 0, words: [w("elephant", "פיל"), w("pic_coat", "מעיל"), w("eggplant", "חציל")]),
        // A car is also "אוטו".
        RhymeFamily(sound: "it", vowel: "i", tier: 0, words: [
            w("pic_spoon", "כפית"), w("pic_barrel", "חבית"), w("truck", "משאית"), topOnly("car", "מכונית"),
        ]),
        // The castle could be called "ארמון" (rhymes with בלון).
        RhymeFamily(sound: "ira", vowel: "a", tier: 0, words: [w("boat", "סירה"), topOnly("castle", "טירה", "on")]),
        RhymeFamily(sound: "of", vowel: "o", tier: 0, words: [w("monkey", "קוף"), w("drum", "תוף")]),
        // Tier 1. A rabbit is also "ארנבון"; a plane "אווירון" (both rhyme with בלון).
        RhymeFamily(sound: "av", vowel: "a", tier: 1, words: [w("turtle", "צב"), alias("rabbit", "ארנב", "on"), w("star", "כוכב")]),
        // The oven could be called "מיקרוגל" (rhymes with גמל).
        RhymeFamily(sound: "ur", vowel: "u", tier: 1, words: [w("ball", "כדור"), topOnly("oven", "תנור", "al")]),
        RhymeFamily(sound: "or", vowel: "o", tier: 1, words: [
            w("bird", "ציפור"), w("violin", "כינור"), w("traffic_light", "רמזור"), w("sink", "כיור"),
        ]),
        RhymeFamily(sound: "az", vowel: "a", tier: 1, words: [w("duck", "ברווז"), w("goose", "אווז")]),
        RhymeFamily(sound: "os", vowel: "o", tier: 1, words: [alias("plane", "מטוס", "on"), w("cup", "כוס")]),
        // The wolf could be called "כלב".
        RhymeFamily(sound: "ev", vowel: "e", tier: 1, words: [w("heart", "לב"), topOnly("wolf", "זאב")]),
        // A sandwich is also "סנדוויץ'".
        RhymeFamily(sound: "ich", vowel: "i", tier: 1, words: [w("prince", "נסיך"), topOnly("sandwich", "כריך")]),
        // Not גזר: it is said GEzer, stressed before the end.
        RhymeFamily(sound: "er", vowel: "e", tier: 1, words: [w("tiger", "נמר"), w("fridge", "מקרר")]),
        // Tier 2. An alligator is also "קרוקודיל" (rhymes with פיל).
        RhymeFamily(sound: "in", vowel: "i", tier: 2, words: [alias("alligator", "תנין", "il"), w("dolphin", "דולפין")]),
        RhymeFamily(sound: "ir", vowel: "i", tier: 2, words: [w("pig", "חזיר"), w("chalk", "גיר")]),
        RhymeFamily(sound: "as", vowel: "a", tier: 2, words: [w("pear", "אגס"), w("pineapple", "אננס")]),
        RhymeFamily(sound: "ash", vowel: "a", tier: 2, words: [w("snake", "נחש"), w("triangle", "משולש")]),
        RhymeFamily(sound: "ak", vowel: "a", tier: 2, words: [w("soup", "מרק"), w("eraser", "מחק")]),
        RhymeFamily(sound: "an", vowel: "a", tier: 2, words: [w("table", "שולחן"), w("whale", "לווייתן"), w("cherry", "דובדבן")]),
    ]

    static func families(_ language: PictureGameLanguage) -> [RhymeFamily] {
        language == .hebrew ? hebrew : english
    }
}

/// Two pictures with opposite meanings, drawn as a matched pair (the same ball big and small, the same
/// glass full and empty...). `group`: pairs whose meanings are close enough that a child could take one
/// for the opposite of the other ("a sunny day" against "cold", "open" against "off": Israeli children
/// "open the light"). A round never shows a picture of the target's group as a wrong card.
struct OppositePair: Hashable, Sendable {
    let id: String
    let group: String
    let tier: Int
    let first: String
    let second: String
    let english: (String, String)
    let hebrew: (String, String)

    var pictures: [String] { [first, second] }

    /// The word said for `picture` (one of this pair's two).
    func word(for picture: String, language: PictureGameLanguage) -> String {
        let words = language == .hebrew ? hebrew : english
        return picture == first ? words.0 : words.1
    }

    func other(_ picture: String) -> String { picture == first ? second : first }

    static func == (lhs: OppositePair, rhs: OppositePair) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// The opposites, easiest first (the owner's list: big/small, hot/cold, day/night, happy/sad,
/// full/empty...), and 25 more since 2026-12-30 (the owner: "they repeat themselves too fast"),
/// Android OppositeBank. Groups keep near-opposites apart: rain, sleep, seasons and noise are light
/// (rainy against "day"); weight, hardness, thickness, distance and in/out are size (a feather or
/// balloons against "heavy"); high/low, over/under, sitting, pushing and sinking are motion ("up" or
/// "down"); broken, messy, bent, rotten, a bad tooth and sweets are clean.
enum OppositeBank {
    static let size = "size"
    static let light = "light"
    static let motion = "motion"
    static let clean = "clean"
    static let mood = "mood"

    static let pairs: [OppositePair] = [
        OppositePair(id: "big_small", group: size, tier: 0, first: "pic_big", second: "pic_small",
                     english: ("big", "small"), hebrew: ("גדול", "קטן")),
        OppositePair(id: "happy_sad", group: mood, tier: 0, first: "pic_happy", second: "pic_sad",
                     english: ("happy", "sad"), hebrew: ("שמח", "עצוב")),
        OppositePair(id: "day_night", group: light, tier: 0, first: "pic_day", second: "pic_night",
                     english: ("day", "night"), hebrew: ("יום", "לילה")),
        OppositePair(id: "hot_cold", group: light, tier: 0, first: "pic_hot", second: "pic_cold",
                     english: ("hot", "cold"), hebrew: ("חם", "קר")),
        OppositePair(id: "up_down", group: motion, tier: 0, first: "up", second: "down",
                     english: ("up", "down"), hebrew: ("למעלה", "למטה")),
        OppositePair(id: "full_empty", group: size, tier: 0, first: "pic_full", second: "pic_empty",
                     english: ("full", "empty"), hebrew: ("מלא", "ריק")),
        OppositePair(id: "open_closed", group: light, tier: 1, first: "pic_open", second: "pic_closed",
                     english: ("open", "closed"), hebrew: ("פתוח", "סגור")),
        OppositePair(id: "long_short", group: size, tier: 1, first: "pic_long", second: "pic_short",
                     english: ("long", "short"), hebrew: ("ארוך", "קצר")),
        OppositePair(id: "fast_slow", group: motion, tier: 1, first: "pic_fast", second: "pic_snail",
                     english: ("fast", "slow"), hebrew: ("מהר", "לאט")),
        OppositePair(id: "clean_dirty", group: clean, tier: 1, first: "pic_clean", second: "pic_dirty",
                     english: ("clean", "dirty"), hebrew: ("נקי", "מלוכלך")),
        OppositePair(id: "many_few", group: size, tier: 2, first: "pic_many", second: "pic_few",
                     english: ("many", "few"), hebrew: ("הרבה", "מעט")),
        OppositePair(id: "on_off", group: light, tier: 2, first: "pic_on", second: "pic_off",
                     english: ("on", "off"), hebrew: ("דולק", "כבוי")),
        // 2026-12-30 (Android OppositeBank).
        OppositePair(id: "wet_dry", group: light, tier: 0, first: "pic_wet", second: "pic_dry",
                     english: ("wet", "dry"), hebrew: ("רטוב", "יבש")),
        OppositePair(id: "awake_asleep", group: light, tier: 0, first: "pic_awake", second: "pic_asleep",
                     english: ("awake", "asleep"), hebrew: ("ער", "ישן")),
        OppositePair(id: "summer_winter", group: light, tier: 0, first: "pic_summer", second: "pic_winter",
                     english: ("summer", "winter"), hebrew: ("קיץ", "חורף")),
        OppositePair(id: "heavy_light", group: size, tier: 0, first: "pic_heavy", second: "pic_light",
                     english: ("heavy", "light"), hebrew: ("כבד", "קל")),
        OppositePair(id: "in_out", group: size, tier: 0, first: "pic_in", second: "pic_out",
                     english: ("in", "out"), hebrew: ("בפנים", "בחוץ")),
        OppositePair(id: "loud_quiet", group: light, tier: 1, first: "pic_loud", second: "pic_quiet",
                     english: ("loud", "quiet"), hebrew: ("רועש", "שקט")),
        OppositePair(id: "sunny_rainy", group: light, tier: 1, first: "pic_sunny", second: "pic_rainy",
                     english: ("sunny", "rainy"), hebrew: ("שמשי", "גשום")),
        OppositePair(id: "hard_soft", group: size, tier: 1, first: "pic_hard", second: "pic_soft",
                     english: ("hard", "soft"), hebrew: ("קשה", "רך")),
        OppositePair(id: "thick_thin", group: size, tier: 1, first: "pic_thick", second: "pic_thin",
                     english: ("thick", "thin"), hebrew: ("עבה", "דק")),
        OppositePair(id: "high_low", group: motion, tier: 1, first: "pic_high", second: "pic_low",
                     english: ("high", "low"), hebrew: ("גבוה", "נמוך")),
        OppositePair(id: "over_under", group: motion, tier: 1, first: "pic_over", second: "pic_under",
                     english: ("over", "under"), hebrew: ("מעל", "מתחת")),
        OppositePair(id: "sitting_standing", group: motion, tier: 1, first: "pic_sitting", second: "pic_standing",
                     english: ("sitting", "standing"), hebrew: ("יושב", "עומד")),
        OppositePair(id: "whole_broken", group: clean, tier: 1, first: "pic_whole", second: "pic_broken",
                     english: ("whole", "broken"), hebrew: ("שלם", "שבור")),
        OppositePair(id: "sweet_sour", group: clean, tier: 1, first: "pic_sweet", second: "pic_sour",
                     english: ("sweet", "sour"), hebrew: ("מתוק", "חמוץ")),
        OppositePair(id: "laughing_crying", group: mood, tier: 1, first: "pic_laughing", second: "pic_crying",
                     english: ("laughing", "crying"), hebrew: ("צוחק", "בוכה")),
        OppositePair(id: "wide_narrow", group: size, tier: 2, first: "pic_wide", second: "pic_narrow",
                     english: ("wide", "narrow"), hebrew: ("רחב", "צר")),
        OppositePair(id: "near_far", group: size, tier: 2, first: "pic_near", second: "pic_far",
                     english: ("near", "far"), hebrew: ("קרוב", "רחוק")),
        OppositePair(id: "alone_together", group: size, tier: 2, first: "pic_alone", second: "pic_together",
                     english: ("alone", "together"), hebrew: ("לבד", "ביחד")),
        OppositePair(id: "pushing_pulling", group: motion, tier: 2, first: "pic_pushing", second: "pic_pulling",
                     english: ("pushing", "pulling"), hebrew: ("דוחף", "מושך")),
        OppositePair(id: "floating_sinking", group: motion, tier: 2, first: "pic_floating", second: "pic_sinking",
                     english: ("floating", "sinking"), hebrew: ("צף", "שוקע")),
        OppositePair(id: "tidy_messy", group: clean, tier: 2, first: "pic_tidy", second: "pic_messy",
                     english: ("tidy", "messy"), hebrew: ("מסודר", "מבולגן")),
        OppositePair(id: "straight_bent", group: clean, tier: 2, first: "pic_straight", second: "pic_bent",
                     english: ("straight", "bent"), hebrew: ("ישר", "עקום")),
        OppositePair(id: "fresh_rotten", group: clean, tier: 2, first: "pic_fresh", second: "pic_rotten",
                     english: ("fresh", "rotten"), hebrew: ("טרי", "רקוב")),
        OppositePair(id: "healthy_sick", group: clean, tier: 2, first: "pic_healthy", second: "pic_sick",
                     english: ("healthy", "sick"), hebrew: ("בריא", "חולה")),
        OppositePair(id: "young_old", group: "age", tier: 2, first: "pic_young", second: "pic_old",
                     english: ("young", "old"), hebrew: ("צעיר", "זקן")),
    ]

    static func pair(of picture: String) -> OppositePair? {
        pairs.first { $0.pictures.contains(picture) }
    }
}

/// Any three `members` and any one of the `intruders` make a round with one defensible answer: the
/// intruder. Sets are written so that nothing else stands out: in the colour sets every picture is a
/// fruit, so the colour is the only difference; in the others the members share one plain property
/// (animals, things that live in the sea, round things) that no intruder has.
struct OddSet: Hashable, Sendable {
    let id: String
    let tier: Int
    let members: [String]
    let intruders: [String]
}

/// Android OddOneOutBank.
enum OddOneOutBank {
    // The groups, by picture (the app's word pictures; pic_spoon was drawn for these games).
    private static let animals = [
        "dog", "cat", "cow", "horse", "pig", "lion", "monkey", "elephant", "rabbit", "sheep", "zebra", "tiger", "duck",
        "frog", "bear",
    ]
    private static let vehicles = ["car", "bus", "train", "plane", "boat", "bicycle", "truck", "motorcycle", "ship"]
    private static let fruits = [
        "apple", "banana", "orange", "strawberry", "cherry", "grapes", "pear", "watermelon", "pineapple",
    ]
    private static let vegetables = ["carrot", "cucumber", "corn", "broccoli", "potato", "eggplant", "cabbage"]
    private static let furniture = ["bed", "chair", "table", "sofa", "closet"]
    private static let school = ["pencil", "pen", "eraser", "scissors", "crayon", "book", "bag"]
    private static let sweets = ["ice_cream", "candy", "cookie", "lollipop", "chocolate", "cake"]
    private static let kitchen = ["cup", "plate", "pic_spoon"]
    private static let farm = ["cow", "pig", "sheep", "horse", "chicken", "goat"]
    private static let wild = ["lion", "tiger", "elephant", "zebra", "monkey"]
    private static let sea = ["fish", "whale", "dolphin", "shark"]
    private static let land = ["dog", "cat", "cow", "horse", "lion", "elephant", "sheep", "rabbit", "monkey", "zebra"]
    private static let redFruits = ["apple", "strawberry", "cherry", "pomegranate"]
    private static let yellowFruits = ["banana", "lemon", "pineapple"]
    private static let greenFruits = ["lime", "pear", "avocado"]
    private static let purpleFruits = ["grapes", "plum", "fig"]
    private static let roundThings = ["ball", "clock", "plate", "wheel"]
    private static let notRound = ["book", "closet", "door", "table", "pencil"]

    static let sets: [OddSet] = [
        // Tier 0: categories far apart.
        OddSet(id: "animals", tier: 0, members: animals,
               intruders: ["car", "bus", "train", "plane", "apple", "banana", "chair", "bed", "book"]),
        OddSet(id: "vehicles", tier: 0, members: vehicles,
               intruders: ["dog", "cat", "cow", "lion", "apple", "banana", "chair", "bed"]),
        OddSet(id: "fruits", tier: 0, members: fruits,
               intruders: ["dog", "cat", "cow", "car", "bus", "chair", "bed", "book", "pencil"]),
        OddSet(id: "furniture", tier: 0, members: furniture,
               intruders: ["dog", "cat", "lion", "apple", "banana", "car", "train"]),
        OddSet(id: "school", tier: 0, members: school,
               intruders: ["dog", "cat", "cow", "apple", "banana", "car", "bus"]),
        // Tier 1: closer categories.
        OddSet(id: "fruits_not_vegetables", tier: 1, members: fruits, intruders: vegetables),
        OddSet(id: "vegetables_not_fruits", tier: 1, members: vegetables, intruders: fruits),
        OddSet(id: "sweets_not_vegetables", tier: 1, members: sweets,
               intruders: ["carrot", "cucumber", "broccoli", "corn", "eggplant"]),
        OddSet(id: "kitchen_not_school", tier: 1, members: kitchen, intruders: school),
        OddSet(id: "school_not_kitchen", tier: 1, members: school, intruders: kitchen),
        // Tier 2: subtler (colours, shapes, where animals live).
        OddSet(id: "farm_not_wild", tier: 2, members: farm, intruders: wild),
        OddSet(id: "wild_not_farm", tier: 2, members: wild, intruders: farm),
        OddSet(id: "sea_not_land", tier: 2, members: sea, intruders: land),
        OddSet(id: "red_fruits", tier: 2, members: redFruits, intruders: ["banana", "lemon", "lime", "pear", "grapes"]),
        OddSet(id: "yellow_fruits", tier: 2, members: yellowFruits,
               intruders: ["apple", "strawberry", "cherry", "grapes", "plum"]),
        OddSet(id: "green_fruits", tier: 2, members: greenFruits,
               intruders: ["apple", "strawberry", "cherry", "grapes", "orange"]),
        OddSet(id: "purple_fruits", tier: 2, members: purpleFruits,
               intruders: ["banana", "lemon", "lime", "pear", "orange"]),
        OddSet(id: "round_things", tier: 2, members: roundThings, intruders: notRound),
    ]

    /// The word said for each picture (English, Hebrew).
    static let names: [String: (english: String, hebrew: String)] = [
        "dog": ("dog", "כלב"), "cat": ("cat", "חתול"), "cow": ("cow", "פרה"), "horse": ("horse", "סוס"),
        "pig": ("pig", "חזיר"), "lion": ("lion", "אריה"), "monkey": ("monkey", "קוף"),
        "elephant": ("elephant", "פיל"), "rabbit": ("rabbit", "ארנב"), "sheep": ("sheep", "כבשה"),
        "zebra": ("zebra", "זברה"), "tiger": ("tiger", "נמר"), "duck": ("duck", "ברווז"),
        "frog": ("frog", "צפרדע"), "bear": ("bear", "דוב"), "chicken": ("chicken", "תרנגולת"),
        "goat": ("goat", "עז"), "fish": ("fish", "דג"), "whale": ("whale", "לווייתן"),
        "dolphin": ("dolphin", "דולפין"), "shark": ("shark", "כריש"),
        "car": ("car", "מכונית"), "bus": ("bus", "אוטובוס"), "train": ("train", "רכבת"),
        "plane": ("plane", "מטוס"), "boat": ("boat", "סירה"), "bicycle": ("bicycle", "אופניים"),
        "truck": ("truck", "משאית"), "motorcycle": ("motorcycle", "אופנוע"), "ship": ("ship", "ספינה"),
        "apple": ("apple", "תפוח"), "banana": ("banana", "בננה"), "orange": ("orange", "תפוז"),
        "strawberry": ("strawberry", "תות"), "cherry": ("cherries", "דובדבנים"), "grapes": ("grapes", "ענבים"),
        "pear": ("pear", "אגס"), "watermelon": ("watermelon", "אבטיח"), "pineapple": ("pineapple", "אננס"),
        "lemon": ("lemon", "לימון"), "lime": ("lime", "ליים"), "avocado": ("avocado", "אבוקדו"),
        "plum": ("plum", "שזיף"), "fig": ("fig", "תאנה"), "pomegranate": ("pomegranate", "רימון"),
        "carrot": ("carrot", "גזר"), "cucumber": ("cucumber", "מלפפון"), "corn": ("corn", "תירס"),
        "broccoli": ("broccoli", "ברוקולי"), "potato": ("potato", "תפוח אדמה"), "eggplant": ("eggplant", "חציל"),
        "cabbage": ("cabbage", "כרוב"),
        "bed": ("bed", "מיטה"), "chair": ("chair", "כיסא"), "table": ("table", "שולחן"), "sofa": ("sofa", "ספה"),
        "closet": ("closet", "ארון"), "door": ("door", "דלת"),
        "pencil": ("pencil", "עיפרון"), "pen": ("pen", "עט"), "eraser": ("eraser", "מחק"),
        "scissors": ("scissors", "מספריים"), "crayon": ("crayons", "צבעים"), "book": ("book", "ספר"),
        "bag": ("bag", "תיק"),
        "ice_cream": ("ice cream", "גלידה"), "candy": ("candy", "סוכריות"), "cookie": ("cookie", "עוגייה"),
        "lollipop": ("lollipop", "סוכרייה על מקל"), "chocolate": ("chocolate", "שוקולד"), "cake": ("cake", "עוגה"),
        "cup": ("cup", "כוס"), "plate": ("plate", "צלחת"), "pic_spoon": ("spoon", "כפית"),
        "ball": ("ball", "כדור"), "clock": ("clock", "שעון"), "wheel": ("wheel", "גלגל"),
    ]

    /// The word said for `picture`; every picture of the sets is named (PictureGamesTests checks it).
    static func word(for picture: String, language: PictureGameLanguage) -> String {
        guard let names = names[picture] else {
            assertionFailure("No name for the picture \(picture)")
            return picture
        }
        return language == .hebrew ? names.hebrew : names.english
    }
}

/// Where each Android drawable of the games is on iOS: the app's word pictures keep their names
/// (Resources/LanguageImages.xcassets); the pictures drawn for these games (Android pic_*, and the
/// broccoli, up and down pictures the iOS word pictures did not have) are picture_game_<name> in
/// Resources/LanguageActivityArt.xcassets.
enum PictureGameAssets {
    /// Android drawables of the games that the iOS word pictures lack.
    static let addedForTheGames: Set<String> = ["broccoli", "up", "down"]

    static func assetName(for picture: String) -> String {
        if picture.hasPrefix("pic_") {
            return "picture_game_" + String(picture.dropFirst(4))
        }
        if addedForTheGames.contains(picture) {
            return "picture_game_" + picture
        }
        return picture
    }

    /// Every picture the three games can show (PictureGamesTests checks that each has an image set).
    static var allPictures: Set<String> {
        var pictures = Set<String>()
        for language in PictureGameLanguage.allCases {
            for family in RhymeBank.families(language) {
                pictures.formUnion(family.words.map(\.picture))
            }
        }
        for pair in OppositeBank.pairs {
            pictures.formUnion(pair.pictures)
        }
        for set in OddOneOutBank.sets {
            pictures.formUnion(set.members + set.intruders)
        }
        return pictures
    }
}
