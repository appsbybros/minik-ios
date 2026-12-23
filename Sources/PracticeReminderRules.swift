import Foundation

// Android reminders/ReminderRules.kt (1d6f312): the practice reminders' rules (the owner's spec, 2026-12-23) as
// pure functions for the unit tests, with no clock of their own. PracticeReminderController
// (Sources/PracticeReminders.swift) gives them the local day, the time and what was saved.
//
// iOS cannot run code at the chosen time (Android's WorkManager runs `decide` then), so `plan` decides the coming
// days ahead with the same rules, as if the child practised no more after today, and the app schedules them as
// one-shot notifications. Each new plan replaces the last one: at every app open, every return to the background,
// a time-zone or clock change, and a change of the switch or the time.

/// What the practice reminder sends on a day (Android ReminderKind; NONE is `nothing` here).
enum PracticeReminderKind: String, Codable, Hashable, Sendable {
    case nothing
    case regular
    case comeback
    case progress
}

/// The notification permission as the rules see it: iOS's authorized, provisional and ephemeral are all allowed.
enum PracticeReminderAuthorization: Equatable, Sendable {
    case notDetermined
    case denied
    case allowed
}

enum PracticeReminderRules {
    /// 16:00, local time.
    static let defaultMinutes = 16 * 60
    /// The parent can choose 08:00 to 19:30 (the owner, 2026-12-23).
    static let earliestMinutes = 8 * 60
    static let latestMinutes = 19 * 60 + 30
    /// Android: a run later than 20:30 (the phone slept, it was off) posts nothing that day. iOS fires only at the
    /// chosen time, so this matters only to `decide` itself.
    static let lastPostMinutes = 20 * 60 + 30
    /// No practice for 3 days: a come-back message instead, at most one every 3 days.
    static let comebackAfterDays = 3
    static let comebackEveryDays = 3
    /// 30 days with no practice and no visit: nothing more until the app is opened again.
    static let stopAfterDays = 30
    /// The progress message: once a week, when the child practised on at least 2 days of the last 7.
    static let progressEveryDays = 7
    static let progressMinDays = 2
    /// 5 minutes in the app make a day of practice too.
    static let foregroundPracticeSeconds = 5 * 60
    /// The days the rules look back on (and the app-time record keeps).
    static let keepDays = 40
    /// iOS: the days scheduled ahead. The 30-day stop ends the list before that, so at most 30 notifications wait
    /// (iOS keeps 64 per app).
    static let planDays = 30

    static func clampMinutes(_ minutes: Int) -> Int {
        min(max(minutes, earliestMinutes), latestMinutes)
    }

    /// A local moment as one number, minutes since 1 January 1970 local midnight, to compare a day's notification
    /// with the end of the free week.
    static func localMinute(day: Int, minutes: Int) -> Int {
        day * 24 * 60 + minutes
    }

    /// What was sent before, as local days (nil: never). `onSince`: the day the reminders were turned on.
    struct History: Equatable, Sendable {
        var onSince: Int
        var lastSent: Int? = nil
        var lastComeback: Int? = nil
        var lastProgress: Int? = nil
        var lastOpened: Int? = nil
    }

    /// The day's message, if any (Android decide). `today` is a `LocalDays` day, `nowMinutes` and `chosenMinutes`
    /// are minutes after local midnight, `practiceDays` are the days with practice. `progressAvailable`: the app has
    /// Learning Progress.
    static func decide(
        today: Int,
        nowMinutes: Int,
        chosenMinutes: Int,
        practiceDays: Set<Int>,
        history: History,
        progressAvailable: Bool
    ) -> PracticeReminderKind {
        // Early: the message comes at the time. Late: not today.
        if nowMinutes < clampMinutes(chosenMinutes) || nowMinutes > lastPostMinutes { return .nothing }
        // At most one a day (a day "after" today too: the clock was moved back).
        if let lastSent = history.lastSent, lastSent >= today { return .nothing }
        let lastPractice = practiceDays.filter { $0 <= today }.max()
        // A month with no practice and no visit: the family stopped; reminders wait until the app is opened again.
        let opened = history.lastOpened.flatMap { $0 <= today ? $0 : nil }
        let lastSign = [lastPractice, opened, history.onSince].compactMap { $0 }.max() ?? history.onSince
        if today - lastSign >= stopAfterDays { return .nothing }
        // The weekly progress message is news for the parent, not a nudge: it may come on a day of practice.
        if progressAvailable,
           today - (history.lastProgress ?? history.onSince) >= progressEveryDays,
           practiceDays.filter({ $0 > today - progressEveryDays && $0 <= today }).count >= progressMinDays {
            return .progress
        }
        if practiceDays.contains(today) { return .nothing }
        // Counted from the day the reminders were turned on when that is later: a fresh start, not a "come back".
        let quietDays = today - max(lastPractice ?? history.onSince, history.onSince)
        if quietDays >= comebackAfterDays {
            if let last = history.lastComeback, today - last < comebackEveryDays { return .nothing }
            return .comeback
        }
        return .regular
    }

