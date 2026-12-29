import AppStoreCommerceKit
import XCTest
@testable import MinikPlus

/// Minik Plus and Minik Plus English: the monthly plan next to the one-time purchase (owner, 24 December 2026;
/// docs/minik-plus-paywall-ios.md). Access is full access owned or the plan active; the Parent Area tells which.
final class MinikPlusSubscriptionTests: XCTestCase {
    private let day = MinikPlusAccessPolicy.day
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let fullAccessID = CommerceProductID(rawValue: "test.plus.full-access")
    private let freeWeekID = CommerceProductID(rawValue: "test.plus.free-week")
    private let legacyID = CommerceProductID(rawValue: "test.plus.remove-ads")
    private let monthlyID = CommerceProductID(rawValue: "test.plus.monthly")

    // MARK: - Products and catalog

    func testTheMonthlyPlanIsTheOnlySubscriptionInTheCatalog() throws {
        let paywall = try XCTUnwrap(paywallProducts())
        XCTAssertEqual(paywall.monthlyProductID, monthlyID)
        XCTAssertEqual(paywall.sellableProductIDs, [monthlyID, fullAccessID])

        let catalog = try XCTUnwrap(configuration().catalog)
        XCTAssertEqual(catalog.entitlement(for: monthlyID), .minikPlusMonthly)
        XCTAssertEqual(catalog.entitlement(for: fullAccessID), .minikPlusFullAccess)
        XCTAssertEqual(catalog.entitlement(for: legacyID), .minikPlusFullAccess)
        XCTAssertEqual(catalog.entitlement(for: freeWeekID), .minikPlusFreeWeek)
        XCTAssertEqual(catalog.supportedProductKinds, [.nonConsumable, .autoRenewableSubscription])
        XCTAssertFalse(catalog.supports(.consumable))
        XCTAssertFalse(catalog.supports(.nonRenewingSubscription))
    }

    func testAMonthlyPlanNamedLikeAnotherProductIsIgnored() throws {
        for clash in [fullAccessID, freeWeekID, legacyID] {
            let paywall = try XCTUnwrap(MinikPaywallProducts(
                fullAccessProductIdentifier: fullAccessID.rawValue,
                freeWeekProductIdentifier: freeWeekID.rawValue,
                legacyRemoveAdsProductIdentifier: legacyID.rawValue,
                monthlyProductIdentifier: clash.rawValue
            ))
            XCTAssertNil(paywall.monthlyProductID, clash.rawValue)
        }
        let withoutPlan = try XCTUnwrap(MinikPaywallProducts(
            fullAccessProductIdentifier: fullAccessID.rawValue,
            freeWeekProductIdentifier: freeWeekID.rawValue,
            legacyRemoveAdsProductIdentifier: nil,
            monthlyProductIdentifier: "  "
        ))
        XCTAssertNil(withoutPlan.monthlyProductID)
        let catalog = try XCTUnwrap(MinikCommerceConfiguration(
            product: .minikPlus,
            removeAdsProductIdentifier: nil,
            paywall: withoutPlan
        ).catalog)
        XCTAssertEqual(catalog.supportedProductKinds, [.nonConsumable])
    }

    // MARK: - Access and the Parent Area's plan

    func testAccessIsOwnedOrSubscribedAndThePlanSaysWhich() {
        let ended = start.addingTimeInterval(8 * day)
        XCTAssertEqual(MinikPlusAccessPolicy.access(ownsFullAccess: false, isSubscribed: true, freeWeekStartedAt: start, now: ended), .fullAccess)
        XCTAssertEqual(MinikPlusAccessPolicy.access(ownsFullAccess: true, isSubscribed: false, freeWeekStartedAt: start, now: ended), .fullAccess)
        XCTAssertEqual(MinikPlusAccessPolicy.access(ownsFullAccess: false, isSubscribed: false, freeWeekStartedAt: start, now: ended), .trialEnded)

        XCTAssertEqual(MinikPlusPlan.of(ownsFullAccess: false, isSubscribed: false), MinikPlusPlan.none)
        XCTAssertEqual(MinikPlusPlan.of(ownsFullAccess: false, isSubscribed: true), .subscribed)
        XCTAssertEqual(MinikPlusPlan.of(ownsFullAccess: true, isSubscribed: false), .owned)
        XCTAssertEqual(MinikPlusPlan.of(ownsFullAccess: true, isSubscribed: true), .ownedAndSubscribed)
        XCTAssertTrue(MinikPlusPlan.subscribed.showsManageSubscription)
        XCTAssertTrue(MinikPlusPlan.ownedAndSubscribed.showsManageSubscription)
        XCTAssertFalse(MinikPlusPlan.owned.showsManageSubscription)
        XCTAssertFalse(MinikPlusPlan.none.showsManageSubscription)
    }

