import XCTest
@testable import MinikPlus

/// Android ReminderRulesTest (1d6f312): the practice reminders' rules (the owner's spec, 2026-12-23): when a reminder
/// comes and which one, the sentences, the days of practice and the first-launch ask. iOS adds the plan of the coming
/// days (the notifications scheduled ahead) and their floating date components, where Android tests its next run.
final class PracticeReminderRulesTests: XCTestCase {
    private typealias Rules = PracticeReminderRules
    private typealias History = PracticeReminderRules.History
    private let today = LocalDays.of(year: 2026, month: 12, day: 23)
    private let four = 16 * 60

    private func decide(
        now: Int? = nil,
        chosen: Int? = nil,
        practice: Set<Int>? = nil,
        history: History? = nil,
        progress: Bool = true
    ) -> PracticeReminderKind {
        Rules.decide(
            today: today,
            nowMinutes: now ?? four + 5,
            chosenMinutes: chosen ?? four,
            practiceDays: practice ?? [today - 1],
            history: history ?? History(onSince: today - 100, lastSent: today - 1, lastProgress: today - 1, lastOpened: today - 1),
            progressAvailable: progress
        )
    }

    private func plan(
        now: Int = 9 * 60,
        chosen: Int = 16 * 60,
        practice: Set<Int>,
        history: History,
        progress: Bool = true,
        openUntil: Int? = nil,
        lastSentence: String? = nil,
        seed: UInt64 = 2026
    ) -> [PracticeReminderRules.PlannedReminder] {
        var random = SeededRandom(seed: seed)
        return Rules.plan(
            today: today,
            nowMinutes: now,
            chosenMinutes: chosen,
            practiceDays: practice,
            history: history,
            progressAvailable: progress,
            openUntil: openUntil,
            lastSentence: lastSentence,
            sentences: Self.sentences,
            random: &random
        )
    }

    private static func sentences(_ kind: PracticeReminderKind) -> [String] {
        switch kind {
        case .nothing: return []
        case .regular: return ["r1", "r2", "r3", "r4", "r5", "r6"]
        case .comeback: return ["c1", "c2"]
        case .progress: return ["p1"]
        }
    }

    private func offsets(_ planned: [PracticeReminderRules.PlannedReminder]) -> [Int] {
        planned.map { $0.day - today }
    }

    private func zone(_ identifier: String) -> TimeZone {
        TimeZone(identifier: identifier)!
    }

    private func date(_ iso: String) -> Date {
        ISO8601DateFormatter().date(from: iso)!
    }

    // MARK: - Local days

    func testLocalDaysAreTheCalendarsDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        var date = calendar.date(from: DateComponents(year: 1999, month: 12, day: 25))!
        let end = calendar.date(from: DateComponents(year: 2031, month: 1, day: 10))!
        while date < end {
            let c = calendar.dateComponents([.year, .month, .day], from: date)
            let day = LocalDays.of(year: c.year!, month: c.month!, day: c.day!)
            XCTAssertEqual(day, Int((date.timeIntervalSince1970 / 86_400).rounded()), "\(c)")
            XCTAssertEqual(LocalDays.key(day), String(format: "%04d%02d%02d", c.year!, c.month!, c.day!))
            XCTAssertEqual(LocalDays.fromKey(LocalDays.key(day)), day)
            let civil = LocalDays.date(day)
            XCTAssertEqual([civil.year, civil.month, civil.day], [c.year!, c.month!, c.day!])
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
    }

    func testBadDayKeysAreNotDays() {
        for key in [nil, "", "2026122", "202612231", "20261323", "20261200", "2026ab23"] as [String?] {
            XCTAssertNil(LocalDays.fromKey(key), key ?? "nil")
        }
    }

    func testTodayAndTheTimeAreLocal() {
        let now = date("2026-12-23T23:30:00Z")
        XCTAssertEqual(LocalDays.of(now, timeZone: zone("Europe/London")), LocalDays.of(year: 2026, month: 12, day: 23))
        XCTAssertEqual(LocalDays.minutesOfDay(now, timeZone: zone("Europe/London")), 23 * 60 + 30)
        // Already the next day in Israel.
        XCTAssertEqual(LocalDays.of(now, timeZone: zone("Asia/Jerusalem")), LocalDays.of(year: 2026, month: 12, day: 24))
        XCTAssertEqual(LocalDays.minutesOfDay(now, timeZone: zone("Asia/Jerusalem")), 90)
    }

