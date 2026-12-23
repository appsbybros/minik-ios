import Foundation
import UIKit
import UserNotifications

// Android reminders/PracticeReminders.kt and PracticeRemindersHome.kt (1d6f312): the practice reminders of Minik Plus
// and Minik Plus English (the owner's spec, 2026-12-23). Local notifications only: no server, nothing leaves the
// phone. At most one a day, at the parent's time (16:00 local by default, 08:00-19:30), never the child's name or
// scores, never on a day of practice (the weekly progress message may come then: it is for the parent). The rules
// are in PracticeReminderRules.swift.
//
// iOS cannot run code at the chosen time, so each time the app opens or goes to the background, a game screen
// closes, the time zone or the clock changes, or the parent changes the switch or the time, the pending reminders
// are removed and the coming days scheduled again: one-shot calendar notifications with floating date components
// (no time zone), so each comes at the chosen local time wherever the phone is. iOS keeps them after a restart.
//
// Permission: asked once, at the first launch (or the first after this update), with the system's own prompt only
// and only over the home screen (MinikActivityHubView); the Parent Area switch (PracticeRemindersEntry.swift) is the
// parent's own way to turn them on or off later.
//
// In these two apps they replace the "Minik misses you" reminders of 2026-12-11 (every 3 days, asked after the free
// week; this file was PlayReminders.swift) and the weekly learning reminder of the Parent Area
// (LearningReminderNotifications.swift, which Minik Math Plus keeps). Both are removed once.

/// The practice reminders' names and switch, for every part of the app (no actor).
enum PracticeReminders {
    static let identifierPrefix = "minik.practice-reminder."
    static let threadIdentifier = "minik.practice-reminder"
    /// The notification's kind in its userInfo ("regular", "comeback" or "progress").
    static let kindKey = "minikPracticeReminder"

    /// Android PracticeReminders.enabled (IS_PLUS && PLAY_REMINDERS): Minik Plus and Minik Plus English.
    /// QA captures of the Parent Area with the reminders on: `-MinikScreenshotScene parents.reminders`, and with the
    /// time picker open: `parents.reminders.time`.
    static var capturesSwitchOn: Bool { StoreScreenshotScene.name?.hasPrefix("parents.reminders") == true }
    static var capturesTimePicker: Bool { StoreScreenshotScene.name == "parents.reminders.time" }

    static func isEnabled(in configuration: ProductConfiguration) -> Bool {
        configuration.isOn(.playReminders)
            && (configuration.variant == .minikPlus || configuration.variant == .minikPlusEnglish)
    }

    /// One notification per day: a new plan replaces the day's request.
    static func identifier(day: Int) -> String {
        identifierPrefix + LocalDays.key(day)
    }

    /// The reminders these replace: PlayReminderController's 20 (2026-12-11) and LearningReminderPolicy's weekly one.
    static func oldIdentifiers(for product: ProductVariant) -> [String] {
        (0..<20).map { "minik.play-reminder.\(product.rawValue).\($0)" } + ["minik.learning-reminder.\(product.rawValue)"]
    }
}

/// The practice reminders' texts (the owner's sentences, 2026-12-23; Android reminder_strings.xml), in the catalogs:
/// the Hebrew ones only in Resources/Localization/All, so Minik Plus English has none. The other languages show the
/// English sentences until the owner approves their translations (proposed in minik-reminder-translations.txt);
/// the Parent Area's labels are in every language.
enum PracticeReminderTexts {
    static let regularKeys = (1...6).map { "practiceReminders.regular.\($0)" }
    static let comebackKeys = (1...2).map { "practiceReminders.comeback.\($0)" }
    static let progressKeys = ["practiceReminders.progress.1"]

    static func keys(_ kind: PracticeReminderKind) -> [String] {
        switch kind {
        case .nothing: return []
        case .regular: return regularKeys
        case .comeback: return comebackKeys
        case .progress: return progressKeys
        }
    }

    /// The sentences of `kind` in the app's language: Hebrew in Hebrew, English in every other language for now.
    static func sentences(_ kind: PracticeReminderKind, locale: InterfaceLocaleID) -> [String] {
        let language: InterfaceLocaleID = locale == .hebrew ? .hebrew : .english
        return keys(kind).map { language.text(String.LocalizationValue($0)) }
    }
}

/// One scheduled practice reminder.
struct PracticeReminderRequest: Equatable, Sendable {
    let identifier: String
    let sentence: String
    let kind: PracticeReminderKind
    let dateComponents: DateComponents
}

