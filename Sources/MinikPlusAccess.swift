import Foundation

/// Minik Plus and Minik Plus English (owner, 12 November 2026): no ads; a free week, then the whole
/// app is locked until the parent pays. Since 24 December 2026 (the owner, the same on Android) the parent
/// chooses the monthly plan (an auto-renewable subscription) or the one-time full-access purchase.
/// App Review Guideline 3.1.1 wants a free time-based trial to be a free Non-Consumable "7-day Trial"
/// product, so the week starts when a grown-up takes that product. See docs/minik-plus-paywall-ios.md.
enum MinikPlusAccess: Equatable, Sendable {
    /// Full access was bought, the earlier Remove Ads purchase, or an active monthly plan: everything.
    case fullAccess
    /// The free week has not been started: the welcome screen covers the app.
    case trialNotStarted
    /// The free week runs, with 1...7 days left.
    case trial(daysLeft: Int)
    /// The free week is over and nothing was bought: the buy wall covers the app.
    case trialEnded

    /// No activity, game or practice may open.
    var isLocked: Bool {
        switch self {
        case .trialNotStarted, .trialEnded:
            return true
        case .fullAccess, .trial:
            return false
        }
    }
}

/// The trial and lock decision, free of StoreKit and of the device clock.
enum MinikPlusAccessPolicy {
    static let day: TimeInterval = 24 * 60 * 60
    static let trialDays = 7
    static let trialLength: TimeInterval = TimeInterval(trialDays) * day

    /// - Parameters:
    ///   - ownsFullAccess: the full-access product or the earlier Remove Ads product is owned.
    ///   - isSubscribed: the monthly plan is active (the App Store's latest answer; expired or revoked is false).
    ///   - freeWeekStartedAt: when the free 7-day Trial product was taken, if it was.
    ///   - now: the device clock.
    ///   - latestSeenAt: the latest time this device has seen. A clock set back never adds time:
    ///     the week counts from the later of the two.
    static func access(
        ownsFullAccess: Bool,
        isSubscribed: Bool = false,
        freeWeekStartedAt: Date?,
        now: Date,
        latestSeenAt: Date? = nil
    ) -> MinikPlusAccess {
        if ownsFullAccess || isSubscribed { return .fullAccess }
        guard let start = freeWeekStartedAt else { return .trialNotStarted }
        let end = start.addingTimeInterval(trialLength)
        let counted = max(now, latestSeenAt ?? now)
        guard counted < end else { return .trialEnded }
        // A clock before the start (set back) leaves the week whole, never longer.
        let remaining = end.timeIntervalSince(max(counted, start))
        let days = Int((remaining / day).rounded(.up))
        return .trial(daysLeft: min(trialDays, max(1, days)))
    }
}

/// Owner, 16 November 2026 (the same on Android): during the free week the window opens by itself
/// the first time the app becomes active on each calendar day of the device, showing the days left,
/// Unlock everything and Continue. Opening the app again that day shows nothing. Before the week
/// and after it the window is always up anyway, and with full access it never opens.
enum MinikPlusDailyWindowPolicy {
    /// The device-local calendar day of `date`, such as "1-2026-11-16" (era, year, month, day).
    static func dayKey(for date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.era, .year, .month, .day], from: date)
        return "\(parts.era ?? 0)-\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    /// - Parameters:
    ///   - access: what the app may open now.
    ///   - lastShownDay: the `dayKey` of the last day the window was up, if any.
    ///   - now: the device clock.
    ///   - calendar: the device's calendar and time zone.
    /// - Returns: true when the window should open by itself now.
    static func opensByItself(
        access: MinikPlusAccess,
        lastShownDay: String?,
        now: Date,
        calendar: Calendar
    ) -> Bool {
        guard case .trial = access else { return false }
        return lastShownDay != dayKey(for: now, calendar: calendar)
    }
}

