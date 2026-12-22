import Foundation
import UserNotifications

// Android reminders/PlayReminders.kt (6095509, the owner's plan of 2026-12-11): the Plus apps send
// "Minik misses you!" every 3 days. Permission is asked with the system's own prompt only (no
// explanation screen), right after the parent starts the free week. A reminder within 20 hours of
// the app being opened is skipped. Off where the app's PLAY_REMINDERS switch is off
// (PlusFeature.playReminders).
//
// iOS cannot run code when a notification is due (Android's WorkManager worker checks the last
// opening then), so each opening of the app schedules the coming reminders again as one-shot
// notifications on the same 3-day beat from the free week's start, leaving out those within 20
// hours of this opening. Their text is in the app's language of that opening, as Android writes
// the app's language down on each opening (rememberLanguage).

/// When the reminders come (pure, unit tested).
enum PlayReminderSchedule {
    /// Android INTERVAL_DAYS.
    static let interval: TimeInterval = 3 * 24 * 60 * 60
    /// Android QUIET_AFTER_PLAY_MILLIS: no reminder within 20 hours of playing.
    static let quietAfterPlay: TimeInterval = 20 * 60 * 60
    /// How many reminders are kept scheduled (60 days without opening the app; iOS keeps 64 per app,
    /// and the weekly learning reminder needs one).
    static let pendingCount = 20

    /// The next `count` reminder times: every 3 days from `start` (the free week's start), after
    /// `now`, and none within 20 hours of `lastOpened`.
    static func times(start: Date, now: Date, lastOpened: Date?, count: Int = pendingCount) -> [Date] {
        guard count > 0 else { return [] }
        let earliest = max(now, lastOpened.map { $0.addingTimeInterval(quietAfterPlay) } ?? now)
        // The first beat after `earliest` (at least the first one, 3 days after the start).
        let elapsed = earliest.timeIntervalSince(start)
        var beat = max(1, Int((elapsed / interval).rounded(.down)))
        var times: [Date] = []
        while times.count < count {
            let time = start.addingTimeInterval(Double(beat) * interval)
            if time > earliest {
                times.append(time)
            }
            beat += 1
        }
        return times
    }

    /// Android shouldRemind: remind unless the app was opened in the last 20 hours.
    static func shouldRemind(at time: Date, lastOpened: Date?) -> Bool {
        guard let lastOpened else { return true }
        return time.timeIntervalSince(lastOpened) >= quietAfterPlay
    }
}

/// One scheduled reminder.
struct PlayReminderRequest: Equatable, Sendable {
    let identifier: String
    let title: String
    let body: String
    let fireDate: Date
}

protocol PlayReminderNotificationService: Sendable {
    /// The system's own prompt when the parent was not asked yet; true when alerts are allowed.
    func requestAuthorization() async -> Bool
    func isAuthorized() async -> Bool
    /// Removes the pending requests `identifiers` names, then adds `requests`.
    func replace(_ identifiers: [String], with requests: [PlayReminderRequest], now: Date) async
}

final class UserNotificationsPlayReminderService: PlayReminderNotificationService, @unchecked Sendable {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func isAuthorized() async -> Bool {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied, .notDetermined:
            return false
        @unknown default:
            return false
        }
    }

    func replace(_ identifiers: [String], with requests: [PlayReminderRequest], now: Date) async {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        for request in requests {
            let content = UNMutableNotificationContent()
            content.title = request.title
            content.body = request.body
            content.sound = .default
            content.threadIdentifier = "minik.play-reminder"
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, request.fireDate.timeIntervalSince(now)),
                repeats: false
            )
            try? await center.add(UNNotificationRequest(identifier: request.identifier, content: content, trigger: trigger))
        }
    }
}

/// Where the free week's start (for the reminders) and the last opening are kept: one per app on
/// the device, as Android's "minik_play_reminders" preferences (not per child).
struct PlayReminderStore: @unchecked Sendable {
    private let userDefaults: UserDefaults
    private let product: ProductVariant

