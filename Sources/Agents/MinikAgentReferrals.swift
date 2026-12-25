import Foundation

// Sales agents (owner, 24 December 2026; Android agents/AgentReferralEngine.kt, docs/agents-referrals.md): someone else
// sells Minik Plus, and the owner sees which installs came through each agent and whether the family bought the app
// once or took the monthly plan. The records live in the shared Firebase project's `install_referrals` collection with
// the same fields and meanings as on Android. iOS has no install referrer: the agent comes from a code a parent types
// in the Parent Area (Purchases). The official App Store numbers per agent come from App Store campaign links and
// offer codes (docs/agents-referrals.md, Scripts/appstore-campaign-downloads.py).
//
// This file is pure logic (no StoreKit, no Firebase), so every rule is unit-tested (AgentReferralTests.swift).

/// What a sale is recorded as. A higher `rank` replaces a lower one; the same or a lower one changes nothing.
enum MinikAgentPurchaseType: String, CaseIterable, Sendable {
    /// An access code unlocked the app (Android only so far: iOS has no Minik access codes).
    case code
    /// The monthly plan (a renewal or a cancelled plan is never recorded again).
    case monthly
    /// The one-time purchase (or the earlier Remove Ads, which unlocks Minik Plus too).
    case oneTime = "one_time"

    var rank: Int {
        switch self {
        case .code: return 1
        case .monthly: return 2
        case .oneTime: return 3
        }
    }

    /// The install_referrals status the live Firestore rules allow: "paid" or "coupon".
    var status: String { self == .code ? "coupon" : "paid" }
}

/// A value of an agent record: text, the server's time, or a time the app knows.
enum MinikAgentFieldValue: Equatable, Sendable {
    case string(String)
    case serverTime
    case time(Date)
}

/// The answer of a `referrers` or `apps` lookup.
enum MinikAgentLookup: Equatable, Sendable {
    /// Exactly one document: its id as stored (a typed code may differ in case).
    case found(String)
    case notFound
    /// More than one document has this id: the owner must remove the extra one.
    case ambiguous
    /// The server could not be asked; `offline` when the device has no connection.
    case failed(offline: Bool)
}

enum MinikAgentReferralRules {
    /// install_source: the app was installed from the agent's Google Play link (Android, Easy Call's value).
    static let sourceLink = "deep_link"
    /// install_source: a parent typed the agent's code in the Parent Area.
    static let sourceCode = "agent_code"
    static let statusPending = "pending"
    static let platform = "ios"

    static let referrersCollection = "referrers"
    static let appsCollection = "apps"
    static let installsCollection = "install_referrals"
    static let invalidCollection = "invalid_referrals"

    /// A purchase made up to a day before the agent was recorded still counts (the parent bought first and typed
    /// the agent's code a little later, or the clock is off). Older purchases (restored) are not the agent's sale.
    static let creditSlack: TimeInterval = 24 * 60 * 60

    /// The field order of each record, as Android writes it (for the parity tests).
    static let installFieldOrder = [
        "referrer_id", "app_id", "referred_user_id", "install_date", "install_source", "status", "platform", "app_version"
    ]
    static let purchaseFieldOrder = [
        "status", "purchase_type", "payment_timestamp", "purchase_time", "order_id", "offer_id", "offer_type"
    ]
    static let invalidFieldOrder = ["referrer_id", "app_id", "referred_user_id", "referral_date", "reason", "platform"]

    /// Agent ids: letters, digits, dot, dash and underscore, 1-64 characters (anything else is not an agent code).
    static func isValidID(_ id: String) -> Bool {
        guard (1...64).contains(id.count) else { return false }
        return id.unicodeScalars.allSatisfy { scalar in
            scalar.isASCII && (CharacterSet.alphanumerics.contains(scalar) || "._-".unicodeScalars.contains(scalar))
        }
    }

    /// The ids to look up for a code a parent typed: as typed (trimmed) and in lower case. Empty: not an agent code.
    static func typedCodeCandidates(_ typed: String) -> [String] {
        let code = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValidID(code) else { return [] }
        let lower = code.lowercased()
        return lower == code ? [code] : [code, lower]
    }