    func testThePlanStatusTexts() {
        let locale = InterfaceLocaleID.english
        XCTAssertNil(MinikPlusPaywallText.planStatus(.none, brandName: "Minik", locale: locale))
        XCTAssertEqual(MinikPlusPaywallText.planStatus(.subscribed, brandName: "Minik", locale: locale), "Your monthly plan is active.")
        XCTAssertEqual(MinikPlusPaywallText.planStatus(.owned, brandName: "Minik", locale: locale), "All of Minik is yours forever.")
        XCTAssertEqual(
            MinikPlusPaywallText.planStatus(.ownedAndSubscribed, brandName: "Minik", locale: locale),
            "All of Minik is yours forever. You can cancel the monthly plan in Settings."
        )
        XCTAssertEqual(MinikPlusPaywallText.monthlyButton(price: "₪29.90", locale: locale), "₪29.90 / month")
        XCTAssertEqual(MinikPlusPaywallText.monthlyButton(price: nil, locale: locale), "Monthly plan")
        XCTAssertEqual(MinikPlusPaywallText.onceButton(price: "₪199.00", locale: locale), "₪199.00 once, yours forever")
        XCTAssertEqual(MinikPlusPaywallText.onceButton(price: nil, locale: locale), "Pay once, yours forever")
        // A phone in Hebrew formats the price with right-to-left marks (the owner's backwards.jpeg, 29 Dec 2026):
        // an English screen drops them, so the button reads "199.00 ₪ once, yours forever" from the left.
        let hebrewPhonePrice = "\u{200F}199.00\u{00A0}\u{200F}₪"
        let english = MinikPlusPaywallText.onceButton(price: hebrewPhonePrice, locale: locale)
        XCTAssertEqual(english, "199.00\u{00A0}₪ once, yours forever")
        XCTAssertFalse(english.unicodeScalars.contains { $0.properties.isBidiControl || $0 == "\u{200E}" || $0 == "\u{200F}" })
        XCTAssertEqual(MinikPlusPaywallText.monthlyButton(price: "\u{200F}29.90 \u{200F}₪", locale: locale), "29.90\u{00A0}₪ / month")
        let german = MinikPlusPaywallText.unlockButton(price: "\u{2067}12,00 €\u{2069}", locale: .german)
        XCTAssertTrue(german.contains("12,00\u{00A0}€"), german)
        XCTAssertFalse(german.unicodeScalars.contains { $0.properties.isBidiControl }, german)
        // A right-to-left screen keeps the App Store's marks: there the sentence reads from the right, price first.
        XCTAssertEqual(MinikPlusPaywallText.priceInSentence(hebrewPhonePrice, locale: .hebrew), hebrewPhonePrice)
        XCTAssertEqual(MinikPlusPaywallText.priceInSentence(" $19.99 ", locale: locale), "$19.99")
        // No text says "no subscription" any more where the monthly plan is sold.
        let body = MinikPlusPaywallText.body(brandName: "Minik", sellsMonthlyPlan: true, locale: locale)
        XCTAssertFalse(body.localizedCaseInsensitiveContains("no subscription"), body)
        XCTAssertTrue(MinikPlusPaywallText.monthlyTerms(locale: locale).contains("until you cancel"))
    }

