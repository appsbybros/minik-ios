import Foundation

// Port of billing/PlayEntitlement.kt (Android cc31da2): the pure logic of "No ads" (no StoreKit, so every rule is
// unit-tested in Tests/TripleShotTests/NoAdsEntitlementTests.swift).
//
// The game stays fully playable for everyone. Ads are removed by the monthly plan (an auto-renewable App Store
// subscription), by the one-time purchase (a non-consumable, forever), or by a valid access code.
//
// iOS names: Google Play's answer (PlayOwnershipPolicy.PlayAnswer) is the App Store's (StoreOwnershipPolicy.StoreAnswer),
// PlayQueryPolicy is StoreQueryPolicy (one StoreKit question answers both kinds) and PlayEntitlementStore is
// StoreEntitlementStore. Not ported: SubscriptionOfferPolicy (StoreKit gives the plan's own price, Product.displayPrice;
// an introductory offer is a separate object), ManageSubscriptionLink (iOS opens Apple's own sheet,
// AppStore.showManageSubscriptions) and PurchaseVerification (Android's hook for the sales agents' records, which
// nothing receives yet).

/**
 * Ownership of one product as last verified by the App Store, persisted so a later temporary StoreKit or network
 * failure cannot take away something the player bought. The App Store stays authoritative: only its answer can grant
 * or revoke.
 */
enum StoreOwnershipPolicy {
    /** The App Store's answer to whether the Apple Account owns one product. */
    enum StoreAnswer: Equatable {
        /** A verified transaction gives access (for the monthly plan: it runs). */
        case Owned
        /** The App Store answered and the account does not own the product (refunded, plan ended). */
        case NotOwned
        /** The App Store could not answer for sure (offline for the plan, an unverified transaction). */
        case Unknown
    }

    /** New persisted ownership, or nil to keep the stored value unchanged. */
    static func afterStoreAnswer(_ answer: StoreAnswer) -> Bool? {
        switch answer {
        case .Owned: return true
        case .NotOwned: return false
        case .Unknown: return nil
        }
    }
}

/** What kind of App Store product: a non-consumable (Android ONE_TIME, INAPP) or an auto-renewable subscription. */
enum ProductKind: Equatable {
    case ONE_TIME
    case SUBSCRIPTION
}

/**
 * The App Store's answers per product from Transaction.currentEntitlements (Android PlayQueryPolicy). StoreKit keeps
 * the account's transactions on the device, so it answers offline too; only a monthly plan that renewed while the
 * device was offline may be missing there, so offline a missing plan is Unknown (the stored plan stays), as Minik
 * Plus does (MinikCommerce.isSubscribed: answer || (remembered && offline)).
 */
enum StoreQueryPolicy {
    /**
     * @param products product id -> kind, for every product that is sold.
     * @param entitled the product ids with a verified, unrevoked entitlement; nil when StoreKit could not be asked.
     * @param offline the device has no network.
     */
    static func answers(products: [String: ProductKind], entitled: Set<String>?, offline: Bool) -> [String: StoreOwnershipPolicy.StoreAnswer] {
        var answers: [String: StoreOwnershipPolicy.StoreAnswer] = [:]
        for (productId, kind) in products {
            guard let entitled = entitled else { answers[productId] = .Unknown; continue }
            if entitled.contains(productId) {
                answers[productId] = .Owned
            } else {
                answers[productId] = kind == .SUBSCRIPTION && offline ? .Unknown : .NotOwned
            }
        }
        return answers
    }
}

/** What removes the ads, and what the No ads window says about it. */
enum NoAdsPlanPolicy {
    enum Status: Equatable {
        /** Nothing bought and no code: the game shows ads between games. */
        case NONE
        /** The monthly plan runs; nothing that lasts forever was bought. */
        case SUBSCRIBED
        /** Bought once: no ads forever, and no monthly plan runs. */
        case OWNED
        /** Bought once and the monthly plan still runs: the player may cancel the plan. */
        case OWNED_AND_SUBSCRIBED
        /** Only a valid access code removes the ads. */
        case CODE
    }

    static func hasNoAds(ownsForever: Bool, subscribed: Bool, codeValid: Bool) -> Bool {
        return ownsForever || subscribed || codeValid
    }

    static func status(ownsForever: Bool, subscribed: Bool, codeValid: Bool) -> Status {
        if ownsForever && subscribed { return .OWNED_AND_SUBSCRIBED }
        if ownsForever { return .OWNED }
        if subscribed { return .SUBSCRIBED }
        if codeValid { return .CODE }
        return .NONE
    }

