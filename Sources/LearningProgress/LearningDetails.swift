import Foundation

// Android progress/LearningDetails.kt (1013d4b): an area's details, apart from the views (unit tested). Nothing here
// is made up: no answers, no colour.

/// One item on an area's details screen (a letter of the board, a number, a vowel): its answers judged together.
struct LearningItemState: Hashable, Sendable {
    let item: String
    let judgement: LearningJudgement
}

/// One activity of an area: its answers judged together, how many answers there are, and its items to tap.
struct LearningSkillState: Hashable, Sendable {
    let skill: String
    let judgement: LearningJudgement
    let answers: Int
    let items: [LearningItemState]
}

/// A tapped item: its answers in every activity of the area.
struct LearningItemDetail: Sendable {
    let area: LearningArea
    let item: String
    /// Every answer kept, independent or not.
    let tries: Int
    /// Right the first time, the latest independent answers of each activity together (grey below the minimum).
    let judgement: LearningJudgement
    /// Per activity, in the activities' order.
    let bySkill: [(skill: String, judgement: LearningJudgement)]
    let patterns: [LearningMistakePattern]
    /// What its Practice button opens: the latest answer's activity, game and language; nil before any answer.
    let practice: LearningRecommendation?
}

/// Everything an area's details screen shows.
struct LearningAreaDetails: Sendable {
    let area: LearningArea
    let judgement: LearningJudgement
    let trend: LearningTrend?
    /// The letters board (Letters; English): every letter in order, also those never asked (grey). Else empty.
    let board: [LearningItemState]
    let skills: [LearningSkillState]
    /// The mix-ups the games saw, the most frequent first.
    let patterns: [LearningMistakePattern]
    /// Words with repeated mistakes and how many (the Words area only).
    let repeatedWords: [(word: String, mistakes: Int)]
    /// Reading: answers given with the voice's help (the Magic Lab's guided tasks and hints) of all answers.
    let voiceHelped: Int
    let voiceAll: Int
    /// Feelings & sequence, counted without a score: feeling questions answered, stories put in order.
    let feelingAnswers: Int
    let stories: Int
}

enum LearningDetails {
    /// Skills whose items are letters: they are shown on the letters board, not as a list.
    static let letterSkills: Set<String> = [
        LearningSkill.letterByEar, LearningSkill.printCursive, LearningSkill.upperLower,
        LearningSkill.firstLetterPicture, LearningSkill.firstLetter, LearningSkill.sameFirstLetter,
        LearningSkill.lastLetter
    ]

    /// Skills whose items are words: too many to list; their repeated mistakes are listed instead.
    static let wordSkills: Set<String> = [
        LearningSkill.readWord, LearningSkill.wordPicture, LearningSkill.buildWord, LearningSkill.letterOrder,
        LearningSkill.opposites, LearningSkill.oddOneOut, LearningSkill.rhymes
    ]

    /// Skills with one item only (it would repeat the activity's own row).
    private static let singleSkills: Set<String> = [
        LearningSkill.storeCount, LearningSkill.coins, LearningSkill.subtraction, LearningSkill.dagesh,
        LearningSkill.shva, LearningSkill.shinSin, LearningSkill.readWords, LearningSkill.readSentences
    ]

    /// The activities in a fixed order (letters, words, reading, numbers, feelings), whatever order they came in.
    static let skillOrder: [String] = [
        LearningSkill.letterByEar, LearningSkill.printCursive, LearningSkill.upperLower, LearningSkill.firstLetter,
        LearningSkill.firstLetterPicture, LearningSkill.sameFirstLetter, LearningSkill.lastLetter,
        LearningSkill.readWord, LearningSkill.wordPicture, LearningSkill.buildWord, LearningSkill.letterOrder,
        LearningSkill.opposites, LearningSkill.oddOneOut,
        LearningSkill.vowels, LearningSkill.dagesh, LearningSkill.shva, LearningSkill.shinSin, LearningSkill.readWords,
        LearningSkill.readSentences, LearningSkill.syllables, LearningSkill.rhymes,
        LearningSkill.numberByEar, LearningSkill.count, LearningSkill.storeCount, LearningSkill.numberOrder,
        LearningSkill.skipCount, LearningSkill.compare, LearningSkill.coins, LearningSkill.subtraction,
        LearningSkill.shapes, LearningSkill.patterns,
        LearningSkill.feelings, LearningSkill.storyOrder
    ]

