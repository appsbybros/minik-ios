import SwiftUI

/// The words of the Learning Progress screens (Android fragments/LearningTexts.kt), in the screen's language:
/// areas, skills, items ("ב׳", "B", "7", "Circle", "11–20"), suggestions and mistake patterns. Every text has its own
/// `learningProgress.<Android name>` key in both catalogs (generated from Android's resources), so nothing depends
/// on another port's keys. Numbers are formatted in the screen language's own digits and passed as text (Android
/// 60d138a), so Arabic shows ٣٠ and ٩٠٪.
struct LearningTexts {
    let locale: InterfaceLocaleID
    let englishOnly: Bool

    // MARK: Lookup

    /// The text of Android's string `name` ("lp_" left out for Learning Progress's own strings).
    func text(_ name: String) -> String {
        locale.text(String.LocalizationValue(stringLiteral: "learningProgress." + name))
    }

    /// The text of `name` with its placeholders (%1$@, %2$@) filled in.
    func text(_ name: String, _ arguments: String...) -> String {
        let key = "learningProgress." + name + String(repeating: " %@", count: arguments.count)
        let pattern = locale.text(String.LocalizationValue(stringLiteral: key))
        return String(format: pattern, arguments: arguments.map { $0 as CVarArg })
    }

    /// A whole number in the screen language's digits (Android's %d).
    func number(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = numberLocale
        formatter.numberStyle = .none
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    /// A percentage in the screen language's own format: 90% (Hebrew, English), 90 % (German), ٩٠٪ (Arabic).
    func percent(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = numberLocale
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: Double(value) / 100)) ?? "\(value)%"
    }

    /// The screen language, with Arabic's own digits asked for by name: Android's %d writes ٣٠ in Arabic, while
    /// iOS's plain "ar" now writes 30.
    private var numberLocale: Locale {
        locale == .arabic ? Locale(identifier: "ar@numbers=arab") : locale.locale
    }

    private var hebrewScreen: Bool { locale == .hebrew }

    // MARK: Areas and skills

    func areaName(_ area: LearningArea) -> String {
        switch area {
        case .letters: return text("area_letters")
        case .words: return text("area_words")
        case .reading: return text(englishOnly ? "area_reading_plain" : "area_reading")
        case .math: return text("area_math")
        case .english: return text("area_english")
        case .feelings: return text("area_feelings")
        }
    }

    /// The area's picture (the practice menu's icons; Feelings draws its heart, `LearningHeartIcon`).
    func areaIcon(_ area: LearningArea) -> String? {
        switch area {
        case .letters: return englishOnly ? "minik_pretty_menu_icon_abc" : "minik_pretty_menu_icon_alef_bet"
        case .words: return "minik_pretty_menu_icon_book"
        case .reading: return englishOnly ? "learning_progress_icon_magic" : "learning_progress_icon_magic_he"
        case .math: return "learning_progress_icon_123"
        case .english: return "minik_pretty_menu_icon_abc"
        case .feelings: return nil
        }
    }

    func iconOf(_ area: LearningArea, skill: String) -> String? {
        Self.mathSkills.contains(skill) ? "learning_progress_icon_123" : areaIcon(area)
    }

    /// The skill's name ("Finding a letter by its sound", "Giving change (subtraction)").
    func skillName(_ skill: String) -> String {
        switch skill {
        case LearningSkill.letterByEar: return text("skill_letter_by_ear")
        case LearningSkill.printCursive: return text("catch_forms_he_title")
        case LearningSkill.upperLower: return text("catch_forms_en_title")
        case LearningSkill.numberByEar: return text("skill_number_by_ear")
        case LearningSkill.count: return text("skill_count")
        case LearningSkill.shapes: return text("skill_shapes")
        case LearningSkill.compare: return text("big_small_equal_title")
        case LearningSkill.vowels: return text("skill_vowels")
        case LearningSkill.dagesh: return text("magic_lab_topic_dagesh")
        case LearningSkill.shva: return text("magic_lab_topic_shva")
        case LearningSkill.shinSin: return text("magic_lab_topic_shin")
        case LearningSkill.readWords: return text("skill_read_words")
        case LearningSkill.readSentences: return text("skill_read_sentences")
        case LearningSkill.firstLetterPicture: return text("skill_first_letter_picture")
        case LearningSkill.firstLetter: return text("skill_first_letter")
        case LearningSkill.sameFirstLetter: return text("skill_same_first_letter")
        case LearningSkill.lastLetter: return text("skill_last_letter")
        case LearningSkill.readWord: return text("skill_read_word")
        case LearningSkill.wordPicture: return text("skill_word_picture")
        case LearningSkill.buildWord: return text("skill_build_word")
        case LearningSkill.letterOrder: return text("skill_letter_order")
        case LearningSkill.opposites: return oneLine(text("plus_menu_opposites"))
        case LearningSkill.oddOneOut: return oneLine(text("plus_menu_odd_one_out"))
        case LearningSkill.rhymes: return oneLine(text("plus_menu_rhymes"))
        case LearningSkill.syllables: return text("skill_syllables")
        case LearningSkill.numberOrder: return text("skill_number_order")
        case LearningSkill.skipCount: return text("skill_skip_count")
        case LearningSkill.patterns: return text("skill_patterns")
        case LearningSkill.storeCount: return text("skill_store_count")
        case LearningSkill.coins: return text("skill_coins")
        case LearningSkill.subtraction: return text("skill_subtraction")
        case LearningSkill.feelings: return text("skill_feelings")
        case LearningSkill.storyOrder: return text("skill_story_order")
        default: return text("skill_reading")
        }
    }

    /// A game's own name, as its menu card says it, on one line (Android PlusMenuLook.description).
    func gameName(_ game: LearningGame, lang: String) -> String {
        let learnsEnglish = lang != "he"
        let name: String
        switch game {
        case .letterBridge: name = "letter_bridge_title"
        case .bigSmallEqual: name = "big_small_equal_title"
        case .toyStore: name = "toy_store_title"
        case .numberBridge: name = "number_bridge_title"
        case .shapeBridge: name = "shape_bridge_title"
        case .catchLetters: name = "catch_letters_title"
        case .letterForms: name = learnsEnglish ? "catch_forms_en_title" : "catch_forms_he_title"
        case .catchNumbers: name = "catch_numbers_title"
        case .catchShapes: name = "catch_shapes_title"
        case .cinema: name = "cinema_title"
        case .syllables: name = "syllables_title"
        case .magicLab: name = "magic_lab_title"
        case .firstLetterPictures: name = "plus_menu_letter_beginnings"
        case .firstLetterChoices: name = "first_letter_choices"
        case .letterPairs: name = "plus_menu_letter_pairs"
        case .pictureToWord: name = "word_to_words"
        case .wordToPicture: name = "word_to_pictures"
        case .buildWord: name = "structure_letters"
        case .letterTower: name = "alphabet_blocks"
        case .letterSoccer: name = "letters_soccer"
        case .rhymes: name = "plus_menu_rhymes"
        case .opposites: name = "plus_menu_opposites"
        case .oddOneOut: name = "plus_menu_odd_one_out"
        }
        return oneLine(text(name))
    }

    private func oneLine(_ value: String) -> String {
        value.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: " {2,}", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    // MARK: Items

    /// How an item is written to the parents: ב׳ (Hebrew screen), B, 7, "Circle", "Hiriq", "11–20", "●●■".
    func label(skill: String, item: String) -> String {
        if Self.letterSkills.contains(skill) { return letter(item) }
        switch skill {
        case LearningSkill.upperLower:
            return item.uppercased() + item.lowercased()
        case LearningSkill.shapes:
            return Self.shapeNames[item].map { text($0) } ?? item
        case LearningSkill.vowels:
            return Self.vowelNames[item].map { text($0) } ?? item
        case LearningSkill.numberOrder:
            switch item {
            case "down": return text("counting_down")
            case "1-10": return text("range", number(1), number(10))
            case "11-20": return text("range", number(11), number(20))
            case "21+": return text("from", number(21))
            default: return item
            }
        case LearningSkill.skipCount:
            return Int(item).map { text("by_step", number($0)) } ?? item
        case LearningSkill.patterns:
            let symbols: [Character] = ["●", "■", "▲", "★"]
            return String(item.map { character -> Character in
                guard let ascii = character.asciiValue, ascii >= 65 else { return "◆" }
                let index = Int(ascii) - 65
                return index < symbols.count ? symbols[index] : "◆"
            })
        case LearningSkill.syllables, LearningSkill.numberByEar, LearningSkill.count:
            return Int(item).map { number($0) } ?? item
        case LearningSkill.storeCount, LearningSkill.coins, LearningSkill.subtraction:
            return skillName(skill)
        // Android bug fixed on iOS: Android's label left Big · Small · Equal's items as their keys, so the details
        // showed "numbers" on every screen; they are named as the suggestion names them.
        case LearningSkill.compare:
            return compareName(item)
        default:
            return item
        }
    }

    /// Big · Small · Equal's levels: amounts, numbers to 10, numbers to 20 (in the language's own digits).
    func compareName(_ item: String) -> String {
        switch item {
        case "objects": return text("compare_objects")
        case "numbers": return text("compare_numbers", number(10))
        default: return text("compare_big", number(20))
        }
    }

    private static func isHebrewLetter(_ item: String) -> Bool {
        guard let first = item.unicodeScalars.first else { return false }
        return first.value >= 0x05D0 && first.value <= 0x05EA
    }

    /// A letter: ב׳ on a Hebrew screen, B in capitals.
    func letter(_ item: String) -> String {
        if Self.isHebrewLetter(item) { return hebrewScreen ? item + "׳" : item }
        return item.uppercased()
    }

    /// A letter on the letters board: the letter alone (ב, B); the board says what it is.
    func boardLetter(_ item: String) -> String {
        Self.isHebrewLetter(item) ? item : item.uppercased()
    }

    /// Two items: "The sound i and the sound o", or in a sentence (`midSentence`) "the sound i and the sound o".
    func pair(skill: String, _ first: String, _ second: String, midSentence: Bool = false) -> String {
        let firstLabel = label(skill: skill, item: first)
        let words = skill == LearningSkill.shapes || skill == LearningSkill.vowels
        return text(
            words ? "pair_words" : "pair",
            midSentence ? inSentence(skill: skill, firstLabel) : firstLabel,
            inSentence(skill: skill, label(skill: skill, item: second))
        )
    }

    /// A vowel's or shape's name inside a sentence starts small ("the sound o", "der Laut o"); German nouns
    /// ("Kreis") keep their capital, and letters and numbers never change.
    private func inSentence(skill: String, _ value: String) -> String {
        let lower = skill == LearningSkill.vowels || (skill == LearningSkill.shapes && locale != .german)
        guard lower, let first = value.first else { return value }
        return String(first).lowercased(with: locale.locale) + value.dropFirst()
    }

    /// "In the games, ב׳ and כ׳ were swapped a few times" (about the games, never about the child).
    func pattern(_ pattern: LearningMistakePattern) -> String {
        text("pattern", pair(skill: pattern.item.skill, pattern.item.item, pattern.chosen, midSentence: true))
    }

    func hasPatterns(_ skill: String) -> Bool { Self.patternSkills.contains(skill) }

    // MARK: Suggestions

    func titleOf(_ rec: LearningRecommendation) -> String {
        let items = rec.items
        guard let firstItem = items.first else { return skillName(rec.skill) }
        let named = items.count >= 2 ? pair(skill: rec.skill, items[0], items[1]) : label(skill: rec.skill, item: firstItem)
        if Self.letterSkills.contains(rec.skill) || rec.skill == LearningSkill.upperLower {
            return text(items.count >= 2 ? "rec_letters" : "rec_letter", named)
        }
        switch rec.skill {
        case LearningSkill.numberByEar, LearningSkill.count:
            return text(items.count >= 2 ? "rec_numbers" : "rec_number", named)
        case LearningSkill.shapes, LearningSkill.vowels:
            return named
        // Big · Small · Equal's levels 2 (numbers to 10) and 3 (to 20); the limit in the language's own digits.
        case LearningSkill.compare:
            return compareName(firstItem)
        case LearningSkill.readWords:
            return text("magic_lab_topic_words")
        case LearningSkill.readSentences:
            return text("magic_lab_topic_sentences")
        case LearningSkill.dagesh, LearningSkill.shva, LearningSkill.shinSin, LearningSkill.storeCount,
             LearningSkill.coins, LearningSkill.subtraction:
            return skillName(rec.skill)
        case LearningSkill.numberOrder, LearningSkill.skipCount, LearningSkill.patterns, LearningSkill.syllables:
            return "\(skillName(rec.skill)) · \(named)"
        default:
            return named
        }
    }

    /// What the games saw (a choice mixed up three times or more), or else the skill and its game.
    func detailOf(_ rec: LearningRecommendation) -> String {
        if let found = rec.pattern, Self.patternSkills.contains(rec.skill) { return pattern(found) }
        // The Magic Lab's topics are already the title; the line under it says the area's skill and the game.
        let skill = [LearningSkill.dagesh, LearningSkill.shva, LearningSkill.shinSin].contains(rec.skill)
            ? text("skill_reading") : skillName(rec.skill)
        let game = gameName(rec.game, lang: rec.lang)
        return skill == game || Self.namedBySkill.contains(rec.skill) ? game : "\(skill) · \(game)"
    }

    func stateName(_ mastery: LearningMastery) -> String {
        switch mastery {
        case .good: return text("state_good")
        case .learning: return text("state_learning")
        case .strengthen: return text("state_strengthen")
        case .notEnough: return text("state_not_enough")
        }
    }

    // MARK: Tables

    /// Skills whose items are letters.
    static let letterSkills: Set<String> = [
        LearningSkill.letterByEar, LearningSkill.printCursive, LearningSkill.firstLetter,
        LearningSkill.firstLetterPicture, LearningSkill.sameFirstLetter, LearningSkill.lastLetter
    ]

    private static let mathSkills: Set<String> = [
        LearningSkill.numberByEar, LearningSkill.count, LearningSkill.shapes, LearningSkill.compare,
        LearningSkill.numberOrder, LearningSkill.skipCount, LearningSkill.patterns, LearningSkill.storeCount,
        LearningSkill.coins, LearningSkill.subtraction
    ]

    /// Skills whose mix-ups are worth showing (the wrong choice is an item of the same kind).
    private static let patternSkills: Set<String> = letterSkills.union([
        LearningSkill.upperLower, LearningSkill.numberByEar, LearningSkill.count, LearningSkill.shapes,
        LearningSkill.vowels, LearningSkill.syllables, LearningSkill.readWord, LearningSkill.wordPicture,
        LearningSkill.opposites, LearningSkill.oddOneOut, LearningSkill.rhymes
    ])

    /// Skills whose name already is the game's (the suggestion's detail line names the game alone).
    private static let namedBySkill: Set<String> = [LearningSkill.opposites, LearningSkill.oddOneOut, LearningSkill.rhymes]

    private static let shapeNames: [String: String] = [
        "circle": "catch_shape_circle", "square": "catch_shape_square", "triangle": "catch_shape_triangle",
        "star": "catch_shape_star", "heart": "catch_shape_heart", "rectangle": "catch_shape_rectangle",
        "oval": "catch_shape_oval", "rhombus": "catch_shape_rhombus", "pentagon": "catch_shape_pentagon",
        "hexagon": "catch_shape_hexagon", "trapezoid": "catch_shape_trapezoid"
    ]

    private static let vowelNames: [String: String] = [
        "a": "magic_lab_topic_a", "i": "magic_lab_topic_i", "o": "magic_lab_topic_o",
        "e": "magic_lab_topic_e", "u": "magic_lab_topic_u"
    ]

    // MARK: Colours

    static func color(_ mastery: LearningMastery) -> Color {
        switch mastery {
        case .good: return MinikPretty.color(0x4CC07A)
        case .learning: return MinikPretty.color(0x4A9BEA)
        case .strengthen: return MinikPretty.color(0xF6AD3C)
        case .notEnough: return MinikPretty.color(0xC4C8D4)
        }
    }

    /// Soft cell backgrounds for the letters board.
    static func softColor(_ mastery: LearningMastery) -> Color {
        switch mastery {
        case .good: return MinikPretty.color(0xD9F3E2)
        case .learning: return MinikPretty.color(0xDCEBFC)
        case .strengthen: return MinikPretty.color(0xFDE9C8)
        case .notEnough: return MinikPretty.color(0xECEDF2)
        }
    }

    static func textColor(_ mastery: LearningMastery) -> Color {
        switch mastery {
        case .good: return MinikPretty.color(0x2E9E57)
        case .learning: return MinikPretty.color(0x2B7FD0)
        case .strengthen: return MinikPretty.color(0xC9790E)
        case .notEnough: return MinikPretty.color(0x8A8FA0)
        }
    }

    static let grey = MinikPretty.color(0x8A8FA0)
    static let greyDark = MinikPretty.color(0x6B7088)
    static let rowText = MinikPretty.color(0x4A4F68)
    static let subtitle = MinikPretty.color(0x5B6079)
    /// Android pretty_purple_text.
    static let purpleText = MinikPretty.color(0x6A55D6)
}