protocol PracticeReminderNotificationService: Sendable {
    func authorization() async -> PracticeReminderAuthorization
    /// The system's own prompt (iOS shows it only while the parent has not decided); true when allowed.
    func requestAuthorization() async -> Bool
    func pendingIdentifiers() async -> [String]
    func deliveredIdentifiers() async -> [String]
    func removePending(_ identifiers: [String]) async
    func removeDelivered(_ identifiers: [String]) async
    func add(_ requests: [PracticeReminderRequest]) async
}

final class UserNotificationsPracticeReminderService: PracticeReminderNotificationService, @unchecked Sendable {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func authorization() async -> PracticeReminderAuthorization {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .allowed
        case .notDetermined:
            return .notDetermined
        case .denied:
            return .denied
        @unknown default:
            return .denied
        }
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func pendingIdentifiers() async -> [String] {
        await center.pendingNotificationRequests().map(\.identifier)
    }

    func deliveredIdentifiers() async -> [String] {
        await center.deliveredNotifications().map(\.request.identifier)
    }

    func removePending(_ identifiers: [String]) async {
        guard !identifiers.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func removeDelivered(_ identifiers: [String]) async {
        guard !identifiers.isEmpty else { return }
        center.removeDeliveredNotifications(withIdentifiers: identifiers)
    }

    func add(_ requests: [PracticeReminderRequest]) async {
        for request in requests {
            let content = UNMutableNotificationContent()
            // The sentence is the whole message: the body, with no title (Android e0ed9ec: as a title, Android 12 cut
            // it beside the time; iOS also cuts a title to one line). The body wraps, under the app's name.
            content.body = request.sentence
            content.sound = .default
            content.threadIdentifier = PracticeReminders.threadIdentifier
            content.userInfo = [PracticeReminders.kindKey: request.kind.rawValue]
            let trigger = UNCalendarNotificationTrigger(dateMatching: request.dateComponents, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: request.identifier, content: content, trigger: trigger))
        }
    }
}

/// What the practice reminders keep: one set per app on the device (not per child), as Android's
/// "minik_play_reminders" preferences. Days are kept as "yyyyMMdd".
struct PracticeReminderStore: @unchecked Sendable {
    private let defaults: UserDefaults
    private let product: ProductVariant

    init(product: ProductVariant, userDefaults: UserDefaults = .standard) {
        self.product = product
        defaults = userDefaults
    }

    /// The first-launch question was decided (allowed, asked, denied, or the parent's own choice): never asked again.
    var asked: Bool {
        get { defaults.bool(forKey: key("asked")) }
        nonmutating set { defaults.set(newValue, forKey: key("asked")) }
    }

    var on: Bool {
        get { defaults.bool(forKey: key("on")) }
        nonmutating set { defaults.set(newValue, forKey: key("on")) }
    }

    /// The parent's time, minutes after local midnight (16:00 until chosen).
    var minutes: Int {
        get {
            defaults.object(forKey: key("minutes")) == nil
                ? PracticeReminderRules.defaultMinutes
                : PracticeReminderRules.clampMinutes(defaults.integer(forKey: key("minutes")))
        }
        nonmutating set { defaults.set(PracticeReminderRules.clampMinutes(newValue), forKey: key("minutes")) }
    }

    var onSince: Int? {
        get { day("on-since") }
        nonmutating set { setDay(newValue, "on-since") }
    }

    var lastSent: Int? {
        get { day("last-sent") }
        nonmutating set { setDay(newValue, "last-sent") }
    }

    var lastComeback: Int? {
        get { day("last-comeback") }
        nonmutating set { setDay(newValue, "last-comeback") }
    }

    var lastProgress: Int? {
        get { day("last-progress") }
        nonmutating set { setDay(newValue, "last-progress") }
    }

    var lastOpened: Int? {
        get { day("last-opened") }
        nonmutating set { setDay(newValue, "last-opened") }
    }

    var lastSentence: String? {
        get { defaults.string(forKey: key("last-sentence")) }
        nonmutating set { write(newValue, "last-sentence") }
    }

    /// The app's time in front per day (PracticeReminderRules.addForeground).
    var foreground: String? {
        get { defaults.string(forKey: key("foreground")) }
        nonmutating set { write(newValue, "foreground") }
    }