    /// Items in their natural order: numbers by value, the vowels, ranges and steps as the games go.
    private static let itemOrder = [
        "a", "i", "o", "e", "u", "1-10", "11-20", "21+", "down", "objects", "numbers", "big", "AB", "AAB", "ABB", "ABC"
    ]

    /// Android CatchRules.HEBREW, with the final forms after their letters (HEBREW_ALL).
    static let hebrewBoard: [String] = {
        let finals: [Character: Character] = ["כ": "ך", "מ": "ם", "נ": "ן", "פ": "ף", "צ": "ץ"]
        return "אבגדהוזחטיכלמנסעפצקרשת".flatMap { letter -> [String] in
            [String(letter)] + (finals[letter].map { [String($0)] } ?? [])
        }
    }()

    static let englishBoard: [String] = "abcdefghijklmnopqrstuvwxyz".map { String($0) }

    /// The letters board of `area`: א–ת with the finals after their letters, or A–Z (kept small, as recorded).
    static func boardOf(_ area: LearningArea, englishOnly: Bool) -> [String] {
        switch area {
        case .english: return englishBoard
        case .letters: return englishOnly ? englishBoard : hebrewBoard
        default: return []
        }
    }

    private static func skillRank(_ skill: String) -> Int {
        skillOrder.firstIndex(of: skill) ?? Int.max
    }

    private static func judged(_ profile: LearningProfile, _ keys: [LearningItem], config: LearningConfig)
        -> LearningJudgement {
        LearningRules.judge(keys.flatMap { LearningRules.window(profile.attempts($0), config: config) }, config: config)
    }

    /// The letter's keys in every letter activity of `area` (English letters in either case).
    static func letterKeys(_ profile: LearningProfile, area: LearningArea, letter: String) -> [LearningItem] {
        profile.itemsOf(area).filter { letterSkills.contains($0.skill) && $0.item.lowercased() == letter.lowercased() }
    }

    /// Android's itemOrder comparator: numbers by value, then the known order, then the text.
    private static func itemPrecedes(_ lhs: LearningItem, _ rhs: LearningItem) -> Bool {
        let ln = Int(lhs.item) ?? Int.max
        let rn = Int(rhs.item) ?? Int.max
        if ln != rn { return ln < rn }
        let li = itemOrder.firstIndex(of: lhs.item) ?? Int.max
        let ri = itemOrder.firstIndex(of: rhs.item) ?? Int.max
        if li != ri { return li < ri }
        return lhs.item < rhs.item
    }

