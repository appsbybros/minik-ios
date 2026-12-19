import Foundation

// Port of model/ProgressTrend.kt (Android 6b21d6b; new in 8ff9833), statement by statement: ProgressAnswer,
// ProgressTrend and ProgressTopics.
// - Kotlin `data class`es are Hashable structs with the Kotlin positional initialiser too; `object`s are enums with
//   static members (`const val` -> `static let`); `enum class Period` is a KotlinEnum. `Long` is `Int64`.
// - Every function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin
//   defaults. `points`' default `count` depends on `period`, which Swift defaults cannot do: nil means the Kotlin
//   default (WEEKS for a week, MONTHS for a month).
// - java.util.Calendar / TimeZone are AndroidKit's ACalendar / ATimeZone (set and add in AKitAdditionsLogic.swift).
//   The Kotlin-private `periodEnd` and `columnOf` are internal. `sortedByDescending` is the stable
//   `kSortedByDescending`; `LinkedHashMap` counters are only looked up, so they are dictionaries.

/** One saved answer, as My progress counts it (the full record also holds the question and the answers). */
struct ProgressAnswer: Hashable {
    /** Server time of the answer, in milliseconds since 1970; 0 when it was never saved. */
    var answeredAtMs: Int64
    var correct: Bool
    /** [QuestionCategory] name, as saved. */
    var category: String
    /** The question bank's id (topic banks start it with the topic key, e.g. "prog_css_012"). */
    var questionId: String

    init(answeredAtMs: Int64, correct: Bool, category: String, questionId: String) {
        self.answeredAtMs = answeredAtMs
        self.correct = correct
        self.category = category
        self.questionId = questionId
    }

    /// Kotlin positional constructor `ProgressAnswer(answeredAtMs, correct, category, questionId)`.
    init(_ answeredAtMs: Int64, _ correct: Bool, _ category: String, _ questionId: String) {
        self.init(answeredAtMs: answeredAtMs, correct: correct, category: category, questionId: questionId)
    }
}

/**
 * My progress graphs (owner, 2026-12-03): "Weekly trend" and "Monthly trend" were rows of "W42/26" labels that were
 * too small to read. They became two small graphs of the percentage of correct answers per week (Monday to Sunday,
 * like the "This week" card) and per month, with the number of answers under each date, so a 100% from one answer
 * is not mistaken for a real result. A week or month without answers is a gap, never 0%.
 *
 * Plain Kotlin (java.util.Calendar only), so the iOS port can copy it statement by statement.
 */
enum ProgressTrend {
    enum Period: String, KotlinEnum { case WEEK, MONTH }

    /** Columns of the weekly graph: the current week and the seven before it. */
    static let WEEKS = 8

    /** Columns of the monthly graph: the current month and the five before it. */
    static let MONTHS = 6

    /** A graph that starts with the person's first answers still keeps this many columns, so it never looks empty. */
    static let MIN_COLUMNS = 4

    /** One column: the week or month that starts at [startMs]. */
    struct Point: Hashable {
        var startMs: Int64
        var total: Int
        var correct: Int

        init(startMs: Int64, total: Int, correct: Int) {
            self.startMs = startMs
            self.total = total
            self.correct = correct
        }

        /// Kotlin positional constructor `Point(startMs, total, correct)`.
        init(_ startMs: Int64, _ total: Int, _ correct: Int) {
            self.init(startMs: startMs, total: total, correct: correct)
        }

        /** Rounded down, like the other percentages on My progress; null for a period without answers (a gap). */
        var percent: Int? { return total <= 0 ? nil : (correct * 100 / total).coerceIn(0, 100) }
    }

