import XCTest
@testable import MinikTripleShot

/// Sales agents of Basketball (owner, 29 December 2026; docs/agents-referrals.md in the Android repo), taken from
/// Minik Plus iOS (Tests/ProductConfigurationTests/AgentReferralTests.swift): the iOS records match Android's
/// (AgentReferralRulesTest.kt, AgentReferralEngineTest.kt) field for field, and nothing ever waits for Firestore.
final class AgentReferralTests: XCTestCase {
    private var now = Date(timeIntervalSince1970: 1_000_000_000)
    private var installCount = 0
    private var store = MapAgentStore()
    private var backend = FakeAgentBackend()
    private var logs: [String] = []

    override func setUp() {
        super.setUp()
        now = Date(timeIntervalSince1970: 1_000_000_000)
        installCount = 0
        store = MapAgentStore()
        backend = FakeAgentBackend()
        logs = []
    }

    private func makeEngine(store: MapAgentStore? = nil, maxTries: Int = AgentReferralEngine.maxTries) -> AgentReferralEngine {
        AgentReferralEngine(
            store: store ?? self.store,
            backend: backend,
            appID: "12",
            appVersion: "1.0",
            clock: { [unowned self] in self.now },
            newInstallID: { [unowned self] in
                self.installCount += 1
                return "install-\(self.installCount)"
            },
            log: { [unowned self] in self.logs.append($0) },
            maxTries: maxTries
        )
    }

    private func save(_ engine: AgentReferralEngine, _ typed: String) -> (AgentReferralEngine.TypedResult, String?)? {
        var answer: (AgentReferralEngine.TypedResult, String?)?
        var calls = 0
        engine.saveTypedCode(typed) { result, id in
            calls += 1
            answer = (result, id)
        }
        XCTAssertLessThanOrEqual(calls, 1, "answered more than once")
        return answer
    }

    // MARK: - Rules (the same as Android's)

    func testTypedCodesAreTrimmedAndAlsoLookedUpInLowerCase() {
        XCTAssertEqual(AgentReferralRules.typedCodeCandidates("  Dana "), ["Dana", "dana"])
        XCTAssertEqual(AgentReferralRules.typedCodeCandidates("dana_2"), ["dana_2"])
        XCTAssertEqual(AgentReferralRules.typedCodeCandidates(""), [])
        XCTAssertEqual(AgentReferralRules.typedCodeCandidates("da na"), [])
        XCTAssertEqual(AgentReferralRules.typedCodeCandidates("דנה"), [])
        XCTAssertEqual(AgentReferralRules.typedCodeCandidates(String(repeating: "a", count: 65)), [])
        XCTAssertTrue(AgentReferralRules.isValidID("a.b-c_9"))
    }

    func testLookupsPreferTheExactSpellingAndRefuseDuplicates() {
        XCTAssertEqual(AgentReferralRules.referrerLookup(candidates: ["Dana", "dana"], foundIDs: ["dana"]), .found("dana"))
        XCTAssertEqual(AgentReferralRules.referrerLookup(candidates: ["Dana", "dana"], foundIDs: ["dana", "Dana"]), .found("Dana"))
        XCTAssertEqual(AgentReferralRules.referrerLookup(candidates: ["dana"], foundIDs: ["dana", "dana"]), .ambiguous)
        XCTAssertEqual(AgentReferralRules.referrerLookup(candidates: ["dana"], foundIDs: []), .notFound)
        XCTAssertEqual(AgentReferralRules.appLookup(appID: "10", foundIDs: ["10"]), .found("10"))
        XCTAssertEqual(AgentReferralRules.appLookup(appID: "10", foundIDs: []), .notFound)
        XCTAssertEqual(AgentReferralRules.appLookup(appID: "10", foundIDs: ["10", "10"]), .ambiguous)
    }

    func testPurchaseTypesRankAndStatusMatchAndroid() {
        XCTAssertEqual(AgentPurchaseType.allCases.map(\.rawValue), ["code", "monthly", "one_time"])
        XCTAssertEqual(AgentPurchaseType.allCases.map(\.rank), [1, 2, 3])
        XCTAssertEqual(AgentPurchaseType.allCases.map(\.status), ["coupon", "paid", "paid"])
    }