    /** The window offers Manage subscription only while a monthly plan runs. */
    static func showsManageSubscription(_ status: Status) -> Bool {
        return status == .SUBSCRIBED || status == .OWNED_AND_SUBSCRIBED
    }

    /** The two purchases are offered only to a player who still sees ads. */
    static func showsOffers(_ status: Status) -> Bool {
        return status == .NONE
    }
}

/**
 * What the window shows for its two choices: each with the App Store's price, without a price while the store is being
 * asked or can't be reached, and hidden when the store answered without it while it offers the other one.
 */
enum PaywallOffers {
    struct State: Equatable {
        let showMonthly: Bool
        let monthlyPrice: String?
        let showOnce: Bool
        let oncePrice: String?

        /** The monthly plan's renewal and cancel line always goes with the monthly choice. */
        var showMonthlyTerms: Bool { return showMonthly }
    }

    /**
     * @param answered true once the store answered the product question (an answer may still lack a product).
     * @param monthlyPrice / oncePrice the store's price when it offers the product, else nil.
     */
    static func decide(answered: Bool, monthlyPrice: String?, oncePrice: String?) -> State {
        let monthlyMissing = answered && monthlyPrice == nil
        let onceMissing = answered && oncePrice == nil
        // A choice the store doesn't offer is hidden only while the other one can be bought; with neither, both stay
        // (without prices) above the "not available" message, so the window never looks empty.
        let showMonthly = !(monthlyMissing && !onceMissing)
        let showOnce = !(onceMissing && !monthlyMissing)
        return State(showMonthly: showMonthly, monthlyPrice: showMonthly ? monthlyPrice : nil,
                     showOnce: showOnce, oncePrice: showOnce ? oncePrice : nil)
    }
}

/** Keyed signature over the stored entitlement (a Keychain key in the app, a fake in tests). */
protocol EntitlementSigner: AnyObject {
    func sign(_ data: String) -> String?
}

/** Minimal key/value persistence (SharedPreferences with commit() in the app, a map in tests). */
protocol EntitlementPrefs: AnyObject {
    func get(_ key: String) -> String?
    @discardableResult func commit(_ values: [String: String?]) -> Bool
}

/** Kotlin `map[key] = value` where the value may be null (a Swift `dict[key] = nil` would drop the key instead). */
private func put(_ values: inout [String: String?], _ key: String, _ value: String?) {
    values.updateValue(value, forKey: key)
}

/** Persisted, signed ownership of one App Store product: editing the preference file alone grants nothing. */
class StoreEntitlementStore {
    private let prefs: EntitlementPrefs
    private let signer: EntitlementSigner
    private let signedValue: String
    private let keyOwned: String
    private let keySignature: String

    init(prefs: EntitlementPrefs, signer: EntitlementSigner, signedValue: String, keyOwned: String, keySignature: String) {
        self.prefs = prefs
        self.signer = signer
        self.signedValue = signedValue
        self.keyOwned = keyOwned
        self.keySignature = keySignature
    }

    func isOwned() -> Bool {
        if prefs.get(keyOwned) != "true" { return false }
        guard let expected = signer.sign(signedValue) else { return false }
        return prefs.get(keySignature) == expected
    }

    /** Persists the App Store's answer. Returns the resulting ownership. */
    @discardableResult
    func apply(_ answer: StoreOwnershipPolicy.StoreAnswer) -> Bool {
        guard let owned = StoreOwnershipPolicy.afterStoreAnswer(answer) else { return isOwned() }
        setOwned(owned)
        return isOwned()
    }

    func setOwned(_ owned: Bool) {
        let signature = owned ? signer.sign(signedValue) : nil
        var values: [String: String?] = [:]
        put(&values, keyOwned, (owned && signature != nil) ? "true" : "false")
        put(&values, keySignature, signature)
        prefs.commit(values)
    }
}

/** The one-time purchase basketball_full_access (no ads forever). */
final class FullAccessEntitlementStore: StoreEntitlementStore {
    static let KEY_OWNED = "full_access_owned"
    static let KEY_SIGNATURE = "full_access_signature"
    static let SIGNED_VALUE = "swish.full_access.owned.v1"

    init(prefs: EntitlementPrefs, signer: EntitlementSigner) {
        super.init(prefs: prefs, signer: signer, signedValue: FullAccessEntitlementStore.SIGNED_VALUE,
                   keyOwned: FullAccessEntitlementStore.KEY_OWNED, keySignature: FullAccessEntitlementStore.KEY_SIGNATURE)
    }
}

