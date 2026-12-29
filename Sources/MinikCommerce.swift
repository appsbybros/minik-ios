import AppStoreCommerceKit
import Combine
import Foundation
import Network
import OSLog
import StoreKit

extension EntitlementID {
    static let minikRemoveAds = EntitlementID(rawValue: "remove_ads")
    /// Minik Plus: the one-time full-access purchase, or the Remove Ads purchase made before 1.8.0.
    static let minikPlusFullAccess = EntitlementID(rawValue: "minik_plus_full_access")
    /// Minik Plus: the free "7-day Trial" product (a free Non-Consumable, App Review 3.1.1).
    static let minikPlusFreeWeek = EntitlementID(rawValue: "minik_plus_free_week")
    /// Minik Plus: the monthly plan (an auto-renewable subscription), while it is active.
    static let minikPlusMonthly = EntitlementID(rawValue: "minik_plus_monthly")
}

/// Minik Plus and Minik Plus English sell no Remove Ads and show no ads: a free week, then the
/// monthly plan or the one-time full-access purchase (MinikPlusAccess.swift). Each target names its
/// products in its Info.plist (project.yml); the other apps have none of these keys and keep Remove Ads.
struct MinikPaywallProducts: Equatable, Sendable {
    static let fullAccessProductInfoKey = "MinikFullAccessProductIdentifier"
    static let freeWeekProductInfoKey = "MinikFreeWeekProductIdentifier"
    static let legacyRemoveAdsProductInfoKey = "MinikLegacyRemoveAdsProductIdentifier"
    static let monthlyProductInfoKey = "MinikMonthlyProductIdentifier"

    let fullAccessProductID: CommerceProductID
    let freeWeekProductID: CommerceProductID
    /// The Remove Ads product sold before 1.8.0: whoever owns it has full access forever.
    let legacyRemoveAdsProductID: CommerceProductID?
    /// The monthly plan (auto-renewable subscription, owner 24 December 2026). Nil when the target names none
    /// or names one of the other products.
    let monthlyProductID: CommerceProductID?

    /// Nil unless both the full-access and the free-week products are named.
    init?(
        fullAccessProductIdentifier: String?,
        freeWeekProductIdentifier: String?,
        legacyRemoveAdsProductIdentifier: String?,
        monthlyProductIdentifier: String? = nil
    ) {
        guard let fullAccess = MinikCommerceConfiguration.productID(fullAccessProductIdentifier),
              let freeWeek = MinikCommerceConfiguration.productID(freeWeekProductIdentifier),
              fullAccess != freeWeek else {
            return nil
        }
        fullAccessProductID = fullAccess
        freeWeekProductID = freeWeek
        let legacy = MinikCommerceConfiguration.productID(legacyRemoveAdsProductIdentifier)
        legacyRemoveAdsProductID = legacy
        let monthly = MinikCommerceConfiguration.productID(monthlyProductIdentifier)
        monthlyProductID = [fullAccess, freeWeek, legacy].contains(monthly) ? nil : monthly
    }

    static func load(bundle: Bundle = .main) -> MinikPaywallProducts? {
        MinikPaywallProducts(
            fullAccessProductIdentifier: bundle.object(forInfoDictionaryKey: fullAccessProductInfoKey) as? String,
            freeWeekProductIdentifier: bundle.object(forInfoDictionaryKey: freeWeekProductInfoKey) as? String,
            legacyRemoveAdsProductIdentifier: bundle.object(forInfoDictionaryKey: legacyRemoveAdsProductInfoKey) as? String,
            monthlyProductIdentifier: bundle.object(forInfoDictionaryKey: monthlyProductInfoKey) as? String
        )
    }

    /// The products a parent can buy (the free week gives nothing to keep).
    var sellableProductIDs: [CommerceProductID] {
        [monthlyProductID, fullAccessProductID].compactMap { $0 }
    }
}

struct MinikCommerceConfiguration: Equatable, Sendable {
    static let removeAdsProductInfoKey = "MinikRemoveAdsProductIdentifier"

    let product: ProductVariant
    let removeAdsProductID: CommerceProductID?
    /// Minik Plus and Minik Plus English only.
    let paywall: MinikPaywallProducts?

