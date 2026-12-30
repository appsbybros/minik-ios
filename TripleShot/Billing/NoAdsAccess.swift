import Foundation

// Port of billing/NoAdsAccess.kt (Android cc31da2).
//
// Basketball Shoot & Learn's business model (owner, 2026-12-29): everything is playable by everyone. A player who has
// not paid sees an ad between games; the monthly plan, the one-time purchase or a valid access code removes the ads.
//
// iOS: the App Store (NoAdsBilling, StoreKit 2) takes Google Play's place; the functions take no Context (AndroidKit's
// preferences and the Keychain need none). Not ported: the debug-only qaStatus (screenshots of each state).
enum NoAdsAccess {
    private static let TAG = "NoAdsAccess"
    private static let CODE_PREFS = "swish_code_access_entitlement"
    private static let main = AHandler(ALooper.getMainLooper())

    /** A listener's registration (Kotlin keeps the lambdas in a set; Swift closures have no identity). */
    final class ListenerToken {
        fileprivate let block: (Bool) -> Void
        fileprivate init(_ block: @escaping (Bool) -> Void) { self.block = block }
    }

    /** Called on the main thread whenever the access may have changed (purchase, restore, code, refresh). */
    private static var listeners: [ListenerToken] = []

    @discardableResult
    static func addListener(_ listener: @escaping (Bool) -> Void) -> ListenerToken {
        let token = ListenerToken(listener)
        listeners.append(token)
        return token
    }

    static func removeListener(_ token: ListenerToken?) {
        guard let token = token else { return }
        listeners.removeAll { $0 === token }
    }

    private static func changed() {
        let access = hasNoAds()
        main.post {
            for listener in listeners { listener.block(access) }
        }
    }

    /** Wall clock; replaceable only by tests. */
    static var clock: () -> Int64 = { ASystem.currentTimeMillis() }

    /**
     * The player sees no ads: bought once, the monthly plan runs, or a valid access code (all verified earlier, so
     * they hold offline).
     */
    static func hasNoAds() -> Bool {
        return status() != .NONE
    }

    /** What the No ads window says ([NoAdsPlanPolicy.Status]). */
    static func status() -> NoAdsPlanPolicy.Status {
        return entitlement().status(nowMillis: clock())
    }

    private static func entitlement() -> NoAdsEntitlement {
        return NoAdsEntitlement(fullAccess: NoAdsProduct.FULL_ACCESS.store(), monthly: NoAdsProduct.MONTHLY.store(), codes: codeStore())
    }

    /** The monthly plan runs, as the App Store last listed it (a failed check keeps the last answer). */
    static func isSubscribed() -> Bool {
        return NoAdsProduct.MONTHLY.store().isOwned()
    }

    /** The App Store verified [product] in the purchase sheet: no ads from now (the App Store stays authoritative). */
    static func markPurchased(_ product: NoAdsProduct) {
        product.store().setOwned(true)
        changed()
    }

    private static func codeStore() -> CodeAccessStore {
        return CodeAccessStore(prefs: PrefsEntitlementPrefs(CODE_PREFS), signer: KeychainEntitlementSigner.shared)
    }

    /** The time access codes are measured at: a clock set backwards never gives a code's time back. */
    static func codeNow() -> Int64 {
        return codeStore().effectiveNow(nowMillis: clock())
    }

    /** The code server accepted [receipt]'s code (the code window or the launch check). */
    static func recordCodeAccepted(_ receipt: TokenRedemption.Receipt) {
        let store = codeStore()
        let now = clock()
        let until = CodeAccessStore.accessUntil(lifetime: receipt.lifetime, daysLeft: receipt.daysLeft,
                                                nowMillis: store.effectiveNow(nowMillis: now), startMillis: receipt.startedAtMillis)
        store.grant(untilMillis: until, code: receipt.token.token, nowMillis: now)
        changed()
    }

    /** The code server refused the saved code (expired, turned off, or no longer there). Network errors never call this. */
    static func recordCodeRejected() {
        codeStore().revoke()
        changed()
    }

    /** Applies the code server's answer for the saved code: accepted keeps it, refused ends it, anything else keeps it. */
    static func applyCodeCheck(_ result: AccessCodeCheck.Result) {
        if result.accepted, let receipt = result.receipt {
            recordCodeAccepted(receipt)
        } else if result.refused {
            recordCodeRejected()
        }
    }

    /**
     * Re-checks everything that removes the ads with its source of truth: the App Store (the one-time purchase and the
     * monthly plan; with [syncWithAppStore] this is also "Restore purchase") and the code server for a saved access
     * code. [onDone] runs on the main thread with the resulting access and whether the App Store answered.
     */
    static func refresh(includeCode: Bool = true, syncWithAppStore: Bool = false,
                        onDone: @escaping (_ hasNoAds: Bool, _ storeAnswered: Bool) -> Void = { _, _ in }) {
        NoAdsBilling.refreshEntitlements(syncWithAppStore: syncWithAppStore) { storeAnswered in
            lastPlanCheck = ASystemClock.elapsedRealtime()
            let finish = {
                changed()
                onDone(hasNoAds(), storeAnswered)
            }
            if includeCode { revalidateSavedCode(finish) } else { finish() }
        }
    }

    private static let PLAN_RECHECK_MILLIS: Int64 = 6 * 60 * 60 * 1000
    private static var lastPlanCheck: Int64 = 0

    /**
     * While the monthly plan runs, asks the App Store again when the game comes back (at most every few hours), so a
     * plan that ended brings the ads back without waiting for the next launch. A failed check keeps the plan, as always.
     */
    static func recheckPlanIfDue() {
        if !isSubscribed() { return }
        let now = ASystemClock.elapsedRealtime()
        // The launch itself is checked by TripleShotApp.onCreate: the first return only starts the count.
        if lastPlanCheck == 0 { lastPlanCheck = now; return }
        if now - lastPlanCheck < PLAN_RECHECK_MILLIS { return }
        lastPlanCheck = now
        refresh(includeCode: false)
    }

    /** Checks a saved access code with the code server; keeps the stored state when the server can't be reached. */
    private static func revalidateSavedCode(_ done: @escaping () -> Void) {
        guard let code = SavedCode().code, CodesFirebase.isConfigured else { done(); return }
        AccessCodeCheck.check(code) { result in
            applyCodeCheck(result)
            done()
        }
    }
}
