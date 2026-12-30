import XCTest
@testable import MinikTripleShot

// Port of the Android unit test billing/NoAdsEntitlementTest.kt (Android cc31da2), test by test.
// - Google Play's answers (PlayAnswer, PlayOwnershipPolicy, PlayQueryPolicy) become the App Store's
//   (StoreOwnershipPolicy, StoreQueryPolicy: what Transaction.currentEntitlements lists).
// - Not ported, Google Play only: theMonthlyPriceIsTheBasePlansNeverATrial (StoreKit gives the plan's own
//   displayPrice; an introductory offer is a separate field) and manageSubscriptionOpensThisGamesPlanInGooglePlay
//   (iOS opens Apple's subscriptions sheet, AppStore.showManageSubscriptions).
/** What removes the ads: bought once, the monthly plan, a valid code, or nothing (the free game with ads). */
final class NoAdsEntitlementTests: XCTestCase {
    typealias Status = NoAdsPlanPolicy.Status
    typealias StoreAnswer = StoreOwnershipPolicy.StoreAnswer

    private final class MapPrefs: EntitlementPrefs {
        var values: [String: String?] = [:]
        func get(_ key: String) -> String? { return values[key] ?? nil }
        @discardableResult
        func commit(_ values: [String: String?]) -> Bool {
            for (key, value) in values { self.values.updateValue(value, forKey: key) }
            return true
        }
    }

    private final class FakeSigner: EntitlementSigner {
        var available = true
        func sign(_ data: String) -> String? { return available ? "sig(" + data + ")" : nil }
    }

    private var signer: FakeSigner!
    private var onceStore: FullAccessEntitlementStore!
    private var monthlyPrefs: MapPrefs!
    private var monthlyStore: SubscriptionEntitlementStore!
    private var codePrefs: MapPrefs!
    private var codeStore: CodeAccessStore!
    private var entitlement: NoAdsEntitlement!
    private let now: Int64 = 1_800_000_000_000
    private let day: Int64 = 86_400_000

    override func setUp() {
        super.setUp()
        signer = FakeSigner()
        onceStore = FullAccessEntitlementStore(prefs: MapPrefs(), signer: signer)
        monthlyPrefs = MapPrefs()
        monthlyStore = SubscriptionEntitlementStore(prefs: monthlyPrefs, signer: signer)
        codePrefs = MapPrefs()
        codeStore = CodeAccessStore(prefs: codePrefs, signer: signer)
        entitlement = NoAdsEntitlement(fullAccess: onceStore, monthly: monthlyStore, codes: codeStore)
    }

    func testNothingBoughtShowsAdsAndOffersBothChoices() {
        XCTAssertEqual(Status.NONE, entitlement.status(nowMillis: now))
        XCTAssertFalse(entitlement.hasNoAds(nowMillis: now))
        XCTAssertTrue(NoAdsPlanPolicy.showsOffers(.NONE))
        XCTAssertFalse(NoAdsPlanPolicy.showsManageSubscription(.NONE))
    }

    func testBoughtOnceRemovesTheAdsForever() {
        onceStore.setOwned(true)
        XCTAssertEqual(Status.OWNED, entitlement.status(nowMillis: now))
        XCTAssertTrue(entitlement.hasNoAds(nowMillis: now + 3650 * day))
        XCTAssertFalse(NoAdsPlanPolicy.showsOffers(.OWNED))
        XCTAssertFalse(NoAdsPlanPolicy.showsManageSubscription(.OWNED))
    }

    func testTheMonthlyPlanRemovesTheAdsWhileItRuns() {
        monthlyStore.apply(.Owned)
        XCTAssertEqual(Status.SUBSCRIBED, entitlement.status(nowMillis: now))
        XCTAssertTrue(NoAdsPlanPolicy.showsManageSubscription(.SUBSCRIBED))
        // No answer from the store (offline) keeps the plan; the store's answer that it is gone brings the ads back.
        monthlyStore.apply(.Unknown)
        XCTAssertEqual(Status.SUBSCRIBED, entitlement.status(nowMillis: now))
        monthlyStore.apply(.NotOwned)
        XCTAssertEqual(Status.NONE, entitlement.status(nowMillis: now))
    }