    static func details(
        _ profile: LearningProfile,
        area: LearningArea,
        englishOnly: Bool,
        config: LearningConfig = .default
    ) -> LearningAreaDetails {
        let keys = profile.itemsOf(area)
        let board = boardOf(area, englishOnly: englishOnly).map {
            LearningItemState(item: $0, judgement: judged(profile, letterKeys(profile, area: area, letter: $0), config: config))
        }
        var skillNames: [String] = []
        var bySkill: [String: [LearningItem]] = [:]
        for key in keys {
            if bySkill[key.skill] == nil { skillNames.append(key.skill) }
            bySkill[key.skill, default: []].append(key)
        }
        let skills = skillNames
            .learningStableSorted { skillRank($0) < skillRank($1) }
            .map { skill -> LearningSkillState in
                let items = bySkill[skill] ?? []
                let unlisted = letterSkills.contains(skill) || wordSkills.contains(skill) || singleSkills.contains(skill)
                    || skill == LearningSkill.feelings || skill == LearningSkill.storyOrder
                let listed = unlisted ? [] : items.learningStableSorted(by: itemPrecedes).map {
                    LearningItemState(item: $0.item, judgement: judged(profile, [$0], config: config))
                }
                return LearningSkillState(
                    skill: skill,
                    judgement: judged(profile, items, config: config),
                    answers: items.reduce(0) { $0 + profile.attempts($1).count },
                    items: listed
                )
            }
        var seenPatterns: Set<String> = []
        let patterns = keys.flatMap { LearningRules.patterns(profile, $0, config: config) }
            .learningStableSorted { $0.times > $1.times }
            .filter { pattern in
                let pair = [pattern.item.item, pattern.chosen].sorted().joined(separator: "\u{1F}")
                return seenPatterns.insert(pair + "\u{1E}" + pattern.item.skill).inserted
            }
            .prefix(config.detailsListed)
        var words: [(word: String, mistakes: Int)] = []
        if area == .words {
            var order: [String] = []
            var counts: [String: Int] = [:]
            for key in keys where wordSkills.contains(key.skill)
                && LearningRules.judgeItem(profile, key, config: config).mastery != .good {
                if counts[key.item] == nil { order.append(key.item) }
                counts[key.item, default: 0] += profile.attempts(key).suffix(config.patternLookback).filter { !$0.right }.count
            }
            words = order.map { (word: $0, mistakes: counts[$0] ?? 0) }
                .filter { $0.mistakes >= config.repeatedMistakes }
                .learningStableSorted { $0.mistakes > $1.mistakes }
            words = Array(words.prefix(config.detailsListed))
        }
        let reading = area == .reading ? keys.flatMap { profile.attempts($0) } : []
        let feelings = keys.filter { $0.skill == LearningSkill.feelings }.flatMap { profile.attempts($0) }
        return LearningAreaDetails(
            area: area,
            judgement: LearningRules.judgeArea(profile, area, config: config),
            trend: LearningRules.trend(profile, area, config: config),
            board: board,
            skills: skills,
            patterns: Array(patterns),
            repeatedWords: words,
            voiceHelped: reading.filter(\.helped).count,
            voiceAll: reading.count,
            feelingAnswers: feelings.filter(\.firstTry).count,
            stories: keys.filter { key in
                key.skill == LearningSkill.storyOrder && profile.attempts(key).contains(where: \.right)
            }.count
        )
    }

    /// A letter of the board (`skill` nil: every letter activity of the area) or one item of one activity.
    static func item(
        _ profile: LearningProfile,
        area: LearningArea,
        item: String,
        skill: String?,
        config: LearningConfig = .default
    ) -> LearningItemDetail {
        let asked: [LearningItem]
        if let skill {
            asked = [LearningItem(area: area, skill: skill, item: item)]
        } else {
            asked = letterKeys(profile, area: area, letter: item)
        }
        let keys = asked.filter { !profile.attempts($0).isEmpty }
        let bySkill = keys.learningStableSorted { skillRank($0.skill) < skillRank($1.skill) }
            .map { (skill: $0.skill, judgement: judged(profile, [$0], config: config)) }
        let patterns = keys.flatMap { LearningRules.patterns(profile, $0, config: config) }
            .learningStableSorted { $0.times > $1.times }
        let latest = keys.flatMap { key in profile.attempts(key).map { (key, $0) } }.learningFirstMax { $0.1.time }
        var practice: LearningRecommendation?
        if let latest, let game = LearningGame.byKey(latest.1.game) {
            let key = latest.0
            let last = latest.1
            let pattern = patterns.first { $0.item == key }
            practice = LearningRecommendation(
                area: area, skill: key.skill, items: [key.item] + (pattern.map { [$0.chosen] } ?? []),
                pattern: pattern, game: game, lang: last.lang, score: 0
            )
        }
        return LearningItemDetail(
            area: area, item: item, tries: keys.reduce(0) { $0 + profile.attempts($1).count },
            judgement: judged(profile, keys, config: config), bySkill: bySkill, patterns: patterns, practice: practice
        )
    }
}