    /// The `referrers` documents found (their referrer_id values): the exact match wins, else exactly one match.
    static func referrerLookup(candidates: [String], foundIDs: [String]) -> MinikAgentLookup {
        let exact = foundIDs.filter { $0 == candidates.first }
        if exact.count == 1 { return .found(exact[0]) }
        if exact.count > 1 { return .ambiguous }
        let matching = foundIDs.filter { candidates.contains($0) }
        switch matching.count {
        case 0: return .notFound
        case 1: return .found(matching[0])
        default: return .ambiguous
        }
    }

    /// The `apps` documents found for one app id.
    static func appLookup(appID: String, foundIDs: [String]) -> MinikAgentLookup {
        switch foundIDs.filter({ $0 == appID }).count {
        case 0: return .notFound
        case 1: return .found(appID)
        default: return .ambiguous
        }
    }

    /// A verified purchase is the agent's sale when it was bought in the app's purchase screen after the agent was
    /// recorded, or the App Store's purchase date is at most `creditSlack` before the agent was recorded.
    static func credits(fromPurchaseFlow: Bool, storeTime: Date?, agentSince: Date) -> Bool {
        guard !fromPurchaseFlow, let storeTime else { return true }
        return storeTime >= agentSince.addingTimeInterval(-creditSlack)
    }

    /// The install_referrals document an agent's install starts with (status pending).
    static func installFields(
        agentID: String, appID: String, installID: String, source: String, platform: String, appVersion: String
    ) -> [String: MinikAgentFieldValue] {
        [
            "referrer_id": .string(agentID),
            "app_id": .string(appID),
            "referred_user_id": .string(installID),
            "install_date": .serverTime,
            "install_source": .string(source),
            "status": .string(statusPending),
            "platform": .string(platform),
            "app_version": .string(appVersion),
        ]
    }

    /// The fields a sale adds (the live rules keep referrer_id, app_id, referred_user_id and install_source).
    static func purchaseFields(
        type: MinikAgentPurchaseType, storeTime: Date?, orderID: String?, offerID: String?, offerType: String?
    ) -> [String: MinikAgentFieldValue] {
        var fields: [String: MinikAgentFieldValue] = [
            "status": .string(type.status),
            "purchase_type": .string(type.rawValue),
            "payment_timestamp": .serverTime,
        ]
        if let storeTime { fields["purchase_time"] = .time(storeTime) }
        if let orderID = nonBlank(orderID) { fields["order_id"] = .string(orderID) }
        if let offerID = nonBlank(offerID) { fields["offer_id"] = .string(offerID) }
        if let offerType = nonBlank(offerType) { fields["offer_type"] = .string(offerType) }
        return fields
    }

    /// An `invalid_referrals` entry (Easy Call's fields, plus the platform).
    static func invalidFields(
        agentID: String, appID: String, installID: String, reason: String, platform: String
    ) -> [String: MinikAgentFieldValue] {
        [
            "referrer_id": .string(agentID),
            "app_id": .string(appID),
            "referred_user_id": .string(installID),
            "referral_date": .serverTime,
            "reason": .string(reason),
            "platform": .string(platform),
        ]
    }

    /// The Firebase app id of each app, the same as Android's (ACCESS_CODE_APP_ID): `apps` must have it.
    static func appID(for product: ProductVariant) -> String? {
        switch product {
        case .minikPlus: return "10"
        case .minikPlusEnglish: return "11"
        default: return nil
        }
    }

    private static func nonBlank(_ text: String?) -> String? {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }
}

/// The few values the agent records keep on the device (UserDefaults in the app, a dictionary in tests).
protocol MinikAgentStore: AnyObject {
    func string(forKey key: String) -> String?
    /// Saves all values at once; nil removes the key.
    func set(_ values: [String: String?])
}

/// Firestore, reduced to what the agent records need. Every call answers once, on any thread, or never (an offline
/// write waits inside Firestore until the device is online).
protocol MinikAgentBackend: AnyObject {
    func findReferrer(_ ids: [String], done: @escaping (MinikAgentLookup) -> Void)
    func findApp(_ appID: String, done: @escaping (MinikAgentLookup) -> Void)
    func writeInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void)
    func updateInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void)
    func logInvalid(_ fields: [String: MinikAgentFieldValue])
}