    /// The notifications scheduled now. Those whose time has passed were delivered: the next plan goes on from them.
    var plan: [PracticeReminderRules.PlannedReminder] {
        get {
            defaults.data(forKey: key("plan"))
                .flatMap { try? JSONDecoder().decode([PracticeReminderRules.PlannedReminder].self, from: $0) } ?? []
        }
        nonmutating set {
            if newValue.isEmpty {
                defaults.removeObject(forKey: key("plan"))
            } else {
                defaults.set(try? JSONEncoder().encode(newValue), forKey: key("plan"))
            }
        }
    }

    /// Planned days whose notification came while the app was in front, so it was not shown (Android posts none
    /// then): they do not count as sent.
    var unshownDays: Set<Int> {
        get { Set((defaults.stringArray(forKey: key("unshown")) ?? []).compactMap { LocalDays.fromKey($0) }) }
        nonmutating set {
            if newValue.isEmpty {
                defaults.removeObject(forKey: key("unshown"))
            } else {
                defaults.set(newValue.sorted().map(LocalDays.key), forKey: key("unshown"))
            }
        }
    }

    var oldRemindersRemoved: Bool {
        get { defaults.bool(forKey: key("old-removed")) }
        nonmutating set { defaults.set(newValue, forKey: key("old-removed")) }
    }

    /// The saved values of the reminders these replace (PlayReminderStore's dates, the weekly reminder's switch).
    func forgetOldReminders() {
        defaults.removeObject(forKey: "minik.play-reminders.started.v1.\(product.rawValue)")
        defaults.removeObject(forKey: "minik.play-reminders.last-opened.v1.\(product.rawValue)")
        defaults.removeObject(forKey: "minik.learning-reminder.enabled.v1.\(product.rawValue)")
    }

    private func key(_ name: String) -> String {
        "minik.practice-reminders.v1.\(product.rawValue).\(name)"
    }

    private func day(_ name: String) -> Int? {
        LocalDays.fromKey(defaults.string(forKey: key(name)))
    }

    private func setDay(_ day: Int?, _ name: String) {
        write(day.map(LocalDays.key), name)
    }

    private func write(_ text: String?, _ name: String) {
        if let text {
            defaults.set(text, forKey: key(name))
        } else {
            defaults.removeObject(forKey: key(name))
        }
    }
}

@MainActor
final class PracticeReminderController: ObservableObject {
    let product: ProductVariant
    /// Minik Plus and Minik Plus English (PracticeReminders.isEnabled).
    let isEnabled: Bool

    /// The Parent Area's switch: on while the reminders are on and iOS lets them through (Android
    /// PracticeRemindersEntry.show).
    @Published private(set) var switchIsOn = false
    @Published private(set) var chosenMinutes: Int
    /// The home screen still has the system's first-launch prompt to show (Android askPending).
    @Published private(set) var firstPromptPending = false

    /// App Store screenshot and QA captures never ask, schedule or remove anything.
    private let live: Bool
    /// The weekly progress message: the app has Learning Progress (Android BuildConfig.LEARNING_PROGRESS).
    private let progressAvailable: Bool
    private let store: PracticeReminderStore
    private let service: any PracticeReminderNotificationService
    private let clock: () -> Date
    private let timeZone: () -> TimeZone
    private let calendar: () -> Calendar
    private let learningDays: () async -> [[String: LearningDay]]
    private let openSettings: @MainActor () -> Void
    /// Until when the child can play: nil while the app is locked (MinikCommerceController.playableUntil).
    private let playableUntil: @MainActor () -> Date?
    /// The app's language at the last opening: the coming notifications are written in it. Nil until the app was
    /// opened: nothing is planned before.
    private var locale: InterfaceLocaleID?
    private var foregroundSince: Date?
    private var waitingForSettings = false
    /// One new plan at a time.
    private var running: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []

    init(
        configuration: ProductConfiguration,
        store: PracticeReminderStore? = nil,
        service: any PracticeReminderNotificationService = UserNotificationsPracticeReminderService(),
        clock: @escaping () -> Date = Date.init,
        timeZone: @escaping () -> TimeZone = { TimeZone.current },
        calendar: @escaping () -> Calendar = { Calendar.current },
        learningDays: (() async -> [[String: LearningDay]])? = nil,
        openSettings: (@MainActor () -> Void)? = nil,
        playableUntil: (@MainActor () -> Date?)? = nil,
        capturing: Bool = StoreScreenshotScene.name != nil
    ) {
        product = configuration.variant
        isEnabled = PracticeReminders.isEnabled(in: configuration)
        live = !capturing
        progressAvailable = LearningRecorder.isAvailable(in: configuration.variant)
        let resolvedStore = store ?? PracticeReminderStore(product: configuration.variant)
        self.store = resolvedStore
        self.service = service
        self.clock = clock
        self.timeZone = timeZone
        self.calendar = calendar
        // Where LearningRecorder writes the answers and the practice seconds.
        self.learningDays = learningDays ?? { await LearningRecorder.store.allDays() }
        self.openSettings = openSettings ?? {
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
        self.playableUntil = playableUntil ?? { .distantFuture }
        chosenMinutes = resolvedStore.minutes
        if isEnabled && live {
            // Android ReminderTimeChangeReceiver: a new time zone (a trip) or a clock set by hand.
            for name in [UIApplication.significantTimeChangeNotification, Notification.Name.NSSystemTimeZoneDidChange] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    Task { @MainActor in await self?.timeChanged() }
                })
            }
        }
    }

    // MARK: - The app's side

    /// The app was opened or came back (Android onAppOpened): the old reminders go once, the first-launch rule
    /// (allowed already: on, with no screen; not decided: the home screen asks), and the coming days again.
    func appOpened(locale: InterfaceLocaleID) async {
        guard isEnabled, live else { return }
        self.locale = locale
        let now = clock()
        if foregroundSince == nil { foregroundSince = now }
        store.lastOpened = today(now)
        await removeOldRemindersOnce()
        let authorization = await service.authorization()
        var flow = PracticeReminderFirstLaunchFlow(asked: store.asked, on: store.on)
        _ = flow.step(authorization: authorization, homeShowing: false)
        if flow.on && !store.on {
            turnOnState(now)
        } else if flow.asked {
            store.asked = true
        }
        firstPromptPending = PracticeReminderRules.firstLaunch(asked: store.asked, authorization: authorization) == .ask
        // Back from the app's notification settings, opened by the switch: on if iOS allows them now.
        if waitingForSettings {
            waitingForSettings = false
            if authorization == .allowed && !store.on { turnOnState(now) }
        }
        await reschedule()
    }

    /// The app went to the background (Android onAppPaused): 5 minutes in the app make a day of practice (a small
    /// record of the last 40 days), and the coming days are planned with today's practice.
    func appWentToBackground() async {
        guard isEnabled, live else { return }
        let now = clock()
        if let since = foregroundSince {
            foregroundSince = nil
            store.foreground = PracticeReminderRules.addForeground(
                store.foreground, today: today(now), seconds: Int(now.timeIntervalSince(since))
            )
        }
        await reschedule()
    }

    /// A game screen closed: today may be a day of practice now, so its reminder may go.
    func practiceChanged() async {
        guard isEnabled, live, store.on else { return }
        await reschedule()
    }

    /// The app's language changed: the coming notifications are written again in it.
    func languageChanged(_ locale: InterfaceLocaleID) async {
        guard isEnabled, live else { return }
        self.locale = locale
        if store.on { await reschedule() }
    }

    /// The free week started or ended, or full access was bought: the days the child can play changed.
    func accessChanged() async {
        guard isEnabled, live, store.on else { return }
        await reschedule()
    }

    /// A new time zone or a clock set by hand: the coming days are counted again from the local date.
    func timeChanged() async {
        guard isEnabled, live, store.on else { return }
        await reschedule()
    }

    /// The home screen really shows (Android startFirstPrompt and onFirstPromptAnswered): the system's prompt, once.
    /// "Allow" turns the reminders on at 16:00; any other answer leaves them off, and the app never asks by itself
    /// again.
    func askAtFirstLaunch() async {
        guard isEnabled, live, firstPromptPending else { return }
        firstPromptPending = false
        let authorization = await service.authorization()
        var flow = PracticeReminderFirstLaunchFlow(asked: store.asked, on: store.on)
        let prompt = flow.step(authorization: authorization, homeShowing: true)
        if flow.asked { store.asked = true }
        if prompt {
            flow.answered(granted: await service.requestAuthorization())
        }
        if flow.on && !store.on { turnOnState(clock()) }
        await reschedule()
    }

    // MARK: - The Parent Area's side

    /// The parent turned the switch on (their own action, so the app may ask here; Android switchedOn): on at once
    /// when allowed, the system's prompt while iOS still shows it, else the app's notification settings (on when the
    /// app comes back with notifications allowed).
    func switchedOn() async {
        guard isEnabled, live else { return }
        store.asked = true
        firstPromptPending = false
        switch PracticeReminderRules.switchOn(authorization: await service.authorization()) {
        case .turnOn:
            turnOnState(clock())
        case .request:
            if await service.requestAuthorization() { turnOnState(clock()) }
        case .openSettings:
            waitingForSettings = true
            openSettings()
        }
        await reschedule()
    }

    /// Off: every pending reminder is removed (Android turnOff).
    func switchedOff() async {
        guard isEnabled, live else { return }
        store.on = false
        store.asked = true
        firstPromptPending = false
        waitingForSettings = false
        await reschedule()
    }

    /// The parent's time, 08:00 to 19:30.
    func setChosenMinutes(_ minutes: Int) async {
        guard isEnabled else { return }
        store.minutes = minutes
        chosenMinutes = store.minutes
        if live && store.on { await reschedule() }
    }

    /// The Parent Area shows: the switch as iOS allows it now.
    func refresh() async {
        guard isEnabled else { return }
        chosenMinutes = store.minutes
        guard live else {
            // QA captures "parents.reminders" and "parents.reminders.time": the switch on, at the chosen time; nothing
            // is asked or scheduled.
            switchIsOn = store.on || PracticeReminders.capturesSwitchOn
            return
        }
        updateSwitch(await service.authorization())
    }

    // MARK: - Scheduling

    /// Removes the pending practice reminders and schedules the coming days again (one plan at a time).
    func reschedule() async {
        guard isEnabled, live else { return }
        let previous = running
        let task = Task { @MainActor [weak self] in
            await previous?.value
            await self?.rescheduleNow()
        }
        running = task
        await task.value
    }

    private func rescheduleNow() async {
        guard let locale else { return }
        let now = clock()
        let zone = timeZone()
        let today = LocalDays.of(now, timeZone: zone)
        let nowMinutes = LocalDays.minutesOfDay(now, timeZone: zone)
        recordDelivered(today: today, nowMinutes: nowMinutes)
        let pending = (await service.pendingIdentifiers()).filter { $0.hasPrefix(PracticeReminders.identifierPrefix) }
        await service.removePending(Array(Set(pending + store.plan.map { PracticeReminders.identifier(day: $0.day) })))
        store.plan = []
        let authorization = await service.authorization()
        updateSwitch(authorization)
        guard store.on, authorization == .allowed else { return }
        // Android e0ed9ec: before the free week, or after it with nothing bought, the whole app is locked and a
        // reminder would only open the purchase window (the owner's spec allows no purchase offers): nothing then.
        // During the week, only the days up to its end; the next app open or a purchase plans again.
        guard let playable = playableUntil() else { return }
        let openUntil: Int? = playable == .distantFuture ? nil : PracticeReminderRules.localMinute(
            day: LocalDays.of(playable, timeZone: zone),
            minutes: LocalDays.minutesOfDay(playable, timeZone: zone)
        )

        let since = today - PracticeReminderRules.keepDays
        let practiceDays = PracticeReminderRules.practiceDays(
            learningDays: await learningDays(), since: since, calendar: calendar()
        ).union(PracticeReminderRules.foregroundPracticeDays(store.foreground, since: since))
        let history = PracticeReminderRules.History(
            onSince: store.onSince ?? today,
            lastSent: store.lastSent,
            lastComeback: store.lastComeback,
            lastProgress: store.lastProgress,
            lastOpened: store.lastOpened
        )
        var random = SystemRandomNumberGenerator()
        let plan = PracticeReminderRules.plan(
            today: today,
            nowMinutes: nowMinutes,
            chosenMinutes: store.minutes,
            practiceDays: practiceDays,
            history: history,
            progressAvailable: progressAvailable,
            openUntil: openUntil,
            lastSentence: store.lastSentence,
            sentences: { PracticeReminderTexts.sentences($0, locale: locale) },
            random: &random
        )
        let phoneCalendar = calendar()
        await service.add(plan.map { reminder in
            PracticeReminderRequest(
                identifier: PracticeReminders.identifier(day: reminder.day),
                sentence: reminder.sentence,
                kind: reminder.kind,
                dateComponents: LocalDays.triggerComponents(day: reminder.day, minutes: reminder.minutes, calendar: phoneCalendar)
            )
        })
        store.plan = plan
        // Android posts every reminder under one id, so a new one replaces the last: only the newest stays here too.
        let delivered = (await service.deliveredIdentifiers())
            .filter { $0.hasPrefix(PracticeReminders.identifierPrefix) }
            .sorted()
        if delivered.count > 1 {
            await service.removeDelivered(Array(delivered.dropLast()))
        }
    }

    /// The planned notifications whose time has passed were delivered: they become the history the next plan goes
    /// on from (at most one a day, the come-back and progress spacing, the last sentence).
    private func recordDelivered(today: Int, nowMinutes: Int) {
        let plan = store.plan
        let delivered = plan
            .filter { $0.day < today || ($0.day == today && $0.minutes <= nowMinutes) }
            .sorted { $0.day < $1.day }
        guard !delivered.isEmpty else { return }
        let unshown = store.unshownDays
        for reminder in delivered where !unshown.contains(reminder.day) {
            store.lastSent = max(store.lastSent ?? reminder.day, reminder.day)
            store.lastSentence = reminder.sentence
            if reminder.kind == .comeback { store.lastComeback = max(store.lastComeback ?? reminder.day, reminder.day) }
            if reminder.kind == .progress { store.lastProgress = max(store.lastProgress ?? reminder.day, reminder.day) }
        }
        store.plan = plan.filter { !delivered.contains($0) }
        store.unshownDays = unshown.subtracting(delivered.map(\.day)).filter { $0 > today - PracticeReminderRules.keepDays }
    }

    private func turnOnState(_ now: Date) {
        if !store.on { store.onSince = today(now) }
        store.on = true
        store.asked = true
        firstPromptPending = false
    }

    private func updateSwitch(_ authorization: PracticeReminderAuthorization) {
        switchIsOn = store.on && authorization == .allowed
        chosenMinutes = store.minutes
    }

    /// Once: the reminders these replace go, pending and delivered, with their saved values.
    private func removeOldRemindersOnce() async {
        guard !store.oldRemindersRemoved else { return }
        let old = PracticeReminders.oldIdentifiers(for: product)
        await service.removePending(old)
        await service.removeDelivered(old)
        store.forgetOldReminders()
        store.oldRemindersRemoved = true
    }

    private func today(_ now: Date) -> Int {
        LocalDays.of(now, timeZone: timeZone())
    }
}