    // MARK: - Which message

    func testARegularReminderOnAnOrdinaryDay() {
        XCTAssertEqual(decide(), .regular)
    }

    func testAtMostOneADay() {
        XCTAssertEqual(decide(history: History(onSince: today - 100, lastSent: today, lastOpened: today - 1)), .nothing)
        // Not even the weekly progress message.
        XCTAssertEqual(decide(practice: [today - 1, today - 2], history: History(onSince: today - 100, lastSent: today)), .nothing)
        // The clock was moved back after a message was sent "tomorrow".
        XCTAssertEqual(decide(history: History(onSince: today - 100, lastSent: today + 1, lastOpened: today - 1)), .nothing)
    }

    func testNoReminderOnADayOfPractice() {
        XCTAssertEqual(decide(practice: [today]), .nothing)
    }

    func testNothingBeforeTheChosenTime() {
        XCTAssertEqual(decide(now: four - 1), .nothing)
        XCTAssertEqual(decide(now: four), .regular)
        XCTAssertEqual(decide(now: 9 * 60, chosen: 10 * 60 + 15), .nothing)
        XCTAssertEqual(decide(now: 10 * 60 + 15, chosen: 10 * 60 + 15), .regular)
    }

    func testNothingLaterThanHalfPastEight() {
        XCTAssertEqual(decide(now: 20 * 60 + 30), .regular)
        XCTAssertEqual(decide(now: 20 * 60 + 31), .nothing)
        XCTAssertEqual(decide(now: 23 * 60 + 59), .nothing)
    }

    func testTheChosenTimeStaysBetweenEightAndHalfPastSeven() {
        XCTAssertEqual(Rules.clampMinutes(6 * 60), 8 * 60)
        XCTAssertEqual(Rules.clampMinutes(21 * 60), 19 * 60 + 30)
        XCTAssertEqual(Rules.clampMinutes(12 * 60 + 7), 12 * 60 + 7)
        XCTAssertEqual(decide(now: 7 * 60 + 30, chosen: 6 * 60), .nothing)
        XCTAssertEqual(decide(now: 8 * 60, chosen: 6 * 60), .regular)
        XCTAssertEqual(decide(now: 19 * 60 + 29, chosen: 21 * 60), .nothing)
        XCTAssertEqual(decide(now: 19 * 60 + 30, chosen: 21 * 60), .regular)
    }

    func testAComeBackMessageAfterThreeDaysWithoutPractice() {
        XCTAssertEqual(decide(practice: [today - 2]), .regular)
        XCTAssertEqual(decide(practice: [today - 3]), .comeback)
        XCTAssertEqual(decide(practice: [today - 12]), .comeback)
    }

    func testAtMostOneComeBackMessageEveryThreeDays() {
        func withComeback(_ last: Int) -> PracticeReminderKind {
            decide(practice: [today - 10], history: History(onSince: today - 100, lastSent: last, lastComeback: last, lastOpened: today - 10))
        }
        // No regular reminder in between either: the come-back message is the only one for those days.
        XCTAssertEqual(withComeback(today - 1), .nothing)
        XCTAssertEqual(withComeback(today - 2), .nothing)
        XCTAssertEqual(withComeback(today - 3), .comeback)
    }

    func testNeverPractisedCountsFromTheDayTheyWereTurnedOn() {
        func since(_ days: Int) -> PracticeReminderKind {
            decide(practice: [], history: History(onSince: today - days))
        }
        XCTAssertEqual(since(0), .regular)
        XCTAssertEqual(since(2), .regular)
        XCTAssertEqual(since(3), .comeback)
    }

    func testTurnedOnLongAfterThePracticeIsAFreshStart() {
        XCTAssertEqual(decide(practice: [today - 20], history: History(onSince: today - 1, lastOpened: today - 1)), .regular)
    }

