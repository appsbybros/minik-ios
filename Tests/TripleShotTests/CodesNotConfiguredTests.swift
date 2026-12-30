import XCTest
@testable import MinikTripleShot

// Port of the Android unit test billing/CodesNotConfiguredTest.kt (Android cc31da2), test by test.
// - Android's options are three build fields; here they are easycallandanswer's GoogleService-Info.plist of this app
//   (CodesFirebaseConfig.fromPlist), so the iOS tests also check that no other plist counts.
// - Android reads build.gradle.kts for the code number and project; here TripleShotStoreConfig holds them.
// - Android reads res/values(-en)/strings_no_ads.xml; here the synced Res/strings tables.
/**
 * "I have a code" before the owner registers the game in easycallandanswer: the code server's options are empty, so
 * the check answers "not available yet" at once, without Firebase and without crashing.
 */
final class CodesNotConfiguredTests: XCTestCase {
    typealias Outcome = AccessCodeCheck.Outcome

    func testEmptyOptionsAreNotAConfiguration() {
        XCTAssertFalse(CodesFirebaseConfig(appId: "", apiKey: "", projectId: "easycallandanswer").isComplete)
        XCTAssertFalse(CodesFirebaseConfig(appId: "1:2:ios:3", apiKey: "", projectId: "easycallandanswer").isComplete)
        XCTAssertFalse(CodesFirebaseConfig(appId: "  ", apiKey: "key", projectId: "easycallandanswer").isComplete)
        XCTAssertTrue(CodesFirebaseConfig(appId: "1:2:ios:3", apiKey: "key", projectId: "easycallandanswer").isComplete)
    }

    func testWithoutOptionsEveryCodeGetsNotAvailableYet() {
        XCTAssertEqual(Outcome.NOT_CONFIGURED, AccessCodeCheck.precheck(configured: false, code: "BALL2026"))
        XCTAssertEqual(Outcome.NOT_CONFIGURED, AccessCodeCheck.precheck(configured: false, code: ""))
        XCTAssertEqual(R.string.no_ads_code_not_available, AccessCodeCheck.messageRes(Outcome.NOT_CONFIGURED))
    }

    func testNotAvailableIsNeitherARefusalNorAnAcceptance() {
        // A saved code keeps its access: only the code server's own "no" ends it.
        let result = AccessCodeCheck.Result(Outcome.NOT_CONFIGURED)
        XCTAssertFalse(result.refused)
        XCTAssertFalse(result.accepted)
    }

    func testConfiguredChecksAskTheServer() {
        XCTAssertNil(AccessCodeCheck.precheck(configured: true, code: "BALL2026"))
        XCTAssertEqual(Outcome.INVALID, AccessCodeCheck.precheck(configured: true, code: "  "))
    }

    func testTheBuildKeepsBasketballsCodeNumberAndProject() {
        XCTAssertEqual("12", TripleShotStoreConfig.ACCESS_CODE_APP_ID)
        XCTAssertEqual("easycallandanswer", TripleShotStoreConfig.CODES_FIREBASE_PROJECT_ID)
        XCTAssertEqual("basketball_monthly", TripleShotStoreConfig.SUBSCRIPTION_PRODUCT_ID)
        XCTAssertEqual("basketball_full_access", TripleShotStoreConfig.FULL_ACCESS_PRODUCT_ID)
    }

    func testTheFriendlyMessageSaysNotYet() {
        XCTAssertTrue((AResources.english.strings["no_ads_code_not_available"] ?? "").contains("yet"))
        XCTAssertTrue((AResources.hebrew.strings["no_ads_code_not_available"] ?? "").contains("עדיין"))
    }

    func testNetworkErrorsAreNoConnectionOthersFailed() {
        XCTAssertEqual(Outcome.NO_CONNECTION, AccessCodeCheck.outcomeOfKinds(["other", "network"]))
        XCTAssertEqual(Outcome.NO_CONNECTION, AccessCodeCheck.outcomeOfKinds(["firestore:UNAVAILABLE"]))
        XCTAssertEqual(Outcome.FAILED, AccessCodeCheck.outcomeOfKinds(["firestore:PERMISSION_DENIED"]))
    }

    func testTheCodeServersRulesAsMinik() {
        let day: Int64 = 86_400_000
        let terms = TokenPolicy.Terms(active: true, lifetime: false, accessType: "basic", expiresAtMillis: nil, freeDays: 30)
        XCTAssertEqual(TokenPolicy.Decision(daysLeft: 30), TokenPolicy.evaluate(terms: terms, alreadyRedeemed: false, startMillis: nil, nowMillis: 0))
        XCTAssertEqual(TokenPolicy.Failure.EXPIRED, TokenPolicy.evaluate(terms: terms, alreadyRedeemed: true, startMillis: 0, nowMillis: 31 * day).failure)
        var limited = terms
        limited.maxUses = 5
        limited.used = 5
        XCTAssertEqual(TokenPolicy.Failure.LIMIT, TokenPolicy.evaluate(terms: limited, alreadyRedeemed: false, startMillis: nil, nowMillis: 0).failure)
        var inactive = terms
        inactive.active = false
        XCTAssertEqual(TokenPolicy.Failure.INACTIVE, TokenPolicy.evaluate(terms: inactive, alreadyRedeemed: false, startMillis: nil, nowMillis: 0).failure)
        var lifetime = terms
        lifetime.lifetime = true
        XCTAssertEqual(TokenPolicy.Decision(daysLeft: TokenPolicy.FREE_FOREVER),
                       TokenPolicy.evaluate(terms: lifetime, alreadyRedeemed: false, startMillis: nil, nowMillis: 0))
    }

