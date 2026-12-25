import AppStoreCommerceKit
import Foundation

/// QA captures of the Minik Plus window and the Parent Area's Purchases page with the monthly plan
/// (`-MinikScreenshotScene minikqa.plus.<scene>`, ios-run-check.yml). The app then talks to a store in memory with
/// sample prices instead of the App Store, and keeps its access record apart, so nothing real is bought or changed.
/// Normal launches never set the argument.
enum MinikPlusQAScene: String, CaseIterable {
    /// The welcome before the free week: Start free week and the two choices with their prices.
    case paywallStart = "paywall.start"
    /// The wall after the free week with both prices.
    case paywallPrices = "paywall.prices"
    /// The wall while the App Store is being asked (no prices yet, spinners).
    case paywallLoading = "paywall.loading"
    /// The App Store answered without either product: both choices unavailable, the message and Try again.
    case paywallUnavailable = "paywall.unavailable"
    /// Ask to Buy: the monthly plan waits for approval.
    case paywallPending = "paywall.pending"
    /// The Parent Area's Purchases page during the free week (the two choices).
    case parentTrial = "parent.trial"
    /// The Purchases page with the monthly plan active.
    case parentSubscribed = "parent.subscribed"
    /// The Purchases page after the one-time purchase.
    case parentOwned = "parent.owned"
    /// The Purchases page with both: the monthly plan can be cancelled.
    case parentBoth = "parent.both"
    /// The Purchases page after the one-time purchase with the referral code opened (docs/agents-referrals.md), empty.
    case parentAgent = "parent.agent"
    /// A code sent, the server not answering yet.
    case parentAgentChecking = "parent.agent.checking"
    /// A code that no agent has.
    case parentAgentNotFound = "parent.agent.notfound"
    /// A code sent without an internet connection.
    case parentAgentOffline = "parent.agent.offline"
    /// The sample agent's code saved.
    case parentAgentSaved = "parent.agent.saved"

    static let prefix = "minikqa.plus"

    static var current: MinikPlusQAScene? {
        StoreScreenshotScene.value(after: prefix).flatMap { MinikPlusQAScene(rawValue: $0) }
    }

    /// The hub opens the Parent Area, and the Parent Area its Purchases page.
    var opensParentPurchases: Bool {
        rawValue.hasPrefix("parent.")
    }

    /// The agent scenes' server (Sources/Agents/MinikAgentReferralsIntegration.swift); nil in the other scenes.
    var agentAnswer: MinikQAAgentBackend.Answer? {
        switch self {
        case .parentAgent, .parentAgentNotFound, .parentAgentSaved: return .agents
        case .parentAgentOffline: return .offline
        case .parentAgentChecking: return .silent
        default: return nil
        }
    }

    /// What the agent scenes type into the referral code field and send (nil: the field stays empty).
    var agentTypedCode: String? {
        switch self {
        case .parentAgentChecking, .parentAgentOffline, .parentAgentSaved: return "Dana"
        case .parentAgentNotFound: return "lena"
        default: return nil
        }
    }

    /// Sample prices, as the Israeli App Store shows them.
    static let monthlyPrice = "₪29.90"
    static let oncePrice = "₪199.00"