    func testNothingAfterThirtyDaysUntilTheAppIsOpenedAgain() {
        func quiet(_ lastPractice: Int, _ lastOpened: Int?) -> PracticeReminderKind {
            decide(
                practice: [lastPractice],
                history: History(onSince: today - 100, lastSent: today - 3, lastComeback: today - 3, lastOpened: lastOpened)
            )
        }
        XCTAssertEqual(quiet(today - 29, today - 29), .comeback)
        XCTAssertEqual(quiet(today - 30, today - 30), .nothing)
        XCTAssertEqual(quiet(today - 30, nil), .nothing)
        XCTAssertEqual(quiet(today - 45, today - 31), .nothing)
        // Opened again (with or without practice): the come-back messages start again.
        XCTAssertEqual(quiet(today - 45, today - 1), .comeback)
        // Never practised and never opened since they were turned on, a month ago.
        XCTAssertEqual(decide(practice: [], history: History(onSince: today - 30)), .nothing)
    }

    func testAProgressMessageOnceAWeekAfterTwoDaysOfPractice() {
        func withProgress(_ last: Int?, _ practice: Set<Int>) -> PracticeReminderKind {
            decide(practice: practice, history: History(onSince: today - 100, lastSent: today - 1, lastProgress: last, lastOpened: today - 1))
        }
        XCTAssertEqual(withProgress(today - 7, [today - 1, today - 4]), .progress)
        XCTAssertEqual(withProgress(today - 30, [today - 6, today - 5]), .progress)
        XCTAssertEqual(withProgress(nil, [today - 6, today - 5]), .progress)
        // Less than a week since the last one.
        XCTAssertEqual(withProgress(today - 6, [today - 1, today - 4]), .regular)
        // One day of practice is not enough; the day before the last 7 does not count.
        XCTAssertEqual(withProgress(today - 7, [today - 1]), .regular)
        XCTAssertEqual(withProgress(today - 7, [today - 1, today - 7]), .regular)
    }

    func testTheFirstProgressMessageAWeekAfterTheyWereTurnedOn() {
        func since(_ days: Int) -> PracticeReminderKind {
            decide(practice: [today - 1, today - 2], history: History(onSince: today - days, lastOpened: today - 1))
        }
        XCTAssertEqual(since(6), .regular)
        XCTAssertEqual(since(7), .progress)
    }

    func testTheProgressMessageMayComeOnADayOfPractice() {
        XCTAssertEqual(decide(practice: [today, today - 2], history: History(onSince: today - 100, lastProgress: today - 7)), .progress)
    }

    func testNoProgressMessageInAppsWithoutLearningProgress() {
        let history = History(onSince: today - 100, lastProgress: today - 7, lastOpened: today - 1)
        XCTAssertEqual(decide(practice: [today - 1, today - 2], history: history, progress: false), .regular)
        XCTAssertEqual(decide(practice: [today, today - 2], history: history, progress: false), .nothing)
    }

    func testAWeekOfDailyPracticeGetsOnlyTheWeeklyMessage() {
        var history = History(onSince: today - 1)
        var sent: [PracticeReminderKind] = []
        for day in today...(today + 13) {
            let practice = Set((today - 1)...day)
            let kind = Rules.decide(
                today: day, nowMinutes: four + 1, chosenMinutes: four, practiceDays: practice, history: history,
                progressAvailable: true
            )
            sent.append(kind)
            if kind != .nothing {
                history.lastSent = day
                if kind == .progress { history.lastProgress = day }
            }
        }
        XCTAssertEqual(sent.filter { $0 != .nothing }, [.progress, .progress])
        XCTAssertEqual(sent[6], .progress)
        XCTAssertEqual(sent[13], .progress)
    }

    // MARK: - The plan of the coming days (iOS)

    func testThePlanStartsTodayWhileTheTimeIsStillAhead() {
        let history = History(onSince: today - 100, lastSent: today - 1, lastOpened: today)
        XCTAssertEqual(plan(now: 9 * 60 + 12, practice: [today - 1], history: history).first?.day, today)
        XCTAssertEqual(plan(now: 15 * 60 + 59, practice: [today - 1], history: history).first?.day, today)
        // Once the time has come, from tomorrow (a calendar notification in the past never comes).
        XCTAssertEqual(plan(now: 16 * 60, practice: [today - 1], history: history).first?.day, today + 1)
        XCTAssertEqual(plan(now: 21 * 60 + 40, practice: [today - 1], history: history).first?.day, today + 1)
    }