    func testOnlyRecentPurchasesAreTheAgentsSale() {
        let since = now
        XCTAssertTrue(AgentReferralRules.credits(fromPurchaseFlow: true, storeTime: since.addingTimeInterval(-90 * 86_400), agentSince: since))
        XCTAssertTrue(AgentReferralRules.credits(fromPurchaseFlow: false, storeTime: since.addingTimeInterval(-23 * 3_600), agentSince: since))
        XCTAssertFalse(AgentReferralRules.credits(fromPurchaseFlow: false, storeTime: since.addingTimeInterval(-25 * 3_600), agentSince: since))
        XCTAssertTrue(AgentReferralRules.credits(fromPurchaseFlow: false, storeTime: nil, agentSince: since))
    }

    func testTheRecordsHaveAndroidsFields() {
        let install = AgentReferralRules.installFields(
            agentID: "dana", appID: "10", installID: "abc", source: AgentReferralRules.sourceCode, platform: "ios", appVersion: "1.25.13"
        )
        XCTAssertEqual(Set(install.keys), Set(AgentReferralRules.installFieldOrder))
        XCTAssertEqual(install["status"], .string("pending"))
        XCTAssertEqual(install["install_source"], .string("agent_code"))
        XCTAssertEqual(install["platform"], .string("ios"))
        XCTAssertEqual(install["install_date"], .serverTime)

        let time = now
        let sale = AgentReferralRules.purchaseFields(type: .monthly, storeTime: time, orderID: "2000000123", offerID: "DANA2027", offerType: "code")
        XCTAssertEqual(Set(sale.keys), Set(AgentReferralRules.purchaseFieldOrder))
        XCTAssertEqual(sale["status"], .string("paid"))
        XCTAssertEqual(sale["purchase_type"], .string("monthly"))
        XCTAssertEqual(sale["purchase_time"], .time(time))
        // The live Firestore rules refuse an update that changes these.
        for locked in ["referrer_id", "app_id", "referred_user_id", "install_source"] {
            XCTAssertNil(sale[locked], locked)
        }
        let bare = AgentReferralRules.purchaseFields(type: .oneTime, storeTime: nil, orderID: " ", offerID: nil, offerType: nil)
        XCTAssertEqual(Set(bare.keys), ["status", "purchase_type", "payment_timestamp"])

        let invalid = AgentReferralRules.invalidFields(agentID: "x", appID: "10", installID: "abc", reason: "referrer_not_found", platform: "ios")
        XCTAssertEqual(Set(invalid.keys), Set(AgentReferralRules.invalidFieldOrder))
    }

    // MARK: - The engine

    func testATypedCodeIsSavedWithItsStoredSpellingAndWritesThePendingDocument() throws {
        let engine = makeEngine()
        let answer = try XCTUnwrap(save(engine, "  Dana "))
        XCTAssertEqual(answer.0, .saved)
        XCTAssertEqual(answer.1, "dana")
        XCTAssertEqual(engine.agent?.id, "dana")
        XCTAssertEqual(engine.agent?.source, "agent_code")
        XCTAssertTrue(engine.isWritten)
        XCTAssertEqual(backend.creates.count, 1)
        let fields = try XCTUnwrap(backend.creates.first)
        XCTAssertEqual(fields.0, "install-1")
        XCTAssertEqual(fields.1["referrer_id"], .string("dana"))
        XCTAssertEqual(fields.1["app_id"], .string("12"))
        XCTAssertEqual(fields.1["referred_user_id"], .string("install-1"))
        XCTAssertEqual(fields.1["platform"], .string("ios"))
        XCTAssertEqual(fields.1["app_version"], .string("1.0"))
        XCTAssertEqual(fields.1["status"], .string("pending"))

        // A second code changes nothing.
        XCTAssertEqual(save(engine, "Mixed")?.0, .already)
        XCTAssertEqual(engine.agent?.id, "dana")
        XCTAssertEqual(backend.creates.count, 1)
        XCTAssertTrue(backend.invalid.isEmpty, "typing mistakes are not logged")
    }