/// A tapped practice reminder, for the hub (Android PracticeReminders.readTap): every tap brings the home screen,
/// and the weekly progress message then opens Learning Progress through the parents' gate, once.
@MainActor
final class PracticeReminderTaps: ObservableObject {
    static let shared = PracticeReminderTaps()

    @Published private(set) var homeRequests = 0
    @Published private(set) var openProgressPending = false

    func tapped(kind: PracticeReminderKind?) {
        if kind == .progress { openProgressPending = true }
        homeRequests += 1
    }

    func takeOpenProgress() -> Bool {
        defer { openProgressPending = false }
        return openProgressPending
    }
}

/// The notification center's delegate in Minik Plus and Minik Plus English: a tap goes to PracticeReminderTaps;
/// while the app is in front no reminder is shown, as Android posts none then (the child is already here).
final class PracticeReminderNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = PracticeReminderNotificationDelegate()

    /// Set once, before the delegate is installed.
    private var store: PracticeReminderStore?

    /// Set before the app finishes launching, so a tap that opens the app reaches it. The other apps keep iOS's
    /// default (no delegate).
    static func install(for configuration: ProductConfiguration) {
        guard PracticeReminders.isEnabled(in: configuration), StoreScreenshotScene.name == nil else { return }
        shared.store = PracticeReminderStore(product: configuration.variant)
        UNUserNotificationCenter.current().delegate = shared
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let identifier = notification.request.identifier
        if identifier.hasPrefix(PracticeReminders.identifierPrefix),
           let store,
           let day = LocalDays.fromKey(String(identifier.dropFirst(PracticeReminders.identifierPrefix.count))) {
            store.unshownDays = store.unshownDays.union([day])
        }
        completionHandler([])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let request = response.notification.request
        guard request.identifier.hasPrefix(PracticeReminders.identifierPrefix) else {
            completionHandler()
            return
        }
        let kind = (request.content.userInfo[PracticeReminders.kindKey] as? String).flatMap(PracticeReminderKind.init(rawValue:))
        Task { @MainActor in
            PracticeReminderTaps.shared.tapped(kind: kind)
            completionHandler()
        }
    }
}
