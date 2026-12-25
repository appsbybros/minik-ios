import AppStoreCommerceKit
import Foundation
import OSLog
import StoreKit

#if (MINIK_PLUS || MINIK_PLUS_ENGLISH) && canImport(FirebaseCore) && canImport(FirebaseFirestore)
import FirebaseCore
import FirebaseFirestore
#endif

/// The agent records of this app (Minik Plus and Minik Plus English only), created at the first use after Firebase
/// is configured (MinikAppDelegate). Nil in the other apps, without Firebase, and in builds without its SDK.
enum MinikAgentReferrals {
    private static let logger = Logger(subsystem: "com.appsbybros.minik", category: "agents")

    private final class Holder: @unchecked Sendable {
        let lock = NSLock()
        var engine: MinikAgentReferralEngine?
    }

    private static let holder = Holder()

    /// The app's engine. Made at the first use once Firebase is configured (asked again while it is not).
    static var shared: MinikAgentReferralEngine? {
        holder.lock.lock()
        defer { holder.lock.unlock() }
        if holder.engine == nil { holder.engine = make(for: .current) }
        return holder.engine
    }

    /// At launch (after Firebase is configured): writes what is still waiting from an earlier launch. Returns at once.
    static func start() {
        shared?.resume()
    }

    static func make(for product: ProductVariant, defaults: UserDefaults = .standard) -> MinikAgentReferralEngine? {
        guard let appID = MinikAgentReferralRules.appID(for: product) else { return nil }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let log: (String) -> Void = { message in logger.notice("\(message, privacy: .public)") }
        // QA captures (minikqa.plus.parent.agent*): an agents' list in memory, never Firebase.
        if let scene = MinikPlusQAScene.current, let answer = scene.agentAnswer {
            let suite = "minikqa.plus.agents.\(product.rawValue)"
            guard let qaDefaults = UserDefaults(suiteName: suite) else { return nil }
            qaDefaults.removePersistentDomain(forName: suite)
            return MinikAgentReferralEngine(
                store: MinikUserDefaultsAgentStore(defaults: qaDefaults, prefix: "agents"),
                backend: MinikQAAgentBackend(answer: answer), appID: appID, appVersion: version, log: log
            )
        }
        #if (MINIK_PLUS || MINIK_PLUS_ENGLISH) && canImport(FirebaseCore) && canImport(FirebaseFirestore)
        guard FirebaseApp.app() != nil else { return nil }
        return MinikAgentReferralEngine(
            store: MinikUserDefaultsAgentStore(defaults: defaults, prefix: "minik.agents.v1.\(product.rawValue)"),
            backend: MinikFirestoreAgentBackend(),
            appID: appID,
            appVersion: version,
            log: log
        )
        #else
        return nil
        #endif
    }
}

/// UserDefaults under one prefix.
final class MinikUserDefaultsAgentStore: MinikAgentStore, @unchecked Sendable {
    private let defaults: UserDefaults
    private let prefix: String

    init(defaults: UserDefaults, prefix: String) {
        self.defaults = defaults
        self.prefix = prefix
    }

    func string(forKey key: String) -> String? {
        defaults.string(forKey: "\(prefix).\(key)")
    }

    func set(_ values: [String: String?]) {
        for (key, value) in values {
            if let value { defaults.set(value, forKey: "\(prefix).\(key)") } else { defaults.removeObject(forKey: "\(prefix).\(key)") }
        }
    }
}

/// One App Store purchase of the app, as the agent records need it.
struct MinikAgentSale: Equatable, Sendable {
    let productID: String
    let type: MinikAgentPurchaseType
    /// When it was first bought (a subscription keeps this date through every renewal).
    let originalPurchaseDate: Date
    /// The App Store's original transaction id: the owner can look the sale up with it.
    let originalTransactionID: String
    /// The offer used, e.g. the reference name of an agent's offer code, and its kind ("code", "introductory", ...).
    let offerID: String?
    let offerType: String?
}

protocol MinikAgentSalesReading: Sendable {
    func sales(oneTimeProductIDs: Set<String>, monthlyProductID: String?) async -> [MinikAgentSale]
}