/// What the Parent Area says about the plan (Android PlusPlan, 2026-12-24): the monthly plan, the one-time
/// purchase, or both (then the monthly plan can be cancelled).
enum MinikPlusPlan: Equatable, Sendable {
    /// Nothing bought: the free week, its end, or full access without a purchase (screenshot captures).
    case none
    /// The monthly plan is active: "Your monthly plan is active." and Manage subscription.
    case subscribed
    /// Full access or the earlier Remove Ads is owned: "All of … is yours forever."
    case owned
    /// Owned and also subscribed: the monthly plan is no longer needed and can be cancelled.
    case ownedAndSubscribed

    static func of(ownsFullAccess: Bool, isSubscribed: Bool) -> MinikPlusPlan {
        switch (ownsFullAccess, isSubscribed) {
        case (true, true): return .ownedAndSubscribed
        case (true, false): return .owned
        case (false, true): return .subscribed
        case (false, false): return .none
        }
    }

    /// The parent can manage (cancel) the monthly plan.
    var showsManageSubscription: Bool {
        self == .subscribed || self == .ownedAndSubscribed
    }
}

/// What the device remembers between launches, so a purchase the App Store verified earlier and
/// the free week's start hold offline.
struct MinikPlusAccessRecord: Codable, Equatable, Sendable {
    var ownsFullAccess = false
    /// The monthly plan, as the App Store last answered (only a successful answer changes it). Records saved
    /// before the monthly plan existed have no such field and decode it as false.
    var isSubscribed = false
    var freeWeekStartedAt: Date?
    var latestSeenAt: Date?
    /// `MinikPlusDailyWindowPolicy.dayKey` of the last day the window was up. Records saved by
    /// earlier builds have no such field and decode it as nil.
    var windowShownDay: String?

    /// The free week's start only ever moves earlier: a later report (a restore, another device,
    /// a reinstall) never gives a new week.
    mutating func recordFreeWeekStart(_ date: Date) {
        freeWeekStartedAt = min(freeWeekStartedAt ?? date, date)
    }

    mutating func recordSeen(_ date: Date) {
        latestSeenAt = max(latestSeenAt ?? date, date)
    }

    func access(now: Date) -> MinikPlusAccess {
        MinikPlusAccessPolicy.access(
            ownsFullAccess: ownsFullAccess,
            isSubscribed: isSubscribed,
            freeWeekStartedAt: freeWeekStartedAt,
            now: now,
            latestSeenAt: latestSeenAt
        )
    }

    var plan: MinikPlusPlan {
        MinikPlusPlan.of(ownsFullAccess: ownsFullAccess, isSubscribed: isSubscribed)
    }
}

extension MinikPlusAccessRecord {
    /// Every field may be missing: a record saved by an earlier build (no `isSubscribed`, no
    /// `windowShownDay`) loads with the defaults instead of being thrown away, which would forget the free
    /// week's start and a verified purchase on an offline launch.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ownsFullAccess = try container.decodeIfPresent(Bool.self, forKey: .ownsFullAccess) ?? false
        isSubscribed = try container.decodeIfPresent(Bool.self, forKey: .isSubscribed) ?? false
        freeWeekStartedAt = try container.decodeIfPresent(Date.self, forKey: .freeWeekStartedAt)
        latestSeenAt = try container.decodeIfPresent(Date.self, forKey: .latestSeenAt)
        windowShownDay = try container.decodeIfPresent(String.self, forKey: .windowShownDay)
    }
}

struct MinikPlusAccessRepository: @unchecked Sendable {
    private let userDefaults: UserDefaults
    private let keyPrefix: String

    init(
        userDefaults: UserDefaults = .standard,
        keyPrefix: String = "minik.plus-access.v1"
    ) {
        self.userDefaults = userDefaults
        self.keyPrefix = keyPrefix
    }

    func load(for product: ProductVariant) -> MinikPlusAccessRecord {
        guard let data = userDefaults.data(forKey: key(for: product)),
              let record = try? JSONDecoder().decode(MinikPlusAccessRecord.self, from: data) else {
            return MinikPlusAccessRecord()
        }
        return record
    }

    func save(_ record: MinikPlusAccessRecord, for product: ProductVariant) {
        guard let data = try? JSONEncoder().encode(record) else { return }
        userDefaults.set(data, forKey: key(for: product))
    }

    private func key(for product: ProductVariant) -> String {
        "\(keyPrefix).\(product.rawValue)"
    }
}
