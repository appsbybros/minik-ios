import Foundation

// The Magic Lab's units, records and saved progress (Hebrew course). Android magiclab/LabProgress.kt.

/// How many tasks make a unit and how many of them the child must get right alone (first try, no hint) to move
/// on. The owner's plan asks for 5 to 8 tasks a unit and for these numbers to be settable later.
struct LabConfig: Hashable, Sendable {
    var unitSize = 6
    var passAlone = 4
    var challengeSize = 8
    /// Wrong tries before the right answer is shown as a hint.
    var hintAfter = 2
    /// Words not asked again within this many tasks.
    var recentSize = 10

    func unitSize(_ topic: LabTopic) -> Int { topic == .challenge ? challengeSize : unitSize }

    /// Tasks right alone needed to pass a unit of `topic` (the challenge is always passed: no failing).
    func passFor(_ topic: LabTopic) -> Int {
        topic == .challenge ? 0 : Int((Double(passAlone * unitSize(topic)) / Double(unitSize)).rounded(.up))
    }
}

/// One topic's record: tasks done, right alone, right with a hint, and all tries (taps on an answer).
struct TopicStats: Hashable, Sendable {
    var tasks = 0
    var alone = 0
    var helped = 0
    var tries = 0

    /// The topic's stars, 1 to 3, by the share of tasks done alone (0 before any task).
    var stars: Int {
        if tasks == 0 { return 0 }
        if Double(alone) >= 0.85 * Double(tasks) { return 3 }
        if Double(alone) >= 0.6 * Double(tasks) { return 2 }
        return 1
    }

    func plus(_ o: TaskOutcome) -> TopicStats {
        TopicStats(tasks: tasks + 1, alone: alone + (o.alone ? 1 : 0), helped: helped + (o.helped ? 1 : 0), tries: tries + o.tries)
    }
}

/// An item the child met: times asked, and times with a mistake (the plan: practise more what is hard).
struct ItemStats: Hashable, Sendable {
    var seen = 0
    var missed = 0
}

/// What happened in one task. `alone`: right on the first try with no hint; `helped`: a hint was used.
struct TaskOutcome: Hashable, Sendable {
    let key: String
    let tries: Int
    let helped: Bool

    var alone: Bool { tries == 1 && !helped }
}

/// Item keys never hold the separators (Android LabProgress.safeKey, shared by the English course).
enum LabSafeKey {
    static func of(_ key: String) -> String {
        String(key.map { ";,:/=".contains($0) ? "_" : $0 })
    }
}

/// The child's Magic Lab progress (per child, saved after every task): the place on the main path (topic, stage
/// and the task in the unit), lessons seen, topics done, the record of each topic and of each word, the last
/// words asked, and the "names under pictures" choice. Practising again never moves the main path.
struct LabProgress: Hashable, Sendable {
    var topic = 0
    var stage = 0
    var unitTasks = 0
    var unitAlone = 0
    var taught: Set<LabTopic> = []
    var done: Set<LabTopic> = []
    var topics: [LabTopic: TopicStats] = [:]
    var items: [String: ItemStats] = [:]
    var recent: [String] = []
    var namesUnderPictures = true
    var stars = 0
    var alone = 0
    var helped = 0
    var tries = 0
    var tasks = 0

    /// The topic on the main path; nil when the whole lab (the challenge too) is done.
    var current: LabTopic? { LabTopic(rawValue: topic) }
    var started: Bool { tasks > 0 || !taught.isEmpty }
    var finished: Bool { current == nil }

    /// A topic the child may open: done, or the current one.
    func reached(_ t: LabTopic) -> Bool { done.contains(t) || t.ordinal <= topic }

    func stats(_ t: LabTopic) -> TopicStats { topics[t] ?? TopicStats() }

    /// 2: the shin and sin part (LabTopic.shin) after the shva. The place on the path ("t") is the topic's number,
    /// so a version 1 place after the shva moves one on: the child stays where they were, and the new part is open
    /// in the book for them to catch up on.
    static let version = 2

    /// Topics added after version 1 and where (each moves the places at or after it one on).
    private static let addedIn2 = [LabTopic.shin.ordinal]