    func testNoNotificationTodayAfterPractice() {
        let history = History(onSince: today - 100, lastSent: today - 1, lastOpened: today)
        let planned = plan(practice: [today], history: history)
        XCTAssertEqual(planned.first?.day, today + 1)
        XCTAssertFalse(planned.contains { $0.day == today })
    }

    func testNoSecondNotificationOnADayOneWasSent() {
        let history = History(onSince: today - 100, lastSent: today, lastOpened: today)
        XCTAssertEqual(plan(practice: [today - 1], history: history).first?.day, today + 1)
    }

    func testComeBackDaysAreThreeDaysApartWithNothingBetween() {
        // Practice yesterday, then none (the plan assumes no more): two regular days, then a come-back message every
        // third day, and nothing else.
        let history = History(onSince: today - 100, lastSent: today - 1, lastOpened: today)
        let planned = plan(practice: [today - 1], history: history, progress: false)
        XCTAssertEqual(offsets(planned), [0, 1, 2, 5, 8, 11, 14, 17, 20, 23, 26, 29])
        XCTAssertEqual(planned.map(\.kind), [.regular, .regular] + Array(repeating: .comeback, count: 10))
        XCTAssertTrue(planned.count <= Rules.planDays)
    }

    func testNoDayIsPlannedOnceTheFreeWeekHasEnded() {
        // Android e0ed9ec: with the app locked a reminder would only open the purchase window.
        let history = History(onSince: today - 100, lastSent: today - 1, lastOpened: today)
        let atFour = Rules.localMinute(day: today + 5, minutes: four)
        XCTAssertEqual(offsets(plan(practice: [today - 1], history: history, progress: false, openUntil: atFour)), [0, 1, 2])
        XCTAssertEqual(offsets(plan(practice: [today - 1], history: history, progress: false, openUntil: atFour + 1)), [0, 1, 2, 5])
        // Ended this morning: nothing at all.
        XCTAssertTrue(plan(practice: [today - 1], history: history, openUntil: Rules.localMinute(day: today, minutes: 8 * 60)).isEmpty)
        XCTAssertEqual(Rules.localMinute(day: 1, minutes: 30), 24 * 60 + 30)
    }

    func testThePlanEndsThirtyDaysAfterTheLastSign() {
        // Last practice and last visit 20 days ago (the plan was made after a time-zone change): the come-back
        // messages stop on the 30th day.
        let history = History(onSince: today - 100, lastOpened: today - 20)
        let planned = plan(practice: [today - 20], history: history, progress: false)
        XCTAssertEqual(offsets(planned), [0, 3, 6, 9])
        XCTAssertTrue(planned.allSatisfy { $0.kind == .comeback })
    }

    func testTheWeeklyProgressMessageIsPlannedOnceItIsEarned() {
        let history = History(onSince: today - 100, lastSent: today - 1, lastProgress: today - 7, lastOpened: today)
        let planned = plan(practice: [today - 1, today - 2], history: history)
        XCTAssertEqual(planned.first?.day, today)
        XCTAssertEqual(planned.first?.kind, .progress)
        XCTAssertEqual(planned.filter { $0.kind == .progress }.count, 1)
        // Due in 4 days, while the 2 days of practice are still in the last 7: planned then.
        let soon = History(onSince: today - 100, lastSent: today - 1, lastProgress: today - 3, lastOpened: today)
        XCTAssertEqual(plan(practice: [today - 1, today - 2], history: soon).filter { $0.kind == .progress }.map(\.day), [today + 4])
        // Due when those days are no longer in the last 7: none in the plan, as no more practice is assumed.
        let notYet = History(onSince: today - 100, lastSent: today - 1, lastProgress: today - 2, lastOpened: today)
        XCTAssertFalse(plan(practice: [today - 1, today - 2], history: notYet).contains { $0.kind == .progress })
        // Apps without Learning Progress.
        XCTAssertFalse(plan(practice: [today - 1, today - 2], history: history, progress: false).contains { $0.kind == .progress })
    }