    func testATypedCodeSaysWhyItCouldNotBeChecked() {
        let engine = makeEngine()
        XCTAssertEqual(save(engine, "lena")?.0, .notFound)
        XCTAssertEqual(save(engine, "")?.0, .notFound)
        backend.offline = true
        XCTAssertEqual(save(engine, "dana")?.0, .noConnection)
        backend.offline = false
        backend.failsLookups = true
        XCTAssertEqual(save(engine, "dana")?.0, .failed)
        XCTAssertNil(engine.agent)
        XCTAssertTrue(backend.creates.isEmpty)
        XCTAssertTrue(backend.invalid.isEmpty)
    }

    func testTheSaleIsWrittenOnceAndOnlyAHigherOneReplacesIt() {
        let engine = makeEngine()
        _ = save(engine, "dana")
        engine.onPurchase(.monthly, fromPurchaseFlow: true, storeTime: now, orderID: "1000", offerID: "DANA2027", offerType: "code")
        XCTAssertEqual(engine.writtenPurchase, .monthly)
        XCTAssertEqual(backend.updates.count, 1)
        XCTAssertEqual(backend.updates.last?.1["offer_id"], .string("DANA2027"))
        XCTAssertEqual(backend.updates.last?.1["offer_type"], .string("code"))
        XCTAssertEqual(backend.updates.last?.1["order_id"], .string("1000"))

        // Renewals, a cancelled plan, restores: the same or lower type writes nothing.
        engine.onPurchase(.monthly, fromPurchaseFlow: false, storeTime: now)
        engine.onPurchase(.code, fromPurchaseFlow: true, storeTime: now)
        engine.resume()
        XCTAssertEqual(backend.updates.count, 1)

        engine.onPurchase(.oneTime, fromPurchaseFlow: true, storeTime: now, orderID: "2000")
        XCTAssertEqual(engine.writtenPurchase, .oneTime)
        XCTAssertEqual(backend.updates.count, 2)
        XCTAssertEqual(backend.updates.last?.1["purchase_type"], .string("one_time"))
        XCTAssertEqual(backend.updates.last?.1["status"], .string("paid"))
        engine.onPurchase(.monthly, fromPurchaseFlow: true, storeTime: now)
        XCTAssertEqual(backend.updates.count, 2)
        XCTAssertEqual(backend.creates.count, 1, "a purchase never creates a document")
    }

    func testAPurchaseFromBeforeTheAgentIsNotTheAgentsSale() {
        let engine = makeEngine()
        let bought = now
        now = now.addingTimeInterval(3 * 86_400)
        _ = save(engine, "dana")
        engine.onPurchase(.oneTime, fromPurchaseFlow: false, storeTime: bought)
        XCTAssertNil(engine.writtenPurchase)
        XCTAssertTrue(backend.updates.isEmpty)
    }

    func testNoAgentNoRecords() {
        let engine = makeEngine()
        engine.onPurchase(.oneTime, fromPurchaseFlow: true, storeTime: now)
        engine.resume()
        XCTAssertTrue(backend.creates.isEmpty)
        XCTAssertTrue(backend.updates.isEmpty)
        XCTAssertEqual(backend.lookups, 0)
    }

    func testOfflineNothingIsSavedAndLaterEverythingIsWrittenOnce() {
        let engine = makeEngine(maxTries: 1)
        backend.offline = true
        XCTAssertEqual(save(engine, "dana")?.0, .noConnection)
        XCTAssertNil(engine.agent, "offline, the code is not saved")

        backend.offline = false
        backend.apps = ["12", "13"]
        XCTAssertEqual(save(engine, "dana")?.0, .saved)
        XCTAssertTrue(engine.isWritten)
        engine.onPurchase(.monthly, fromPurchaseFlow: true, storeTime: now)
        engine.resume()
        engine.resume()
        XCTAssertEqual(backend.creates.count, 1)
        XCTAssertEqual(backend.updates.count, 1)
    }

    func testAnOfflineLookupCostsNoTry() {
        let engine = makeEngine(maxTries: 1)
        backend.offlineApps = true
        // The agents' list answered; the apps' list is offline, again and again: none of it counts as a refusal.
        XCTAssertEqual(save(engine, "dana")?.0, .saved)
        for _ in 0..<5 { engine.resume() }
        XCTAssertFalse(engine.isWritten)
        backend.offlineApps = false
        engine.resume()
        XCTAssertTrue(engine.isWritten)
        XCTAssertTrue(backend.invalid.isEmpty)
    }

