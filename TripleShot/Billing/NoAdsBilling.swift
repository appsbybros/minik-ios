import Foundation
import StoreKit
import UIKit

// Port of billing/NoAdsBilling.kt and billing/PlayEntitlements.kt (Android cc31da2) on StoreKit 2.
//
// Google Play Billing becomes the App Store:
// - prices: Product.products(for:) and Product.displayPrice (the monthly plan's own price; Android picks the base
//   plan "monthly" of the subscription, which has no counterpart here);
// - purchase: Product.purchase(); a verified transaction removes the ads and is finished (Android acknowledges);
//   .pending (Ask to Buy, a payment to approve) and .userCancelled as Android's PENDING and USER_CANCELED;
// - what the account owns: Transaction.currentEntitlements (StoreQueryPolicy), at launch, on Restore purchase
//   (after AppStore.sync(), Apple's restore) and when the game comes back while a plan runs;
// - Transaction.updates (renewals, refunds, Ask to Buy approvals, purchases on another device): listened to from
//   launch, as Apple asks;
// - Manage subscription: Apple's own sheet (AppStore.showManageSubscriptions), else Apple's subscriptions page.
// Every StoreKit answer arrives on the main actor, where the window and NoAdsAccess live.

/** The products that remove the ads (Android OwnedProduct). */
enum NoAdsProduct: CaseIterable {
    case MONTHLY
    case FULL_ACCESS

    var productId: String {
        switch self {
        case .MONTHLY: return TripleShotStoreConfig.SUBSCRIPTION_PRODUCT_ID
        case .FULL_ACCESS: return TripleShotStoreConfig.FULL_ACCESS_PRODUCT_ID
        }
    }

    /** The signed entitlement's preferences file, as on Android. */
    var prefsName: String {
        switch self {
        case .MONTHLY: return "swish_subscription_entitlement"
        case .FULL_ACCESS: return "swish_full_access_entitlement"
        }
    }

    var kind: ProductKind {
        switch self {
        case .MONTHLY: return .SUBSCRIPTION
        case .FULL_ACCESS: return .ONE_TIME
        }
    }

    func store() -> StoreEntitlementStore {
        let prefs = PrefsEntitlementPrefs(prefsName)
        switch self {
        case .MONTHLY: return SubscriptionEntitlementStore(prefs: prefs, signer: KeychainEntitlementSigner.shared)
        case .FULL_ACCESS: return FullAccessEntitlementStore(prefs: prefs, signer: KeychainEntitlementSigner.shared)
        }
    }

    static func of(productId: String) -> NoAdsProduct? {
        return allCases.first { $0.productId == productId }
    }

    static func soldKinds() -> [String: ProductKind] {
        var kinds: [String: ProductKind] = [:]
        for product in allCases { kinds[product.productId] = product.kind }
        return kinds
    }
}

/** Why the store can't sell right now (Android NoAdsBilling.StoreProblem, from StoreKit's errors here). */
enum StoreProblem: Equatable {
    /** Purchases are turned off on this device (Screen Time, a managed device): Android's "no Google account". */
    case NO_ACCOUNT
    /** No connection to the App Store. */
    case NO_CONNECTION
    /** The App Store answered but doesn't offer the product (not in this storefront, not set up yet). */
    case NOT_OFFERED
    /** Any other answer, or no answer. */
    case NO_ANSWER

    static func of(_ error: Error) -> StoreProblem {
        if let store = error as? StoreKitError {
            switch store {
            case .networkError: return .NO_CONNECTION
            // Not sold in this storefront, or this build may not sell (not an App Store or TestFlight install).
            case .notAvailableInStorefront, .notEntitled: return .NOT_OFFERED
            default: return .NO_ANSWER
            }
        }
        if let purchase = error as? Product.PurchaseError {
            switch purchase {
            case .purchaseNotAllowed: return .NO_ACCOUNT
            case .productUnavailable: return .NOT_OFFERED
            default: return .NO_ANSWER
            }
        }
        if (error as NSError).domain == NSURLErrorDomain { return .NO_CONNECTION }
        return .NO_ANSWER
    }

    /** The window's text for the problem. */
    var messageRes: AStringRes {
        switch self {
        case .NO_ACCOUNT: return R.string.no_ads_store_no_account
        case .NO_CONNECTION: return R.string.no_ads_store_unavailable
        case .NOT_OFFERED: return R.string.no_ads_store_not_offered
        case .NO_ANSWER: return R.string.no_ads_store_no_answer
        }
    }
}