    func testThePlanNeverRepeatsASentenceInARow() {
        let history = History(onSince: today - 100, lastSent: today - 1, lastOpened: today)
        for seed in UInt64(1)...UInt64(300) {
            let planned = plan(practice: [today - 1], history: history, lastSentence: "r1", seed: seed)
            XCTAssertNotEqual(planned.first?.sentence, "r1", "the last one delivered, seed \(seed)")
            for (a, b) in zip(planned, planned.dropFirst()) {
                XCTAssertNotEqual(a.sentence, b.sentence, "seed \(seed)")
            }
        }
        // The two come-back sentences take turns.
        let comebacks = plan(practice: [today - 1], history: history, seed: 7).filter { $0.kind == .comeback }.map(\.sentence)
        for (a, b) in zip(comebacks, comebacks.dropFirst()) {
            XCTAssertNotEqual(a, b)
        }
    }

    func testThePlanIsAtTheChosenMinuteBetweenEightAndHalfPastSeven() {
        let history = History(onSince: today - 100, lastSent: today - 1, lastOpened: today)
        XCTAssertTrue(plan(now: 6 * 60, chosen: 8 * 60 + 47, practice: [today - 1], history: history).allSatisfy { $0.minutes == 8 * 60 + 47 })
        XCTAssertTrue(plan(now: 6 * 60, chosen: 5 * 60, practice: [today - 1], history: history).allSatisfy { $0.minutes == 8 * 60 })
        XCTAssertTrue(plan(now: 6 * 60, chosen: 22 * 60, practice: [today - 1], history: history).allSatisfy { $0.minutes == 19 * 60 + 30 })
        // 05:00 chosen (from an older app) is 08:00: at 07:00 today is still ahead.
        XCTAssertEqual(plan(now: 7 * 60, chosen: 5 * 60, practice: [today - 1], history: history).first?.day, today)
    }

    // MARK: - The notification's time (floating date components)