/**
 * The monthly plan basketball_monthly, as the App Store last listed it (active = "owned" here). StoreKit lists an
 * auto-renewable subscription among the current entitlements only while it gives access (also after the player
 * cancelled, until the paid month ends, and in the billing grace period); once it has expired or was refunded it is no
 * longer listed, and that answer revokes.
 */
final class SubscriptionEntitlementStore: StoreEntitlementStore {
    static let KEY_OWNED = "subscription_active"
    static let KEY_SIGNATURE = "subscription_signature"
    static let SIGNED_VALUE = "swish.subscription.active.v1"

    init(prefs: EntitlementPrefs, signer: EntitlementSigner) {
        super.init(prefs: prefs, signer: signer, signedValue: SubscriptionEntitlementStore.SIGNED_VALUE,
                   keyOwned: SubscriptionEntitlementStore.KEY_OWNED, keySignature: SubscriptionEntitlementStore.KEY_SIGNATURE)
    }
}

/**
 * Everything that can remove the ads on this install, as last verified: the one-time purchase, the monthly plan and
 * access codes. NoAdsAccess builds it from the app's stores; tests build it from fakes.
 */
final class NoAdsEntitlement {
    private let fullAccess: StoreEntitlementStore
    private let monthly: StoreEntitlementStore
    private let codes: CodeAccessStore

    init(fullAccess: StoreEntitlementStore, monthly: StoreEntitlementStore, codes: CodeAccessStore) {
        self.fullAccess = fullAccess
        self.monthly = monthly
        self.codes = codes
    }

    func status(nowMillis: Int64) -> NoAdsPlanPolicy.Status {
        return NoAdsPlanPolicy.status(ownsForever: fullAccess.isOwned(), subscribed: monthly.isOwned(), codeValid: codes.isValid(nowMillis: nowMillis))
    }

    func hasNoAds(nowMillis: Int64) -> Bool {
        return status(nowMillis: nowMillis) != .NONE
    }
}

/**
 * Access codes the code server accepted, kept so they keep the ads away offline. Signed like the store entitlements;
 * only the code server can revoke a code (refused), never a network failure.
 *
 * - The saved code's end ([validUntil]; Int64.max for a lifetime code), with the code it belongs to.
 * - A new code never cuts a longer running one: when a new code replaces the saved one, the later end of what was
 *   running is kept ([carryUntil]) until it passes.
 * - The latest time the app has seen while a code gave access is remembered: a clock set backwards never gives time
 *   back.
 *
 * Kotlin's Long arithmetic wraps on overflow; the wrapping operators (&+ &- &*) keep that where it could matter.
 */
final class CodeAccessStore {
    static let KEY_UNTIL = "code_access_until"
    static let KEY_SIGNATURE = "code_access_signature"
    static let KEY_CARRY_UNTIL = "code_access_carry_until"
    static let KEY_CARRY_SIGNATURE = "code_access_carry_signature"
    static let KEY_CODE = "code_access_code"
    static let KEY_LAST_SEEN = "code_access_last_seen_millis"
    private static let LAST_SEEN_STEP_MILLIS: Int64 = 60_000
    private static let DAY_MILLIS: Int64 = 86_400_000

    private let prefs: EntitlementPrefs
    private let signer: EntitlementSigner

    init(prefs: EntitlementPrefs, signer: EntitlementSigner) {
        self.prefs = prefs
        self.signer = signer
    }

    /** The end of the saved code's access (signed), or nil. */
    func validUntil() -> Int64? {
        return signedLong(CodeAccessStore.KEY_UNTIL, CodeAccessStore.KEY_SIGNATURE, CodeAccessStore.signedValue)
    }

    /** The end kept from an earlier code that a new code replaced (signed), or nil. */
    func carryUntil() -> Int64? {
        return signedLong(CodeAccessStore.KEY_CARRY_UNTIL, CodeAccessStore.KEY_CARRY_SIGNATURE, CodeAccessStore.carrySignedValue)
    }

    /** The end of all code access: the later of the saved code and an earlier, longer code. */
    func accessEnd() -> Int64? {
        return [validUntil(), carryUntil()].compactMap { $0 }.max()
    }

    /** The code the saved end belongs to. */
    func code() -> String? {
        return prefs.get(CodeAccessStore.KEY_CODE)
    }

    /** The time codes are measured at: never earlier than the latest time seen. */
    func effectiveNow(nowMillis: Int64) -> Int64 {
        return max(nowMillis, lastSeen() ?? Int64.min)
    }