    func testBoughtOnceWithAPlanStillRunningOffersToManageIt() {
        onceStore.setOwned(true)
        monthlyStore.setOwned(true)
        XCTAssertEqual(Status.OWNED_AND_SUBSCRIBED, entitlement.status(nowMillis: now))
        XCTAssertTrue(NoAdsPlanPolicy.showsManageSubscription(.OWNED_AND_SUBSCRIBED))
    }

    func testAValidCodeRemovesTheAdsUntilItEnds() {
        codeStore.grant(untilMillis: now + 7 * day, code: "BALL7", nowMillis: now)
        XCTAssertEqual(Status.CODE, entitlement.status(nowMillis: now + day))
        XCTAssertEqual(Status.NONE, entitlement.status(nowMillis: now + 8 * day))
    }

    func testARefusedCodeBringsTheAdsBack() {
        codeStore.grant(untilMillis: Int64.max, code: "FOREVER", nowMillis: now)
        XCTAssertEqual(Status.CODE, entitlement.status(nowMillis: now))
        codeStore.revoke()
        XCTAssertEqual(Status.NONE, entitlement.status(nowMillis: now))
    }

    func testAPurchaseWinsOverACode() {
        codeStore.grant(untilMillis: now + day, code: "X", nowMillis: now)
        onceStore.setOwned(true)
        XCTAssertEqual(Status.OWNED, entitlement.status(nowMillis: now))
    }

    func testEditingThePreferenceFileGrantsNothing() {
        monthlyPrefs.values[SubscriptionEntitlementStore.KEY_OWNED] = "true"
        XCTAssertEqual(Status.NONE, entitlement.status(nowMillis: now))
        codePrefs.values[CodeAccessStore.KEY_UNTIL] = String(Int64.max)
        XCTAssertEqual(Status.NONE, entitlement.status(nowMillis: now))
    }

    func testWithoutTheKeyNothingIsGranted() {
        // Android: without the Keystore; iOS: without the Keychain key.
        signer.available = false
        onceStore.setOwned(true)
        XCTAssertEqual(Status.NONE, entitlement.status(nowMillis: now))
    }

    func testAClockSetBackNeverGivesCodeTimeBack() {
        codeStore.grant(untilMillis: now + 2 * day, code: "TWO", nowMillis: now)
        XCTAssertFalse(codeStore.isValid(nowMillis: now + 3 * day))
        // The phone's clock is set two days back: still over.
        XCTAssertFalse(codeStore.isValid(nowMillis: now + day))
    }

    func testAShorterNewCodeDoesNotCutALongerOne() {
        codeStore.grant(untilMillis: now + 30 * day, code: "MONTH", nowMillis: now)
        codeStore.grant(untilMillis: now + 7 * day, code: "WEEK", nowMillis: now + day)
        XCTAssertEqual(Status.CODE, entitlement.status(nowMillis: now + 20 * day))
    }

    func testCodeAccessEnds() {
        XCTAssertEqual(Int64.max, CodeAccessStore.accessUntil(lifetime: true, daysLeft: nil, nowMillis: now))
        XCTAssertEqual(Int64.max, CodeAccessStore.accessUntil(lifetime: false, daysLeft: TokenPolicy.FREE_FOREVER, nowMillis: now))
        XCTAssertEqual(now + 7 * day, CodeAccessStore.accessUntil(lifetime: false, daysLeft: 7, nowMillis: now, startMillis: now))
        // Checked 3.5 days into a 7-day code (the server says 4 days left): it still ends 7 days after the start.
        XCTAssertEqual(now + 7 * day, CodeAccessStore.accessUntil(lifetime: false, daysLeft: 4, nowMillis: now + 3 * day + day / 2, startMillis: now))
    }