    init(
        product: ProductVariant,
        removeAdsProductIdentifier: String?,
        paywall: MinikPaywallProducts? = nil
    ) {
        self.product = product
        removeAdsProductID = Self.productID(removeAdsProductIdentifier)
        self.paywall = paywall
    }

    static func load(product: ProductVariant, bundle: Bundle = .main) -> MinikCommerceConfiguration {
        MinikCommerceConfiguration(
            product: product,
            removeAdsProductIdentifier: bundle.object(
                forInfoDictionaryKey: removeAdsProductInfoKey
            ) as? String,
            paywall: MinikPaywallProducts.load(bundle: bundle)
        )
    }

    /// A trimmed, non-empty product identifier.
    static func productID(_ identifier: String?) -> CommerceProductID? {
        let normalized = identifier?.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized.flatMap { value in
            value.isEmpty ? nil : CommerceProductID(rawValue: value)
        }
    }

    var catalog: CommerceCatalog? {
        var entitlementByProductID: [CommerceProductID: EntitlementID] = [:]
        if let removeAdsProductID {
            entitlementByProductID[removeAdsProductID] = .minikRemoveAds
        }
        if let paywall {
            entitlementByProductID[paywall.fullAccessProductID] = .minikPlusFullAccess
            entitlementByProductID[paywall.freeWeekProductID] = .minikPlusFreeWeek
            if let legacy = paywall.legacyRemoveAdsProductID,
               legacy != paywall.fullAccessProductID,
               legacy != paywall.freeWeekProductID {
                // Grandfathering: the earlier Remove Ads purchase unlocks everything.
                entitlementByProductID[legacy] = .minikPlusFullAccess
            }
            if let monthly = paywall.monthlyProductID {
                entitlementByProductID[monthly] = .minikPlusMonthly
            }
        }
        guard !entitlementByProductID.isEmpty else { return nil }
        return CommerceCatalog(
            entitlementByProductID: entitlementByProductID,
            supportedProductKinds: supportedProductKinds
        )
    }

    /// Remove Ads, full access and the free week are non-consumables. Only Minik Plus's monthly plan is an
    /// auto-renewable subscription; the apps without it accept no other kind.
    var supportedProductKinds: Set<CommerceProductKind> {
        paywall?.monthlyProductID == nil ? [.nonConsumable] : [.nonConsumable, .autoRenewableSubscription]
    }
}

struct MinikCommerceEntitlementRepository: @unchecked Sendable {
    private let userDefaults: UserDefaults
    private let keyPrefix: String

    init(
        userDefaults: UserDefaults = .standard,
        keyPrefix: String = "minik.commerce.remove-ads.v1"
    ) {
        self.userDefaults = userDefaults
        self.keyPrefix = keyPrefix
    }

    func isRemoveAdsActive(for product: ProductVariant) -> Bool {
        userDefaults.bool(forKey: key(for: product))
    }

    func save(_ state: EntitlementState, for product: ProductVariant) {
        userDefaults.set(state.contains(.minikRemoveAds), forKey: key(for: product))
    }

    private func key(for product: ProductVariant) -> String {
        "\(keyPrefix).\(product.rawValue)"
    }
}

private struct MinikCommerceFulfillmentHandler: CommerceFulfillmentHandler {
    let product: ProductVariant
    let repository: MinikCommerceEntitlementRepository

    func fulfill(_ fulfillment: CommerceFulfillment) async throws {
        repository.save(fulfillment.entitlementState, for: product)
    }
}

enum MinikCommerceComposition {
    @MainActor
    static func makeController(
        product: ProductVariant,
        bundle: Bundle = .main,
        repository: MinikCommerceEntitlementRepository = MinikCommerceEntitlementRepository()
    ) -> MinikCommerceController {
        let configuration = MinikCommerceConfiguration.load(product: product, bundle: bundle)
        // QA captures of the window and the Purchases page (minikqa.plus.*): a store in memory, never the App Store.
        if let scene = MinikPlusQAScene.current,
           let controller = scene.makeController(configuration: configuration, product: product) {
            return controller
        }
        let freeWeekStartReader: (any MinikFreeWeekStartReading)? =
            configuration.paywall == nil ? nil : StoreKitFreeWeekStartReader()
        guard let catalog = configuration.catalog else {
            return MinikCommerceController(
                configuration: configuration,
                store: nil,
                repository: repository
            )
        }
        let store = StoreKitCommerceStore(
            catalog: catalog,
            fulfillmentHandler: MinikCommerceFulfillmentHandler(
                product: product,
                repository: repository
            )
        )
        return MinikCommerceController(
            configuration: configuration,
            store: store,
            repository: repository,
            freeWeekStartReader: freeWeekStartReader,
            agentSales: configuration.paywall.map { MinikAgentSalesRecorder(paywall: $0) }
        )
    }
}

