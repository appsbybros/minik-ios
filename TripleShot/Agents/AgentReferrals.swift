import Foundation
import StoreKit
#if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

// Port of agents/AgentReferrals.kt (Android Basketball), with the App Store side of Minik Plus iOS
// (Sources/Agents/MinikAgentReferralsIntegration.swift).
//
// The sales agents' records of Basketball Shoot & Learn: the agent comes from a code a parent typed in the No ads
// window ("Have a referral code?", behind the grown-ups' step; iOS has no install referrer, Apple counts the agent's
// App Store campaign link instead); the App Store's verified transactions of the one-time purchase and the monthly
// plan add the sale (with Apple's original transaction id and the offer used, e.g. an agent's offer code).
// Everything goes to Firestore of easycallandanswer through the codes Firebase app (CodesFirebase), app id "12"; the
// game's own Firebase (minikswish) is never used for it.
//
// Nothing here can block or break the game: every call returns at once, every failure is logged and tried again later.
// Without easycallandanswer's plist in the app (TRIPLE_SHOT_CODES_FIREBASE_PLIST_PATH), everything is a no-op.
enum AgentReferrals {
    private static let TAG = "AgentReferrals"
    private static let PREFIX = "swish_agent_referrals"

    private final class Holder: @unchecked Sendable {
        let lock = NSLock()
        var engine: AgentReferralEngine?
    }

    private static let holder = Holder()

    /** Tests: a replacement engine (nil = the real one). */
    static var engineOverride: AgentReferralEngine? = nil

    /** The records can be written: easycallandanswer's options are in the app (Android: the codes app is set up). */
    static var enabled: Bool { return engineOverride != nil || CodesFirebase.hasServerOptions }

    /** The app's engine, made at the first use (nil while easycallandanswer's options are missing). */
    static var shared: AgentReferralEngine? {
        if let engine = engineOverride { return engine }
        holder.lock.lock()
        defer { holder.lock.unlock() }
        if holder.engine == nil { holder.engine = make() }
        return holder.engine
    }

    private static func make() -> AgentReferralEngine? {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard CodesFirebase.hasServerOptions else { return nil }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        return AgentReferralEngine(
            store: UserDefaultsAgentStore(defaults: .standard, prefix: PREFIX),
            backend: FirestoreAgentBackend(),
            appID: AgentReferralRules.appID,
            appVersion: version,
            log: { message in ALog.w(TAG, message) }
        )
        #else
        return nil
        #endif
    }

    /** At launch (TripleShotApp.onCreate): writes what is still waiting from an earlier launch. Returns at once. */
    static func start() {
        shared?.resume()
    }

    /** The agent shown in the No ads window, or nil. */
    static func agentId() -> String? {
        return enabled ? shared?.agent?.id : nil
    }

    /**
     * "Have a referral code?": checks [code] with `referrers` and saves it. [done] runs on the main thread, exactly
     * once. After a save the App Store is asked again, so a purchase made just before (up to a day) still counts.
     */
    static func saveTypedCode(_ code: String, _ done: @escaping (AgentReferralEngine.TypedResult, String?) -> Void) {
        guard let engine = shared else {
            DispatchQueue.main.async { done(.failed, nil) }
            return
        }
        engine.saveTypedCode(code) { result, id in
            DispatchQueue.main.async {
                done(result, id)
                if result == .saved { NoAdsAccess.refresh(includeCode: false) }
            }
        }
    }

    // MARK: The App Store's sales

    private static let recorder = AgentSalesRecorder()

    /**
     * The App Store answered what the account owns (NoAdsBilling.refreshEntitlements), or verified a purchase just made
     * in the No ads window ([purchased] = its product id). Returns at once.
     */
    static func entitlementsVerified(ownsOnce: Bool, subscribed: Bool, purchased: String? = nil) {
        recorder.entitlementsVerified(ownsOnce: ownsOnce, subscribed: subscribed, purchased: purchased)
    }
}

