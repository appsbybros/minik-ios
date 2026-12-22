import Foundation

/// What each game's answer means for the learning record (Android progress/LearningAnswers.kt and
/// EnglishLabAnswers.kt): its area, skill and item, and what a wrong answer picked. Plain functions of plain values,
/// unit tested; a game builds its answer here and hands it to `LearningRecorder.record(_:)`.
///
/// The games not on iOS yet (Catch, Magic Lab, Big · Small · Equal, the bridges, Syllables, Rhymes, Opposites, Odd
/// One Out, Cinema) have their functions here already, taking the values their Android tasks carry, so each port
/// only calls one of them: see docs/plus-progress-ios-handoff.md, "What each new game reports".
enum LearningAnswers {
    /// Letters, words and reading go to the English card while the child learns English in Minik Plus; Minik Plus
    /// English has no English card (there the Letters card is the English letters).
    static func languageArea(_ area: LearningArea, hebrew: Bool, englishOnly: Bool) -> LearningArea {
        if !hebrew && !englishOnly && [.letters, .words, .reading].contains(area) { return .english }
        return area
    }

    /// "he" when the question was in Hebrew (never in Minik Plus English), else "en".
    static func lang(hebrew: Bool, englishOnly: Bool) -> String {
        hebrew && !englishOnly ? "he" : "en"
    }

    // MARK: Catch the Letters, Letter Forms, Catch the Numbers, Catch the Shapes

    enum CatchGame: Hashable, Sendable {
        case letters
        case forms
        case numbers
        case shapes
    }

    /// A tap on a flying Minik (Android catchAnswer). `target`: the task's target id; `chosenID`: the id of the Minik
    /// tapped (nil or the target when right). `modeHebrew`: the letters game is in Hebrew (letters and forms).
    /// `isCount`: the numbers game's "count the objects" prompt. `isMeet`: the letter forms' introduction, which shows
    /// the answer at the top, so it counts as helped. `firstTry`: no wrong tap before it in this task. `spokenHebrew`:
    /// the game speaks Hebrew (the child learns Hebrew). A number or shape said in English counts for Math and for
    /// English in Minik Plus (the owner, 2026-12-16).
    static func catchAnswer(
        game: CatchGame, target: String, chosenID: String?, right: Bool, modeHebrew: Bool, isCount: Bool,
        isMeet: Bool, level: Int, firstTry: Bool, spokenHebrew: Bool, englishOnly: Bool, responseMs: Int64 = -1
    ) -> LearningAnswer {
        let hebrew: Bool
        switch game {
        case .letters, .forms: hebrew = modeHebrew
        case .numbers, .shapes: hebrew = spokenHebrew && !englishOnly
        }
        let heardInEnglish = !hebrew && !englishOnly
        let learningGame: LearningGame
        let areas: [LearningArea]
        let skill: String
        switch game {
        case .letters:
            learningGame = .catchLetters
            areas = [languageArea(.letters, hebrew: hebrew, englishOnly: englishOnly)]
            skill = LearningSkill.letterByEar
        case .forms:
            learningGame = .letterForms
            areas = [languageArea(.letters, hebrew: hebrew, englishOnly: englishOnly)]
            skill = modeHebrew ? LearningSkill.printCursive : LearningSkill.upperLower
        case .numbers:
            learningGame = .catchNumbers
            areas = !isCount && heardInEnglish ? [.math, .english] : [.math]
            skill = isCount ? LearningSkill.count : LearningSkill.numberByEar
        case .shapes:
            learningGame = .catchShapes
            areas = heardInEnglish ? [.math, .english] : [.math]
            skill = LearningSkill.shapes
        }
        return LearningAnswer(
            game: learningGame, areas: areas, skill: skill, item: target, right: right, firstTry: firstTry,
            helped: isMeet, lang: hebrew ? "he" : "en", chosen: right ? nil : chosenID, level: level,
            responseMs: firstTry ? responseMs : -1
        )
    }

    // MARK: The Magic Lab (Hebrew) and the English Magic Lab