/// Minik Plus: why the App Store could not sell Unlock everything, so the window says what really
/// happened instead of always blaming the internet (bug report of 22 November 2026: an iPad that was
/// online showed "Can't reach the store..." because the App Store answered without the product).
enum MinikStoreProblem: Equatable, Sendable {
    /// The device has no internet connection.
    case offline
    /// Online, but the App Store did not answer in time or answered with an error.
    case notAnswering
    /// The App Store answered, but without the Unlock everything product.
    case productUnavailable
    /// In-app purchases are turned off on this device (Screen Time).
    case purchasesNotAllowed
}

/// Whether the device has a network path now. Only used to word a store failure.
final class MinikNetworkStatus: @unchecked Sendable {
    static let shared = MinikNetworkStatus()

    private let monitor = NWPathMonitor()
    private let lock = NSLock()
    private var isSatisfied: Bool?

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.update(path.status == .satisfied)
        }
        monitor.start(queue: DispatchQueue(label: "minik.network-status"))
    }

    /// True only when the device is known to be offline (no Wi-Fi or mobile data).
    var isOffline: Bool {
        lock.lock()
        defer { lock.unlock() }
        return isSatisfied == false
    }

    private func update(_ satisfied: Bool) {
        lock.lock()
        isSatisfied = satisfied
        lock.unlock()
    }
}

@MainActor
final class MinikCommerceController: ObservableObject {
    enum Status: Equatable {
        case unconfigured
        case loading
        case ready
        case purchasing
        case pending
        case cancelled
        case restoring
        case failed
    }

    @Published private(set) var status: Status
    @Published private(set) var removeAdsProduct: CommerceProduct?
    @Published private(set) var isRemoveAdsActive: Bool
    /// Android `RemoveAds.ownershipResolved`: the store has answered whether Remove Ads is owned (an
    /// entitlement refresh, purchase or restore succeeded); the family messages wait for it.
    private(set) var ownershipResolved = false

    /// Minik Plus: the full-access and free-week products, once the App Store has loaded them.
    @Published private(set) var fullAccessProduct: CommerceProduct?
    @Published private(set) var freeWeekProduct: CommerceProduct?
    /// Minik Plus: the monthly plan, once the App Store has loaded it.
    @Published private(set) var monthlyProduct: CommerceProduct?
    /// Minik Plus: what the app may open now. Always `.fullAccess` where no paywall is configured.
    @Published private(set) var plusAccess: MinikPlusAccess
    /// Minik Plus: the monthly plan, the one-time purchase, or both (the Parent Area's plan status).
    @Published private(set) var plan: MinikPlusPlan = .none
    /// The window is up during the free week: a grown-up opened it (the chip or the Parent Area),
    /// or it opened by itself the first time the app became active today.
    @Published private(set) var isPaywallRequested = false
    /// Minik Plus: the reason of the latest store failure, for the window's message.
    @Published private(set) var storeProblem: MinikStoreProblem = .notAnswering
    /// Minik Plus: what the App Store itself answered at the latest failure (its error, or which product
    /// was missing from its answer). For the developer only: it goes to the device log (Console, category
    /// "store") and never on screen, where the window names the cause in words (app-qa 18 and 21: no product
    /// IDs or error codes in the player's UI). Empty when there is nothing more to say.
    @Published private(set) var storeProblemDetail = "" {
        didSet {
            if !storeProblemDetail.isEmpty {
                Self.storeLog.notice("\(self.storeProblemDetail, privacy: .public)")
            }
        }
    }
    private nonisolated static let storeLog = Logger(subsystem: "com.appsbybros.minik", category: "store")