/// The App Store's signed transactions of the one-time purchase and the monthly plan (refunded ones are left out).
struct MinikStoreKitAgentSalesReader: MinikAgentSalesReading {
    func sales(oneTimeProductIDs: Set<String>, monthlyProductID: String?) async -> [MinikAgentSale] {
        var found: [String: MinikAgentSale] = [:]
        for await result in StoreKit.Transaction.all {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            let type: MinikAgentPurchaseType
            if oneTimeProductIDs.contains(transaction.productID) {
                type = .oneTime
            } else if transaction.productID == monthlyProductID {
                type = .monthly
            } else {
                continue
            }
            let offer = Self.offer(of: transaction)
            let sale = MinikAgentSale(
                productID: transaction.productID,
                type: type,
                originalPurchaseDate: transaction.originalPurchaseDate,
                originalTransactionID: String(transaction.originalID),
                offerID: offer.id,
                offerType: offer.type
            )
            found[transaction.productID] = Self.merge(found[transaction.productID], sale)
        }
        return found.values.sorted { $0.type.rank < $1.type.rank }
    }

    /// The earliest purchase of a product, keeping an offer code (an agent's) over any other offer.
    static func merge(_ earlier: MinikAgentSale?, _ next: MinikAgentSale) -> MinikAgentSale {
        guard let earlier else { return next }
        let first = next.originalPurchaseDate < earlier.originalPurchaseDate ? next : earlier
        let offers = [earlier, next].filter { $0.offerID != nil || $0.offerType != nil }
        let offer = offers.first { $0.offerType == "code" } ?? offers.first
        return MinikAgentSale(
            productID: first.productID, type: first.type, originalPurchaseDate: first.originalPurchaseDate,
            originalTransactionID: first.originalTransactionID, offerID: offer?.offerID, offerType: offer?.offerType
        )
    }

    private static func offer(of transaction: StoreKit.Transaction) -> (id: String?, type: String?) {
        if #available(iOS 17.2, *) {
            guard let offer = transaction.offer else { return (nil, nil) }
            return (offer.id, name(offer.type))
        }
        return (transaction.offerID, transaction.offerType.map(name))
    }

    private static func name(_ type: StoreKit.Transaction.OfferType) -> String {
        if type == .code { return "code" }
        if type == .introductory { return "introductory" }
        if type == .promotional { return "promotional" }
        if #available(iOS 18.0, *), type == .winBack { return "win_back" }
        return "other"
    }
}

/// Turns the App Store's verified answers into agent sales (MinikCommerceController calls it; it returns at once).
final class MinikAgentSalesRecorder: @unchecked Sendable {
    private let engine: () -> MinikAgentReferralEngine?
    private let reader: any MinikAgentSalesReading
    private let oneTimeProductIDs: Set<String>
    private let monthlyProductID: String?

    init(
        engine: @escaping () -> MinikAgentReferralEngine? = { MinikAgentReferrals.shared },
        reader: any MinikAgentSalesReading = MinikStoreKitAgentSalesReader(),
        paywall: MinikPaywallProducts
    ) {
        self.engine = engine
        self.reader = reader
        oneTimeProductIDs = Set([paywall.fullAccessProductID.rawValue, paywall.legacyRemoveAdsProductID?.rawValue].compactMap { $0 })
        monthlyProductID = paywall.monthlyProductID?.rawValue
    }

    /// The App Store answered with `state`; `purchased` is the product just bought in the app's purchase screen.
    func entitlementsVerified(_ state: EntitlementState, purchased: CommerceProductID? = nil) {
        let ownsOnce = state.contains(.minikPlusFullAccess)
        let subscribed = state.contains(.minikPlusMonthly)
        // Most families have no agent, and a recorded sale can only be replaced by a better one: then the App
        // Store's transactions are not read at all.
        guard ownsOnce || subscribed, let records = engine(), records.agent != nil else { return }
        let best: MinikAgentPurchaseType = ownsOnce ? .oneTime : .monthly
        if let written = records.writtenPurchase, written.rank >= best.rank { return }
        let reader = reader, oneTime = oneTimeProductIDs, monthly = monthlyProductID
        Task.detached(priority: .utility) {
            let sales = await reader.sales(oneTimeProductIDs: oneTime, monthlyProductID: monthly)
            MinikAgentSalesRecorder.record(
                sales, ownsOnce: ownsOnce, subscribed: subscribed, purchased: purchased?.rawValue, into: records
            )
        }
    }

    static func record(
        _ sales: [MinikAgentSale], ownsOnce: Bool, subscribed: Bool, purchased: String?, into engine: MinikAgentReferralEngine
    ) {
        for sale in sales where (sale.type == .oneTime ? ownsOnce : subscribed) {
            engine.onPurchase(
                sale.type,
                fromPurchaseFlow: sale.productID == purchased,
                storeTime: sale.originalPurchaseDate,
                orderID: sale.originalTransactionID,
                offerID: sale.offerID,
                offerType: sale.offerType
            )
        }
    }
}