/// The agent records of one install (Android AgentReferralEngine, line for line). Nothing here waits for the network:
/// every Firestore answer arrives later, a failure leaves the state as it was (tried again at the next `resume`), and
/// the app and its purchases never depend on it.
final class MinikAgentReferralEngine: @unchecked Sendable {
    struct Agent: Equatable {
        let id: String
        let source: String
        let since: Date
        /// The install_referrals document id: a random id, not a person.
        let installID: String
    }

    enum TypedResult: Equatable, Sendable {
        case saved, already, notFound, noConnection, failed
    }

    static let maxTries = 20

    private let store: any MinikAgentStore
    private let backend: any MinikAgentBackend
    private let appID: String
    private let platform: String
    private let appVersion: String
    private let clock: () -> Date
    private let newInstallID: () -> String
    private let log: (String) -> Void
    private let maxTries: Int
    private let lock = NSRecursiveLock()
    private var documentInFlight = false
    private var purchaseInFlight = false

    init(
        store: any MinikAgentStore,
        backend: any MinikAgentBackend,
        appID: String,
        platform: String = MinikAgentReferralRules.platform,
        appVersion: String,
        clock: @escaping () -> Date = { Date() },
        newInstallID: @escaping () -> String = { UUID().uuidString.lowercased() },
        log: @escaping (String) -> Void = { _ in },
        maxTries: Int = MinikAgentReferralEngine.maxTries
    ) {
        self.store = store
        self.backend = backend
        self.appID = appID
        self.platform = platform
        self.appVersion = appVersion
        self.clock = clock
        self.newInstallID = newInstallID
        self.log = log
        self.maxTries = maxTries
    }

    /// The recorded agent, or nil.
    var agent: Agent? { locked { readAgent() } }

    /// True once the install's document is on the server.
    var isWritten: Bool { locked { store.string(forKey: Keys.documentWritten) == "true" } }

    /// The sale written to the document, if any.
    var writtenPurchase: MinikAgentPurchaseType? {
        locked { store.string(forKey: Keys.writtenType).flatMap(MinikAgentPurchaseType.init(rawValue:)) }
    }

    /// A parent typed an agent's code: saved only when `referrers` has it. `done` is called exactly once.
    func saveTypedCode(_ typed: String, done: @escaping (TypedResult, String?) -> Void) {
        var answered = false
        let reply: (TypedResult, String?) -> Void = { [lock] result, id in
            lock.lock()
            let first = !answered
            answered = true
            lock.unlock()
            if first { done(result, id) }
        }
        if let agent { reply(.already, agent.id); return }
        let candidates = MinikAgentReferralRules.typedCodeCandidates(typed)
        guard !candidates.isEmpty else { reply(.notFound, nil); return }
        backend.findReferrer(candidates) { [weak self] lookup in
            guard let self else { reply(.failed, nil); return }
            switch lookup {
            case .found(let id):
                let saved: Bool = self.locked {
                    guard self.readAgent() == nil else { return false }
                    self.setAgent(id: id, source: MinikAgentReferralRules.sourceCode, referrerConfirmed: true)
                    return true
                }
                reply(saved ? .saved : .already, id)
                if saved { self.resume() }
            case .notFound:
                reply(.notFound, nil)
            case .ambiguous:
                reply(.failed, nil)
            case .failed(let offline):
                reply(offline ? .noConnection : .failed, nil)
            }
        }
    }

    /// A verified sale. `fromPurchaseFlow`: bought in the app's purchase screen just now; otherwise the App Store's
    /// `storeTime` decides (`MinikAgentReferralRules.credits`).
    func onPurchase(
        _ type: MinikAgentPurchaseType,
        fromPurchaseFlow: Bool,
        storeTime: Date?,
        orderID: String? = nil,
        offerID: String? = nil,
        offerType: String? = nil
    ) {
        let recorded: Bool = locked {
            guard let agent = readAgent(),
                  MinikAgentReferralRules.credits(fromPurchaseFlow: fromPurchaseFlow, storeTime: storeTime, agentSince: agent.since)
            else { return false }
            let pending = store.string(forKey: Keys.pendingType).flatMap(MinikAgentPurchaseType.init(rawValue:))?.rank ?? 0
            guard type.rank > max(int(Keys.writtenRank), pending) else { return false }
            store.set([
                Keys.pendingType: type.rawValue,
                Keys.pendingTime: storeTime.map { String($0.timeIntervalSince1970) },
                Keys.pendingOrder: orderID,
                Keys.pendingOfferID: offerID,
                Keys.pendingOfferType: offerType,
                Keys.purchaseRefusals: "0",
            ])
            return true
        }
        if recorded { resume() }
    }