    /// A place on the path saved by `version` as it is now.
    static func migrateTopic(_ topic: Int, version: Int) -> Int {
        var t = topic
        if version < 2 {
            for at in addedIn2 where t >= at { t += 1 }
        }
        return t
    }

    static func safeKey(_ key: String) -> String { LabSafeKey.of(key) }

    private static func keys(_ set: Set<LabTopic>) -> String {
        set.sorted { $0.ordinal < $1.ordinal }.map(\.key).joined(separator: ",")
    }

    func serialize() -> String {
        var out = "v=\(Self.version);lang=he"
        out += ";t=\(topic);s=\(stage)"
        out += ";ut=\(unitTasks);ua=\(unitAlone)"
        out += ";taught=" + Self.keys(taught)
        out += ";done=" + Self.keys(done)
        out += ";st=" + topics.sorted { $0.key.ordinal < $1.key.ordinal }
            .map { "\($0.key.key):\($0.value.tasks)/\($0.value.alone)/\($0.value.helped)/\($0.value.tries)" }
            .joined(separator: ",")
        out += ";it=" + items.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value.seen)/\($0.value.missed)" }.joined(separator: ",")
        out += ";rc=" + recent.joined(separator: ",")
        out += ";names=\(namesUnderPictures ? 1 : 0)"
        out += ";stars=\(stars);alone=\(alone);helped=\(helped)"
        out += ";tries=\(tries);tasks=\(tasks)"
        return out
    }

    static func parse(_ text: String?) -> LabProgress {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return LabProgress() }
        let m = LabSerial.fields(text)
        func int(_ k: String) -> Int { m[k].flatMap { Int($0) } ?? 0 }
        func topicSet(_ k: String) -> Set<LabTopic> {
            Set((m[k] ?? "").split(separator: ",", omittingEmptySubsequences: false).compactMap { LabTopic.byKey(String($0)) })
        }
        var stats: [LabTopic: TopicStats] = [:]
        for entry in LabSerial.list(m["st"]) {
            let parts = entry.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 2, let t = LabTopic.byKey(parts[0]) else { continue }
            let n = LabSerial.numbers(parts[1])
            stats[t] = TopicStats(tasks: n[0], alone: n[1], helped: n[2], tries: n[3])
        }
        var items: [String: ItemStats] = [:]
        for entry in LabSerial.list(m["it"]) {
            guard let i = entry.lastIndex(of: ":"), i != entry.startIndex else { continue }
            let n = LabSerial.numbers(String(entry[entry.index(after: i)...]))
            items[String(entry[..<i])] = ItemStats(seen: n[0], missed: n[1])
        }
        let version = m["v"].flatMap { Int($0) } ?? 1
        let count = LabTopic.allCases.count
        let topic = min(max(migrateTopic(max(int("t"), 0), version: version), 0), count)
        let stage = topic < count ? min(max(int("s"), 0), LabTopic.allCases[topic].stages - 1) : 0
        return LabProgress(
            topic: topic, stage: stage,
            unitTasks: max(int("ut"), 0), unitAlone: max(int("ua"), 0),
            taught: topicSet("taught"), done: topicSet("done"), topics: stats, items: items,
            recent: LabSerial.list(m["rc"]),
            namesUnderPictures: m["names"] != "0",
            stars: int("stars"), alone: int("alone"), helped: int("helped"), tries: int("tries"), tasks: int("tasks")
        )
    }
}

/// Android's "k=v;k=v" progress strings, read the same way by both courses.
enum LabSerial {
    static func fields(_ text: String) -> [String: String] {
        var m: [String: String] = [:]
        for part in text.split(separator: ";", omittingEmptySubsequences: false) {
            guard let i = part.firstIndex(of: "="), i != part.startIndex else { continue }
            m[String(part[..<i])] = String(part[part.index(after: i)...])
        }
        return m
    }