    @MainActor
    func testSubscribingUnlocksTheEndedWeekAndTheParentAreaShowsThePlan() async {
        let accessDefaults = makeDefaults()
        let clock = TestPlanClock(start.addingTimeInterval(8 * day))
        let store = InMemoryCommerceStore(
            products: products(),
            entitlementState: EntitlementState(activeEntitlementIDs: [.minikPlusFreeWeek]),
            outcomeByProductID: [
                monthlyID: .purchased(EntitlementState(activeEntitlementIDs: [.minikPlusFreeWeek, .minikPlusMonthly]))
            ]
        )
        let controller = makeController(store: store, clock: clock, accessDefaults: accessDefaults)
        await controller.start()
        XCTAssertEqual(controller.plusAccess, .trialEnded)
        XCTAssertTrue(controller.showsPaywall)
        XCTAssertEqual(controller.monthlyProduct?.displayPrice, "₪29.90")
        XCTAssertEqual(controller.plan, MinikPlusPlan.none)

        await controller.purchaseMonthlyPlan()
        XCTAssertEqual(controller.status, .ready)
        XCTAssertEqual(controller.plusAccess, .fullAccess)
        XCTAssertFalse(controller.showsPaywall)
        XCTAssertEqual(controller.plan, .subscribed)
        XCTAssertEqual(MinikPlusAccessRepository(userDefaults: accessDefaults).load(for: .minikPlus).isSubscribed, true)

        // A launch without the App Store (or before it answers) keeps the plan the App Store confirmed.
        let relaunched = makeController(store: nil, clock: clock, accessDefaults: accessDefaults)
        XCTAssertEqual(relaunched.plusAccess, .fullAccess)
        XCTAssertEqual(relaunched.plan, .subscribed)
        await store.finishUpdates()
    }

    @MainActor
    func testOwnedSubscribedOrBothAsTheAppStoreAnswers() async {
        let cases: [(Set<EntitlementID>, MinikPlusPlan)] = [
            ([.minikPlusFullAccess], .owned),
            ([.minikPlusMonthly], .subscribed),
            ([.minikPlusFullAccess, .minikPlusMonthly], .ownedAndSubscribed)
        ]
        for (entitlements, plan) in cases {
            let store = InMemoryCommerceStore(
                products: products(),
                entitlementState: EntitlementState(activeEntitlementIDs: entitlements.union([.minikPlusFreeWeek]))
            )
            let controller = makeController(store: store, clock: TestPlanClock(start.addingTimeInterval(30 * day)))
            await controller.start()
            XCTAssertEqual(controller.plusAccess, .fullAccess, "\(plan)")
            XCTAssertEqual(controller.plan, plan)
            XCTAssertFalse(controller.showsPaywall)
            await store.finishUpdates()
        }
    }

    @MainActor
    func testAnExpiredOrRefundedPlanLocksTheAppAgain() async {
        let clock = TestPlanClock(start.addingTimeInterval(40 * day))
        let accessDefaults = makeDefaults()
        let store = PlanStore(products: products(), state: [.minikPlusFreeWeek, .minikPlusMonthly])
        let controller = makeController(store: store, clock: clock, accessDefaults: accessDefaults)
        await controller.start()
        XCTAssertEqual(controller.plusAccess, .fullAccess)
        XCTAssertEqual(controller.plan, .subscribed)

        // StoreKit's current entitlements leave out an expired plan, and AppStoreCommerceKit a revoked one.
        await store.setState([.minikPlusFreeWeek])
        await controller.refreshEntitlements()
        XCTAssertEqual(controller.plusAccess, .trialEnded)
        XCTAssertEqual(controller.plan, MinikPlusPlan.none)
        XCTAssertTrue(controller.showsPaywall)
        XCTAssertFalse(MinikPlusAccessRepository(userDefaults: accessDefaults).load(for: .minikPlus).isSubscribed)
    }