#if (MINIK_PLUS || MINIK_PLUS_ENGLISH) && canImport(FirebaseCore) && canImport(FirebaseFirestore)
/// The shared Firebase project's Firestore (the same `referrers`, `apps` and `install_referrals` as Android and Easy Call).
final class MinikFirestoreAgentBackend: MinikAgentBackend, @unchecked Sendable {
    private var database: Firestore { Firestore.firestore() }

    func findReferrer(_ ids: [String], done: @escaping (MinikAgentLookup) -> Void) {
        database.collection(MinikAgentReferralRules.referrersCollection)
            .whereField("referrer_id", in: ids)
            .limit(to: 5)
            // Never the device's cache: offline it would answer "no such agent".
            .getDocuments(source: .server) { snapshot, error in
                guard let snapshot else { done(.failed(offline: Self.isOffline(error))); return }
                let found = snapshot.documents.compactMap { $0.data()["referrer_id"] as? String }
                done(MinikAgentReferralRules.referrerLookup(candidates: ids, foundIDs: found))
            }
    }

    func findApp(_ appID: String, done: @escaping (MinikAgentLookup) -> Void) {
        database.collection(MinikAgentReferralRules.appsCollection)
            .whereField("app_id", isEqualTo: appID)
            .limit(to: 2)
            .getDocuments(source: .server) { snapshot, error in
                guard let snapshot else { done(.failed(offline: Self.isOffline(error))); return }
                let found = snapshot.documents.compactMap { $0.data()["app_id"] as? String }
                done(MinikAgentReferralRules.appLookup(appID: appID, foundIDs: found))
            }
    }

    func writeInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void) {
        database.collection(MinikAgentReferralRules.installsCollection).document(installID)
            .setData(Self.firestore(fields)) { error in done(error == nil) }
    }

    func updateInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void) {
        database.collection(MinikAgentReferralRules.installsCollection).document(installID)
            .updateData(Self.firestore(fields)) { error in done(error == nil) }
    }

    func logInvalid(_ fields: [String: MinikAgentFieldValue]) {
        _ = database.collection(MinikAgentReferralRules.invalidCollection).addDocument(data: Self.firestore(fields))
    }

    static func firestore(_ fields: [String: MinikAgentFieldValue]) -> [String: Any] {
        fields.mapValues { value -> Any in
            switch value {
            case .string(let text): return text
            case .serverTime: return FieldValue.serverTimestamp()
            case .time(let date): return Timestamp(date: date)
            }
        }
    }

    /// Firestore's "unavailable" (14) and "deadline exceeded" (4), a URL error, or a device known to be offline.
    private static func isOffline(_ error: Error?) -> Bool {
        if MinikNetworkStatus.shared.isOffline { return true }
        guard let error else { return false }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain { return true }
        return nsError.domain == "FIRFirestoreErrorDomain" && (nsError.code == 14 || nsError.code == 4)
    }
}
#endif

/// The QA captures' agents (minikqa.plus.parent.agent*): one agent, both apps, every write accepted, in memory.
final class MinikQAAgentBackend: MinikAgentBackend, @unchecked Sendable {
    /// How the captures' server answers a code.
    enum Answer: Sendable {
        /// Only `sampleAgent` exists.
        case agents
        /// The device is offline.
        case offline
        /// No answer at all (the page keeps "Checking…").
        case silent
    }

    static let sampleAgent = "dana"
    private let answer: Answer

    init(answer: Answer) {
        self.answer = answer
    }

    func findReferrer(_ ids: [String], done: @escaping (MinikAgentLookup) -> Void) {
        switch answer {
        case .agents:
            done(MinikAgentReferralRules.referrerLookup(candidates: ids, foundIDs: ids.filter { $0 == Self.sampleAgent }))
        case .offline:
            done(.failed(offline: true))
        case .silent:
            break
        }
    }

    func findApp(_ appID: String, done: @escaping (MinikAgentLookup) -> Void) {
        done(.found(appID))
    }

    func writeInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void) {
        done(true)
    }

    func updateInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void) {
        done(true)
    }

    func logInvalid(_ fields: [String: MinikAgentFieldValue]) {}
}