    /** Android playAnswersPerProductKind: what StoreKit lists (Transaction.currentEntitlements) per product kind. */
    func testStoreAnswersPerProductKind() {
        let products: [String: ProductKind] = ["basketball_monthly": .SUBSCRIPTION, "basketball_full_access": .ONE_TIME]
        let owned = StoreQueryPolicy.answers(products: products, entitled: ["basketball_full_access"], offline: false)
        XCTAssertEqual(StoreAnswer.Owned, owned["basketball_full_access"])
        XCTAssertEqual(StoreAnswer.NotOwned, owned["basketball_monthly"])
        // Offline, a plan missing from the list may only not be renewed yet: it keeps its state; a one-time purchase
        // never expires, so its absence is an answer.
        let offline = StoreQueryPolicy.answers(products: products, entitled: [], offline: true)
        XCTAssertEqual(StoreAnswer.Unknown, offline["basketball_monthly"])
        XCTAssertEqual(StoreAnswer.NotOwned, offline["basketball_full_access"])
        XCTAssertEqual(StoreAnswer.Owned, StoreQueryPolicy.answers(products: products, entitled: ["basketball_monthly"], offline: true)["basketball_monthly"])
        // StoreKit could not be asked: nothing changes.
        let none = StoreQueryPolicy.answers(products: products, entitled: nil, offline: false)
        XCTAssertEqual(StoreAnswer.Unknown, none["basketball_monthly"])
        XCTAssertEqual(StoreAnswer.Unknown, none["basketball_full_access"])
    }

    func testTheGamesProductsAreTheStoresKinds() {
        XCTAssertEqual(NoAdsProduct.MONTHLY.productId, "basketball_monthly")
        XCTAssertEqual(NoAdsProduct.MONTHLY.kind, .SUBSCRIPTION)
        XCTAssertEqual(NoAdsProduct.FULL_ACCESS.productId, "basketball_full_access")
        XCTAssertEqual(NoAdsProduct.FULL_ACCESS.kind, .ONE_TIME)
        XCTAssertEqual(NoAdsProduct.of(productId: "basketball_monthly"), .MONTHLY)
        XCTAssertNil(NoAdsProduct.of(productId: "remove_ads"))
        // The same preference files as Android.
        XCTAssertEqual(NoAdsProduct.MONTHLY.prefsName, "swish_subscription_entitlement")
        XCTAssertEqual(NoAdsProduct.FULL_ACCESS.prefsName, "swish_full_access_entitlement")
    }

    func testTheWindowHidesOnlyAChoiceTheStoreDoesNotOffer() {
        XCTAssertEqual(PaywallOffers.State(showMonthly: true, monthlyPrice: nil, showOnce: true, oncePrice: nil),
                       PaywallOffers.decide(answered: false, monthlyPrice: nil, oncePrice: nil))
        XCTAssertEqual(PaywallOffers.State(showMonthly: false, monthlyPrice: nil, showOnce: true, oncePrice: "\u{20AA}199.00"),
                       PaywallOffers.decide(answered: true, monthlyPrice: nil, oncePrice: "\u{20AA}199.00"))
        // Neither offered: both stay (without prices) above the "not available" message.
        XCTAssertEqual(PaywallOffers.State(showMonthly: true, monthlyPrice: nil, showOnce: true, oncePrice: nil),
                       PaywallOffers.decide(answered: true, monthlyPrice: nil, oncePrice: nil))
        // Apple 3.1.2: the monthly plan's terms (and the two links) go with the monthly choice.
        XCTAssertTrue(PaywallOffers.decide(answered: true, monthlyPrice: "\u{20AA}29.90", oncePrice: nil).showMonthlyTerms)
    }

    func testTheStoreProblemsHaveTheirTexts() {
        XCTAssertEqual(StoreProblem.NO_ACCOUNT.messageRes, R.string.no_ads_store_no_account)
        XCTAssertEqual(StoreProblem.NO_CONNECTION.messageRes, R.string.no_ads_store_unavailable)
        XCTAssertEqual(StoreProblem.NOT_OFFERED.messageRes, R.string.no_ads_store_not_offered)
        XCTAssertEqual(StoreProblem.NO_ANSWER.messageRes, R.string.no_ads_store_no_answer)
        XCTAssertEqual(StoreProblem.of(NSError(domain: NSURLErrorDomain, code: -1009)), .NO_CONNECTION)
        XCTAssertEqual(StoreProblem.of(NSError(domain: "other", code: 1)), .NO_ANSWER)
    }
}