    // MARK: iOS: which plist is the code server

    private func plist(project: String, bundle: String = "com.appsbybros.minik.swish") -> [String: Any] {
        return ["GOOGLE_APP_ID": "1:123:ios:abc", "API_KEY": "key", "PROJECT_ID": project, "BUNDLE_ID": bundle]
    }

    func testOnlyEasycallandanswersRegistrationOfThisAppCounts() {
        let bundle = "com.appsbybros.minik.swish"
        XCTAssertTrue(CodesFirebaseConfig.fromPlist(plist(project: "easycallandanswer"), bundleId: bundle).isComplete)
        // The game's own Firebase (online play) is not the code server.
        XCTAssertFalse(CodesFirebaseConfig.fromPlist(plist(project: "minikswish"), bundleId: bundle).isComplete)
        // Another app's registration (its API key is restricted to that app).
        XCTAssertFalse(CodesFirebaseConfig.fromPlist(plist(project: "easycallandanswer", bundle: "com.minik.minik"), bundleId: bundle).isComplete)
        XCTAssertFalse(CodesFirebaseConfig.fromPlist(nil, bundleId: bundle).isComplete)
    }

    func testTheGamesOwnCodesStayOffOnIosWithEasyCallsRegistration() {
        // The build carries easycallandanswer's registration of this app (TRIPLE_SHOT_CODES_FIREBASE_PLIST_PATH,
        // 2026-12-29) for the sales agents' records only: App Review 3.1.1 allows no unlock codes of the game's own, so
        // the code window never opens on iOS ("I have a code" is Apple's offer-code sheet).
        XCTAssertFalse(TripleShotStoreConfig.OFFERS_ACCESS_CODES)
        XCTAssertFalse(CodesFirebase.isConfigured)
        XCTAssertTrue(CodesFirebase.hasServerOptions)
        XCTAssertNotEqual(CodesFirebaseConfig.fromBundle(), CodesFirebaseConfig.empty)
    }

    func testANotConfiguredCheckAnswersAtOnce() {
        let saved = CodesFirebase.config
        defer { CodesFirebase.config = saved }
        CodesFirebase.config = .empty
        var answer: AccessCodeCheck.Result?
        AccessCodeCheck.check("BALL2026") { answer = $0 }
        XCTAssertEqual(answer?.outcome, Outcome.NOT_CONFIGURED)
        XCTAssertNil(answer?.receipt)
    }

    func testRejectionsSurviveTheTransactionsError() {
        // Firestore hands a transaction's failure back as an NSError: the code server's own "no" is still found.
        for reason in [TokenPolicy.Failure.INVALID, .INACTIVE, .EXPIRED, .LIMIT] {
            XCTAssertEqual(TokenRedemption.rejectedReason(TokenRedemption.rejectedError(reason)), reason)
            let wrapped = NSError(domain: "FIRFirestoreErrorDomain", code: 10, userInfo: [NSUnderlyingErrorKey: TokenRedemption.rejectedError(reason)])
            XCTAssertEqual(TokenRedemption.rejectedReason(wrapped), reason)
        }
        XCTAssertNil(TokenRedemption.rejectedReason(NSError(domain: NSURLErrorDomain, code: -1009)))
        XCTAssertEqual(AccessCodeCheck.kinds(NSError(domain: NSURLErrorDomain, code: -1009)), ["network"])
        XCTAssertEqual(AccessCodeCheck.kinds(NSError(domain: "FIRFirestoreErrorDomain", code: 14)), ["firestore:UNAVAILABLE"])
        XCTAssertEqual(AccessCodeCheck.kinds(NSError(domain: "FIRFirestoreErrorDomain", code: 7)), ["firestore:PERMISSION_DENIED"])
        XCTAssertEqual(AccessCodeCheck.failureOutcome(NSError(domain: "FIRAuthErrorDomain", code: 17020)), Outcome.NO_CONNECTION)
    }

    func testTheCodesDocumentIsReadAsOnAndroid() throws {
        let data: [String: Any] = ["token": "BALL7", "app_id": "12", "is_active": true, "access_type": "basic",
                                   "num_of_free_days_from_entering_token": 7, "max_uses_per_token": 0,
                                   "num_of_tokens_already_used": 3]
        let decision = try TokenRedemption.decide(data, exists: true, code: "BALL7", appIds: ["12"], alreadyRedeemed: false,
                                                  start: nil, time: 0)
        XCTAssertEqual(decision, TokenPolicy.Decision(daysLeft: 7))
        // Another game's code, or another code, is not this one.
        XCTAssertEqual(try TokenRedemption.decide(data, exists: true, code: "BALL7", appIds: ["3"], alreadyRedeemed: false,
                                                  start: nil, time: 0).failure, .INVALID)
        XCTAssertEqual(try TokenRedemption.decide(data, exists: true, code: "BALL8", appIds: ["12"], alreadyRedeemed: false,
                                                  start: nil, time: 0).failure, .INVALID)
        // A counter of the wrong type fails the check, as the Kotlin getters throw.
        var wrong = data
        wrong["max_uses_per_token"] = "five"
        XCTAssertThrowsError(try TokenRedemption.terms(wrong))
    }
}