    @MainActor
    func testOfflineTheLastAnswerHolds() async {
        let clock = TestPlanClock(start.addingTimeInterval(40 * day))
        let network = TestNetwork()
        let store = PlanStore(products: products(), state: [.minikPlusFreeWeek, .minikPlusMonthly])
        let controller = makeController(store: store, clock: clock, isOffline: { network.offline })
        await controller.start()
        XCTAssertEqual(controller.plan, .subscribed)

        // A request that fails changes nothing.
        network.offline = true
        await store.setFails(true)
        await controller.refreshEntitlements()
        XCTAssertEqual(controller.status, .failed)
        XCTAssertEqual(controller.plusAccess, .fullAccess)
        XCTAssertEqual(controller.plan, .subscribed)

        // Offline, StoreKit answers from the device's copy, which has not seen the renewal: the plan stays.
        await store.setFails(false)
        await store.setState([.minikPlusFreeWeek])
        await controller.refreshEntitlements()
        XCTAssertEqual(controller.plusAccess, .fullAccess)
        XCTAssertEqual(controller.plan, .subscribed)

        // Online again, the App Store's answer decides.
        network.offline = false
        await controller.refreshEntitlements()
        XCTAssertEqual(controller.plusAccess, .trialEnded)
        XCTAssertEqual(controller.plan, MinikPlusPlan.none)
    }

    func testTheSubscribedRule() {
        XCTAssertTrue(MinikCommerceController.isSubscribed(answer: true, remembered: false, isOffline: false))
        XCTAssertTrue(MinikCommerceController.isSubscribed(answer: true, remembered: true, isOffline: true))
        XCTAssertTrue(MinikCommerceController.isSubscribed(answer: false, remembered: true, isOffline: true))
        XCTAssertFalse(MinikCommerceController.isSubscribed(answer: false, remembered: true, isOffline: false))
        XCTAssertFalse(MinikCommerceController.isSubscribed(answer: false, remembered: false, isOffline: true))
    }

    func testRecordsSavedBeforeTheMonthlyPlanLoadAsNotSubscribed() throws {
        let defaults = makeDefaults()
        let key = "minik.plus-access.v1.\(ProductVariant.minikPlus.rawValue)"
        struct EarlierRecord: Codable {
            var ownsFullAccess: Bool
            var freeWeekStartedAt: Date?
            var latestSeenAt: Date?
            var windowShownDay: String?
        }
        let earlier = EarlierRecord(ownsFullAccess: true, freeWeekStartedAt: start, latestSeenAt: start, windowShownDay: "2026-12-20")
        defaults.set(try JSONEncoder().encode(earlier), forKey: key)

        let record = MinikPlusAccessRepository(userDefaults: defaults).load(for: .minikPlus)
        XCTAssertTrue(record.ownsFullAccess)
        XCTAssertFalse(record.isSubscribed)
        XCTAssertEqual(record.freeWeekStartedAt, start)
        XCTAssertEqual(record.latestSeenAt, start)
        XCTAssertEqual(record.windowShownDay, "2026-12-20")
        XCTAssertEqual(record.plan, .owned)

        // And a new record keeps the plan across a save.
        var subscribed = MinikPlusAccessRecord()
        subscribed.isSubscribed = true
        let decoded = try JSONDecoder().decode(MinikPlusAccessRecord.self, from: JSONEncoder().encode(subscribed))
        XCTAssertEqual(decoded, subscribed)
    }

    // MARK: - The window's two choices

    func testTheWindowOffersWhatTheAppStoreSells() {
        // Both loaded: both. One missing: only the other. Neither (offline, or not yet in App Store Connect): both,
        // without a price and unavailable, with Try again.
        XCTAssertEqual(choices(monthly: true, once: true), [true, true])
        XCTAssertEqual(choices(monthly: true, once: false), [true, false])
        XCTAssertEqual(choices(monthly: false, once: true), [false, true])
        XCTAssertEqual(choices(monthly: false, once: false), [true, true])
        // A build without the monthly plan offers only the one-time purchase.
        let withoutPlan = MinikPlusChoices(sellsMonthlyPlan: false, monthlyLoaded: false, onceLoaded: false)
        XCTAssertFalse(withoutPlan.showsMonthly)
        XCTAssertTrue(withoutPlan.showsOnce)
    }