    /**
     * The last [count] periods up to the one holding [nowMs], oldest first, counted in [zone]. Periods before the
     * person's first answer are left out, keeping at least [minColumns]. Empty when none of these periods has an
     * answer (the screen then says there is nothing to show yet).
     */
    static func points(
        answers: [ProgressAnswer],
        period: Period,
        nowMs: Int64,
        zone: ATimeZone,
        count: Int? = nil,
        minColumns: Int = ProgressTrend.MIN_COLUMNS
    ) -> [Point] {
        let count = count ?? (period == Period.WEEK ? WEEKS : MONTHS)
        var starts: [Int64] = []
        var start = periodStart(ms: nowMs, period: period, zone: zone)
        for _ in kuntil(0, count) {
            starts.insert(start, at: 0)
            start = periodStart(ms: start - 1, period: period, zone: zone)
        }
        var totals = [Int](repeating: 0, count: count)
        var corrects = [Int](repeating: 0, count: count)
        for answer in answers {
            if answer.answeredAtMs <= 0 { continue }
            let index = columnOf(ms: answer.answeredAtMs, starts: starts,
                                 end: periodEnd(start: starts[count - 1], period: period, zone: zone))
            if index < 0 { continue }
            totals[index] += 1
            if answer.correct { corrects[index] += 1 }
        }
        guard let first = totals.firstIndex(where: { $0 > 0 }) else { return [] }
        let from = min(first, (count - minColumns).coerceAtLeast(0))
        return kuntil(from, count).map { Point(startMs: starts[$0], total: totals[$0], correct: corrects[$0]) }
    }

    /** Start of the week (Monday 00:00) or month (the 1st, 00:00) that holds [ms], in [zone]. */
    static func periodStart(ms: Int64, period: Period, zone: ATimeZone) -> Int64 {
        let calendar = ACalendar.getInstance(zone)
        calendar.firstDayOfWeek = ACalendar.MONDAY
        calendar.timeInMillis = ms
        calendar.set(ACalendar.HOUR_OF_DAY, 0)
        calendar.set(ACalendar.MINUTE, 0)
        calendar.set(ACalendar.SECOND, 0)
        calendar.set(ACalendar.MILLISECOND, 0)
        if period == Period.MONTH {
            calendar.set(ACalendar.DAY_OF_MONTH, 1)
        } else {
            let daysSinceMonday = (calendar.get(ACalendar.DAY_OF_WEEK) - ACalendar.MONDAY + 7) % 7
            calendar.add(ACalendar.DAY_OF_MONTH, -daysSinceMonday)
        }
        return calendar.timeInMillis
    }

    static func periodEnd(start: Int64, period: Period, zone: ATimeZone) -> Int64 {
        let calendar = ACalendar.getInstance(zone)
        calendar.timeInMillis = start
        if period == Period.MONTH { calendar.add(ACalendar.MONTH, 1) } else { calendar.add(ACalendar.DAY_OF_MONTH, 7) }
        return calendar.timeInMillis
    }

    /** Index of the period holding [ms], or -1 when it is before the first or after the last ([end] excluded). */
    static func columnOf(ms: Int64, starts: [Int64], end: Int64) -> Int {
        if ms < starts[0] || ms >= end { return -1 }
        var index = starts.count - 1
        while index > 0 && ms < starts[index] { index -= 1 }
        return index
    }

    // Kotlin positional call forms.
    static func points(_ answers: [ProgressAnswer], _ period: Period, _ nowMs: Int64, _ zone: ATimeZone,
                       _ count: Int? = nil, _ minColumns: Int = ProgressTrend.MIN_COLUMNS) -> [Point] {
        return points(answers: answers, period: period, nowMs: nowMs, zone: zone, count: count, minColumns: minColumns)
    }
    static func periodStart(_ ms: Int64, _ period: Period, _ zone: ATimeZone) -> Int64 {
        return periodStart(ms: ms, period: period, zone: zone)
    }
}

/**
 * Sub-subjects on My progress (owner, 2026-12-03: "CSS and HTML are not the same"). A subject with several topics
 * (Programming, Science, Bagrut, Psychometric, SAT) can open to show each topic's own numbers. Answers keep the
 * subject only; the topic is read from the question id, because every topic bank starts its ids with the topic key
 * ("prog_css_012"). Bagrut's maths bank is older than topics ("bagrut_012"): Bagrut answers that match no other
 * topic are its maths. Answers saved from the old one-bank Programming and Science ("programming_012") have no topic:
 * they count in the subject only.
 */
