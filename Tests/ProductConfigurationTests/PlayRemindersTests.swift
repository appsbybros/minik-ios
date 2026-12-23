import XCTest
@testable import MinikPlus

/// Android PlayRemindersTest (6095509): "Minik misses you!" every 3 days after the free week starts,
/// never within 20 hours of playing, only in the Plus apps.
final class PlayRemindersTests: XCTestCase {
    private let day: TimeInterval = 24 * 60 * 60
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    func testRemindersComeEveryThreeDaysFromTheFreeWeeksStart() {
        let times = PlayReminderSchedule.times(start: start, now: start, lastOpened: start, count: 3)
        XCTAssertEqual(times, [3, 6, 9].map { start.addingTimeInterval($0 * day) })
    }

    func testNoReminderWithinTwentyHoursOfPlaying() {
        // Opened 2 days and 10 hours after the start: the reminder at day 3 is 14 hours away, so it is skipped.
        let opened = start.addingTimeInterval(2 * day + 10 * 60 * 60)
        let times = PlayReminderSchedule.times(start: start, now: opened, lastOpened: opened, count: 2)
        XCTAssertEqual(times, [6, 9].map { start.addingTimeInterval($0 * day) })
        // Opened 2 days after the start: the day-3 reminder is 24 hours away and comes.
        let earlier = start.addingTimeInterval(2 * day)
        XCTAssertEqual(PlayReminderSchedule.times(start: start, now: earlier, lastOpened: earlier, count: 1),
                       [start.addingTimeInterval(3 * day)])
        XCTAssertTrue(PlayReminderSchedule.shouldRemind(at: start.addingTimeInterval(20 * 60 * 60), lastOpened: start))
        XCTAssertFalse(PlayReminderSchedule.shouldRemind(at: start.addingTimeInterval(19 * 60 * 60), lastOpened: start))
        XCTAssertTrue(PlayReminderSchedule.shouldRemind(at: start, lastOpened: nil))
    }

    func testAMonthLaterTheBeatStaysOnTheFreeWeeksStart() {
        let opened = start.addingTimeInterval(31 * day)
        let times = PlayReminderSchedule.times(start: start, now: opened, lastOpened: opened)
        XCTAssertEqual(times.count, PlayReminderSchedule.pendingCount)
        XCTAssertEqual(times.first, start.addingTimeInterval(33 * day))
        for (a, b) in zip(times, times.dropFirst()) {
            XCTAssertEqual(b.timeIntervalSince(a), 3 * day)
        }
    }

    @MainActor
    func testTheFreeWeekAsksOnceAndSchedulesInTheAppsLanguage() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "PlayRemindersTests.\(UUID().uuidString)"))
        let service = FakePlayReminderService()
        var now = start
        let controller = PlayReminderController(
            configuration: .configuration(for: .minikPlus),
            store: PlayReminderStore(product: .minikPlus, userDefaults: defaults),
            service: service,
            clock: { now }
        )
        XCTAssertTrue(controller.isEnabled)

        // Opening the app before the free week schedules nothing.
        await controller.appOpened(locale: .hebrew)
        XCTAssertEqual(service.authorizationRequests, 0)
        XCTAssertTrue(service.scheduled.isEmpty)

        await controller.startAfterFreeWeek(locale: .hebrew)
        XCTAssertEqual(service.authorizationRequests, 1)
        XCTAssertEqual(service.scheduled.count, PlayReminderSchedule.pendingCount)
        XCTAssertEqual(service.scheduled.first?.fireDate, start.addingTimeInterval(3 * day))
        XCTAssertEqual(service.scheduled.first?.title, InterfaceLocaleID.hebrew.text("playReminder.title"))
        XCTAssertEqual(Set(service.scheduled.map(\.identifier)).count, PlayReminderSchedule.pendingCount)

        // A later opening moves nothing but the reminders within 20 hours, in the app's language now.
        now = start.addingTimeInterval(2 * day + 10 * 60 * 60)
        await controller.appOpened(locale: .english)
        XCTAssertEqual(service.authorizationRequests, 1)
        XCTAssertEqual(service.scheduled.first?.fireDate, start.addingTimeInterval(6 * day))
        XCTAssertEqual(service.scheduled.first?.body, InterfaceLocaleID.english.text("playReminder.text"))
        XCTAssertEqual(service.removed.last, controller.identifiers)
    }

    @MainActor
    func testOnlyThePlusAppsRemind() {
        XCTAssertTrue(PlayReminderController(configuration: .configuration(for: .minikPlusEnglish)).isEnabled)
        XCTAssertFalse(PlayReminderController(configuration: .configuration(for: .minikMath)).isEnabled)
        XCTAssertFalse(PlayReminderController(configuration: .configuration(for: .minikPingPong)).isEnabled)
        XCTAssertFalse(PlayReminderController(
            configuration: ProductConfiguration.configuration(for: .minikPlus).setting(.playReminders, on: false)
        ).isEnabled)
    }

    func testTheReminderTextIsInEveryLanguage() {
        for locale in InterfaceLocaleID.allCases {
            for key in ["playReminder.title", "playReminder.text"] {
                let text = locale.text(String.LocalizationValue(key))
                XCTAssertNotEqual(text, key, "\(locale.rawValue): \(key)")
            }
        }
    }
}

private final class FakePlayReminderService: PlayReminderNotificationService, @unchecked Sendable {
    var authorizationRequests = 0
    var scheduled: [PlayReminderRequest] = []
    var removed: [[String]] = []

    func requestAuthorization() async -> Bool {
        authorizationRequests += 1
        return true
    }

    func isAuthorized() async -> Bool { true }

    func replace(_ identifiers: [String], with requests: [PlayReminderRequest], now: Date) async {
        removed.append(identifiers)
        scheduled = requests
    }
}