/// UserDefaults under one prefix (Android: the SharedPreferences file swish_agent_referrals).
final class UserDefaultsAgentStore: AgentStore, @unchecked Sendable {
    private let defaults: UserDefaults
    private let prefix: String

    init(defaults: UserDefaults, prefix: String) {
        self.defaults = defaults
        self.prefix = prefix
    }

    func string(forKey key: String) -> String? {
        return defaults.string(forKey: "\(prefix).\(key)")
    }

    func set(_ values: [String: String?]) {
        for (key, value) in values {
            if let value = value { defaults.set(value, forKey: "\(prefix).\(key)") } else { defaults.removeObject(forKey: "\(prefix).\(key)") }
        }
    }
}

/// One App Store purchase of the game, as the agent records need it.
struct AgentSale: Equatable, Sendable {
    let productID: String
    let type: AgentPurchaseType
    /// When it was first bought (a subscription keeps this date through every renewal).
    let originalPurchaseDate: Date
    /// The App Store's original transaction id: the owner can look the sale up with it.
    let originalTransactionID: String
    /// The offer used, e.g. the reference name of an agent's offer code, and its kind ("code", "introductory", ...).
    let offerID: String?
    let offerType: String?
}

protocol AgentSalesReading: Sendable {
    func sales(oneTimeProductIDs: Set<String>, monthlyProductID: String?) async -> [AgentSale]
}