    /// A choice in the Hebrew Magic Lab (Android labAnswer). The lab's port works out `skill` and `item` with
    /// Android's labSkill (a vowel by its sound: item "a", "i", "o", "e", "u"; else the topic's skill as its own
    /// item: dagesh, shva, shin_sin, read_words, read_sentences) and `chosen` (the vowel heard in a wrong option for
    /// vowels, else the option's picture or text). `helped`: the hint glowed, or the speaker said the sound while
    /// reading alone; a guided task counts as helped too.
    static func labAnswer(
        skill: String, item: String, right: Bool, chosen: String?, firstTry: Bool, helped: Bool, guided: Bool,
        level: Int = 0
    ) -> LearningAnswer {
        LearningAnswer(
            game: .magicLab, areas: [.reading], skill: skill, item: item, right: right, firstTry: firstTry,
            helped: helped || guided, lang: "he", chosen: right ? nil : chosen, level: level
        )
    }

    /// The English Magic Lab's topics (Android EnTopic), for `englishLabSkill`.
    enum EnglishLabTopic: Hashable, Sendable {
        case caseLetters
        case letterSounds
        case beginning
        case ending
        case shortVowels
        case digraphs
        case sentences
        case other
    }

    /// Android EnglishLabAnswers.skillOf: the area, skill and item of an English lab task. `taskKey`: the task's key
    /// ("topic:item"); `isWordPicture`: the task's kind is WORD_PICTURE.
    static func englishLabSkill(topic: EnglishLabTopic, taskKey: String, isWordPicture: Bool) -> (LearningArea, String, String) {
        let item = taskKey.firstIndex(of: ":").map { String(taskKey[taskKey.index(after: $0)...]) } ?? taskKey
        let words = (LearningArea.reading, LearningSkill.readWords, LearningSkill.readWords)
        switch topic {
        case .caseLetters: return (.letters, LearningSkill.upperLower, item.lowercased())
        case .letterSounds, .beginning, .ending: return (.letters, LearningSkill.letterByEar, item.lowercased())
        case .shortVowels: return (.letters, LearningSkill.letterByEar, item)
        case .digraphs: return isWordPicture ? words : (.letters, LearningSkill.letterByEar, item)
        case .sentences: return (.reading, LearningSkill.readSentences, LearningSkill.readSentences)
        case .other: return words
        }
    }

    /// A choice in the English Magic Lab (Android EnglishLabAnswers.answer). In Minik Plus everything goes to the
    /// English card; in Minik Plus English the letters' tasks go to Letters and the rest to Reading.
    static func englishLabAnswer(
        area: LearningArea, skill: String, item: String, right: Bool, chosen: String?, firstTry: Bool, helped: Bool,
        guided: Bool, englishOnly: Bool, level: Int
    ) -> LearningAnswer {
        LearningAnswer(
            game: .magicLab, areas: [languageArea(area, hebrew: false, englishOnly: englishOnly)], skill: skill,
            item: item, right: right, firstTry: firstTry, helped: helped || guided, lang: "en",
            chosen: right ? nil : chosen, level: level
        )
    }

    // MARK: The letter and word games

    /// The letter and word games (the word screens, Letter Pairs, Letter Bridge, Letter Tower, Letters Soccer) and
    /// the picture games: their area and skill. Opposites and Odd One Out count in Words (the owner, 2026-12-16),
    /// Rhymes in Reading. `item`: a letter, or a word in the language the child learns; `chosen`: what a wrong answer
    /// picked. Saying the word or the letter is the question itself in these games, not help. Letters are kept small
    /// (B and b are one letter).
    static func wordGameAnswer(
        game: LearningGame, item: String, chosen: String?, right: Bool, firstTry: Bool, hebrew: Bool,
        englishOnly: Bool, level: Int = 0
    ) -> LearningAnswer? {
        guard let pair = wordGameSkill(game) else { return nil }
        let (area, skill) = pair
        let letter = area == .letters
        let trimmed = item.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = letter ? trimmed.lowercased() : trimmed
        guard !key.isEmpty else { return nil }
        let picked = chosen
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .map { letter ? $0.lowercased() : $0 }
            .flatMap { !right && !$0.isEmpty && $0 != key ? $0 : nil }
        return LearningAnswer(
            game: game, areas: [languageArea(area, hebrew: hebrew, englishOnly: englishOnly)], skill: skill, item: key,
            right: right, firstTry: firstTry, helped: false, lang: lang(hebrew: hebrew, englishOnly: englishOnly),
            chosen: picked, level: level
        )
    }