    func testRedeemCodeShowsOnlyWhereACodeCanHelp() {
        // An offer code is a free week or month of the monthly plan, for new and lapsed subscribers (app-qa 20).
        func redeem(sells: Bool = true, monthly: Bool = true, plan: MinikPlusPlan) -> Bool {
            MinikPlusChoices(sellsMonthlyPlan: sells, monthlyLoaded: monthly, onceLoaded: true, plan: plan).showsRedeemCode
        }
        XCTAssertTrue(redeem(plan: .none))
        XCTAssertFalse(redeem(plan: .owned), "owned forever: a code gives nothing")
        XCTAssertFalse(redeem(plan: .subscribed), "already on the plan")
        XCTAssertFalse(redeem(plan: .ownedAndSubscribed))
        XCTAssertFalse(redeem(monthly: false, plan: .none), "the App Store has no monthly plan to redeem a code for (offline, or not yet approved)")
        XCTAssertFalse(redeem(sells: false, monthly: false, plan: .none), "a build without the monthly plan")
    }

    func testTheStoreProblemNamesTheCauseInWordsWithoutProductIDs() {
        let problems: [MinikStoreProblem] = [.offline, .notAnswering, .productUnavailable, .purchasesNotAllowed]
        for locale in InterfaceLocaleID.allCases {
            for sells in [true, false] {
                let texts = problems.map { MinikPlusPaywallText.storeProblem($0, sellsMonthlyPlan: sells, locale: locale) }
                XCTAssertEqual(Set(texts).count, problems.count, "\(locale): each cause has its own text")
                for text in texts {
                    XCTAssertFalse(text.isEmpty)
                    for developerText in ["minik_", "App Store:", "received", "test.plus", "SKError", "StoreKit", "Domain"] {
                        XCTAssertFalse(text.contains(developerText), "\(locale): \(text)")
                    }
                }
            }
        }
        // Only an offline device is told to check the internet (app-qa 18).
        let english = InterfaceLocaleID.english
        XCTAssertTrue(MinikPlusPaywallText.storeProblem(.offline, sellsMonthlyPlan: true, locale: english).contains("internet"))
        for problem in [MinikStoreProblem.notAnswering, .productUnavailable, .purchasesNotAllowed] {
            XCTAssertFalse(MinikPlusPaywallText.storeProblem(problem, sellsMonthlyPlan: true, locale: english).contains("internet"))
        }
        XCTAssertNotEqual(
            MinikPlusPaywallText.storeProblem(.notAnswering, sellsMonthlyPlan: true, locale: .hebrew),
            MinikPlusPaywallText.storeProblem(.notAnswering, sellsMonthlyPlan: true, locale: english)
        )
    }

    @MainActor
    func testOnlyTheMonthlyPlanLoadedIsEnoughToSell() async {
        let store = PlanStore(products: [products()[0]], state: [])
        let controller = makeController(store: store)
        await controller.start()
        XCTAssertEqual(controller.status, .ready)
        XCTAssertTrue(controller.hasProductToSell)
        XCTAssertNil(controller.fullAccessProduct)
        XCTAssertEqual(MinikPlusChoices(controller), MinikPlusChoices(sellsMonthlyPlan: true, monthlyLoaded: true, onceLoaded: false))

        let empty = makeController(store: PlanStore(products: [], state: []))
        await empty.start()
        XCTAssertEqual(empty.status, .failed)
        XCTAssertEqual(empty.storeProblem, .productUnavailable)
        // The missing product IDs are for the device log only; the window shows the cause in words.
        XCTAssertTrue(empty.storeProblemDetail.contains(monthlyID.rawValue))
        XCTAssertTrue(empty.storeProblemDetail.contains(fullAccessID.rawValue))
    }

    /// The test host is the MinikPlus app: its Info.plist names the monthly plan.
    func testMinikPlusTargetSellsTheMonthlyPlan() {
        let bundle = Bundle.main
        XCTAssertEqual(
            bundle.object(forInfoDictionaryKey: MinikPaywallProducts.monthlyProductInfoKey) as? String,
            "minik_plus_monthly"
        )
        let commerce = MinikCommerceConfiguration.load(product: .minikPlus, bundle: bundle)
        XCTAssertEqual(commerce.paywall?.monthlyProductID?.rawValue, "minik_plus_monthly")
        XCTAssertEqual(commerce.catalog?.supportedProductKinds, [.nonConsumable, .autoRenewableSubscription])
        // The monthly plan needs the Terms of Use link (App Review 3.1.2): Apple's standard EULA.
        XCTAssertEqual(
            MinikReleaseInformation.load(bundle: bundle).url(for: .termsOfUse)?.absoluteString,
            "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
        )
    }