    let configuration: MinikCommerceConfiguration
    private let store: (any CommerceStore)?
    private let repository: MinikCommerceEntitlementRepository
    private let accessRepository: MinikPlusAccessRepository
    private let freeWeekStartReader: (any MinikFreeWeekStartReading)?
    private let clock: @Sendable () -> Date
    /// The device's calendar and time zone, for the window that opens once a day.
    private let calendar: Calendar
    /// Minik Plus: how long the App Store may take to answer the product and purchase requests
    /// before the window stops waiting and offers Try again.
    private let storeRequestTimeout: Duration
    /// App Store screenshot and parity captures (StoreScreenshotScene) show the app, not the wall.
    private let isStoreScreenshotCapture: Bool
    /// True when the device has no internet connection now.
    private let isOffline: @Sendable () -> Bool
    /// False when in-app purchases are turned off on this device (Screen Time).
    private let canMakePayments: @Sendable () -> Bool
    private var accessRecord: MinikPlusAccessRecord
    private var updateTask: Task<Void, Never>?
    private var hasStarted = false
    /// Minik Plus: each verified App Store answer also goes to the sales agents' records (Sources/Agents). It
    /// returns at once and never changes what the app unlocks.
    private let agentSales: MinikAgentSalesRecorder?

    init(
        configuration: MinikCommerceConfiguration,
        store: (any CommerceStore)?,
        repository: MinikCommerceEntitlementRepository = MinikCommerceEntitlementRepository(),
        accessRepository: MinikPlusAccessRepository = MinikPlusAccessRepository(),
        freeWeekStartReader: (any MinikFreeWeekStartReading)? = nil,
        clock: @escaping @Sendable () -> Date = { Date() },
        calendar: Calendar = .autoupdatingCurrent,
        storeRequestTimeout: Duration = .seconds(12),
        isStoreScreenshotCapture: Bool = StoreScreenshotScene.name != nil,
        isOffline: @escaping @Sendable () -> Bool = { MinikNetworkStatus.shared.isOffline },
        canMakePayments: @escaping @Sendable () -> Bool = { AppStore.canMakePayments },
        agentSales: MinikAgentSalesRecorder? = nil
    ) {
        self.agentSales = agentSales
        self.configuration = configuration
        self.store = store
        self.repository = repository
        self.accessRepository = accessRepository
        self.freeWeekStartReader = freeWeekStartReader
        self.clock = clock
        self.calendar = calendar
        self.storeRequestTimeout = storeRequestTimeout
        self.isStoreScreenshotCapture = isStoreScreenshotCapture
        self.isOffline = isOffline
        self.canMakePayments = canMakePayments
        if configuration.paywall != nil {
            _ = MinikNetworkStatus.shared  // starts watching the network before the first store request
        }
        isRemoveAdsActive = repository.isRemoveAdsActive(for: configuration.product)
        status = store == nil ? .unconfigured : .loading
        var record = accessRepository.load(for: configuration.product)
        if configuration.paywall != nil, !record.ownsFullAccess,
           repository.isRemoveAdsActive(for: configuration.product) {
            // Remove Ads bought before 1.8.0, as this device remembered it: full access, even offline.
            record.ownsFullAccess = true
        }
        accessRecord = record
        plusAccess = Self.access(
            for: record,
            paywallIsConfigured: configuration.paywall != nil,
            isStoreScreenshotCapture: isStoreScreenshotCapture,
            now: clock()
        )
        plan = configuration.paywall == nil ? .none : record.plan
    }

    /// Minik Plus: the App Store has something to sell (the monthly plan or the one-time purchase).
    var hasProductToSell: Bool {
        monthlyProduct != nil || fullAccessProduct != nil
    }

    /// Minik Plus: the monthly plan is configured for this app (its button is shown).
    var sellsMonthlyPlan: Bool {
        configuration.paywall?.monthlyProductID != nil
    }

    var isBusy: Bool {
        status == .loading || status == .purchasing || status == .restoring
    }

    /// Minik Plus and Minik Plus English: no ads, a free week and the one-time full-access purchase.
    var isPaywallConfigured: Bool {
        configuration.paywall != nil
    }

    /// The welcome screen, the wall, or the buy screen a grown-up asked for, covers the app.
    var showsPaywall: Bool {
        isPaywallConfigured && (plusAccess.isLocked || isPaywallRequested)
    }