    func testAnOfflineWriteCostsNoTryAndIsWrittenAtTheNextLaunch() {
        backend.offlineWrites = true
        let engine = makeEngine()
        _ = save(engine, "dana")
        XCTAssertEqual(engine.agent?.id, "dana")
        XCTAssertFalse(engine.isWritten)
        engine.onPurchase(.oneTime, fromPurchaseFlow: true, storeTime: now)
        XCTAssertTrue(backend.updates.isEmpty, "the sale waits for the document")

        backend.offlineWrites = false
        let nextLaunch = self.makeEngine()
        nextLaunch.resume()
        XCTAssertTrue(nextLaunch.isWritten)
        XCTAssertEqual(nextLaunch.writtenPurchase, .oneTime)
        XCTAssertEqual(backend.creates.count, 1)
        XCTAssertEqual(backend.updates.count, 1)
    }

    func testABackendThatNeverAnswersBlocksNothing() {
        backend.answersNow = false
        let engine = makeEngine()
        var answered = false
        let started = Date()
        engine.saveTypedCode("dana") { _, _ in answered = true }
        engine.onPurchase(.oneTime, fromPurchaseFlow: true, storeTime: now)
        engine.resume()
        XCTAssertLessThan(Date().timeIntervalSince(started), 1)
        XCTAssertFalse(answered)
        XCTAssertNil(engine.agent)
        XCTAssertEqual(backend.waiting.count, 1)

        // The answer arrives later: the code is saved and the document written.
        backend.answersNow = true
        backend.release()
        XCTAssertTrue(answered)
        XCTAssertEqual(engine.agent?.id, "dana")
        XCTAssertTrue(engine.isWritten)
    }

    func testRefusedWritesAreLoggedOnceAndTriedOnlyAFewTimes() {
        let engine = makeEngine(maxTries: 3)
        backend.writesOK = false
        _ = save(engine, "dana")
        for _ in 0..<10 { engine.resume() }
        XCTAssertEqual(backend.writeCalls, 3)
        XCTAssertEqual(backend.invalid.count, 1)
        XCTAssertEqual(backend.invalid.first?["reason"], .string("save_failed"))
        XCTAssertEqual(backend.invalid.first?["platform"], .string("ios"))
        XCTAssertFalse(engine.isWritten)
        XCTAssertEqual(logs.count, 1)
    }

    func testAMissingAppDocumentHoldsTheRecordUntilTheOwnerAddsIt() {
        backend.apps = []
        let engine = makeEngine()
        _ = save(engine, "dana")
        XCTAssertEqual(engine.agent?.id, "dana")
        XCTAssertFalse(engine.isWritten)
        XCTAssertEqual(backend.invalid.first?["reason"], .string("app_id_not_found"))

        backend.apps = ["12", "13"]
        engine.resume()
        XCTAssertTrue(engine.isWritten)
        XCTAssertEqual(backend.invalid.count, 1, "logged once per install")
        XCTAssertEqual(backend.creates.first?.1["app_id"], .string("12"))
    }

    func testTwoAppDocumentsWithTheSameIdAreLogged() {
        backend.apps = ["12", "12"]
        let engine = makeEngine()
        _ = save(engine, "dana")
        XCTAssertFalse(engine.isWritten)
        XCTAssertEqual(backend.invalid.first?["reason"], .string("more_than_one_app_id_exists"))
    }

    func testThePurchaseUpdateIsRetriedWhenRefused() {
        let engine = makeEngine()
        _ = save(engine, "dana")
        backend.writesOK = false
        engine.onPurchase(.monthly, fromPurchaseFlow: true, storeTime: now)
        XCTAssertNil(engine.writtenPurchase)
        XCTAssertEqual(backend.invalid.first?["reason"], .string("purchase_update_failed"))
        backend.writesOK = true
        engine.resume()
        XCTAssertEqual(engine.writtenPurchase, .monthly)
    }

    // MARK: - App Store sales

