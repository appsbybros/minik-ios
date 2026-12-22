import Foundation

/// Every number the judgement uses, in one place (Android LearningConfig). The starting values are the owner's
/// (2026-12-16); they are a first guess, not a validated measure, and can be changed here.
///
/// The owner asked to judge what the child knows NOW, so only the last `window` independent answers of an item count,
/// all with the same weight, and a recommendation disappears as soon as those show the child knows it.
struct LearningConfig: Hashable, Sendable {
    /// Independent answers an item (or an area) needs before it is judged; fewer: grey, "not enough information".
    var minTries = 5
    /// How many of the item's latest independent answers are judged.
    var window = 10
    /// Right first time, in percent: from `good` "good command" (soft green), from `learning` "learning" (soft blue).
    var good = 85
    var learning = 60
    /// Below `learning` it is "worth strengthening" (soft orange) only with at least this many recent mistakes.
    var minRecentMistakes = 3
    /// A mistake pattern: the same wrong choice for the same right answer at least this many times...
    var patternMin = 3
    /// ...among the item's latest answers (independent or not).
    var patternLookback = 20
    /// Answers kept per item (older ones are dropped, so the record cannot grow without limit).
    var keepPerItem = 30
    /// The trend: "at first" is the area's first `trendFirst` independent answers...
    var trendFirst = 20
    /// ...shown once at least this many more independent answers came after them.
    var trendMinMore = 20
    var maxRecommendations = 3
    /// An area's details: a word is listed under "repeated mistakes" with this many wrong answers among its latest
    /// `patternLookback` (and while it is not known well).
    var repeatedMistakes = 2
    /// An area's details: at most this many mix-ups and words are listed.
    var detailsListed = 6
    /// Letters or numbers named together in one recommendation ("ב׳ ו-כ׳").
    var itemsPerRecommendation = 2
    /// The two small cards (accuracy, practice time) look at this many days.
    var statsDays = 30

    static let `default` = LearningConfig()
}

/// The four states of the screen. No red and no "failed": a single mistake never makes `strengthen`.
enum LearningMastery: Hashable, Sendable, CaseIterable {
    case good
    case learning
    case strengthen
    case notEnough
}

/// A judgement: `percent` right first time among the `tries` judged (nil when there are not enough).
struct LearningJudgement: Hashable, Sendable {
    let mastery: LearningMastery
    let percent: Int?
    let tries: Int
    let mistakes: Int
}

/// In the games, `chosen` was picked `times` times when `item` was the answer.
struct LearningMistakePattern: Hashable, Sendable {
    let item: LearningItem
    let chosen: String
    let times: Int
}

/// "At first X%, now Y%" for an area.
struct LearningTrend: Hashable, Sendable {
    let firstPercent: Int
    let nowPercent: Int
}

/// One area's card. `practised`: any answer at all (otherwise "not practised yet", never 0%).
struct LearningAreaSummary: Hashable, Sendable {
    let area: LearningArea
    let practised: Bool
    let judgement: LearningJudgement
    /// Items worth strengthening, the weakest first.
    let weak: [LearningItem]
    /// How many items are known well.
    let goodItems: Int
    let trend: LearningTrend?
}

/// A practice suggestion from the child's own answers: `items` of one `skill` (one or two, the weakest first; two when
/// the games mixed them up, `pattern`), opened in `game`, practised in `lang` ("he" or "en").
struct LearningRecommendation: Hashable, Sendable {
    let area: LearningArea
    let skill: String
    let items: [String]
    let pattern: LearningMistakePattern?
    let game: LearningGame
    let lang: String
    let score: Int
}