    /// The non-blank entries of a comma list.
    static func list(_ value: String?) -> [String] {
        (value ?? "").split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// "1/2/3" as numbers (0 for a missing or bad one), padded to four.
    static func numbers(_ value: String) -> [Int] {
        var n = value.split(separator: "/", omittingEmptySubsequences: false).map { Int($0) ?? 0 }
        while n.count < 4 { n.append(0) }
        return n
    }
}

/// What a finished task changed: nothing yet, or the end of a unit (and maybe a new stage or topic).
struct UnitEnd: Hashable, Sendable {
    let passed: Bool
    /// The stage that was passed (a level for words and sentences) and the topic it belongs to.
    let topic: LabTopic
    let stageUp: Bool
    let topicDone: Bool
    let challengeWon: Bool
    /// Stars (tasks right alone) in the unit, of `size`.
    let stars: Int
    let size: Int
}

enum LabRules {
    /// Stages read aloud for the child (the target's sound is said on its own); the rest are done alone.
    static func guided(_ topic: LabTopic, _ stage: Int) -> Bool {
        switch topic {
        case .words, .sentences, .challenge: return false
        default: return stage == 0
        }
    }

    /// Records a task's outcome everywhere but the main path (used by both the path and practising again).
    static func record(_ p: LabProgress, topic: LabTopic, _ o: TaskOutcome, config: LabConfig, onPath: Bool) -> LabProgress {
        let key = LabProgress.safeKey(o.key)
        let item = p.items[key] ?? ItemStats()
        var next = p
        next.items[key] = ItemStats(seen: item.seen + 1, missed: item.missed + (o.alone ? 0 : 1))
        next.recent = Array((p.recent.filter { $0 != key } + [key]).suffix(config.recentSize))
        if onPath { next.topics[topic] = p.stats(topic).plus(o) }
        next.stars = p.stars + (o.alone ? 1 : 0)
        next.alone = p.alone + (o.alone ? 1 : 0)
        next.helped = p.helped + (o.helped ? 1 : 0)
        next.tries = p.tries + o.tries
        next.tasks = p.tasks + 1
        return next
    }

    /// A task on the main path is done: records it and moves the unit on. At the end of a unit with enough tasks
    /// right alone the stage is passed (the next level, or the next topic after the last stage); with fewer, the
    /// stage goes on with a new unit. Nothing is ever taken back.
    static func afterTask(_ p: LabProgress, _ o: TaskOutcome, config: LabConfig = LabConfig()) -> (LabProgress, UnitEnd?) {
        guard let topic = p.current else { return (record(p, topic: .challenge, o, config: config, onPath: false), nil) }
        var next = record(p, topic: topic, o, config: config, onPath: true)
        let tasks = p.unitTasks + 1
        let alone = p.unitAlone + (o.alone ? 1 : 0)
        let size = config.unitSize(topic)
        if tasks < size {
            next.unitTasks = tasks
            next.unitAlone = alone
            return (next, nil)
        }
        let passed = alone >= config.passFor(topic)
        var topicDone = false
        next.unitTasks = 0
        next.unitAlone = 0
        if passed {
            if p.stage + 1 >= topic.stages {
                topicDone = true
                next.topic = p.topic + 1
                next.stage = 0
                next.done.insert(topic)
            } else {
                next.stage = p.stage + 1
            }
        }
        return (next, UnitEnd(
            passed: passed, topic: topic, stageUp: passed, topicDone: topicDone,
            challengeWon: topicDone && topic == .challenge, stars: alone, size: size
        ))
    }

    /// The end of a practice unit (practising again): the path does not move. A topic practised from the book that
    /// is open but not done yet (`catchUp`: a topic added before the child's place on the path, as the shin and sin
    /// after the shva were for children already past it) becomes done when the unit has enough tasks right alone,
    /// as on the path; then the unit ends as a topic done (the new magic's video and window).
    static func practiceEnd(
        _ p: LabProgress, topic: LabTopic, alone: Int, size: Int, config: LabConfig = LabConfig(), catchUp: Bool = false
    ) -> (LabProgress, UnitEnd) {
        let learned = catchUp && !p.done.contains(topic) && topic != .challenge && alone >= config.passFor(topic)
        var next = p
        if learned {
            next.done.insert(topic)
            next.taught.insert(topic)
        }
        return (next, UnitEnd(
            passed: true, topic: topic, stageUp: learned, topicDone: learned, challengeWon: false, stars: alone, size: size
        ))
    }
}