enum ProgressTopics {
    struct Row: Hashable {
        var topic: QuestionTopic
        var total: Int
        var correct: Int

        init(topic: QuestionTopic, total: Int, correct: Int) {
            self.topic = topic
            self.total = total
            self.correct = correct
        }

        /// Kotlin positional constructor `Row(topic, total, correct)`.
        init(_ topic: QuestionTopic, _ total: Int, _ correct: Int) {
            self.init(topic: topic, total: total, correct: correct)
        }

        /** Rounded down, like the subject rows. */
        var percent: Int { return total <= 0 ? 0 : (correct * 100 / total).coerceIn(0, 100) }
    }

    /**
     * A subject's topics that have answers (most answered first, then in the picker's order) and how many of the
     * subject's [subjectTotal] answers have no topic. Empty rows for a subject without topics.
     */
    struct Breakdown: Hashable {
        var rows: [Row]
        var withoutTopic: Int

        init(rows: [Row], withoutTopic: Int) {
            self.rows = rows
            self.withoutTopic = withoutTopic
        }

        /// Kotlin positional constructor `Breakdown(rows, withoutTopic)`.
        init(_ rows: [Row], _ withoutTopic: Int) {
            self.init(rows: rows, withoutTopic: withoutTopic)
        }
    }

    /** The topic of an answer to [questionId] in [subject], or null when the answer has none. */
    static func topicOf(questionId: String, subject: QuestionCategory) -> QuestionTopic? {
        if !QuestionTopicCatalog.listsTopics(subject: subject) { return nil }
        let topics = QuestionTopicCatalog.topicsOf(category: subject)
        var best: QuestionTopic? = nil
        for topic in topics {
            if questionId.hasPrefix(topic.key + "_") {
                if let current = best, topic.key.utf16.count <= current.key.utf16.count { continue }
                best = topic
            }
        }
        if let best = best { return best }
        // A subject's bank from before topics (Bagrut's maths) keeps the subject's key and its old ids.
        let ownKey = subject.name.lowercased()
        return topics.first { $0.key == ownKey }
    }

    /**
     * [answers] of every subject; only those of [subject] count. [subjectTotal] is the subject's own count of
     * answers (it can include answers older than the saved history).
     */
    static func breakdown(answers: [ProgressAnswer], subject: QuestionCategory, subjectTotal: Int) -> Breakdown {
        if !QuestionTopicCatalog.listsTopics(subject: subject) { return Breakdown(rows: [], withoutTopic: 0) }
        var totals: [String: Int] = [:]
        var corrects: [String: Int] = [:]
        for answer in answers {
            if answer.category != subject.name { continue }
            guard let topic = topicOf(questionId: answer.questionId, subject: subject) else { continue }
            totals[topic.key] = (totals[topic.key] ?? 0) + 1
            if answer.correct { corrects[topic.key] = (corrects[topic.key] ?? 0) + 1 }
        }
        let order = QuestionTopicCatalog.topicsOf(category: subject)
        let rows = order.filter { (totals[$0.key] ?? 0) > 0 }
            .map { Row(topic: $0, total: totals[$0.key] ?? 0, correct: corrects[$0.key] ?? 0) }
            .kSortedByDescending { $0.total }
        let counted = rows.reduce(0) { $0 + $1.total }
        return Breakdown(rows: rows, withoutTopic: (subjectTotal - counted).coerceAtLeast(0))
    }

    // Kotlin positional call forms.
    static func topicOf(_ questionId: String, _ subject: QuestionCategory) -> QuestionTopic? {
        return topicOf(questionId: questionId, subject: subject)
    }
    static func breakdown(_ answers: [ProgressAnswer], _ subject: QuestionCategory, _ subjectTotal: Int) -> Breakdown {
        return breakdown(answers: answers, subject: subject, subjectTotal: subjectTotal)
    }
}