extension Sequence {
    /// Kotlin's sortedWith: a stable sort (equal elements keep their order).
    func learningStableSorted(by areInIncreasingOrder: (Element, Element) -> Bool) -> [Element] {
        enumerated()
            .sorted { lhs, rhs in
                if areInIncreasingOrder(lhs.element, rhs.element) { return true }
                if areInIncreasingOrder(rhs.element, lhs.element) { return false }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    /// Kotlin's maxByOrNull: the first element with the largest value.
    func learningFirstMax<Value: Comparable>(by value: (Element) -> Value) -> Element? {
        var best: (element: Element, value: Value)?
        for element in self {
            let v = value(element)
            if let current = best, !(v > current.value) { continue }
            best = (element, v)
        }
        return best?.element
    }
}

/// Android LearningRules: what the screen says, from the child's own answers.
enum LearningRules {
    /// The latest `LearningConfig.window` independent answers: what is judged.
    static func window(_ attempts: [LearningAttempt], config: LearningConfig = .default) -> [LearningAttempt] {
        Array(attempts.filter(\.independent).suffix(config.window))
    }

    static func judge(_ judged: [LearningAttempt], config: LearningConfig = .default) -> LearningJudgement {
        let mistakes = judged.filter { !$0.right }.count
        if judged.count < config.minTries {
            return LearningJudgement(mastery: .notEnough, percent: nil, tries: judged.count, mistakes: mistakes)
        }
        let percent = roundedPercent(judged.filter(\.right).count, of: judged.count)
        let mastery: LearningMastery
        if percent >= config.good {
            mastery = .good
        } else if percent >= config.learning {
            mastery = .learning
        } else if mistakes >= config.minRecentMistakes {
            mastery = .strengthen
        } else {
            mastery = .learning
        }
        return LearningJudgement(mastery: mastery, percent: percent, tries: judged.count, mistakes: mistakes)
    }

    /// Kotlin's (100.0 * part / whole).roundToInt() for the positive values here (half up).
    static func roundedPercent(_ part: Int, of whole: Int) -> Int {
        Int((100.0 * Double(part) / Double(whole)).rounded())
    }

    static func judgeItem(_ profile: LearningProfile, _ item: LearningItem, config: LearningConfig = .default) -> LearningJudgement {
        judge(window(profile.attempts(item), config: config), config: config)
    }

    /// An area: every item's judged answers together.
    static func judgeArea(_ profile: LearningProfile, _ area: LearningArea, config: LearningConfig = .default) -> LearningJudgement {
        judge(profile.itemsOf(area).flatMap { window(profile.attempts($0), config: config) }, config: config)
    }

    /// The mistake patterns of `item`, the most frequent first; none once the item is known well.
    static func patterns(_ profile: LearningProfile, _ item: LearningItem, config: LearningConfig = .default) -> [LearningMistakePattern] {
        if judgeItem(profile, item, config: config).mastery == .good { return [] }
        var order: [String] = []
        var counts: [String: Int] = [:]
        for attempt in profile.attempts(item).suffix(config.patternLookback) {
            guard !attempt.right, let chosen = attempt.chosen, chosen != item.item else { continue }
            if counts[chosen] == nil { order.append(chosen) }
            counts[chosen, default: 0] += 1
        }
        return order
            .filter { (counts[$0] ?? 0) >= config.patternMin }
            .map { LearningMistakePattern(item: item, chosen: $0, times: counts[$0] ?? 0) }
            .learningStableSorted { $0.times > $1.times }
    }

    static func trend(_ profile: LearningProfile, _ area: LearningArea, config: LearningConfig = .default) -> LearningTrend? {
        guard let history = profile.areas[area],
              history.firstTotal >= config.trendFirst,
              history.independent >= config.trendFirst + config.trendMinMore,
              let now = judgeArea(profile, area, config: config).percent else { return nil }
        return LearningTrend(firstPercent: roundedPercent(history.firstRight, of: history.firstTotal), nowPercent: now)
    }

    static func summary(_ profile: LearningProfile, _ area: LearningArea, config: LearningConfig = .default) -> LearningAreaSummary {
        let items = profile.itemsOf(area)
        let judged = items.map { ($0, judgeItem(profile, $0, config: config)) }
        let weak = judged
            .filter { $0.1.mastery == .strengthen }
            .learningStableSorted { lhs, rhs in
                if lhs.1.mistakes != rhs.1.mistakes { return lhs.1.mistakes > rhs.1.mistakes }
                return lastMistake(profile, lhs.0) > lastMistake(profile, rhs.0)
            }
            .map(\.0)
        return LearningAreaSummary(
            area: area,
            practised: items.contains { !profile.attempts($0).isEmpty },
            judgement: judgeArea(profile, area, config: config),
            weak: weak,
            goodItems: judged.filter { $0.1.mastery == .good }.count,
            trend: trend(profile, area, config: config)
        )
    }

    static func lastMistake(_ profile: LearningProfile, _ item: LearningItem) -> Int64 {
        profile.attempts(item).last { !$0.right }?.time ?? 0
    }

    /// Up to `LearningConfig.maxRecommendations` suggestions, at most one per area, only from items worth
    /// strengthening (never made up when there is not enough to go on). Per area the skill with the most recent
    /// mistakes wins; it names its weakest item, and the one the games mixed it up with (or the next weakest).
    static func recommendations(
        _ profile: LearningProfile,
        areas: [LearningArea] = LearningArea.allCases,
        config: LearningConfig = .default
    ) -> [LearningRecommendation] {
        var perArea: [LearningRecommendation] = []
        for area in areas {
            let weak = profile.itemsOf(area).compactMap { item -> (LearningItem, LearningJudgement)? in
                let judgement = judgeItem(profile, item, config: config)
                return judgement.mastery == .strengthen ? (item, judgement) : nil
            }
            if weak.isEmpty { continue }
            var skillOrder: [String] = []
            var bySkill: [String: [(LearningItem, LearningJudgement)]] = [:]
            for entry in weak {
                if bySkill[entry.0.skill] == nil { skillOrder.append(entry.0.skill) }
                bySkill[entry.0.skill, default: []].append(entry)
            }
            let candidates = skillOrder.compactMap { skill -> (LearningRecommendation, Int64)? in
                let sorted = (bySkill[skill] ?? []).learningStableSorted { lhs, rhs in
                    if lhs.1.mistakes != rhs.1.mistakes { return lhs.1.mistakes > rhs.1.mistakes }
                    return lastMistake(profile, lhs.0) > lastMistake(profile, rhs.0)
                }
                guard let first = sorted.first?.0 else { return nil }
                let pattern = patterns(profile, first, config: config).first
                var names = [first.item]
                if let pattern { names.append(pattern.chosen) }
                for (item, _) in sorted.dropFirst() {
                    if names.count >= config.itemsPerRecommendation { break }
                    if !names.contains(item.item) { names.append(item.item) }
                }
                let named = Array(names.prefix(config.itemsPerRecommendation))
                let keys = named.map { LearningItem(area: area, skill: skill, item: $0) }
                let last = keys.flatMap { profile.attempts($0) }.learningFirstMax { $0.time }
                let score = keys.reduce(0) { $0 + judgeItem(profile, $1, config: config).mistakes }
                guard let last, let game = LearningGame.byKey(last.game) else { return nil }
                let recommendation = LearningRecommendation(
                    area: area, skill: skill, items: named,
                    pattern: pattern.flatMap { named.contains($0.chosen) ? $0 : nil },
                    game: game, lang: last.lang, score: score
                )
                return (recommendation, last.time)
            }
            let best = candidates.learningStableSorted { lhs, rhs in
                if lhs.0.score != rhs.0.score { return lhs.0.score > rhs.0.score }
                return lhs.1 > rhs.1
            }.first
            if let best { perArea.append(best.0) }
        }
        func latestMistake(_ r: LearningRecommendation) -> Int64 {
            r.items.map { lastMistake(profile, LearningItem(area: r.area, skill: r.skill, item: $0)) }.max() ?? 0
        }
        let ranked = perArea.learningStableSorted { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return latestMistake(lhs) > latestMistake(rhs)
        }
        // A number heard in English is in Math and in English: the same suggestion is shown once.
        var seen: [(String, Set<String>, String)] = []
        var distinct: [LearningRecommendation] = []
        for r in ranked {
            let key = (r.skill, Set(r.items), r.lang)
            if seen.contains(where: { $0.0 == key.0 && $0.1 == key.1 && $0.2 == key.2 }) { continue }
            seen.append(key)
            distinct.append(r)
        }
        return Array(distinct.prefix(config.maxRecommendations))
    }
}