/// The App Store's signed transactions of the one-time purchase and the monthly plan (refunded ones are left out).
struct StoreKitAgentSalesReader: AgentSalesReading {
    func sales(oneTimeProductIDs: Set<String>, monthlyProductID: String?) async -> [AgentSale] {
        var found: [String: AgentSale] = [:]
        for await result in StoreKit.Transaction.all {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            let type: AgentPurchaseType
            if oneTimeProductIDs.contains(transaction.productID) {
                type = .oneTime
            } else if transaction.productID == monthlyProductID {
                type = .monthly
            } else {
                continue
            }
            let offer = Self.offer(of: transaction)
            let sale = AgentSale(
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
    static func merge(_ earlier: AgentSale?, _ next: AgentSale) -> AgentSale {
        guard let earlier = earlier else { return next }
        let first = next.originalPurchaseDate < earlier.originalPurchaseDate ? next : earlier
        let offers = [earlier, next].filter { $0.offerID != nil || $0.offerType != nil }
        let offer = offers.first { $0.offerType == "code" } ?? offers.first
        return AgentSale(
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

/// Turns the App Store's verified answers into agent sales (NoAdsBilling calls it; it returns at once).
final class AgentSalesRecorder: @unchecked Sendable {
    private let engine: () -> AgentReferralEngine?
    private let reader: any AgentSalesReading
    private let oneTimeProductIDs: Set<String>
    private let monthlyProductID: String?

    init(
        engine: @escaping () -> AgentReferralEngine? = { AgentReferrals.shared },
        reader: any AgentSalesReading = StoreKitAgentSalesReader(),
        oneTimeProductIDs: Set<String> = [TripleShotStoreConfig.FULL_ACCESS_PRODUCT_ID],
        monthlyProductID: String? = TripleShotStoreConfig.SUBSCRIPTION_PRODUCT_ID
    ) {
        self.engine = engine
        self.reader = reader
        self.oneTimeProductIDs = oneTimeProductIDs
        self.monthlyProductID = monthlyProductID
    }

    func entitlementsVerified(ownsOnce: Bool, subscribed: Bool, purchased: String? = nil) {
        // Most families have no agent, and a recorded sale can only be replaced by a better one: then the App
        // Store's transactions are not read at all.
        guard ownsOnce || subscribed, let records = engine(), records.agent != nil else { return }
        let best: AgentPurchaseType = ownsOnce ? .oneTime : .monthly
        if let written = records.writtenPurchase, written.rank >= best.rank { return }
        let reader = self.reader, oneTime = oneTimeProductIDs, monthly = monthlyProductID
        Task.detached(priority: .utility) {
            let sales = await reader.sales(oneTimeProductIDs: oneTime, monthlyProductID: monthly)
            AgentSalesRecorder.record(sales, ownsOnce: ownsOnce, subscribed: subscribed, purchased: purchased, into: records)
        }
    }

    static func record(
        _ sales: [AgentSale], ownsOnce: Bool, subscribed: Bool, purchased: String?, into engine: AgentReferralEngine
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

#if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
/// easycallandanswer's Firestore through the codes Firebase app (the same `referrers`, `apps` and `install_referrals`
/// as Android, Minik Plus and Easy Call). While that app cannot start, lookups fail as "not offline" and writes as
/// refused, so the engine tries again on a later launch.
final class FirestoreAgentBackend: AgentBackend, @unchecked Sendable {
    private var database: Firestore? { return CodesFirebase.agentsFirestore() }

    func findReferrer(_ ids: [String], done: @escaping (AgentLookup) -> Void) {
        guard let database = database else { done(.failed(offline: false)); return }
        database.collection(AgentReferralRules.referrersCollection)
            .whereField("referrer_id", in: ids)
            .limit(to: 5)
            // Never the device's cache: offline it would answer "no such agent".
            .getDocuments(source: .server) { snapshot, error in
                guard let snapshot = snapshot else { done(.failed(offline: Self.isOffline(error))); return }
                let found = snapshot.documents.compactMap { $0.data()["referrer_id"] as? String }
                done(AgentReferralRules.referrerLookup(candidates: ids, foundIDs: found))
            }
    }

    func findApp(_ appID: String, done: @escaping (AgentLookup) -> Void) {
        guard let database = database else { done(.failed(offline: false)); return }
        database.collection(AgentReferralRules.appsCollection)
            .whereField("app_id", isEqualTo: appID)
            .limit(to: 2)
            .getDocuments(source: .server) { snapshot, error in
                guard let snapshot = snapshot else { done(.failed(offline: Self.isOffline(error))); return }
                let found = snapshot.documents.compactMap { $0.data()["app_id"] as? String }
                done(AgentReferralRules.appLookup(appID: appID, foundIDs: found))
            }
    }

    func writeInstall(_ installID: String, fields: [String: AgentFieldValue], done: @escaping (Bool) -> Void) {
        guard let database = database else { done(false); return }
        database.collection(AgentReferralRules.installsCollection).document(installID)
            .setData(Self.firestore(fields)) { error in done(error == nil) }
    }

    func updateInstall(_ installID: String, fields: [String: AgentFieldValue], done: @escaping (Bool) -> Void) {
        guard let database = database else { done(false); return }
        database.collection(AgentReferralRules.installsCollection).document(installID)
            .updateData(Self.firestore(fields)) { error in done(error == nil) }
    }

    func logInvalid(_ fields: [String: AgentFieldValue]) {
        guard let database = database else { return }
        _ = database.collection(AgentReferralRules.invalidCollection).addDocument(data: Self.firestore(fields))
    }

    static func firestore(_ fields: [String: AgentFieldValue]) -> [String: Any] {
        return fields.mapValues { value -> Any in
            switch value {
            case .string(let text): return text
            case .serverTime: return FieldValue.serverTimestamp()
            case .time(let date): return Timestamp(date: date)
            }
        }
    }

    /// Firestore's "unavailable" (14) and "deadline exceeded" (4), a URL error, or a device known to be offline.
    private static func isOffline(_ error: Error?) -> Bool {
        if NoAdsNetwork.isOffline { return true }
        guard let error = error else { return false }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain { return true }
        return nsError.domain == "FIRFirestoreErrorDomain" && (nsError.code == 14 || nsError.code == 4)
    }
}
#endif