    /// The area and skill of a letter, word or picture game (nil for the other games).
    static func wordGameSkill(_ game: LearningGame) -> (LearningArea, String)? {
        switch game {
        case .firstLetterPictures: return (.letters, LearningSkill.firstLetterPicture)
        case .firstLetterChoices: return (.letters, LearningSkill.firstLetter)
        case .letterPairs: return (.letters, LearningSkill.sameFirstLetter)
        case .letterBridge: return (.letters, LearningSkill.lastLetter)
        case .pictureToWord: return (.words, LearningSkill.readWord)
        case .wordToPicture: return (.words, LearningSkill.wordPicture)
        case .buildWord: return (.words, LearningSkill.buildWord)
        case .letterTower, .letterSoccer: return (.words, LearningSkill.letterOrder)
        case .opposites: return (.words, LearningSkill.opposites)
        case .oddOneOut: return (.words, LearningSkill.oddOneOut)
        case .rhymes: return (.reading, LearningSkill.rhymes)
        default: return nil
        }
    }

    // MARK: Math games

    /// Numbers heard in English (Minik Plus, the child learning English) count for Math and English (the owner).
    static func mathAreas(hebrew: Bool, englishOnly: Bool) -> [LearningArea] {
        !hebrew && !englishOnly ? [.math, .english] : [.math]
    }

    /// The step of a number bridge (+1, +2, +5, +10, -1), or nil: its second cell minus its first.
    static func bridgeStep(cells: [String]) -> Int? {
        guard cells.count >= 2, let a = Int(cells[0]), let b = Int(cells[1]) else { return nil }
        return b - a
    }

    /// A shape bridge's pattern, its letters in order of appearance: "AB", "AAB", "ABB", "ABC".
    static func patternOf(_ cells: [String]) -> String {
        var names: [String: Character] = [:]
        var order = 0
        let sequence: [Character] = cells.map { cell in
            if let name = names[cell] { return name }
            let name = Character(UnicodeScalar(UInt8(65 + order)))
            order += 1
            names[cell] = name
            return name
        }
        guard !sequence.isEmpty else { return "" }
        let period = (1...sequence.count).first { p in
            sequence.indices.allSatisfy { sequence[$0] == sequence[$0 % p] }
        } ?? sequence.count
        return String(sequence.prefix(period))
    }

    /// A brick dropped into gap `slot` of a Number or Shape Bridge (Android bridgeAnswer). `cells`: the round's cells
    /// (numbers as text, or the shape tokens); `isShapes`: a shape bridge. Counting by one is judged by the range of
    /// the missing number (or "down"), counting by 2, 5 or 10 by its step, a shape bridge by its pattern.
    static func bridgeAnswer(
        cells: [String], isShapes: Bool, level: Int, slot: Int, chosen: String, firstTry: Bool, hebrew: Bool,
        englishOnly: Bool
    ) -> LearningAnswer? {
        guard cells.indices.contains(slot) else { return nil }
        let target = cells[slot]
        let right = target == chosen
        let language = lang(hebrew: hebrew, englishOnly: englishOnly)
        if isShapes {
            return LearningAnswer(
                game: .shapeBridge, areas: [.math], skill: LearningSkill.patterns, item: patternOf(cells), right: right,
                firstTry: firstTry, helped: false, lang: language, level: level
            )
        }
        guard let step = bridgeStep(cells: cells), let number = Int(target) else { return nil }
        let skip = abs(step) != 1
        let item: String
        if skip {
            item = String(abs(step))
        } else if step < 0 {
            item = "down"
        } else if number <= 10 {
            item = "1-10"
        } else if number <= 20 {
            item = "11-20"
        } else {
            item = "21+"
        }
        return LearningAnswer(
            game: .numberBridge, areas: mathAreas(hebrew: hebrew, englishOnly: englishOnly),
            skill: skip ? LearningSkill.skipCount : LearningSkill.numberOrder, item: item, right: right,
            firstTry: firstTry, helped: false, lang: language, level: level
        )
    }

