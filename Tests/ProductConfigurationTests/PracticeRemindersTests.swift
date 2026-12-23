import XCTest
@testable import MinikPlus

/// The practice reminders of Minik Plus and Minik Plus English (the owner's spec, 2026-12-23; Android 1d6f312):
/// the first-launch ask, the Parent Area's switch, the notifications scheduled ahead, and the owner's sentences.
final class PracticeRemindersTests: XCTestCase {
    private let jerusalem = TimeZone(identifier: "Asia/Jerusalem")!
    private var defaults: UserDefaults!
    private var service: FakePracticeReminderService!
    private var now = Date()
    private var zone = TimeZone(identifier: "Asia/Jerusalem")!
    private var practice: [[String: LearningDay]] = []
    private var settingsOpened = 0
    /// MinikCommerceController.playableUntil: nil while the app is locked.
    private var playable: Date? = .distantFuture

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "PracticeRemindersTests.\(UUID().uuidString)")
        service = FakePracticeReminderService()
        now = at(2026, 12, 23, 9, 0)
        zone = jerusalem
        practice = []
        settingsOpened = 0
        playable = .distantFuture
    }

    private var today: Int { LocalDays.of(year: 2026, month: 12, day: 23) }

    private func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = jerusalem
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func store(_ product: ProductVariant = .minikPlus) -> PracticeReminderStore {
        PracticeReminderStore(product: product, userDefaults: defaults)
    }

    @MainActor
    private func controller(_ product: ProductVariant = .minikPlus, capturing: Bool = false) -> PracticeReminderController {
        PracticeReminderController(
            configuration: .configuration(for: product),
            store: store(product),
            service: service,
            clock: { [unowned self] in self.now },
            timeZone: { [unowned self] in self.zone },
            calendar: { [unowned self] in
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = self.zone
                return calendar
            },
            learningDays: { [unowned self] in self.practice },
            openSettings: { [unowned self] in self.settingsOpened += 1 },
            playableUntil: { [unowned self] in self.playable },
            capturing: capturing
        )
    }

    /// The local days of the pending notifications, first first.
    private func pendingDays() -> [Int] {
        service.pending.values
            .map { LocalDays.of(year: $0.dateComponents.year!, month: $0.dateComponents.month!, day: $0.dateComponents.day!) }
            .sorted()
    }

    // MARK: - Which apps

    @MainActor
    func testOnlyThePlusAppsHaveThem() {
        XCTAssertTrue(controller(.minikPlus).isEnabled)
        XCTAssertTrue(controller(.minikPlusEnglish).isEnabled)
        XCTAssertFalse(controller(.minikMath).isEnabled)
        XCTAssertFalse(controller(.minikPingPong).isEnabled)
        XCTAssertFalse(PracticeReminders.isEnabled(
            in: ProductConfiguration.configuration(for: .minikPlus).setting(.playReminders, on: false)
        ))
    }

    @MainActor
    func testTheOtherAppsAskAndScheduleNothing() async {
        service.authorizationStatus = .notDetermined
        for product in [ProductVariant.minikMath, .minikPingPong] {
            let reminders = controller(product)
            await reminders.appOpened(locale: .english)
            await reminders.askAtFirstLaunch()
            await reminders.appWentToBackground()
            await reminders.switchedOn()
            XCTAssertFalse(reminders.firstPromptPending)
        }
        XCTAssertEqual(service.calls, 0)
    }

    @MainActor
    func testScreenshotCapturesAskAndScheduleNothing() async {
        service.authorizationStatus = .allowed
        let reminders = controller(capturing: true)
        await reminders.appOpened(locale: .english)
        await reminders.switchedOn()
        XCTAssertEqual(service.calls, 0)
    }

    // MARK: - The first launch

    @MainActor
    func testAlreadyAllowedTurnsThemOnAtFourWithNoScreen() async throws {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        XCTAssertFalse(reminders.firstPromptPending)
        XCTAssertEqual(service.authorizationRequests, 0)
        XCTAssertTrue(store().on)
        XCTAssertEqual(store().onSince, today)
        let first = try XCTUnwrap(service.pending.values.sorted { $0.identifier < $1.identifier }.first)
        XCTAssertEqual(first.identifier, "minik.practice-reminder.20261223")
        XCTAssertEqual(first.dateComponents.day, 23)
        XCTAssertEqual(first.dateComponents.hour, 16)
        XCTAssertEqual(first.dateComponents.minute, 0)
        XCTAssertNil(first.dateComponents.timeZone, "floating: the local time wherever the phone is")
        XCTAssertEqual(first.kind, .regular)
        XCTAssertTrue(PracticeReminderTexts.sentences(.regular, locale: .english).contains(first.sentence))
        XCTAssertTrue(service.pending.count <= PracticeReminderRules.planDays)
        XCTAssertTrue(reminders.switchIsOn)
    }

    @MainActor
    func testNotDecidedAsksOnceOverTheHomeScreen() async {
        service.authorizationStatus = .notDetermined
        service.grants = true
        let reminders = controller()
        await reminders.appOpened(locale: .hebrew)
        XCTAssertTrue(reminders.firstPromptPending, "waits for the home screen")
        XCTAssertEqual(service.authorizationRequests, 0)
        XCTAssertTrue(service.pending.isEmpty)

        await reminders.askAtFirstLaunch()
        XCTAssertEqual(service.authorizationRequests, 1)
        XCTAssertTrue(store().on)
        XCTAssertFalse(service.pending.isEmpty)
        XCTAssertEqual(store().minutes, 16 * 60)
        XCTAssertTrue(service.pending.values.allSatisfy {
            PracticeReminderTexts.sentences($0.kind, locale: .hebrew).contains($0.sentence)
        })

        await reminders.appOpened(locale: .hebrew)
        await reminders.askAtFirstLaunch()
        XCTAssertFalse(reminders.firstPromptPending)
        XCTAssertEqual(service.authorizationRequests, 1, "only once")
    }

    @MainActor
    func testDeniedAtThePromptIsNeverAskedAgain() async {
        service.authorizationStatus = .notDetermined
        service.grants = false
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        await reminders.askAtFirstLaunch()
        XCTAssertFalse(store().on)
        XCTAssertTrue(service.pending.isEmpty)
        for _ in 0..<3 {
            await reminders.appOpened(locale: .english)
            XCTAssertFalse(reminders.firstPromptPending)
        }
        // The next launch does not ask either.
        service.authorizationStatus = .notDetermined
        let nextLaunch = controller()
        await nextLaunch.appOpened(locale: .english)
        XCTAssertFalse(nextLaunch.firstPromptPending)
        XCTAssertEqual(service.authorizationRequests, 1)
    }

    @MainActor
    func testDeniedInSettingsStaysOffAndIsNeverAsked() async {
        service.authorizationStatus = .denied
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        XCTAssertFalse(reminders.firstPromptPending)
        XCTAssertFalse(store().on)
        XCTAssertTrue(store().asked)
        XCTAssertEqual(service.authorizationRequests, 0)
        XCTAssertTrue(service.pending.isEmpty)
    }

    @MainActor
    func testTheOldRemindersAreRemovedOnce() async {
        defaults.set(true, forKey: "minik.learning-reminder.enabled.v1.minikPlus")
        defaults.set(1_800_000_000.0, forKey: "minik.play-reminders.started.v1.minikPlus")
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        let old = PracticeReminders.oldIdentifiers(for: .minikPlus)
        XCTAssertTrue(Set(old).isSubset(of: Set(service.removedPending)))
        XCTAssertTrue(Set(old).isSubset(of: Set(service.removedDelivered)))
        XCTAssertTrue(old.contains("minik.play-reminder.minikPlus.0"))
        XCTAssertTrue(old.contains("minik.play-reminder.minikPlus.19"))
        XCTAssertTrue(old.contains("minik.learning-reminder.minikPlus"))
        XCTAssertNil(defaults.object(forKey: "minik.learning-reminder.enabled.v1.minikPlus"))
        XCTAssertNil(defaults.object(forKey: "minik.play-reminders.started.v1.minikPlus"))

        service.removedPending = []
        await reminders.appOpened(locale: .english)
        XCTAssertFalse(service.removedPending.contains("minik.play-reminder.minikPlus.0"))
    }

    // MARK: - The plan

    @MainActor
    func testNoReminderTodayAfterPractice() async {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        XCTAssertEqual(pendingDays().first, today)

        // A game was played: an answer today.
        practice = [["20261223": LearningDay(right: 1, wrong: 0, seconds: 40)]]
        await reminders.practiceChanged()
        XCTAssertEqual(pendingDays().first, today + 1)
        XCTAssertNil(service.pending["minik.practice-reminder.20261223"])
    }

    @MainActor
    func testFiveMinutesInTheAppMakeADayOfPractice() async {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        now = now.addingTimeInterval(5 * 60)
        await reminders.appWentToBackground()
        XCTAssertEqual(pendingDays().first, today + 1)
    }

    @MainActor
    func testADeliveredReminderCountsAndTheNextSentenceDiffers() async throws {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        let todays = try XCTUnwrap(service.pending["minik.practice-reminder.20261223"])

        // 17:00: today's came at 16:00.
        now = at(2026, 12, 23, 17, 0)
        await reminders.appOpened(locale: .english)
        XCTAssertEqual(store().lastSent, today)
        XCTAssertEqual(store().lastSentence, todays.sentence)
        XCTAssertNil(service.pending["minik.practice-reminder.20261223"])
        let tomorrow = try XCTUnwrap(service.pending["minik.practice-reminder.20261224"])
        XCTAssertNotEqual(tomorrow.sentence, todays.sentence)
    }

    @MainActor
    func testAReminderThatCameWhileTheAppWasInFrontDoesNotCount() async {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        // Not shown (PracticeReminderNotificationDelegate.willPresent).
        let saved = store()
        saved.unshownDays = [today]
        now = at(2026, 12, 23, 17, 0)
        await reminders.appOpened(locale: .english)
        XCTAssertNil(store().lastSent)
        XCTAssertTrue(store().unshownDays.isEmpty)
    }

    @MainActor
    func testNothingWhileTheAppIsLocked() async {
        // Android e0ed9ec: before the free week, or after it with nothing bought, a reminder would only open the
        // purchase window.
        service.authorizationStatus = .allowed
        playable = nil
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        XCTAssertTrue(store().on, "the switch stays on")
        XCTAssertTrue(service.pending.isEmpty)
        // The free week started (or full access was bought): planned again.
        playable = .distantFuture
        await reminders.accessChanged()
        XCTAssertEqual(pendingDays().first, today)
        // The week ended with nothing bought: every pending one goes.
        playable = nil
        await reminders.accessChanged()
        XCTAssertTrue(service.pending.isEmpty)
    }

    @MainActor
    func testOnlyTheFreeWeeksDaysArePlanned() async {
        service.authorizationStatus = .allowed
        // The week ends on the 25th at noon: the 25th's 16:00 is after it.
        playable = at(2026, 12, 25, 12, 0)
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        XCTAssertEqual(pendingDays(), [today, today + 1])
        // Full access bought.
        playable = .distantFuture
        await reminders.accessChanged()
        XCTAssertTrue(pendingDays().count > 2)
    }

    @MainActor
    func testTheSwitchOffRemovesEveryPendingReminder() async {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        XCTAssertFalse(service.pending.isEmpty)
        await reminders.switchedOff()
        XCTAssertTrue(service.pending.isEmpty)
        XCTAssertFalse(reminders.switchIsOn)
        XCTAssertFalse(store().on)
        // Opened again: still off, nothing asked.
        await reminders.appOpened(locale: .english)
        XCTAssertTrue(service.pending.isEmpty)
        XCTAssertFalse(reminders.firstPromptPending)
    }

    @MainActor
    func testTheChosenTimeIsUsedAndKeptBetweenEightAndHalfPastSeven() async {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        await reminders.setChosenMinutes(8 * 60 + 47)
        XCTAssertEqual(reminders.chosenMinutes, 8 * 60 + 47)
        XCTAssertTrue(service.pending.values.allSatisfy { $0.dateComponents.hour == 8 && $0.dateComponents.minute == 47 })
        // It is 09:00: 08:47 has passed today, so from tomorrow.
        XCTAssertEqual(pendingDays().first, today + 1)
        await reminders.setChosenMinutes(23 * 60)
        XCTAssertEqual(reminders.chosenMinutes, 19 * 60 + 30)
        XCTAssertTrue(service.pending.values.allSatisfy { $0.dateComponents.hour == 19 && $0.dateComponents.minute == 30 })
    }

    @MainActor
    func testANewTimeZoneCountsTheDaysFromTheLocalDate() async {
        service.authorizationStatus = .allowed
        let reminders = controller()
        // 23:30 in London on the 23rd: today's 16:00 has passed.
        zone = TimeZone(identifier: "Europe/London")!
        now = ISO8601DateFormatter().date(from: "2026-12-23T23:30:00Z")!
        await reminders.appOpened(locale: .english)
        XCTAssertEqual(pendingDays().first, today + 1)
        // The same moment is 01:30 on the 24th in Israel: the 24th, at 16:00 local.
        zone = jerusalem
        await reminders.timeChanged()
        XCTAssertEqual(pendingDays().first, today + 1)
        XCTAssertTrue(service.pending.values.allSatisfy { $0.dateComponents.hour == 16 && $0.dateComponents.timeZone == nil })
    }

    // MARK: - The Parent Area's switch

    @MainActor
    func testTheSwitchAsksWhileNotDecided() async {
        service.authorizationStatus = .notDetermined
        service.grants = true
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        await reminders.switchedOn()
        XCTAssertEqual(service.authorizationRequests, 1)
        XCTAssertTrue(store().on)
        XCTAssertTrue(reminders.switchIsOn)
        XCTAssertFalse(reminders.firstPromptPending)
    }

    @MainActor
    func testTheSwitchOpensTheSettingsWhenDenied() async {
        service.authorizationStatus = .denied
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        await reminders.switchedOn()
        XCTAssertEqual(settingsOpened, 1)
        XCTAssertEqual(service.authorizationRequests, 0)
        XCTAssertFalse(reminders.switchIsOn)
        // Back from the settings with notifications allowed: on.
        service.authorizationStatus = .allowed
        await reminders.appOpened(locale: .english)
        XCTAssertTrue(store().on)
        XCTAssertTrue(reminders.switchIsOn)
        XCTAssertFalse(service.pending.isEmpty)
    }

    @MainActor
    func testTheSwitchIsOffWhileIOSBlocksThem() async {
        service.authorizationStatus = .allowed
        let reminders = controller()
        await reminders.appOpened(locale: .english)
        XCTAssertTrue(reminders.switchIsOn)
        // Turned off in the iPhone's Settings.
        service.authorizationStatus = .denied
        await reminders.refresh()
        XCTAssertFalse(reminders.switchIsOn)
        await reminders.appOpened(locale: .english)
        XCTAssertTrue(service.pending.isEmpty)
    }

    // MARK: - The texts

    func testTheOwnersSentences() {
        XCTAssertEqual(PracticeReminderTexts.sentences(.regular, locale: .english), [
            "Minik's reminder: 10 minutes of practice today 🙂",
            "Got 10 minutes? Minik is ready for an adventure 🌈",
            "Time for a quick game with Minik 😎",
            "Letters, numbers or a story? You choose today!",
            "Play one game with Minik 🎈",
            "Which game shall we play with Minik today?",
        ])
        XCTAssertEqual(PracticeReminderTexts.sentences(.comeback, locale: .english), [
            "Minik is here whenever you're ready 🌈",
            "Ready for a quick game? 🙂",
        ])
        XCTAssertEqual(PracticeReminderTexts.sentences(.progress, locale: .english), ["See the progress in the parents' area"])
        XCTAssertEqual(PracticeReminderTexts.sentences(.regular, locale: .hebrew), [
            "מיניק מזכיר לכם לתרגל היום 10 דקות 🙂",
            "יש לכם 10 דקות? מיניק מוכן להרפתקה 🌈",
            "זמן טוב למשחק קצר עם מיניק? 😎",
            "אותיות, מספרים או סיפור? היום אתם בוחרים",
            "הפסקה קטנה, משחק אחד עם מיניק 🎈",
            "איזה משחק נשחק היום עם מיניק?",
        ])
        XCTAssertEqual(PracticeReminderTexts.sentences(.comeback, locale: .hebrew), [
            "מיניק כאן מתי שנוח לכם 🌈",
            "רוצים לחזור למשחק קצר? 🙂",
        ])
        XCTAssertEqual(PracticeReminderTexts.sentences(.progress, locale: .hebrew), ["אפשר לראות את ההתקדמות באזור ההורים"])
        XCTAssertTrue(PracticeReminderTexts.sentences(.nothing, locale: .english).isEmpty)
    }

    func testTheOtherLanguagesUseTheEnglishSentencesForNow() {
        for locale in InterfaceLocaleID.allCases where locale != .hebrew {
            for kind in [PracticeReminderKind.regular, .comeback, .progress] {
                XCTAssertEqual(
                    PracticeReminderTexts.sentences(kind, locale: locale),
                    PracticeReminderTexts.sentences(kind, locale: .english),
                    locale.rawValue
                )
            }
        }
    }

    func testTheParentAreaLabelsAreInEveryLanguage() {
        XCTAssertEqual(InterfaceLocaleID.english.text("practiceReminders.title"), "Practice reminders")
        XCTAssertEqual(
            InterfaceLocaleID.english.text("practiceReminders.hint"),
            "At most one gentle message a day. No reminder on a day of practice."
        )
        XCTAssertEqual(InterfaceLocaleID.english.text("practiceReminders.time"), "Reminder time")
        XCTAssertEqual(InterfaceLocaleID.hebrew.text("practiceReminders.title"), "תזכורות תרגול")
        XCTAssertEqual(InterfaceLocaleID.hebrew.text("practiceReminders.time"), "שעת התזכורת")
        for key in ["practiceReminders.title", "practiceReminders.hint", "practiceReminders.time"] {
            let english = InterfaceLocaleID.english.text(String.LocalizationValue(key))
            for locale in InterfaceLocaleID.allCases {
                let text = locale.text(String.LocalizationValue(key))
                XCTAssertNotEqual(text, key, "\(locale.rawValue): \(key)")
                if locale != .english {
                    XCTAssertNotEqual(text, english, "\(locale.rawValue): \(key) is translated")
                }
            }
        }
    }

    func testTheTimeIsShownInThePhonesClock() {
        XCTAssertEqual(PracticeReminderTimeText.text(16 * 60, locale: .english, twentyFourHour: true), "16:00")
        XCTAssertTrue(PracticeReminderTimeText.text(16 * 60, locale: .english, twentyFourHour: false).hasPrefix("4:00"))
        XCTAssertEqual(PracticeReminderTimeText.text(23 * 60, locale: .english, twentyFourHour: true), "19:30")
        XCTAssertEqual(PracticeReminderTimeText.minutes(of: PracticeReminderTimeText.date(minutes: 8 * 60 + 47)), 8 * 60 + 47)
    }

    /// Minik Plus English: no Hebrew in its catalog's reminder texts, and the same keys as the full catalog.
    func testTheEnglishOnlyCatalogHasNoHebrewReminderText() throws {
        let all = try catalogStrings(variant: "All")
        let englishOnly = try catalogStrings(variant: "EnglishOnly")
        let keys = ["practiceReminders.title", "practiceReminders.hint", "practiceReminders.time"]
            + PracticeReminderTexts.regularKeys + PracticeReminderTexts.comebackKeys + PracticeReminderTexts.progressKeys
        for key in keys {
            let full = try XCTUnwrap((all[key] as? [String: Any])?["localizations"] as? [String: Any], key)
            XCTAssertNotNil(full["he"], key)
            let entry = try XCTUnwrap(englishOnly[key] as? [String: Any], key)
            let localizations = try XCTUnwrap(entry["localizations"] as? [String: Any], key)
            XCTAssertNil(localizations["he"], key)
            let text = String(data: try JSONSerialization.data(withJSONObject: entry), encoding: .utf8) ?? ""
            XCTAssertFalse(text.unicodeScalars.contains { (0x0590...0x05FF).contains($0.value) }, key)
        }
    }

    private func catalogStrings(variant: String, file: StaticString = #filePath) throws -> [String: Any] {
        let repoRoot = URL(fileURLWithPath: "\(file)")
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = repoRoot
            .appendingPathComponent("Resources")
            .appendingPathComponent("Localization")
            .appendingPathComponent(variant)
            .appendingPathComponent("Localizable.xcstrings")
        let data = try Data(contentsOf: url)
        let catalog = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(catalog["strings"] as? [String: Any])
    }
}