    /// Writes what is still waiting: the install's document, then the best sale. At launch and after each event.
    func resume() {
        ensureDocument()
        flushPurchase()
    }

    // MARK: The install's document

    private func ensureDocument() {
        let next: Agent? = locked {
            guard let agent = readAgent(),
                  store.string(forKey: Keys.documentWritten) != "true",
                  !documentInFlight,
                  int(Keys.documentRefusals) < maxTries else { return nil }
            documentInFlight = true
            return agent
        }
        guard let agent = next else { return }
        confirmReferrer(agent) { [weak self] in
            self?.confirmApp(agent) { [weak self] in
                self?.writeDocument(agent)
            }
        }
    }

    private func confirmReferrer(_ agent: Agent, next: @escaping () -> Void) {
        if locked({ store.string(forKey: Keys.referrerConfirmed) == "true" }) { next(); return }
        backend.findReferrer([agent.id]) { [weak self] lookup in
            guard let self else { return }
            switch lookup {
            case .found:
                self.locked { self.store.set([Keys.referrerConfirmed: "true"]) }
                next()
            case .notFound:
                self.refusedDocument(agent, reason: "referrer_not_found")
            case .ambiguous:
                self.refusedDocument(agent, reason: "more_than_one_referrer_exists")
            case .failed(let offline):
                self.failedDocument(offline: offline)
            }
        }
    }

    private func confirmApp(_ agent: Agent, next: @escaping () -> Void) {
        if locked({ store.string(forKey: Keys.appConfirmed) == "true" }) { next(); return }
        backend.findApp(appID) { [weak self] lookup in
            guard let self else { return }
            switch lookup {
            case .found:
                self.locked { self.store.set([Keys.appConfirmed: "true"]) }
                next()
            case .notFound:
                self.refusedDocument(agent, reason: "app_id_not_found")
            case .ambiguous:
                self.refusedDocument(agent, reason: "more_than_one_app_id_exists")
            case .failed(let offline):
                self.failedDocument(offline: offline)
            }
        }
    }

    private func writeDocument(_ agent: Agent) {
        let fields = MinikAgentReferralRules.installFields(
            agentID: agent.id, appID: appID, installID: agent.installID, source: agent.source,
            platform: platform, appVersion: appVersion
        )
        backend.writeInstall(agent.installID, fields: fields) { [weak self] ok in
            guard let self else { return }
            self.locked {
                if ok {
                    self.store.set([Keys.documentWritten: "true", Keys.documentRefusals: "0"])
                } else {
                    self.refused(Keys.documentRefusals)
                }
                self.documentInFlight = false
            }
            if ok { self.flushPurchase() } else { self.logInvalidOnce(agent, reason: "save_failed") }
        }
    }

    /// The owner's records refused it (no such agent or app yet): logged once, tried again on later launches.
    private func refusedDocument(_ agent: Agent, reason: String) {
        locked {
            refused(Keys.documentRefusals)
            documentInFlight = false
        }
        logInvalidOnce(agent, reason: reason)
    }

    /// No answer: offline costs no try; another failure (refused by the rules) does.
    private func failedDocument(offline: Bool) {
        locked {
            if !offline { refused(Keys.documentRefusals) }
            documentInFlight = false
        }
    }

    // MARK: The sale