    func testTheSalesRecorderCreditsOnlyWhatTheStoreSays() {
        let engine = makeEngine()
        _ = save(engine, "dana")
        let sales = [
            AgentSale(productID: "plus.monthly", type: .monthly, originalPurchaseDate: now, originalTransactionID: "1",
                           offerID: "DANA2027", offerType: "code"),
            AgentSale(productID: "plus.full", type: .oneTime, originalPurchaseDate: now, originalTransactionID: "2",
                           offerID: nil, offerType: nil),
        ]
        // The plan only: the one-time purchase was refunded or is not active.
        AgentSalesRecorder.record(sales, ownsOnce: false, subscribed: true, purchased: nil, into: engine)
        XCTAssertEqual(engine.writtenPurchase, .monthly)
        XCTAssertEqual(backend.updates.last?.1["offer_id"], .string("DANA2027"))
        XCTAssertEqual(backend.updates.last?.1["order_id"], .string("1"))
        AgentSalesRecorder.record(sales, ownsOnce: true, subscribed: true, purchased: "plus.full", into: engine)
        XCTAssertEqual(engine.writtenPurchase, .oneTime)
        XCTAssertEqual(backend.updates.count, 2)
    }

    func testTheEarliestPurchaseKeepsAnAgentsOfferCode() {
        let first = AgentSale(productID: "m", type: .monthly, originalPurchaseDate: now, originalTransactionID: "1",
                                   offerID: "DANA2027", offerType: "code")
        let renewal = AgentSale(productID: "m", type: .monthly, originalPurchaseDate: now.addingTimeInterval(1), originalTransactionID: "1",
                                     offerID: nil, offerType: nil)
        let intro = AgentSale(productID: "m", type: .monthly, originalPurchaseDate: now, originalTransactionID: "1",
                                   offerID: nil, offerType: "introductory")
        XCTAssertEqual(StoreKitAgentSalesReader.merge(first, renewal).offerID, "DANA2027")
        XCTAssertEqual(StoreKitAgentSalesReader.merge(renewal, first).offerID, "DANA2027")
        XCTAssertEqual(StoreKitAgentSalesReader.merge(intro, first).offerType, "code")
        XCTAssertEqual(StoreKitAgentSalesReader.merge(nil, intro), intro)
    }

    func testBasketballsAppIdIsAndroidsAccessCodeId() {
        XCTAssertEqual(AgentReferralRules.appID, "12")
        XCTAssertEqual(AgentReferralRules.appID, TripleShotStoreConfig.ACCESS_CODE_APP_ID)
        XCTAssertEqual(AgentReferralRules.platform, "ios")
    }

    func testTheRecorderReadsTheStoreOnlyWhenAnAgentCanGainASale() async throws {
        let reader = CountingSalesReader()
        let engine = makeEngine()
        let recorder = AgentSalesRecorder(engine: { engine }, reader: reader)
        recorder.entitlementsVerified(ownsOnce: true, subscribed: false)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(reader.calls, 0, "no agent: nothing is read")

        _ = save(engine, "dana")
        recorder.entitlementsVerified(ownsOnce: false, subscribed: false)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(reader.calls, 0, "nothing bought")

        recorder.entitlementsVerified(ownsOnce: true, subscribed: false)
        // The read runs in a detached .utility task, which a busy test runner can start after more than a second:
        // wait up to 10 s for it.
        for _ in 0..<500 where engine.writtenPurchase == nil { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(reader.calls, 1)
        XCTAssertEqual(reader.oneTimeIDs, ["basketball_full_access"])
        XCTAssertEqual(reader.monthlyID, "basketball_monthly")
        XCTAssertEqual(engine.writtenPurchase, .oneTime)

        recorder.entitlementsVerified(ownsOnce: true, subscribed: true)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(reader.calls, 1, "the best sale is written: nothing more to read")
    }

    /// easycallandanswer's plist is in the app (TRIPLE_SHOT_CODES_FIREBASE_PLIST_PATH): the agents' records can be
    /// written, while the game's own access codes stay off on iOS (App Review 3.1.1).
    func testTheBuildCarriesEasyCallsRegistrationForTheAgentsOnly() {
        XCTAssertNotNil(CodesFirebase.plistPath(), "the build did not copy easycallandanswer's plist")
        let config = CodesFirebaseConfig.fromBundle()
        XCTAssertTrue(config.isComplete)
        XCTAssertEqual(config.projectId, "easycallandanswer")
        XCTAssertTrue(config.appId.hasPrefix("1:497753657911:ios:"), config.appId)
        XCTAssertTrue(CodesFirebase.hasServerOptions)
        XCTAssertFalse(CodesFirebase.isConfigured, "iOS offers no codes of its own")
        XCTAssertTrue(AgentReferrals.enabled)
    }

    func testEveryReferralTextIsTranslated() {
        for key in [R.string.agent_code_entry, R.string.agent_code_title, R.string.agent_code_explain, R.string.agent_code_hint,
                    R.string.agent_code_save, R.string.agent_code_saved, R.string.agent_code_not_found,
                    R.string.agent_code_no_connection, R.string.agent_code_recorded] {
            XCTAssertFalse(AResources.getString(key).isEmpty)
        }
    }
}

private final class MapAgentStore: AgentStore {
    var values: [String: String] = [:]