    /// One of `sentences`, never `last` (the one sent before) when there is another (Android pickSentence).
    static func pickSentence<G: RandomNumberGenerator>(_ sentences: [String], last: String?, random: inout G) -> String {
        let others = sentences.filter { $0 != last }
        let choices = others.isEmpty ? sentences : others
        guard !choices.isEmpty else { return last ?? "" }
        return choices[Int.random(in: 0..<choices.count, using: &random)]
    }

    // MARK: - The plan (iOS)

    /// One coming day's notification: its local day, its time (minutes after midnight), its kind and its sentence.
    struct PlannedReminder: Codable, Equatable, Sendable {
        let day: Int
        let minutes: Int
        let kind: PracticeReminderKind
        let sentence: String
    }

    /// The notifications of today and the next days (iOS): `decide` for each day at the chosen time, as if the child
    /// practised no more after today and the app was not opened again. So the come-back messages fall on their days
    /// with nothing between them, the 30-day stop ends the list, and the weekly progress message is in only when it
    /// is already earned. Today is left out once its time has come (`nowMinutes`). Each sentence differs from the
    /// one before it, the first from `lastSentence` (the last one delivered).
    ///
    /// `openUntil` (a `localMinute`): when the free week ends with nothing bought, the whole app is locked, and a
    /// reminder would only open the purchase window, which the owner's spec does not allow (Android e0ed9ec): no day
    /// from then on. Nil: the app stays open (full access). The app plans again when it is opened or bought.
    static func plan<G: RandomNumberGenerator>(
        today: Int,
        nowMinutes: Int,
        chosenMinutes: Int,
        practiceDays: Set<Int>,
        history: History,
        progressAvailable: Bool,
        openUntil: Int? = nil,
        lastSentence: String?,
        sentences: (PracticeReminderKind) -> [String],
        days: Int = planDays,
        random: inout G
    ) -> [PlannedReminder] {
        let minutes = clampMinutes(chosenMinutes)
        var history = history
        var last = lastSentence
        var planned: [PlannedReminder] = []
        for day in today..<(today + max(0, days)) {
            // A calendar notification whose time has passed would never come.
            if day == today && nowMinutes >= minutes { continue }
            // The app is locked by then.
            if let openUntil, localMinute(day: day, minutes: minutes) >= openUntil { break }
            let kind = decide(
                today: day,
                nowMinutes: minutes,
                chosenMinutes: minutes,
                practiceDays: practiceDays,
                history: history,
                progressAvailable: progressAvailable
            )
            guard kind != .nothing else { continue }
            let options = sentences(kind)
            guard !options.isEmpty else { continue }
            let sentence = pickSentence(options, last: last, random: &random)
            planned.append(PlannedReminder(day: day, minutes: minutes, kind: kind, sentence: sentence))
            last = sentence
            history.lastSent = day
            if kind == .comeback { history.lastComeback = day }
            if kind == .progress { history.lastProgress = day }
        }
        return planned
    }

    // MARK: - Days of practice