    /// The controller for this scene: a store in memory with the product IDs of the app's own Info.plist.
    @MainActor
    func makeController(configuration: MinikCommerceConfiguration, product: ProductVariant) -> MinikCommerceController? {
        guard let paywall = configuration.paywall,
              let defaults = UserDefaults(suiteName: "minikqa.plus.\(product.rawValue)") else { return nil }
        let now = Date()
        let calendar = Calendar.autoupdatingCurrent
        var record = MinikPlusAccessRecord()
        var entitlements: Set<EntitlementID> = []
        switch self {
        case .paywallStart:
            break
        case .paywallPrices, .paywallLoading, .paywallUnavailable, .paywallPending:
            record.freeWeekStartedAt = now.addingTimeInterval(-8 * MinikPlusAccessPolicy.day)
            entitlements = [.minikPlusFreeWeek]
        case .parentTrial:
            record.freeWeekStartedAt = now.addingTimeInterval(-2 * MinikPlusAccessPolicy.day)
            entitlements = [.minikPlusFreeWeek]
        case .parentSubscribed:
            record.isSubscribed = true
            entitlements = [.minikPlusFreeWeek, .minikPlusMonthly]
        case .parentOwned, .parentAgent, .parentAgentChecking, .parentAgentNotFound, .parentAgentOffline, .parentAgentSaved:
            // The agent scenes: the short page of a family that bought, so the open field fits on an iPhone.
            record.ownsFullAccess = true
            entitlements = [.minikPlusFullAccess]
        case .parentBoth:
            record.ownsFullAccess = true
            record.isSubscribed = true
            entitlements = [.minikPlusFreeWeek, .minikPlusFullAccess, .minikPlusMonthly]
        }
        // The window that opens by itself once a day during the free week would cover the Parent Area.
        record.windowShownDay = MinikPlusDailyWindowPolicy.dayKey(for: now, calendar: calendar)
        record.latestSeenAt = now
        let accessRepository = MinikPlusAccessRepository(userDefaults: defaults)
        accessRepository.save(record, for: product)

        var products: [CommerceProduct] = [
            CommerceProduct(id: paywall.fullAccessProductID, displayName: "Full access", displayPrice: Self.oncePrice, kind: .nonConsumable),
            CommerceProduct(id: paywall.freeWeekProductID, displayName: "7-day Trial", displayPrice: "Free", kind: .nonConsumable)
        ]
        if let monthly = paywall.monthlyProductID {
            products.insert(
                CommerceProduct(id: monthly, displayName: "Monthly plan", displayPrice: Self.monthlyPrice, kind: .autoRenewableSubscription),
                at: 0
            )
        }
        var outcomes: [CommerceProductID: PurchaseOutcome] = [:]
        if self == .paywallPending, let monthly = paywall.monthlyProductID {
            outcomes[monthly] = .pending
        }
        let store = MinikPlusQAStore(
            products: self == .paywallUnavailable ? [] : products,
            entitlements: EntitlementState(activeEntitlementIDs: entitlements),
            outcomes: outcomes,
            answersProducts: self != .paywallLoading
        )
        let controller = MinikCommerceController(
            configuration: configuration,
            store: store,
            repository: MinikCommerceEntitlementRepository(userDefaults: defaults),
            accessRepository: accessRepository,
            freeWeekStartReader: nil,
            calendar: calendar,
            storeRequestTimeout: .seconds(self == .paywallLoading ? 3600 : 12),
            isStoreScreenshotCapture: false,
            isOffline: { false },
            canMakePayments: { true }
        )
        if self == .paywallPending {
            // The parent tapped the monthly plan once the window had its prices.
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                await controller.purchaseMonthlyPlan()
            }
        }
        return controller
    }
}

/// The QA scenes' store: sample products, fixed purchases, and a product request that can stay unanswered.
private actor MinikPlusQAStore: CommerceStore {
    private let products: [CommerceProduct]
    private let entitlements: EntitlementState
    private let outcomes: [CommerceProductID: PurchaseOutcome]
    private let answersProducts: Bool

    init(
        products: [CommerceProduct],
        entitlements: EntitlementState,
        outcomes: [CommerceProductID: PurchaseOutcome],
        answersProducts: Bool
    ) {
        self.products = products
        self.entitlements = entitlements
        self.outcomes = outcomes
        self.answersProducts = answersProducts
    }

    func loadProducts() async throws -> [CommerceProduct] {
        if !answersProducts {
            try await Task.sleep(for: .seconds(3600))
        }
        return products
    }

    func purchase(productID: CommerceProductID) async throws -> PurchaseOutcome {
        guard let outcome = outcomes[productID] else { return .userCancelled }
        return outcome
    }

    func refreshEntitlements() async throws -> EntitlementState {
        entitlements
    }

    func restorePurchases() async throws -> EntitlementState {
        entitlements
    }

    func transactionUpdates() async -> AsyncStream<CommerceTransactionUpdate> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }
}