/** The window's side of the store (Android NoAdsBilling.Listener). Called on the main thread. */
protocol NoAdsBillingListener: AnyObject {
    /** The store's prices; nil for a product it does not offer. [complete]: every question was answered. */
    func onPricesLoaded(monthlyPrice: String?, oncePrice: String?, complete: Bool)
    /** The store can't sell right now (the reason). */
    func onStoreUnavailable(_ problem: StoreProblem)
    /** A purchase removed the ads. */
    func onPurchased()
    /** The payment waits for approval (Ask to Buy). */
    func onPending()
    /** The player closed the purchase sheet. */
    func onCanceled()
}

final class NoAdsBilling {
    private static let TAG = "NoAdsBilling"

    private weak var listener: NoAdsBillingListener?
    private var products: [NoAdsProduct: Product] = [:]
    private var connecting = false
    private var ended = false

    /** The last reason the store was unavailable (shown again when a choice is tapped without a price). */
    private(set) var lastProblem: StoreProblem = .NO_ANSWER

    init(listener: NoAdsBillingListener) {
        self.listener = listener
    }

    private func unavailable(_ problem: StoreProblem) {
        lastProblem = problem
        if !ended { listener?.onStoreUnavailable(problem) }
    }

    /** Asks the App Store for the two products and their prices. */
    func connect() {
        if connecting || ended { return }
        connecting = true
        let ids = NoAdsProduct.allCases.map { $0.productId }
        Task { @MainActor [weak self] in
            do {
                let found = try await Product.products(for: ids)
                guard let self = self else { return }
                self.connecting = false
                self.onProductsLoaded(found)
            } catch {
                ALog.w(NoAdsBilling.TAG, "The App Store's products could not be loaded: \(error)")
                guard let self = self else { return }
                self.connecting = false
                self.unavailable(StoreProblem.of(error))
            }
        }
    }

    private func onProductsLoaded(_ found: [Product]) {
        if ended { return }
        products.removeAll()
        for product in found {
            guard let owned = NoAdsProduct.of(productId: product.id) else { continue }
            let rightKind = owned.kind == .SUBSCRIPTION ? product.type == .autoRenewable : product.type == .nonConsumable
            if rightKind { products[owned] = product } else { ALog.w(NoAdsBilling.TAG, "\(product.id) is not a \(owned.kind) product") }
        }
        let monthlyPrice = products[.MONTHLY]?.displayPrice
        let oncePrice = products[.FULL_ACCESS]?.displayPrice
        if monthlyPrice != nil || oncePrice != nil {
            listener?.onPricesLoaded(monthlyPrice: monthlyPrice, oncePrice: oncePrice, complete: true)
        } else {
            unavailable(.NOT_OFFERED)
        }
    }

    /** Opens the App Store's purchase sheet for [product], or reports the store as unavailable (and asks again). */
    func launchPurchase(_ product: NoAdsProduct) {
        guard let loaded = products[product] else {
            unavailable(lastProblem)
            connect()
            return
        }
        if !AppStore.canMakePayments {
            unavailable(.NO_ACCOUNT)
            return
        }
        Task { @MainActor [weak self] in
            do {
                let result = try await loaded.purchase()
                switch result {
                case .success(let verification):
                    switch verification {
                    case .verified(let transaction):
                        // The App Store verified it: no ads now (also when the window was closed meanwhile).
                        if let bought = NoAdsProduct.of(productId: transaction.productID) {
                            NoAdsAccess.markPurchased(bought)
                        }
                        // The sales agent's sale, if an agent brought this install (bought here, just now).
                        AgentReferrals.entitlementsVerified(
                            ownsOnce: transaction.productID == TripleShotStoreConfig.FULL_ACCESS_PRODUCT_ID,
                            subscribed: transaction.productID == TripleShotStoreConfig.SUBSCRIPTION_PRODUCT_ID,
                            purchased: transaction.productID
                        )
                        await transaction.finish()
                        self?.notify { $0.onPurchased() }
                    case .unverified(_, let error):
                        ALog.w(NoAdsBilling.TAG, "An unverified transaction: \(error)")
                        self?.unavailable(.NO_ANSWER)
                    }
                case .pending:
                    self?.notify { $0.onPending() }
                case .userCancelled:
                    self?.notify { $0.onCanceled() }
                @unknown default:
                    self?.unavailable(.NO_ANSWER)
                }
            } catch {
                ALog.w(NoAdsBilling.TAG, "Purchase failed: \(error)")
                self?.unavailable(StoreProblem.of(error))
            }
        }
    }