    /// The days with practice in Learning Progress's day records (LearningStore, one per child), for any child:
    /// answers or seconds in a game (Android practiceDaysFromStats: "daily:<slot>:<day>:correct|wrong" and
    /// "practice:<slot>:<day>:seconds"), after `sinceDay`. The records' keys are in `calendar`, the calendar
    /// LearningStore.dayKey wrote them in.
    static func practiceDays(learningDays children: [[String: LearningDay]], since sinceDay: Int, calendar: Calendar) -> Set<Int> {
        var days = Set<Int>()
        for child in children {
            for (key, record) in child where record.right + record.wrong > 0 || record.seconds > 0 {
                guard let day = LocalDays.fromStoreKey(key, calendar: calendar), day > sinceDay else { continue }
                days.insert(day)
            }
        }
        return days
    }

    /// The app-time record ("yyyyMMdd=seconds;..."), oldest first, of the last `keepDays` days up to `today`.
    static func addForeground(_ record: String?, today: Int, seconds: Int) -> String {
        var days = parseForeground(record)
        if seconds > 0 { days[today, default: 0] += seconds }
        return days
            .filter { $0.key > today - keepDays && $0.key <= today }
            .sorted { $0.key < $1.key }
            .map { "\(LocalDays.key($0.key))=\($0.value)" }
            .joined(separator: ";")
    }

    static func parseForeground(_ record: String?) -> [Int: Int] {
        var days: [Int: Int] = [:]
        for part in (record ?? "").split(separator: ";") {
            let pair = part.split(separator: "=", omittingEmptySubsequences: false)
            guard pair.count == 2,
                  let day = LocalDays.fromKey(String(pair[0])),
                  let seconds = Int(pair[1]) else { continue }
            days[day] = seconds
        }
        return days
    }

    /// The days the app was in front for 5 minutes or more, after `sinceDay`.
    static func foregroundPracticeDays(_ record: String?, since sinceDay: Int) -> Set<Int> {
        Set(parseForeground(record).filter { $0.key > sinceDay && $0.value >= foregroundPracticeSeconds }.keys)
    }

    // MARK: - Asking for the permission

    enum FirstLaunch: Equatable, Sendable {
        case nothing
        case turnOn
        case ask
        case stayOff
    }

    /// The first launch of the app, or the first after the update with these reminders (the owner, 2026-12-23):
    /// notifications already allowed turn the reminders on with no screen; not decided yet gets the system's own
    /// prompt (over the home screen); denied in Settings stays off and is never asked again by the app itself.
    static func firstLaunch(asked: Bool, authorization: PracticeReminderAuthorization) -> FirstLaunch {
        if asked { return .nothing }
        switch authorization {
        case .allowed: return .turnOn
        case .notDetermined: return .ask
        case .denied: return .stayOff
        }
    }

    enum SwitchOn: Equatable, Sendable {
        case turnOn
        case request
        case openSettings
    }

    /// The parent turns the switch on in the Parent Area (their own action, so the app may ask there): on at once
    /// when allowed; the system's prompt while iOS still shows it (never decided); else the app's notification
    /// settings (iOS shows its prompt only once).
    static func switchOn(authorization: PracticeReminderAuthorization) -> SwitchOn {
        switch authorization {
        case .allowed: return .turnOn
        case .notDetermined: return .request
        case .denied: return .openSettings
        }
    }
}

/// The first-launch rule over the two saved flags (Android FirstLaunchFlow): `asked` is set once, by the first step
/// that decides, and the prompt is never shown again after it.
struct PracticeReminderFirstLaunchFlow: Equatable, Sendable {
    var asked = false
    var on = false

    /// At each app open and while the home screen shows; true when the system's prompt should show now.
    mutating func step(authorization: PracticeReminderAuthorization, homeShowing: Bool) -> Bool {
        switch PracticeReminderRules.firstLaunch(asked: asked, authorization: authorization) {
        case .turnOn:
            asked = true
            on = true
        case .stayOff:
            asked = true
        case .ask:
            // Only over the home screen itself (not the opening animation, a dialog or the Plus window).
            if homeShowing {
                asked = true
                return true
            }
        case .nothing:
            break
        }
        return false
    }

    /// The system's prompt was answered: "Allow" turns the reminders on (16:00 unless a time was chosen).
    mutating func answered(granted: Bool) {
        if granted { on = true }
    }
}