    func string(forKey key: String) -> String? { values[key] }

    func set(_ values: [String: String?]) {
        for (key, value) in values { self.values[key] = value }
    }
}

/// Answers at once (`answersNow`) or keeps the callbacks for later.
private final class FakeAgentBackend: AgentBackend {
    var referrers: Set<String> = ["dana", "Mixed"]
    var apps = ["12", "13"]  // Basketball is easycallandanswer app 12 (Minik Plus: 10 and 11)
    var answersNow = true
    var offline = false
    var offlineApps = false
    var failsLookups = false
    var offlineWrites = false
    var writesOK = true
    var creates: [(String, [String: AgentFieldValue])] = []
    var updates: [(String, [String: AgentFieldValue])] = []
    var invalid: [[String: AgentFieldValue]] = []
    var waiting: [() -> Void] = []
    var lookups = 0
    var writeCalls = 0

    func reset() {
        creates = []
        updates = []
        invalid = []
        waiting = []
        lookups = 0
        writeCalls = 0
    }

    private func respond(_ block: @escaping () -> Void) {
        if answersNow { block() } else { waiting.append(block) }
    }

    func release() {
        let now = waiting
        waiting = []
        now.forEach { $0() }
    }

    func findReferrer(_ ids: [String], done: @escaping (AgentLookup) -> Void) {
        respond { [self] in
            lookups += 1
            if offline { done(.failed(offline: true)); return }
            if failsLookups { done(.failed(offline: false)); return }
            done(AgentReferralRules.referrerLookup(candidates: ids, foundIDs: ids.filter { referrers.contains($0) }))
        }
    }

    func findApp(_ appID: String, done: @escaping (AgentLookup) -> Void) {
        respond { [self] in
            lookups += 1
            if offline || offlineApps { done(.failed(offline: true)); return }
            done(AgentReferralRules.appLookup(appID: appID, foundIDs: apps.filter { $0 == appID }))
        }
    }

    func writeInstall(_ installID: String, fields: [String: AgentFieldValue], done: @escaping (Bool) -> Void) {
        respond { [self] in
            // Offline, Firestore keeps the write and calls back only once the server has it (here: never).
            if offlineWrites { return }
            writeCalls += 1
            if writesOK { creates.append((installID, fields)) }
            done(writesOK)
        }
    }

    func updateInstall(_ installID: String, fields: [String: AgentFieldValue], done: @escaping (Bool) -> Void) {
        respond { [self] in
            if offlineWrites { return }
            if writesOK { updates.append((installID, fields)) }
            done(writesOK)
        }
    }

    func logInvalid(_ fields: [String: AgentFieldValue]) {
        invalid.append(fields)
    }
}

private final class CountingSalesReader: AgentSalesReading, @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    private var lastOneTime: Set<String> = []
    private var lastMonthly: String?

    var calls: Int { lock.withLock { count } }
    var oneTimeIDs: Set<String> { lock.withLock { lastOneTime } }
    var monthlyID: String? { lock.withLock { lastMonthly } }

    func sales(oneTimeProductIDs: Set<String>, monthlyProductID: String?) async -> [AgentSale] {
        lock.withLock {
            count += 1
            lastOneTime = oneTimeProductIDs
            lastMonthly = monthlyProductID
        }
        return [AgentSale(productID: "plus.full", type: .oneTime, originalPurchaseDate: Date(),
                               originalTransactionID: "7", offerID: nil, offerType: nil)]
    }
}