    private func notify(_ call: (NoAdsBillingListener) -> Void) {
        if ended { return }
        if let listener = listener { call(listener) }
    }

    func end() {
        ended = true
    }

    // MARK: What the account owns (Android PlayEntitlements)

    /** The reason the last Restore purchase could not reach the App Store; nil when it did, or the player cancelled. */
    private(set) static var lastSyncProblem: StoreProblem? = nil

    /**
     * Asks StoreKit what the account owns and persists each answer (StoreQueryPolicy). With [syncWithAppStore]
     * (Restore purchase) the App Store is asked first (AppStore.sync, which may ask for the Apple Account's password).
     * [done] runs on the main thread with whether the store answered.
     */
    static func refreshEntitlements(syncWithAppStore: Bool, _ done: @escaping (_ answered: Bool) -> Void) {
        Task { @MainActor in
            var answered = true
            if syncWithAppStore {
                NoAdsBilling.lastSyncProblem = nil
                do {
                    try await AppStore.sync()
                } catch {
                    answered = false
                    if let store = error as? StoreKitError, case .userCancelled = store {
                        NoAdsBilling.lastSyncProblem = nil
                    } else {
                        ALog.w(NoAdsBilling.TAG, "AppStore.sync failed: \(error)")
                        NoAdsBilling.lastSyncProblem = StoreProblem.of(error)
                    }
                }
            }
            var entitled = Set<String>()
            for await result in Transaction.currentEntitlements {
                if case .verified(let transaction) = result, transaction.revocationDate == nil {
                    entitled.insert(transaction.productID)
                }
            }
            let answers = StoreQueryPolicy.answers(products: NoAdsProduct.soldKinds(), entitled: entitled, offline: NoAdsNetwork.isOffline)
            for product in NoAdsProduct.allCases {
                product.store().apply(answers[product.productId] ?? .Unknown)
            }
            // What the account owns, for the sales agent's records (a sale made before the code was typed, up to a day).
            AgentReferrals.entitlementsVerified(
                ownsOnce: entitled.contains(TripleShotStoreConfig.FULL_ACCESS_PRODUCT_ID),
                subscribed: entitled.contains(TripleShotStoreConfig.SUBSCRIPTION_PRODUCT_ID)
            )
            done(answered)
        }
    }

    private static var updates: Task<Void, Never>? = nil

    /** Transaction.updates from launch: renewals, refunds, approvals and purchases made elsewhere. */
    static func listenForTransactions() {
        if updates != nil { return }
        updates = Task { @MainActor in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result, NoAdsProduct.of(productId: transaction.productID) != nil else { continue }
                await transaction.finish()
                NoAdsAccess.refresh(includeCode: false)
            }
        }
    }

    /**
     * Apple's offer-code sheet ("I have a code" on iOS, App Review 3.1.1). After it closes the entitlements are read
     * again, so a redeemed code removes the ads at once; [done] runs on the main thread either way.
     */
    static func presentOfferCodeRedeemSheet(_ activity: AActivity, done: @escaping () -> Void) {
        let scene = activity.viewIfLoaded?.window?.windowScene
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        guard let windowScene = scene else { done(); return }
        Task { @MainActor in
            do {
                try await AppStore.presentOfferCodeRedeemSheet(in: windowScene)
            } catch {
                ALog.w(NoAdsBilling.TAG, "The offer-code sheet could not open: \(error)")
            }
            NoAdsBilling.refreshEntitlements(syncWithAppStore: false) { _ in
                NoAdsAccess.refresh(includeCode: false)
                done()
            }
        }
    }

    /** Apple's subscriptions sheet; [failed] when it cannot open (then Apple's subscriptions page is tried first). */
    static func showManageSubscriptions(_ activity: AActivity, failed: @escaping () -> Void) {
        let scene = activity.viewIfLoaded?.window?.windowScene
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        guard let windowScene = scene else { openSubscriptionsPage(activity, failed); return }
        Task { @MainActor in
            do {
                try await AppStore.showManageSubscriptions(in: windowScene)
            } catch {
                ALog.w(NoAdsBilling.TAG, "The subscriptions sheet could not open: \(error)")
                NoAdsBilling.openSubscriptionsPage(activity, failed)
            }
        }
    }

    private static func openSubscriptionsPage(_ activity: AActivity, _ failed: () -> Void) {
        do {
            try activity.startActivity(AIntent(AIntent.ACTION_VIEW, AUri.parse(TripleShotStoreConfig.MANAGE_SUBSCRIPTIONS_URL)))
        } catch {
            failed()
        }
    }
}