    init(product: ProductVariant, userDefaults: UserDefaults = .standard) {
        self.product = product
        self.userDefaults = userDefaults
    }

    var started: Date? {
        get { date("minik.play-reminders.started.v1.\(product.rawValue)") }
        nonmutating set { set(newValue, "minik.play-reminders.started.v1.\(product.rawValue)") }
    }

    var lastOpened: Date? {
        get { date("minik.play-reminders.last-opened.v1.\(product.rawValue)") }
        nonmutating set { set(newValue, "minik.play-reminders.last-opened.v1.\(product.rawValue)") }
    }

    private func date(_ key: String) -> Date? {
        userDefaults.object(forKey: key) == nil ? nil : Date(timeIntervalSince1970: userDefaults.double(forKey: key))
    }

    private func set(_ date: Date?, _ key: String) {
        if let date {
            userDefaults.set(date.timeIntervalSince1970, forKey: key)
        } else {
            userDefaults.removeObject(forKey: key)
        }
    }
}

@MainActor
final class PlayReminderController: ObservableObject {
    let product: ProductVariant
    /// Android PlayReminders.enabled: a Plus app with PLAY_REMINDERS on.
    let isEnabled: Bool
    private let store: PlayReminderStore
    private let service: any PlayReminderNotificationService
    private let clock: () -> Date

    init(
        configuration: ProductConfiguration,
        store: PlayReminderStore? = nil,
        service: any PlayReminderNotificationService = UserNotificationsPlayReminderService(),
        clock: @escaping () -> Date = Date.init
    ) {
        product = configuration.variant
        isEnabled = configuration.isOn(.playReminders)
            && (configuration.variant == .minikPlus || configuration.variant == .minikPlusEnglish)
        self.store = store ?? PlayReminderStore(product: configuration.variant)
        self.service = service
        self.clock = clock
    }

    /// The identifiers of every reminder this app may have scheduled.
    var identifiers: [String] {
        (0..<PlayReminderSchedule.pendingCount).map { "minik.play-reminder.\(product.rawValue).\($0)" }
    }

    /// Android startAfterFreeWeek: the parent just started the free week. The reminders begin 3 days
    /// from now, and the system's prompt asks for permission (once; never an explanation screen).
    func startAfterFreeWeek(locale: InterfaceLocaleID) async {
        guard isEnabled else { return }
        let now = clock()
        if store.started == nil {
            store.started = now
        }
        store.lastOpened = now
        _ = await service.requestAuthorization()
        await reschedule(now: now, locale: locale)
    }

    /// Android onAppOpened (MainActivity.onResume): no reminder within 20 hours of playing; the
    /// reminders are scheduled again in the app's language of this opening.
    func appOpened(locale: InterfaceLocaleID) async {
        guard isEnabled else { return }
        let now = clock()
        store.lastOpened = now
        guard store.started != nil else { return }
        await reschedule(now: now, locale: locale)
    }

    /// The app's language changed: the coming reminders are written again in it.
    func languageChanged(_ locale: InterfaceLocaleID) async {
        guard isEnabled, store.started != nil else { return }
        await reschedule(now: clock(), locale: locale)
    }

    func requests(now: Date, locale: InterfaceLocaleID) -> [PlayReminderRequest] {
        guard let started = store.started else { return [] }
        let times = PlayReminderSchedule.times(start: started, now: now, lastOpened: store.lastOpened)
        return zip(identifiers, times).map { identifier, time in
            PlayReminderRequest(
                identifier: identifier,
                title: locale.text("playReminder.title"),
                body: locale.text("playReminder.text"),
                fireDate: time
            )
        }
    }

    private func reschedule(now: Date, locale: InterfaceLocaleID) async {
        guard await service.isAuthorized() else {
            await service.replace(identifiers, with: [], now: now)
            return
        }
        await service.replace(identifiers, with: requests(now: now, locale: locale), now: now)
    }
}
