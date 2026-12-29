import AppStoreCommerceKit
import XCTest
@testable import MinikPlus

/// Sales agents (owner, 24 December 2026; docs/agents-referrals.md): the iOS records match Android's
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

    private func makeEngine(store: MapAgentStore? = nil, maxTries: Int = MinikAgentReferralEngine.maxTries) -> MinikAgentReferralEngine {
        MinikAgentReferralEngine(
            store: store ?? self.store,
            backend: backend,
            appID: "10",
            appVersion: "1.25.13",
            clock: { [unowned self] in self.now },
            newInstallID: { [unowned self] in
                self.installCount += 1
                return "install-\(self.installCount)"
            },
            log: { [unowned self] in self.logs.append($0) },
            maxTries: maxTries
        )
    }

    private func save(_ engine: MinikAgentReferralEngine, _ typed: String) -> (MinikAgentReferralEngine.TypedResult, String?)? {
        var answer: (MinikAgentReferralEngine.TypedResult, String?)?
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
        XCTAssertEqual(MinikAgentReferralRules.typedCodeCandidates("  Dana "), ["Dana", "dana"])
        XCTAssertEqual(MinikAgentReferralRules.typedCodeCandidates("dana_2"), ["dana_2"])
        XCTAssertEqual(MinikAgentReferralRules.typedCodeCandidates(""), [])
        XCTAssertEqual(MinikAgentReferralRules.typedCodeCandidates("da na"), [])
        XCTAssertEqual(MinikAgentReferralRules.typedCodeCandidates("דנה"), [])
        XCTAssertEqual(MinikAgentReferralRules.typedCodeCandidates(String(repeating: "a", count: 65)), [])
        XCTAssertTrue(MinikAgentReferralRules.isValidID("a.b-c_9"))
    }

    func testLookupsPreferTheExactSpellingAndRefuseDuplicates() {
        XCTAssertEqual(MinikAgentReferralRules.referrerLookup(candidates: ["Dana", "dana"], foundIDs: ["dana"]), .found("dana"))
        XCTAssertEqual(MinikAgentReferralRules.referrerLookup(candidates: ["Dana", "dana"], foundIDs: ["dana", "Dana"]), .found("Dana"))
        XCTAssertEqual(MinikAgentReferralRules.referrerLookup(candidates: ["dana"], foundIDs: ["dana", "dana"]), .ambiguous)
        XCTAssertEqual(MinikAgentReferralRules.referrerLookup(candidates: ["dana"], foundIDs: []), .notFound)
        XCTAssertEqual(MinikAgentReferralRules.appLookup(appID: "10", foundIDs: ["10"]), .found("10"))
        XCTAssertEqual(MinikAgentReferralRules.appLookup(appID: "10", foundIDs: []), .notFound)
        XCTAssertEqual(MinikAgentReferralRules.appLookup(appID: "10", foundIDs: ["10", "10"]), .ambiguous)
    }

    func testPurchaseTypesRankAndStatusMatchAndroid() {
        XCTAssertEqual(MinikAgentPurchaseType.allCases.map(\.rawValue), ["code", "monthly", "one_time"])
        XCTAssertEqual(MinikAgentPurchaseType.allCases.map(\.rank), [1, 2, 3])
        XCTAssertEqual(MinikAgentPurchaseType.allCases.map(\.status), ["coupon", "paid", "paid"])
    }

    func testOnlyRecentPurchasesAreTheAgentsSale() {
        let since = now
        XCTAssertTrue(MinikAgentReferralRules.credits(fromPurchaseFlow: true, storeTime: since.addingTimeInterval(-90 * 86_400), agentSince: since))
        XCTAssertTrue(MinikAgentReferralRules.credits(fromPurchaseFlow: false, storeTime: since.addingTimeInterval(-23 * 3_600), agentSince: since))
        XCTAssertFalse(MinikAgentReferralRules.credits(fromPurchaseFlow: false, storeTime: since.addingTimeInterval(-25 * 3_600), agentSince: since))
        XCTAssertTrue(MinikAgentReferralRules.credits(fromPurchaseFlow: false, storeTime: nil, agentSince: since))
    }

    func testTheRecordsHaveAndroidsFields() {
        let install = MinikAgentReferralRules.installFields(
            agentID: "dana", appID: "10", installID: "abc", source: MinikAgentReferralRules.sourceCode, platform: "ios", appVersion: "1.25.13"
        )
        XCTAssertEqual(Set(install.keys), Set(MinikAgentReferralRules.installFieldOrder))
        XCTAssertEqual(install["status"], .string("pending"))
        XCTAssertEqual(install["install_source"], .string("agent_code"))
        XCTAssertEqual(install["platform"], .string("ios"))
        XCTAssertEqual(install["install_date"], .serverTime)

        let time = now
        let sale = MinikAgentReferralRules.purchaseFields(type: .monthly, storeTime: time, orderID: "2000000123", offerID: "DANA2027", offerType: "code")
        XCTAssertEqual(Set(sale.keys), Set(MinikAgentReferralRules.purchaseFieldOrder))
        XCTAssertEqual(sale["status"], .string("paid"))
        XCTAssertEqual(sale["purchase_type"], .string("monthly"))
        XCTAssertEqual(sale["purchase_time"], .time(time))
        // The live Firestore rules refuse an update that changes these.
        for locked in ["referrer_id", "app_id", "referred_user_id", "install_source"] {
            XCTAssertNil(sale[locked], locked)
        }
        let bare = MinikAgentReferralRules.purchaseFields(type: .oneTime, storeTime: nil, orderID: " ", offerID: nil, offerType: nil)
        XCTAssertEqual(Set(bare.keys), ["status", "purchase_type", "payment_timestamp"])

        let invalid = MinikAgentReferralRules.invalidFields(agentID: "x", appID: "10", installID: "abc", reason: "referrer_not_found", platform: "ios")
        XCTAssertEqual(Set(invalid.keys), Set(MinikAgentReferralRules.invalidFieldOrder))
    }

    func testTheAppIdsAreAndroidsAccessCodeIds() {
        XCTAssertEqual(MinikAgentReferralRules.appID(for: .minikPlus), "10")
        XCTAssertEqual(MinikAgentReferralRules.appID(for: .minikPlusEnglish), "11")
        XCTAssertNil(MinikAgentReferralRules.appID(for: .minikMath))
        XCTAssertNil(MinikAgentReferralRules.appID(for: .minikPingPong))
        XCTAssertNil(MinikAgentReferrals.make(for: .minikMath))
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
        XCTAssertEqual(fields.1["app_id"], .string("10"))
        XCTAssertEqual(fields.1["referred_user_id"], .string("install-1"))
        XCTAssertEqual(fields.1["platform"], .string("ios"))
        XCTAssertEqual(fields.1["app_version"], .string("1.25.13"))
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
        backend.apps = ["10", "11"]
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

        backend.apps = ["10", "11"]
        engine.resume()
        XCTAssertTrue(engine.isWritten)
        XCTAssertEqual(backend.invalid.count, 1, "logged once per install")
        XCTAssertEqual(backend.creates.first?.1["app_id"], .string("10"))
    }

    func testTwoAppDocumentsWithTheSameIdAreLogged() {
        backend.apps = ["10", "10"]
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
            MinikAgentSale(productID: "plus.monthly", type: .monthly, originalPurchaseDate: now, originalTransactionID: "1",
                           offerID: "DANA2027", offerType: "code"),
            MinikAgentSale(productID: "plus.full", type: .oneTime, originalPurchaseDate: now, originalTransactionID: "2",
                           offerID: nil, offerType: nil),
        ]
        // The plan only: the one-time purchase was refunded or is not active.
        MinikAgentSalesRecorder.record(sales, ownsOnce: false, subscribed: true, purchased: nil, into: engine)
        XCTAssertEqual(engine.writtenPurchase, .monthly)
        XCTAssertEqual(backend.updates.last?.1["offer_id"], .string("DANA2027"))
        XCTAssertEqual(backend.updates.last?.1["order_id"], .string("1"))
        MinikAgentSalesRecorder.record(sales, ownsOnce: true, subscribed: true, purchased: "plus.full", into: engine)
        XCTAssertEqual(engine.writtenPurchase, .oneTime)
        XCTAssertEqual(backend.updates.count, 2)
    }

    func testTheEarliestPurchaseKeepsAnAgentsOfferCode() {
        let first = MinikAgentSale(productID: "m", type: .monthly, originalPurchaseDate: now, originalTransactionID: "1",
                                   offerID: "DANA2027", offerType: "code")
        let renewal = MinikAgentSale(productID: "m", type: .monthly, originalPurchaseDate: now.addingTimeInterval(1), originalTransactionID: "1",
                                     offerID: nil, offerType: nil)
        let intro = MinikAgentSale(productID: "m", type: .monthly, originalPurchaseDate: now, originalTransactionID: "1",
                                   offerID: nil, offerType: "introductory")
        XCTAssertEqual(MinikStoreKitAgentSalesReader.merge(first, renewal).offerID, "DANA2027")
        XCTAssertEqual(MinikStoreKitAgentSalesReader.merge(renewal, first).offerID, "DANA2027")
        XCTAssertEqual(MinikStoreKitAgentSalesReader.merge(intro, first).offerType, "code")
        XCTAssertEqual(MinikStoreKitAgentSalesReader.merge(nil, intro), intro)
    }

    func testTheRecorderReadsTheStoreOnlyWhenAnAgentCanGainASale() async throws {
        let paywall = try XCTUnwrap(MinikPaywallProducts(
            fullAccessProductIdentifier: "plus.full", freeWeekProductIdentifier: "plus.week",
            legacyRemoveAdsProductIdentifier: "plus.remove-ads", monthlyProductIdentifier: "plus.monthly"
        ))
        let reader = CountingSalesReader()
        let engine = makeEngine()
        let recorder = MinikAgentSalesRecorder(engine: { engine }, reader: reader, paywall: paywall)
        recorder.entitlementsVerified(EntitlementState(activeEntitlementIDs: [.minikPlusFullAccess]))
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(reader.calls, 0, "no agent: nothing is read")

        _ = save(engine, "dana")
        recorder.entitlementsVerified(EntitlementState(activeEntitlementIDs: [.minikPlusFreeWeek]))
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(reader.calls, 0, "nothing bought")

        recorder.entitlementsVerified(EntitlementState(activeEntitlementIDs: [.minikPlusFullAccess]))
        // The read runs in a detached .utility task, which a busy test runner can start after more than a second
        // (CI run 51798449596): wait up to 10 s for it.
        for _ in 0..<500 where engine.writtenPurchase == nil { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(reader.calls, 1)
        XCTAssertEqual(reader.oneTimeIDs, ["plus.full", "plus.remove-ads"])
        XCTAssertEqual(reader.monthlyID, "plus.monthly")
        XCTAssertEqual(engine.writtenPurchase, .oneTime)

        recorder.entitlementsVerified(EntitlementState(activeEntitlementIDs: [.minikPlusFullAccess, .minikPlusMonthly]))
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(reader.calls, 1, "the best sale is written: nothing more to read")
    }

    // MARK: - The Purchases page

    @MainActor
    func testTheCodeFieldShowsEachAnswer() async throws {
        let engine = makeEngine()
        let model = MinikAgentCodeModel(engine: engine)
        XCTAssertTrue(model.isAvailable)
        XCTAssertFalse(model.isOpen)
        model.open()
        XCTAssertEqual(model.phase, .editing)
        XCTAssertFalse(model.canSave)
        model.code = "lena"
        model.submit()
        try await waitFor { model.phase != .checking }
        XCTAssertEqual(model.phase, .notFound)
        model.code = "Dana"
        model.codeChanged()
        XCTAssertEqual(model.phase, .editing)
        model.submit()
        try await waitFor { model.phase == .saved }
        XCTAssertEqual(model.recordedID, "dana")
        XCTAssertFalse(model.acceptsInput)
        model.close()
        XCTAssertFalse(model.isOpen)
        XCTAssertEqual(model.recordedID, "dana")
        model.open()
        XCTAssertFalse(model.isOpen, "a recorded code cannot be changed")
        XCTAssertFalse(MinikAgentCodeModel(engine: nil).isAvailable)
    }

    @MainActor
    func testASilentServerEndsInCouldNotBeCheckedAndALateAnswerStillCounts() async throws {
        backend.answersNow = false
        let engine = makeEngine()
        let model = MinikAgentCodeModel(engine: engine, timeout: .milliseconds(100))
        model.open()
        model.code = "dana"
        model.submit()
        XCTAssertEqual(model.phase, .checking)
        try await waitFor { model.phase == .failed }
        backend.answersNow = true
        backend.release()
        try await waitFor { model.recordedID != nil }
        XCTAssertEqual(model.phase, .saved)
        XCTAssertEqual(engine.agent?.id, "dana")
    }

    @MainActor
    private func waitFor(_ condition: @MainActor () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        for _ in 0..<500 where !condition() { // up to 10 s: CI runners can be slow (run 51798449596)
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertTrue(condition(), file: file, line: line)
    }

    // MARK: - Texts

    func testEveryReferralTextIsInBothCatalogsInEveryLanguage() throws {
        let keys = [
            "Have a referral code?", "Referral code",
            "Did someone recommend this app to you? Enter their code so we know who to thank.",
            "Thank you! The code was saved.", "We couldn't find this code. Check it and try again.",
            "No internet connection. Try again when you're online.", "Referral code: %@", "Checking…", "Enter code here",
            "The code couldn't be checked right now. Please try again later.", "Save", "Cancel", "Close",
        ]
        let languages = ["am", "ar", "de", "en", "es", "fr", "nl", "pt-BR", "pt-PT", "ru"]
        let all = try catalogStrings(variant: "All")
        let englishOnly = try catalogStrings(variant: "EnglishOnly")
        for key in keys {
            let allTexts = try XCTUnwrap((all[key] as? [String: Any])?["localizations"] as? [String: Any], key)
            XCTAssertEqual(Set(allTexts.keys), Set(languages + ["he"]), key)
            let englishTexts = try XCTUnwrap((englishOnly[key] as? [String: Any])?["localizations"] as? [String: Any], key)
            XCTAssertEqual(Set(englishTexts.keys), Set(languages), key)
            if key.contains("%@") {
                for (language, entry) in allTexts {
                    let value = ((entry as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String
                    XCTAssertEqual(value?.components(separatedBy: "%@").count, 2, "\(language): \(key)")
                }
            }
        }
    }

    private func catalogStrings(variant: String, file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)")
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/Localization/\(variant)/Localizable.xcstrings")
        let catalog = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try XCTUnwrap(catalog["strings"] as? [String: Any])
    }
}

private final class MapAgentStore: MinikAgentStore {
    var values: [String: String] = [:]

    func string(forKey key: String) -> String? { values[key] }

    func set(_ values: [String: String?]) {
        for (key, value) in values { self.values[key] = value }
    }
}

/// Answers at once (`answersNow`) or keeps the callbacks for later.
private final class FakeAgentBackend: MinikAgentBackend {
    var referrers: Set<String> = ["dana", "Mixed"]
    var apps = ["10", "11"]
    var answersNow = true
    var offline = false
    var offlineApps = false
    var failsLookups = false
    var offlineWrites = false
    var writesOK = true
    var creates: [(String, [String: MinikAgentFieldValue])] = []
    var updates: [(String, [String: MinikAgentFieldValue])] = []
    var invalid: [[String: MinikAgentFieldValue]] = []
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

    func findReferrer(_ ids: [String], done: @escaping (MinikAgentLookup) -> Void) {
        respond { [self] in
            lookups += 1
            if offline { done(.failed(offline: true)); return }
            if failsLookups { done(.failed(offline: false)); return }
            done(MinikAgentReferralRules.referrerLookup(candidates: ids, foundIDs: ids.filter { referrers.contains($0) }))
        }
    }

    func findApp(_ appID: String, done: @escaping (MinikAgentLookup) -> Void) {
        respond { [self] in
            lookups += 1
            if offline || offlineApps { done(.failed(offline: true)); return }
            done(MinikAgentReferralRules.appLookup(appID: appID, foundIDs: apps.filter { $0 == appID }))
        }
    }

    func writeInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void) {
        respond { [self] in
            // Offline, Firestore keeps the write and calls back only once the server has it (here: never).
            if offlineWrites { return }
            writeCalls += 1
            if writesOK { creates.append((installID, fields)) }
            done(writesOK)
        }
    }

    func updateInstall(_ installID: String, fields: [String: MinikAgentFieldValue], done: @escaping (Bool) -> Void) {
        respond { [self] in
            if offlineWrites { return }
            if writesOK { updates.append((installID, fields)) }
            done(writesOK)
        }
    }

    func logInvalid(_ fields: [String: MinikAgentFieldValue]) {
        invalid.append(fields)
    }
}

private final class CountingSalesReader: MinikAgentSalesReading, @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    private var lastOneTime: Set<String> = []
    private var lastMonthly: String?

    var calls: Int { lock.withLock { count } }
    var oneTimeIDs: Set<String> { lock.withLock { lastOneTime } }
    var monthlyID: String? { lock.withLock { lastMonthly } }

    func sales(oneTimeProductIDs: Set<String>, monthlyProductID: String?) async -> [MinikAgentSale] {
        lock.withLock {
            count += 1
            lastOneTime = oneTimeProductIDs
            lastMonthly = monthlyProductID
        }
        return [MinikAgentSale(productID: "plus.full", type: .oneTime, originalPurchaseDate: Date(),
                               originalTransactionID: "7", offerID: nil, offerType: nil)]
    }
}