    /// Until when the child can play (the practice reminders plan no day after it; Android e0ed9ec,
    /// PlusAccess.isBlocked): nil while the app is locked, the free week's end during it, and
    /// `.distantFuture` with full access or where no paywall is configured.
    var playableUntil: Date? {
        guard isPaywallConfigured else { return .distantFuture }
        switch plusAccess {
        case .fullAccess:
            return .distantFuture
        case .trialNotStarted, .trialEnded:
            return nil
        case .trial(let daysLeft):
            if let start = accessRecord.freeWeekStartedAt {
                return start.addingTimeInterval(MinikPlusAccessPolicy.trialLength)
            }
            return clock().addingTimeInterval(TimeInterval(daysLeft) * MinikPlusAccessPolicy.day)
        }
    }

    /// Checks the free week against the clock now: at launch, on return to the app and before an
    /// activity opens. Returns true when the app is locked.
    @discardableResult
    func evaluateAccess() -> Bool {
        guard isPaywallConfigured else { return false }
        let now = clock()
        accessRecord.recordSeen(now)
        accessRepository.save(accessRecord, for: configuration.product)
        let access = Self.access(
            for: accessRecord,
            paywallIsConfigured: true,
            isStoreScreenshotCapture: isStoreScreenshotCapture,
            now: now
        )
        if plusAccess != access { plusAccess = access }
        if plan != accessRecord.plan { plan = accessRecord.plan }
        if access == .fullAccess, isPaywallRequested { isPaywallRequested = false }
        return access.isLocked
    }

    /// At launch and whenever the app becomes active again: checks the free week, and during it
    /// opens the window by itself the first time the app becomes active on a calendar day of the
    /// device (`MinikPlusDailyWindowPolicy`). Returns true when the app is locked.
    @discardableResult
    func evaluateAccessOnBecomingActive() -> Bool {
        let isLocked = evaluateAccess()
        guard isPaywallConfigured else { return isLocked }
        if MinikPlusDailyWindowPolicy.opensByItself(
            access: plusAccess,
            lastShownDay: accessRecord.windowShownDay,
            now: clock(),
            calendar: calendar
        ) {
            isPaywallRequested = true
        }
        if showsPaywall { recordWindowShownToday() }
        return isLocked
    }

    /// The window was up today (the welcome, the wall, or the daily window): it does not open by
    /// itself again until tomorrow.
    private func recordWindowShownToday() {
        let today = MinikPlusDailyWindowPolicy.dayKey(for: clock(), calendar: calendar)
        guard accessRecord.windowShownDay != today else { return }
        accessRecord.windowShownDay = today
        accessRepository.save(accessRecord, for: configuration.product)
    }

    /// Opens the buy screen during the free week (after the grown-up check).
    func requestPaywall() {
        guard isPaywallConfigured, plusAccess != .fullAccess else { return }
        isPaywallRequested = true
    }

    func dismissRequestedPaywall() {
        isPaywallRequested = false
    }

    private static func access(
        for record: MinikPlusAccessRecord,
        paywallIsConfigured: Bool,
        isStoreScreenshotCapture: Bool,
        now: Date
    ) -> MinikPlusAccess {
        guard paywallIsConfigured, !isStoreScreenshotCapture else { return .fullAccess }
        return record.access(now: now)
    }

    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        guard let store else {
            status = .unconfigured
            return
        }