    /** True while a code gives access at [nowMillis]; also moves "last seen" forward (at most once a minute). */
    func isValid(nowMillis: Int64) -> Bool {
        guard let until = accessEnd() else { return false }
        let seen = lastSeen()
        if seen == nil || nowMillis > seen! &+ CodeAccessStore.LAST_SEEN_STEP_MILLIS {
            prefs.commit([CodeAccessStore.KEY_LAST_SEEN: String(nowMillis)])
        }
        return effectiveNow(nowMillis: nowMillis) < until
    }

    /**
     * The code server accepted [code], giving access until [untilMillis]. When it is not the saved code, the later end
     * of what was running stays: a 7-day code entered during a 30-day code does not end the 30 days.
     */
    func grant(untilMillis: Int64, code: String? = nil, nowMillis: Int64 = ASystem.currentTimeMillis()) {
        var values: [String: String?] = [:]
        let saved = self.code()
        if let code = code, let saved = saved, saved != code {
            let running = accessEnd()
            let carry: Int64? = running.flatMap { $0 > effectiveNow(nowMillis: nowMillis) && $0 > untilMillis ? $0 : nil }
            let signature = carry.flatMap { signer.sign(CodeAccessStore.carrySignedValue($0)) }
            put(&values, CodeAccessStore.KEY_CARRY_UNTIL, signature != nil ? carry.map { String($0) } : nil)
            put(&values, CodeAccessStore.KEY_CARRY_SIGNATURE, signature)
        }
        let signature = signer.sign(CodeAccessStore.signedValue(untilMillis))
        put(&values, CodeAccessStore.KEY_UNTIL, signature != nil ? String(untilMillis) : nil)
        put(&values, CodeAccessStore.KEY_SIGNATURE, signature)
        if let code = code { put(&values, CodeAccessStore.KEY_CODE, code) }
        let seen = lastSeen()
        if seen == nil || nowMillis > seen! { put(&values, CodeAccessStore.KEY_LAST_SEEN, String(nowMillis)) }
        prefs.commit(values)
    }

    /** The code server refused the saved code: its access ends. An earlier code's later end stays until it passes. */
    func revoke() {
        var values: [String: String?] = [:]
        put(&values, CodeAccessStore.KEY_UNTIL, nil)
        put(&values, CodeAccessStore.KEY_SIGNATURE, nil)
        prefs.commit(values)
    }

    private func lastSeen() -> Int64? {
        return prefs.get(CodeAccessStore.KEY_LAST_SEEN).flatMap { Int64($0) }
    }

    private func signedLong(_ key: String, _ signatureKey: String, _ value: (Int64) -> String) -> Int64? {
        guard let stored = prefs.get(key).flatMap({ Int64($0) }) else { return nil }
        guard let expected = signer.sign(value(stored)) else { return nil }
        return prefs.get(signatureKey) == expected ? stored : nil
    }

    private static func signedValue(_ until: Int64) -> String { return "swish.code_access.until.v1:\(until)" }
    private static func carrySignedValue(_ until: Int64) -> String { return "swish.code_access.carry.v1:\(until)" }

    /**
     * End of access for an accepted code: forever for a lifetime code, else the code's exact end.
     *
     * The code server rounds the days left up, so "now + days left" would give up to a day more each time the app
     * re-checks the code. With [startMillis], the time the code was entered on this device (the start the server
     * counts from), the end is start + the code's whole days. Without a start it stays now + days left.
     */
    static func accessUntil(lifetime: Bool, daysLeft: Int64?, nowMillis: Int64, startMillis: Int64? = nil) -> Int64 {
        if lifetime || (daysLeft != nil && daysLeft! <= TokenPolicy.FREE_FOREVER) { return Int64.max }
        let days = daysLeft ?? 1 // unknown: re-checked with the code server on the next launch
        if days <= 0 { return nowMillis }
        if days > (Int64.max &- nowMillis) / DAY_MILLIS { return Int64.max }
        let upper = nowMillis &+ days &* DAY_MILLIS
        guard daysLeft != nil, let start = startMillis, start <= nowMillis else { return upper }
        let elapsed = nowMillis &- start
        if elapsed > Int64.max &- days &* DAY_MILLIS { return upper }
        let codeDays = (days &* DAY_MILLIS &+ elapsed) / DAY_MILLIS
        if codeDays > (Int64.max &- start) / DAY_MILLIS { return upper }
        return min(max(start &+ codeDays &* DAY_MILLIS, nowMillis &+ 1), upper)
    }
}