    // MARK: - Helpers

    private func choices(monthly: Bool, once: Bool) -> [Bool] {
        let result = MinikPlusChoices(sellsMonthlyPlan: true, monthlyLoaded: monthly, onceLoaded: once)
        return [result.showsMonthly, result.showsOnce]
    }

    private func paywallProducts() -> MinikPaywallProducts? {
        MinikPaywallProducts(
            fullAccessProductIdentifier: fullAccessID.rawValue,
            freeWeekProductIdentifier: freeWeekID.rawValue,
            legacyRemoveAdsProductIdentifier: legacyID.rawValue,
            monthlyProductIdentifier: monthlyID.rawValue
        )
    }

    private func configuration() -> MinikCommerceConfiguration {
        MinikCommerceConfiguration(product: .minikPlus, removeAdsProductIdentifier: nil, paywall: paywallProducts())
    }

    private func products() -> [CommerceProduct] {
        [
            CommerceProduct(id: monthlyID, displayName: "Monthly plan", displayPrice: "₪29.90", kind: .autoRenewableSubscription),
            CommerceProduct(id: fullAccessID, displayName: "Full access", displayPrice: "₪199.00", kind: .nonConsumable),
            CommerceProduct(id: freeWeekID, displayName: "7-day Trial", displayPrice: "Free", kind: .nonConsumable)
        ]
    }

    @MainActor
    private func makeController(
        store: (any CommerceStore)?,
        clock: TestPlanClock? = nil,
        accessDefaults: UserDefaults? = nil,
        isOffline: @escaping @Sendable () -> Bool = { false }
    ) -> MinikCommerceController {
        let resolvedClock = clock ?? TestPlanClock(start)
        return MinikCommerceController(
            configuration: configuration(),
            store: store,
            repository: MinikCommerceEntitlementRepository(userDefaults: makeDefaults()),
            accessRepository: MinikPlusAccessRepository(userDefaults: accessDefaults ?? makeDefaults()),
            freeWeekStartReader: FixedPlanFreeWeekStart(start: start),
            clock: { resolvedClock.now },
            storeRequestTimeout: .seconds(5),
            isStoreScreenshotCapture: false,
            isOffline: isOffline,
            canMakePayments: { true }
        )
    }

    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "MinikPlusSubscriptionTests.\(UUID().uuidString)")!
    }
}

private final class TestPlanClock: @unchecked Sendable {
    var now: Date

    init(_ now: Date) {
        self.now = now
    }
}

private final class TestNetwork: @unchecked Sendable {
    var offline = false
}

private struct FixedPlanFreeWeekStart: MinikFreeWeekStartReading {
    let start: Date?

    func freeWeekStart(for productID: CommerceProductID) async -> Date? {
        start
    }
}

/// A store whose answers can change and whose requests can fail, like StoreKit going offline.
private actor PlanStore: CommerceStore {
    private let products: [CommerceProduct]
    private var state: Set<EntitlementID>
    private var fails = false

    init(products: [CommerceProduct], state: Set<EntitlementID>) {
        self.products = products
        self.state = state
    }

    func setState(_ state: Set<EntitlementID>) {
        self.state = state
    }

    func setFails(_ fails: Bool) {
        self.fails = fails
    }

    func loadProducts() async throws -> [CommerceProduct] {
        if fails { throw URLError(.notConnectedToInternet) }
        return products
    }

    func purchase(productID: CommerceProductID) async throws -> PurchaseOutcome {
        throw CommerceError.productNotFound(productID)
    }

    func refreshEntitlements() async throws -> EntitlementState {
        if fails { throw URLError(.notConnectedToInternet) }
        return EntitlementState(activeEntitlementIDs: state)
    }

    func restorePurchases() async throws -> EntitlementState {
        try await refreshEntitlements()
    }

    func transactionUpdates() async -> AsyncStream<CommerceTransactionUpdate> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }
}