/// Local calendar days as whole numbers (days since 1 January 1970) in the Gregorian calendar (Android LocalDays).
enum LocalDays {
    static func of(year: Int, month: Int, day: Int) -> Int {
        // Days from the civil date (H. Hinnant's algorithm).
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let monthFromMarch = (month + 9) % 12
        let dayOfYear = (153 * monthFromMarch + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }

    /// The civil date of `day`.
    static func date(_ day: Int) -> (year: Int, month: Int, day: Int) {
        let z = day + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let dayOfEra = z - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let monthFromMarch = (5 * dayOfYear + 2) / 153
        let d = dayOfYear - (153 * monthFromMarch + 2) / 5 + 1
        let m = monthFromMarch < 10 ? monthFromMarch + 3 : monthFromMarch - 9
        let y = yearOfEra + era * 400 + (m <= 2 ? 1 : 0)
        return (y, m, d)
    }

    /// yyyyMMdd, as Android's "stats" keys.
    static func key(_ day: Int) -> String {
        let civil = date(day)
        return String(format: "%04d%02d%02d", civil.year, civil.month, civil.day)
    }

    static func fromKey(_ key: String?) -> Int? {
        guard let parts = digits(key) else { return nil }
        guard (1...12).contains(parts.month), (1...31).contains(parts.day) else { return nil }
        return of(year: parts.year, month: parts.month, day: parts.day)
    }

    /// A LearningStore day key ("yyyyMMdd" in `calendar`: LearningStore.dayKey uses the phone's calendar, which may
    /// be the Hebrew or Buddhist one).
    static func fromStoreKey(_ key: String, calendar: Calendar) -> Int? {
        if calendar.identifier == .gregorian { return fromKey(key) }
        guard let parts = digits(key) else { return nil }
        var components = DateComponents()
        components.year = parts.year
        components.month = parts.month
        components.day = parts.day
        components.hour = 12
        guard let date = calendar.date(from: components) else { return nil }
        return of(date, timeZone: calendar.timeZone)
    }

    /// The local day of `date` in `timeZone`.
    static func of(_ date: Date, timeZone: TimeZone) -> Int {
        let c = gregorian(timeZone).dateComponents([.year, .month, .day], from: date)
        return of(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }

    /// Minutes after local midnight.
    static func minutesOfDay(_ date: Date, timeZone: TimeZone) -> Int {
        let c = gregorian(timeZone).dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    /// The date components of a notification at `minutes` on `day` (iOS): year, month, day, hour and minute in the
    /// phone's `calendar` with no time zone, so the notification comes at that local time in whatever time zone the
    /// phone is then ("floating"), also after a summer-time change. In a calendar that is not the Gregorian one
    /// (Hebrew, Buddhist, Japanese) the day is written in that calendar, with its era, as iOS reads the components in
    /// the phone's calendar.
    static func triggerComponents(day: Int, minutes: Int, calendar: Calendar) -> DateComponents {
        let time = PracticeReminderRules.clampMinutes(minutes)
        let civil = date(day)
        var components = DateComponents()
        if calendar.identifier == .gregorian {
            components.year = civil.year
            components.month = civil.month
            components.day = civil.day
        } else if let noon = gregorian(calendar.timeZone).date(from: DateComponents(
            year: civil.year, month: civil.month, day: civil.day, hour: 12
        )) {
            let local = calendar.dateComponents([.era, .year, .month, .day, .isLeapMonth], from: noon)
            components.era = local.era
            components.year = local.year
            components.month = local.month
            components.day = local.day
            // The Chinese calendar's repeated month.
            if local.isLeapMonth == true { components.isLeapMonth = true }
        }
        components.hour = time / 60
        components.minute = time % 60
        return components
    }

    private static func digits(_ key: String?) -> (year: Int, month: Int, day: Int)? {
        guard let key, key.count == 8, key.allSatisfy({ $0.isASCII && $0.isNumber }),
              let year = Int(key.prefix(4)),
              let month = Int(key.dropFirst(4).prefix(2)),
              let day = Int(key.suffix(2)) else { return nil }
        return (year, month, day)
    }

    private static func gregorian(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