private final class FakePracticeReminderService: PracticeReminderNotificationService, @unchecked Sendable {
    var authorizationStatus: PracticeReminderAuthorization = .notDetermined
    var grants = true
    var authorizationRequests = 0
    var pending: [String: PracticeReminderRequest] = [:]
    var delivered: [String] = []
    var removedPending: [String] = []
    var removedDelivered: [String] = []
    /// Every call, to check that an app without the reminders never touches the notifications.
    var calls = 0

    func authorization() async -> PracticeReminderAuthorization {
        calls += 1
        return authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        calls += 1
        authorizationRequests += 1
        if authorizationStatus == .notDetermined {
            authorizationStatus = grants ? .allowed : .denied
        }
        return authorizationStatus == .allowed
    }

    func pendingIdentifiers() async -> [String] {
        calls += 1
        return Array(pending.keys)
    }

    func deliveredIdentifiers() async -> [String] {
        calls += 1
        return delivered
    }

    func removePending(_ identifiers: [String]) async {
        calls += 1
        removedPending += identifiers
        for identifier in identifiers { pending[identifier] = nil }
    }

    func removeDelivered(_ identifiers: [String]) async {
        calls += 1
        removedDelivered += identifiers
        delivered.removeAll { identifiers.contains($0) }
    }

    func add(_ requests: [PracticeReminderRequest]) async {
        calls += 1
        for request in requests { pending[request.identifier] = request }
    }
}