    private func flushPurchase() {
        let next: (Agent, MinikAgentPurchaseType, [String: MinikAgentFieldValue])? = locked {
            guard let agent = readAgent(),
                  store.string(forKey: Keys.documentWritten) == "true",
                  !purchaseInFlight,
                  int(Keys.purchaseRefusals) < maxTries,
                  let type = store.string(forKey: Keys.pendingType).flatMap(MinikAgentPurchaseType.init(rawValue:)),
                  type.rank > int(Keys.writtenRank) else { return nil }
            purchaseInFlight = true
            let time = store.string(forKey: Keys.pendingTime).flatMap(Double.init).map(Date.init(timeIntervalSince1970:))
            return (agent, type, MinikAgentReferralRules.purchaseFields(
                type: type, storeTime: time, orderID: store.string(forKey: Keys.pendingOrder),
                offerID: store.string(forKey: Keys.pendingOfferID), offerType: store.string(forKey: Keys.pendingOfferType)
            ))
        }
        guard let next else { return }
        let (agent, type, fields) = next
        backend.updateInstall(agent.installID, fields: fields) { [weak self] ok in
            guard let self else { return }
            self.locked {
                if ok {
                    self.store.set([Keys.writtenRank: String(type.rank), Keys.writtenType: type.rawValue, Keys.purchaseRefusals: "0"])
                } else {
                    self.refused(Keys.purchaseRefusals)
                }
                self.purchaseInFlight = false
            }
            // A higher sale may have arrived while this one was written.
            if ok { self.flushPurchase() } else { self.logInvalidOnce(agent, reason: "purchase_update_failed") }
        }
    }

    // MARK: Helpers

    @discardableResult
    private func setAgent(id: String, source: String, referrerConfirmed: Bool) -> Agent {
        let agent = Agent(id: id, source: source, since: clock(), installID: newInstallID())
        store.set([
            Keys.agentID: agent.id, Keys.agentSource: agent.source,
            Keys.agentSince: String(agent.since.timeIntervalSince1970), Keys.installID: agent.installID,
            Keys.referrerConfirmed: referrerConfirmed ? "true" : "false", Keys.documentWritten: nil,
            Keys.documentRefusals: nil, Keys.writtenRank: nil, Keys.writtenType: nil, Keys.pendingType: nil,
            Keys.pendingTime: nil, Keys.pendingOrder: nil, Keys.pendingOfferID: nil, Keys.pendingOfferType: nil,
            Keys.purchaseRefusals: nil,
        ])
        return agent
    }

    private func readAgent() -> Agent? {
        guard let id = store.string(forKey: Keys.agentID),
              let installID = store.string(forKey: Keys.installID) else { return nil }
        let since = store.string(forKey: Keys.agentSince).flatMap(Double.init).map(Date.init(timeIntervalSince1970:))
        return Agent(
            id: id,
            source: store.string(forKey: Keys.agentSource) ?? MinikAgentReferralRules.sourceCode,
            since: since ?? Date(timeIntervalSince1970: 0),
            installID: installID
        )
    }

    private func int(_ key: String) -> Int {
        store.string(forKey: key).flatMap(Int.init) ?? 0
    }

    private func refused(_ key: String) {
        store.set([key: String(int(key) + 1)])
    }

    /// Easy Call's rule: at most one invalid_referrals entry per install, so a broken setup can't flood it.
    private func logInvalidOnce(_ agent: Agent, reason: String) {
        let first: Bool = locked {
            guard store.string(forKey: Keys.invalidLogged) != "true" else { return false }
            store.set([Keys.invalidLogged: "true"])
            return true
        }
        guard first else { return }
        log("agent record refused: \(reason)")
        backend.logInvalid(MinikAgentReferralRules.invalidFields(
            agentID: agent.id, appID: appID, installID: agent.installID, reason: reason, platform: platform
        ))
    }

    private func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    /// The same keys as Android's AgentReferralEngine (each platform keeps its own copy on its device).
    enum Keys {
        static let agentID = "agent_id"
        static let agentSource = "agent_source"
        static let agentSince = "agent_since"
        static let installID = "install_id"
        static let referrerConfirmed = "referrer_confirmed"
        static let appConfirmed = "app_confirmed"
        static let documentWritten = "document_written"
        static let documentRefusals = "document_refusals"
        static let writtenRank = "written_purchase_rank"
        static let writtenType = "written_purchase_type"
        static let pendingType = "pending_purchase_type"
        static let pendingTime = "pending_purchase_time"
        static let pendingOrder = "pending_order_id"
        static let pendingOfferID = "pending_offer_id"
        static let pendingOfferType = "pending_offer_type"
        static let purchaseRefusals = "purchase_refusals"
        static let invalidLogged = "invalid_logged"
    }
}
