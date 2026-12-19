import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ProgressTrendTest.kt (Android 6b21d6b, new in 8ff9833, app/src/test/.../model): the
// same cases and numbers. The Kotlin helper `ms(year, month, day, hour, zone)` (Calendar.clear() + set(...)) is the
// same wall-clock time in that zone through Foundation's Gregorian calendar. The last Kotlin test reads
// res/values(-en)/strings_progress.xml; iOS ships those strings synced into strings/he.json and strings/en.json
// (AResources.hebrew / .english), which are checked here.

final class ProgressTrendTests: XCTestCase {
    private let utc = ATimeZone.getTimeZone("UTC")

    private func ms(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ zone: ATimeZone? = nil) -> Int64 {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = (zone ?? utc).timeZone
        let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: 0,
                                                      second: 0))!
        return Int64(date.timeIntervalSince1970.rounded()) * 1000
    }

    private func answer(_ at: Int64, _ correct: Bool, category: String = "PROGRAMMING",
                        id: String = "prog_css_001") -> ProgressAnswer {
        return ProgressAnswer(at, correct, category, id)
    }

    // Thursday 3 December 2026.
    private var now: Int64 { return ms(2026, 12, 3) }

    func testWeeksStartOnMondayAndMonthsOnTheFirst() {
        XCTAssertEqual(ms(2026, 11, 30, 0), ProgressTrend.periodStart(now, ProgressTrend.Period.WEEK, utc))
        XCTAssertEqual(ms(2026, 12, 1, 0), ProgressTrend.periodStart(now, ProgressTrend.Period.MONTH, utc))
        // A Sunday belongs to the week that started the Monday before.
        XCTAssertEqual(ms(2026, 11, 23, 0), ProgressTrend.periodStart(ms(2026, 11, 29, 23), ProgressTrend.Period.WEEK, utc))
        // Across a new year.
        XCTAssertEqual(ms(2026, 12, 28, 0), ProgressTrend.periodStart(ms(2027, 1, 2), ProgressTrend.Period.WEEK, utc))
    }

    func testEightWeeksOldestFirstWithTheCurrentWeekLast() {
        let answers = [
            answer(ms(2026, 10, 12), true), // the week of 12 Oct: the first of the eight
            answer(ms(2026, 12, 1), true),
            answer(ms(2026, 12, 2), false),
            answer(ms(2026, 12, 3), true)
        ]
        let points = ProgressTrend.points(answers, ProgressTrend.Period.WEEK, now, utc)
        XCTAssertEqual(8, points.count)
        XCTAssertEqual(ms(2026, 10, 12, 0), points.first!.startMs)
        XCTAssertEqual(ms(2026, 11, 30, 0), points.last!.startMs)
        XCTAssertEqual(1, points.first!.total)
        XCTAssertEqual(3, points.last!.total)
        XCTAssertEqual(2, points.last!.correct)
        // Rounded down, like the other percentages on the screen.
        XCTAssertEqual(66, points.last!.percent)
    }

    func testAWeekWithoutAnswersIsAGapNotZeroPercent() {
        let answers = [answer(ms(2026, 11, 2), false), answer(ms(2026, 12, 1), true)]
        let points = ProgressTrend.points(answers, ProgressTrend.Period.WEEK, now, utc)
        let empty = points.filter { $0.total == 0 }
        XCTAssertFalse(empty.isEmpty)
        for point in empty { XCTAssertNil(point.percent) }
        let start = ms(2026, 11, 2, 0)
        XCTAssertEqual(0, points.first(where: { $0.startMs == start })!.percent)
    }

    func testAnswersOlderThanTheGraphOrWithoutATimeAreLeftOut() {
        let answers = [
            answer(ms(2026, 10, 11), true), // the Sunday before the first of the eight weeks
            answer(0, true),
            answer(ms(2026, 12, 2), false)
        ]
        let points = ProgressTrend.points(answers, ProgressTrend.Period.WEEK, now, utc)
        XCTAssertEqual(1, points.reduce(0) { $0 + $1.total })
    }

    func testANewPlayerSeesFourColumnsNotEightEmptyOnes() {
        let answers = [answer(ms(2026, 12, 2), true)]
        let points = ProgressTrend.points(answers, ProgressTrend.Period.WEEK, now, utc)
        XCTAssertEqual(4, points.count)
        XCTAssertEqual(ms(2026, 11, 9, 0), points.first!.startMs)
        // A first answer five weeks ago starts the graph there.
        let older = ProgressTrend.points([answer(ms(2026, 11, 2), true)], ProgressTrend.Period.WEEK, now, utc)
        XCTAssertEqual(5, older.count)
        XCTAssertEqual(ms(2026, 11, 2, 0), older.first!.startMs)
    }

    func testNothingToShowWhenNoneOfThePeriodsHasAnAnswer() {
        XCTAssertTrue(ProgressTrend.points([], ProgressTrend.Period.WEEK, now, utc).isEmpty)
        let old = [answer(ms(2025, 1, 5), true)]
        XCTAssertTrue(ProgressTrend.points(old, ProgressTrend.Period.MONTH, now, utc).isEmpty)
    }

    func testSixMonthsAcrossTheYear() {
        let march = ms(2027, 3, 10)
        let answers = [
            answer(ms(2026, 10, 31, 23), true),
            answer(ms(2026, 11, 1, 0), false),
            answer(ms(2027, 1, 15), true),
            answer(ms(2027, 3, 1), true)
        ]
        let points = ProgressTrend.points(answers, ProgressTrend.Period.MONTH, march, utc)
        XCTAssertEqual(6, points.count)
        XCTAssertEqual(ms(2026, 10, 1, 0), points.first!.startMs)
        XCTAssertEqual(ms(2027, 3, 1, 0), points.last!.startMs)
        XCTAssertEqual([1, 1, 0, 1, 0, 1], points.map { $0.total })
        XCTAssertEqual([100, 0, nil, 100, nil, 100], points.map { $0.percent })
    }

    func testPeriodsFollowTheGivenTimeZone() {
        let israel = ATimeZone.getTimeZone("Asia/Jerusalem")
        // Monday 30 November 01:00 in Israel is still Sunday in UTC.
        let early = ms(2026, 11, 30, 1, israel)
        let inUtc = ProgressTrend.points([answer(early, true)], ProgressTrend.Period.WEEK, now, utc)
        let inIsrael = ProgressTrend.points([answer(early, true)], ProgressTrend.Period.WEEK, now, israel)
        XCTAssertEqual(1, inUtc[inUtc.count - 2].total)
        XCTAssertEqual(1, inIsrael.last!.total)
    }

    func testTheTopicComesFromTheQuestionId() {
        let programming = QuestionCategory.PROGRAMMING
        XCTAssertEqual("prog_css", ProgressTopics.topicOf("prog_css_012", programming)?.key)
        XCTAssertEqual("prog_html", ProgressTopics.topicOf("prog_html_001", programming)?.key)
        // The longest key wins: React Native is not React.
        XCTAssertEqual("prog_react_native", ProgressTopics.topicOf("prog_react_native_004", programming)?.key)
        XCTAssertEqual("prog_react", ProgressTopics.topicOf("prog_react_004", programming)?.key)
        // The one-bank Programming from before topics has none.
        XCTAssertNil(ProgressTopics.topicOf("programming_004", programming))
        // Bagrut's maths bank keeps its old ids.
        let bagrut = QuestionCategory.MATRICULATION_MATH
        XCTAssertEqual("matriculation_math", ProgressTopics.topicOf("bagrut_004", bagrut)?.key)
        XCTAssertEqual("bagrut_english", ProgressTopics.topicOf("bagrut_english_004", bagrut)?.key)
        XCTAssertEqual("sci_physics_paradoxes", ProgressTopics.topicOf("sci_physics_paradoxes_002", QuestionCategory.SCIENCE)?.key)
        // A subject that is one topic has no sub-subjects.
        XCTAssertNil(ProgressTopics.topicOf("history_004", QuestionCategory.HISTORY))
    }

    func testEachSubSubjectHasItsOwnNumbersAndOldAnswersStayInTheSubject() {
        let t = ms(2026, 12, 1)
        let answers = [
            answer(t, true, id: "prog_html_001"),
            answer(t, true, id: "prog_html_002"),
            answer(t, true, id: "prog_css_001"),
            answer(t, false, id: "prog_css_002"),
            answer(t, false, id: "prog_css_003"),
            answer(t, true, id: "programming_001"),
            answer(t, true, category: "HISTORY", id: "history_001")
        ]
        // The subject counted 8 answers, one of them older than the saved history.
        let breakdown = ProgressTopics.breakdown(answers: answers, subject: QuestionCategory.PROGRAMMING, subjectTotal: 8)
        XCTAssertEqual(["prog_css", "prog_html"], breakdown.rows.map { $0.topic.key })
        XCTAssertEqual(3, breakdown.rows[0].total)
        XCTAssertEqual(33, breakdown.rows[0].percent)
        XCTAssertEqual(100, breakdown.rows[1].percent)
        XCTAssertEqual(3, breakdown.withoutTopic)
        XCTAssertTrue(ProgressTopics.breakdown(answers, QuestionCategory.HISTORY, 1).rows.isEmpty)
    }

    func testEqualCountsKeepThePickerOrder() {
        let t = ms(2026, 12, 1)
        let answers = [answer(t, true, id: "prog_javascript_001"), answer(t, true, id: "prog_html_001")]
        let rows = ProgressTopics.breakdown(answers, QuestionCategory.PROGRAMMING, 2).rows
        XCTAssertEqual(["prog_html", "prog_javascript"], rows.map { $0.topic.key })
    }

    func testTheNewTextsExistInHebrewAndEnglish() {
        let keys = [
            "minik_swish_progress_trend_caption", "minik_swish_progress_sub_subjects",
            "minik_swish_progress_without_sub_subject", "minik_swish_progress_trend_point"
        ]
        let folders: [(name: String, table: AResources.StringTable)] = [
            ("values", AResources.hebrew), ("values-en", AResources.english)
        ]
        for folder in folders {
            for key in keys { XCTAssertNotNil(folder.table.strings[key], "\(folder.name): \(key)") }
        }
    }
}