    /// The Toy Store: the basket checked against the order.
    static func storeCountAnswer(right: Bool, firstTry: Bool, level: Int, hebrew: Bool, englishOnly: Bool) -> LearningAnswer {
        LearningAnswer(
            game: .toyStore, areas: [.math], skill: LearningSkill.storeCount, item: "count", right: right,
            firstTry: firstTry, helped: false, lang: lang(hebrew: hebrew, englishOnly: englishOnly), level: level
        )
    }

    /// The Toy Store: the coins given, the price (paying, an addition) or the change (a subtraction).
    static func storePayAnswer(
        isChange: Bool, target: Int, paid: Int, firstTry: Bool, level: Int, hebrew: Bool, englishOnly: Bool
    ) -> LearningAnswer {
        LearningAnswer(
            game: .toyStore, areas: mathAreas(hebrew: hebrew, englishOnly: englishOnly),
            skill: isChange ? LearningSkill.subtraction : LearningSkill.coins, item: isChange ? "change" : "pay",
            right: paid == target, firstTry: firstTry, helped: false,
            lang: lang(hebrew: hebrew, englishOnly: englishOnly), level: level
        )
    }

    /// Clap the Syllables: the item is the word's number of syllables, a wrong answer keeps the number chosen.
    static func syllablesAnswer(
        count: Int, chosen: Int, firstTry: Bool, guided: Bool, hebrew: Bool, englishOnly: Bool, level: Int
    ) -> LearningAnswer {
        let right = count == chosen
        return LearningAnswer(
            game: .syllables, areas: [languageArea(.reading, hebrew: hebrew, englishOnly: englishOnly)],
            skill: LearningSkill.syllables, item: String(count), right: right, firstTry: firstTry, helped: guided,
            lang: lang(hebrew: hebrew, englishOnly: englishOnly), chosen: right ? nil : String(chosen), level: level
        )
    }

    /// Minik's Cinema: a feeling question (the item is the feeling).
    static func cinemaFeelingAnswer(feeling: String, chosen: String, firstTry: Bool, lang: String) -> LearningAnswer {
        let right = feeling == chosen
        return LearningAnswer(
            game: .cinema, areas: [.feelings], skill: LearningSkill.feelings, item: feeling, right: right,
            firstTry: firstTry, helped: false, lang: lang, chosen: right ? nil : chosen
        )
    }

    /// Minik's Cinema: a story picture put in place (the item is the film).
    static func cinemaOrderAnswer(film: String, right: Bool, firstTry: Bool, lang: String) -> LearningAnswer {
        LearningAnswer(
            game: .cinema, areas: [.feelings], skill: LearningSkill.storyOrder, item: film, right: right,
            firstTry: firstTry, helped: false, lang: lang
        )
    }

    /// A sign put between the squares of Big · Small · Equal. `kind`: the exercise's kind ("objects", "numbers",
    /// "big"); `answer` and `chosen`: the right sign and the sign put ("less", "greater", "equal"). A wrong answer is
    /// saved as "<right sign>_<sign put>", so a sign mixed up again and again shows.
    static func bseAnswer(kind: String, answer: String, chosen: String, firstTry: Bool, level: Int, spokenHebrew: Bool) -> LearningAnswer {
        let right = chosen == answer
        return LearningAnswer(
            game: .bigSmallEqual, areas: [.math], skill: LearningSkill.compare, item: kind.lowercased(), right: right,
            firstTry: firstTry, helped: false, lang: spokenHebrew ? "he" : "en",
            chosen: right ? nil : "\(answer.lowercased())_\(chosen.lowercased())", level: level
        )
    }
}