        updateTask = Task { [weak self] in
            let updates = await store.transactionUpdates()
            for await update in updates {
                guard !Task.isCancelled else { return }
                if case .entitlements = update {
                    await self?.recordFreeWeekStartFromStore()
                }
                self?.apply(update)
            }
        }
        await loadProductsAndRefreshEntitlements()
    }

    func refreshEntitlements() async {
        guard let store else {
            status = .unconfigured
            return
        }
        do {
            let state = try await store.refreshEntitlements()
            await recordFreeWeekStartFromStore()
            apply(state)
            if status != .pending { status = .ready }
        } catch {
            fail(connectionProblem())
        }
    }

    func purchaseRemoveAds() async {
        guard let store, let productID = configuration.removeAdsProductID else {
            status = .unconfigured
            return
        }
        status = .purchasing
        do {
            switch try await store.purchase(productID: productID) {
            case .purchased(let state):
                apply(state)
                status = .ready
            case .pending:
                status = .pending
            case .userCancelled:
                status = .cancelled
            }
        } catch {
            status = .failed
        }
    }

    func restorePurchases() async {
        guard let store else {
            status = .unconfigured
            return
        }
        status = .restoring
        do {
            let state = try await store.restorePurchases()
            await recordFreeWeekStartFromStore()
            apply(state)
            status = .ready
        } catch {
            fail(connectionProblem())
        }
    }

    /// Minik Plus: asks the App Store again for the products and purchases, when the first
    /// request failed (offline) and the wall is still up.
    func reloadStore() async {
        guard store != nil, !isBusy else { return }
        await loadProductsAndRefreshEntitlements()
    }

    /// Minik Plus: buys full access (after the grown-up check).
    func purchaseFullAccess() async {
        await purchasePaywallProduct(configuration.paywall?.fullAccessProductID)
    }

    /// Minik Plus: subscribes to the monthly plan (after the grown-up check).
    func purchaseMonthlyPlan() async {
        await purchasePaywallProduct(configuration.paywall?.monthlyProductID)
    }

    /// Minik Plus: after "Redeem code" (an App Store offer code) the App Store's answer arrives as a transaction
    /// update; this asks once more so the plan shows at once, also when the update came before the sheet closed.
    func offerCodeRedemptionFinished() async {
        await refreshEntitlements()
    }

    /// Minik Plus: takes the free 7-day Trial product, which starts the free week (after the
    /// grown-up check). When the App Store cannot give it (unreachable, the product missing, the
    /// request failing or waiting for approval), the week starts on this device from now, so the
    /// child is never stuck on the welcome screen. Only the grown-up cancelling keeps it up.
    func startFreeWeek() async {
        guard let paywall = configuration.paywall else {
            status = .unconfigured
            return
        }
        guard let store else {
            startFreeWeekOnDevice()
            return
        }
        status = .purchasing
        if freeWeekProduct == nil {
            // The products did not load at launch: ask once more, briefly.
            do {
                let loaded = try await MinikStoreDeadline.value(within: storeRequestTimeout, {
                    try await store.loadProducts()
                })
                freeWeekProduct = loaded.first { $0.id == paywall.freeWeekProductID }
                if let fullAccess = loaded.first(where: { $0.id == paywall.fullAccessProductID }) {
                    fullAccessProduct = fullAccess
                }
                if let monthlyID = paywall.monthlyProductID,
                   let monthly = loaded.first(where: { $0.id == monthlyID }) {
                    monthlyProduct = monthly
                }
                if !hasProductToSell {
                    storeProblem = .productUnavailable
                    storeProblemDetail = Self.missingProductsDetail(paywall.sellableProductIDs, loaded: loaded)
                }
            } catch {
                storeProblem = connectionProblem()
                storeProblemDetail = Self.storeErrorDetail(error, timeout: storeRequestTimeout)
            }
        }
        guard freeWeekProduct != nil else {
            startFreeWeekOnDevice()
            return
        }
        do {
            switch try await store.purchase(productID: paywall.freeWeekProductID) {
            case .purchased(let state):
                await recordFreeWeekStartFromStore()
                apply(state)
                if plusAccess == .trialNotStarted {
                    // The App Store's answer did not include the free week after all.
                    startFreeWeekOnDevice()
                } else {
                    recordWindowShownToday()
                    status = .ready
                }
            case .pending:
                startFreeWeekOnDevice()
            case .userCancelled:
                status = .cancelled
            }
        } catch {
            startFreeWeekOnDevice()
        }
    }

    /// The free week counts from now on this device. A later App Store date can only move the
    /// start earlier (`MinikPlusAccessRecord.recordFreeWeekStart`), never give a new week.
    private func startFreeWeekOnDevice() {
        accessRecord.recordFreeWeekStart(clock())
        evaluateAccess()
        recordWindowShownToday()
        status = hasProductToSell ? .ready : .failed
    }

    private func purchasePaywallProduct(_ productID: CommerceProductID?) async {
        guard let store, let productID else {
            status = .unconfigured
            return
        }
        status = .purchasing
        do {
            switch try await store.purchase(productID: productID) {
            case .purchased(let state):
                await recordFreeWeekStartFromStore()
                apply(state, purchased: productID)
                status = .ready
            case .pending:
                status = .pending
            case .userCancelled:
                status = .cancelled
            }
        } catch {
            fail(purchaseProblem(error), detail: Self.storeErrorDetail(error, timeout: storeRequestTimeout))
        }
    }

    private func loadProductsAndRefreshEntitlements() async {
        guard let store else { return }
        status = .loading
        if let paywall = configuration.paywall {
            await loadPaywallProductsAndRefreshEntitlements(store: store, paywall: paywall)
            return
        }
        do {
            async let products = store.loadProducts()
            async let entitlements = store.refreshEntitlements()
            let (loadedProducts, state) = try await (products, entitlements)
            guard let productID = configuration.removeAdsProductID else {
                status = .unconfigured
                return
            }
            removeAdsProduct = loadedProducts.first { $0.id == productID }
            apply(state)
            status = removeAdsProduct == nil ? .failed : .ready
        } catch {
            status = .failed
        }
    }

    /// Minik Plus: the products and the purchases, each given `storeRequestTimeout` to answer.
    /// Without anything to sell (offline, or neither the monthly plan nor full access available in the
    /// App Store) the status is `.failed`: the window shows both choices without a price, unavailable,
    /// with Try again. It never waits forever. With only one of the two, the window offers that one.
    private func loadPaywallProductsAndRefreshEntitlements(
        store: any CommerceStore,
        paywall: MinikPaywallProducts
    ) async {
        let timeout = storeRequestTimeout
        async let products = MinikStoreDeadline.value(within: timeout) {
            try await store.loadProducts()
        }
        async let entitlements = MinikStoreDeadline.value(within: timeout) {
            try await store.refreshEntitlements()
        }
        var loadedProducts: [CommerceProduct]?
        var productsError: Error?
        do { loadedProducts = try await products } catch { productsError = error }
        var state: EntitlementState?
        var entitlementsError: Error?
        do { state = try await entitlements } catch { entitlementsError = error }
        if let loadedProducts {
            fullAccessProduct = loadedProducts.first { $0.id == paywall.fullAccessProductID }
            freeWeekProduct = loadedProducts.first { $0.id == paywall.freeWeekProductID }
            monthlyProduct = paywall.monthlyProductID.flatMap { id in loadedProducts.first { $0.id == id } }
        }
        if let state {
            await recordFreeWeekStartFromStore()
            apply(state)
        }
        if hasProductToSell && state != nil {
            status = .ready
        } else if let loadedProducts, !hasProductToSell {
            // The App Store answered, without the monthly plan or Unlock everything (e.g. not yet ready in App
            // Store Connect, or a product ID that differs from the one in App Store Connect).
            fail(.productUnavailable, detail: Self.missingProductsDetail(paywall.sellableProductIDs, loaded: loadedProducts))
        } else {
            let error = productsError ?? entitlementsError
            fail(connectionProblem(), detail: error.map { Self.storeErrorDetail($0, timeout: timeout) } ?? "")
        }
    }

    private func fail(_ problem: MinikStoreProblem, detail: String = "") {
        storeProblem = problem
        storeProblemDetail = detail
        status = .failed
    }

    /// The monthly plan after an App Store answer. Online, the answer decides: a plan that expired, was
    /// refunded or revoked is no longer in it. Offline, StoreKit answers from the device's copy, which has not
    /// seen a renewal made since; a plan the App Store confirmed earlier then stays until the device is back
    /// online (as when the App Store cannot be reached at all), so a child is not locked out on a trip on the
    /// day the plan renews.
    nonisolated static func isSubscribed(answer: Bool, remembered: Bool, isOffline: Bool) -> Bool {
        answer || (remembered && isOffline)
    }

    /// The App Store answered without `productID`: names it and what the answer held instead.
    nonisolated static func missingProductDetail(_ productID: CommerceProductID, loaded: [CommerceProduct]) -> String {
        missingProductsDetail([productID], loaded: loaded)
    }

    /// The App Store answered without any of `productIDs`: names them and what the answer held instead.
    nonisolated static func missingProductsDetail(_ productIDs: [CommerceProductID], loaded: [CommerceProduct]) -> String {
        let received = loaded.map(\.id.rawValue).sorted()
        let missing = productIDs.map { "\"\($0.rawValue)\"" }.joined(separator: ", ")
        return "App Store: no product \(missing) (received: "
            + (received.isEmpty ? "none" : received.joined(separator: ", ")) + ")"
    }

    /// The App Store's own error, with its domain and code, as the window shows it under the message.
    nonisolated static func storeErrorDetail(_ error: Error, timeout: Duration) -> String {
        if error is MinikStoreDeadline.Expired {
            return "App Store: no answer within \(timeout.components.seconds) s"
        }
        if let commerceError = error as? CommerceError {
            switch commerceError {
            case .productNotFound(let id):
                return "App Store: no product \"\(id.rawValue)\""
            default:
                return "App Store: \(commerceError)"
            }
        }
        let ns = error as NSError
        var text = "App Store: \(ns.localizedDescription) (\(ns.domain) \(ns.code))"
        if let underlying = ns.userInfo[NSUnderlyingErrorKey] as? NSError {
            text += " ← \(underlying.domain) \(underlying.code)"
        }
        if let storeKitError = error as? StoreKitError {
            text += " [\(String(describing: storeKitError).prefix(160))]"
        }
        return text
    }

    /// A request that got no answer: the device is offline, or the App Store itself is not answering.
    private func connectionProblem() -> MinikStoreProblem {
        isOffline() ? .offline : .notAnswering
    }

    private func purchaseProblem(_ error: Error) -> MinikStoreProblem {
        if let commerceError = error as? CommerceError, case .productNotFound = commerceError {
            return .productUnavailable
        }
        if !canMakePayments() { return .purchasesNotAllowed }
        return connectionProblem()
    }

    /// `purchased`: the product just bought in the app's purchase screen.
    private func apply(_ state: EntitlementState, purchased: CommerceProductID? = nil) {
        ownershipResolved = true
        isRemoveAdsActive = state.contains(.minikRemoveAds)
        repository.save(state, for: configuration.product)
        applyPlusAccess(state)
        agentSales?.entitlementsVerified(state, purchased: purchased)
    }

    /// Minik Plus: the App Store's answer decides ownership and the monthly plan; the free week's start only
    /// moves earlier. A request that failed never gets here, so the last answer holds offline.
    private func applyPlusAccess(_ state: EntitlementState) {
        guard isPaywallConfigured else { return }
        accessRecord.ownsFullAccess = state.contains(.minikPlusFullAccess)
        accessRecord.isSubscribed = Self.isSubscribed(
            answer: state.contains(.minikPlusMonthly),
            remembered: accessRecord.isSubscribed,
            isOffline: isOffline()
        )
        if state.contains(.minikPlusFreeWeek), accessRecord.freeWeekStartedAt == nil {
            // The App Store's date was not readable yet: the week counts from now, and a later
            // reading can only move it earlier.
            accessRecord.recordFreeWeekStart(clock())
        }
        evaluateAccess()
    }

    /// Minik Plus: the free week's start from the App Store's signed transactions.
    private func recordFreeWeekStartFromStore() async {
        guard let paywall = configuration.paywall, let freeWeekStartReader else { return }
        if let started = await freeWeekStartReader.freeWeekStart(for: paywall.freeWeekProductID) {
            accessRecord.recordFreeWeekStart(started)
        }
    }

    private func apply(_ update: CommerceTransactionUpdate) {
        switch update {
        case .entitlements(let state):
            apply(state)
            status = .ready
        case .failure(let failure):
            fail(connectionProblem(), detail: "App Store: a purchase update failed (\(failure.kind.rawValue))")
        }
    }

    deinit {
        updateTask?.cancel()
    }
}

/// Minik Plus: a store request that gives up after a deadline. StoreKit's product request can wait
/// a long time without answering; the request then goes on in the background, but its late answer
/// is ignored. (A task group would wait for a child that ignores cancellation, so the first of the
/// two tasks resumes the caller instead.)
enum MinikStoreDeadline {
    struct Expired: Error, Equatable {}

    static func value<T: Sendable>(
        within timeout: Duration,
        _ operation: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        let once = MinikResumeOnce()
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<T, Error>) in
            let work = Task {
                do {
                    let value = try await operation()
                    if once.claim() { continuation.resume(returning: value) }
                } catch {
                    if once.claim() { continuation.resume(throwing: error) }
                }
            }
            Task {
                try? await Task.sleep(for: timeout)
                if once.claim() {
                    work.cancel()
                    continuation.resume(throwing: Expired())
                }
            }
        }
    }
}

/// Lets exactly one of two racing tasks resume a continuation.
private final class MinikResumeOnce: @unchecked Sendable {
    private let lock = NSLock()
    private var isClaimed = false

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !isClaimed else { return false }
        isClaimed = true
        return true
    }
}