    func testTheTriggerIsTheLocalDayAndTimeWithNoTimeZone() {
        let gregorian = Calendar(identifier: .gregorian)
        let components = LocalDays.triggerComponents(day: today + 1, minutes: 17 * 60 + 45, calendar: gregorian)
        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 12)
        XCTAssertEqual(components.day, 24)
        XCTAssertEqual(components.hour, 17)
        XCTAssertEqual(components.minute, 45)
        XCTAssertNil(components.timeZone)
        XCTAssertNil(components.calendar)
        XCTAssertNil(components.second)
        // The last day of the year, then the first of the next.
        let newYear = LocalDays.triggerComponents(day: LocalDays.of(year: 2027, month: 1, day: 1), minutes: four, calendar: gregorian)
        XCTAssertEqual([newYear.year, newYear.month, newYear.day, newYear.hour, newYear.minute], [2027, 1, 1, 16, 0])
        // The time stays between 08:00 and 19:30.
        let late = LocalDays.triggerComponents(day: today, minutes: 22 * 60, calendar: gregorian)
        XCTAssertEqual([late.hour, late.minute], [19, 30])
        let early = LocalDays.triggerComponents(day: today, minutes: 5 * 60, calendar: gregorian)
        XCTAssertEqual([early.hour, early.minute], [8, 0])
    }

    func testANewTimeZoneKeepsTheLocalTime() {
        // The same components are 16:00 wherever the phone is: 14:00 UTC in Israel, 16:00 UTC in London.
        let components = LocalDays.triggerComponents(day: today, minutes: four, calendar: Calendar(identifier: .gregorian))
        for (identifier, utc) in [("Asia/Jerusalem", "2026-12-23T14:00:00Z"), ("Europe/London", "2026-12-23T16:00:00Z")] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = zone(identifier)
            XCTAssertEqual(calendar.date(from: components), date(utc), identifier)
        }
    }

    func testSummerTimeKeepsTheLocalTime() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone("America/New_York")
        // Clocks go forward on 8 March 2026 and back on 1 November 2026: still 16:00 local on those days.
        for (day, utc) in [
            (LocalDays.of(year: 2026, month: 3, day: 8), "2026-03-08T20:00:00Z"),
            (LocalDays.of(year: 2026, month: 3, day: 7), "2026-03-07T21:00:00Z"),
            (LocalDays.of(year: 2026, month: 11, day: 1), "2026-11-01T21:00:00Z"),
        ] {
            let components = LocalDays.triggerComponents(day: day, minutes: four, calendar: calendar)
            XCTAssertEqual(calendar.date(from: components), date(utc))
        }
    }

    func testAPhoneInAnotherCalendarGetsTheSameDay() {
        for identifier in [Calendar.Identifier.hebrew, .buddhist, .japanese] {
            var calendar = Calendar(identifier: identifier)
            calendar.timeZone = zone("Asia/Jerusalem")
            for day in [today, today + 1, today + 29, LocalDays.of(year: 2027, month: 3, day: 15)] {
                let components = LocalDays.triggerComponents(day: day, minutes: four + 30, calendar: calendar)
                let fire = calendar.date(from: components)
                XCTAssertNotNil(fire, "\(identifier)")
                if let fire {
                    XCTAssertEqual(LocalDays.of(fire, timeZone: calendar.timeZone), day, "\(identifier)")
                    XCTAssertEqual(LocalDays.minutesOfDay(fire, timeZone: calendar.timeZone), four + 30, "\(identifier)")
                }
            }
        }
    }

    // MARK: - The sentences

    func testNeverTheSameSentenceTwiceInARow() {
        let sentences = ["a", "b", "c", "d", "e", "f"]
        var random = SeededRandom(seed: 2026)
        var last: String?
        var used = Set<String>()
        for _ in 0..<600 {
            let next = Rules.pickSentence(sentences, last: last, random: &random)
            XCTAssertNotEqual(next, last)
            used.insert(next)
            last = next
        }
        XCTAssertEqual(used, Set(sentences), "the sentences vary")
        // Two come-back sentences take turns.
        XCTAssertEqual(Rules.pickSentence(["a", "b"], last: "a", random: &random), "b")
        XCTAssertEqual(Rules.pickSentence(["a", "b"], last: "b", random: &random), "a")
    }

    func testASingleSentenceIsStillSent() {
        var random = SeededRandom(seed: 1)
        XCTAssertEqual(Rules.pickSentence(["p"], last: "p", random: &random), "p")
    }

    // MARK: - Days of practice

    func testPracticeOfAnyChildMakesADayOfPractice() {
        let gregorian = Calendar(identifier: .gregorian)
        let first: [String: LearningDay] = [
            "20261220": LearningDay(right: 0, wrong: 0, seconds: 95),
            "20261217": LearningDay(), // nothing that day
            "20261219": LearningDay(right: 0, wrong: 1, seconds: 0),
            "20261101": LearningDay(right: 3, wrong: 0, seconds: 300), // before the days looked at
            "bad": LearningDay(right: 1, wrong: 0, seconds: 0),
        ]
        let second: [String: LearningDay] = [
            "20261218": LearningDay(right: 0, wrong: 0, seconds: 3),
            "20261221": LearningDay(right: 4, wrong: 0, seconds: 0),
        ]
        let days = Rules.practiceDays(learningDays: [first, second], since: LocalDays.of(year: 2026, month: 11, day: 13), calendar: gregorian)
        XCTAssertEqual(days, Set([20, 18, 21, 19].map { LocalDays.of(year: 2026, month: 12, day: $0) }))
    }

    func testDayRecordsInTheHebrewCalendarAreTheSameDays() {
        // LearningStore.dayKey writes the phone's calendar's date.
        var hebrew = Calendar(identifier: .hebrew)
        hebrew.timeZone = zone("Asia/Jerusalem")
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = hebrew.timeZone
        let noon = gregorian.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12))!
        let key = LearningStore.dayKey(noon, calendar: hebrew)
        XCTAssertEqual(LocalDays.fromStoreKey(key, calendar: hebrew), LocalDays.of(year: 2026, month: 12, day: 20))
        XCTAssertEqual(
            Rules.practiceDays(learningDays: [[key: LearningDay(right: 1, wrong: 0, seconds: 0)]], since: today - 40, calendar: hebrew),
            [LocalDays.of(year: 2026, month: 12, day: 20)]
        )
    }

    func testFiveMinutesInTheAppMakeADayOfPractice() {
        var record: String?
        record = Rules.addForeground(record, today: today - 1, seconds: 299)
        record = Rules.addForeground(record, today: today, seconds: 200)
        record = Rules.addForeground(record, today: today, seconds: 100) // two visits today: 300 seconds
        XCTAssertEqual(record, "20261222=299;20261223=300")
        XCTAssertEqual(Rules.foregroundPracticeDays(record, since: today - 40), [today])
    }

    func testTheAppTimeRecordKeepsFortyDays() {
        var record: String?
        for day in (today - 60)...today {
            record = Rules.addForeground(record, today: day, seconds: 400)
        }
        let days = Rules.parseForeground(record)
        XCTAssertEqual(days.count, 40)
        XCTAssertEqual(days.keys.min(), today - 39)
        XCTAssertEqual(days.keys.max(), today)
        XCTAssertEqual(Rules.parseForeground("junk;20261223=x;=5;20261222=12"), [today - 1: 12])
    }

    // MARK: - The first launch

    func testTheFirstLaunchDecisionForEachAuthorization() {
        XCTAssertEqual(Rules.firstLaunch(asked: false, authorization: .allowed), .turnOn)
        XCTAssertEqual(Rules.firstLaunch(asked: false, authorization: .notDetermined), .ask)
        XCTAssertEqual(Rules.firstLaunch(asked: false, authorization: .denied), .stayOff)
        for authorization in [PracticeReminderAuthorization.notDetermined, .denied] {
            XCTAssertEqual(Rules.firstLaunch(asked: true, authorization: authorization), .nothing)
        }
        // No switch in the Parent Area any more (the owner, 2026-12-24): allowed is always on.
        XCTAssertEqual(Rules.firstLaunch(asked: true, authorization: .allowed), .turnOn)
    }

    func testAlreadyAllowedTurnsThemOnWithNoScreen() {
        var flow = PracticeReminderFirstLaunchFlow()
        XCTAssertFalse(flow.step(authorization: .allowed, homeShowing: true), "no prompt")
        XCTAssertTrue(flow.on)
        XCTAssertTrue(flow.asked)
    }

    func testDeniedInSettingsIsNeverAsked() {
        var flow = PracticeReminderFirstLaunchFlow()
        for _ in 0..<3 {
            XCTAssertFalse(flow.step(authorization: .denied, homeShowing: true))
        }
        XCTAssertFalse(flow.on)
        XCTAssertTrue(flow.asked)
    }

    func testNotDecidedAsksOnceAndOnlyOnTheHomeScreen() {
        var flow = PracticeReminderFirstLaunchFlow()
        // The app opens: the opening animation, the Plus window... no prompt yet, nothing decided.
        XCTAssertFalse(flow.step(authorization: .notDetermined, homeShowing: false))
        XCTAssertFalse(flow.asked)
        XCTAssertTrue(flow.step(authorization: .notDetermined, homeShowing: true), "the home screen shows")
        XCTAssertTrue(flow.asked)
        XCTAssertFalse(flow.step(authorization: .notDetermined, homeShowing: true), "only once")
    }

    func testAllowedAtThePromptTurnsThemOn() {
        var flow = PracticeReminderFirstLaunchFlow()
        XCTAssertTrue(flow.step(authorization: .notDetermined, homeShowing: true))
        flow.answered(granted: true)
        XCTAssertTrue(flow.on)
    }

    func testDeniedAtThePromptStaysOffAndIsNeverAskedAgain() {
        var flow = PracticeReminderFirstLaunchFlow()
        var prompts = 0
        if flow.step(authorization: .notDetermined, homeShowing: true) { prompts += 1 }
        flow.answered(granted: false)
        for _ in 0..<20 {
            if flow.step(authorization: .denied, homeShowing: true) { prompts += 1 }
        }
        XCTAssertEqual(prompts, 1)
        XCTAssertFalse(flow.on)
    }

    func testWhoAllowedTheOldRemindersHasTheNewOnesOnSilently() {
        // The update: nothing decided for the new reminders yet, notifications allowed for the old ones.
        var flow = PracticeReminderFirstLaunchFlow(asked: false, on: false)
        XCTAssertFalse(flow.step(authorization: .allowed, homeShowing: false))
        XCTAssertTrue(flow.on)
    }

    func testAllowedLaterInSettingsTurnsThemOn() {
        // Denied at the prompt, then allowed in iOS Settings: iOS Settings are the parent's on/off.
        var flow = PracticeReminderFirstLaunchFlow()
        XCTAssertTrue(flow.step(authorization: .notDetermined, homeShowing: true))
        flow.answered(granted: false)
        XCTAssertFalse(flow.on)
        XCTAssertFalse(flow.step(authorization: .allowed, homeShowing: true), "no prompt")
        XCTAssertTrue(flow.on)
    }
}

/// SplitMix64, as BigSmallEqualRandom: the same numbers for the same seed.
private struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
