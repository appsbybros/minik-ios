import Foundation
#if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
#endif

// Port of billing/AccessCodeCheck.kt (Android cc31da2), with its SavedCode.
//
// App Review note (docs/minik-plus-paywall-ios.md): Minik Plus offers no codes of its own on iOS (Guideline 3.1.1);
// its free weeks are App Store offer codes. Triple Shot's codes are built as on Android, and one switch hides them:
// TripleShotStoreConfig.OFFERS_ACCESS_CODES.

/**
 * The code the player entered on this device, as the code server accepted it: the code, the start the server counts
 * from, its days left and whether it lasts forever. Used to re-check the code at launch; the access itself is in
 * [CodeAccessStore] (signed). Preferences file "swish_access_code", as on Android.
 */
final class SavedCode {
    private static let PREFS = "swish_access_code"
    private static let KEY_CODE = "code"
    private static let KEY_START = "start_millis"
    private static let KEY_DAYS_LEFT = "days_left"
    private static let KEY_LIFETIME = "lifetime"

    private let prefs = getSharedPreferences(SavedCode.PREFS, MODE_PRIVATE)

    var code: String? {
        guard let code = prefs.getString(SavedCode.KEY_CODE, nil), !code.kotlinIsBlank else { return nil }
        return code
    }

    func startMillis(_ code: String) -> Int64? {
        let start = prefs.getLong(SavedCode.KEY_START, -1)
        return start >= 0 && prefs.getString(SavedCode.KEY_CODE, nil) == code ? start : nil
    }

    var daysLeft: Int64? { return prefs.contains(SavedCode.KEY_DAYS_LEFT) ? prefs.getLong(SavedCode.KEY_DAYS_LEFT, 0) : nil }
    var lifetime: Bool { return prefs.getBoolean(SavedCode.KEY_LIFETIME, false) }

    func save(_ receipt: TokenRedemption.Receipt) {
        prefs.edit().putString(SavedCode.KEY_CODE, receipt.token.token).putLong(SavedCode.KEY_START, receipt.startedAtMillis)
            .putLong(SavedCode.KEY_DAYS_LEFT, receipt.daysLeft).putBoolean(SavedCode.KEY_LIFETIME, receipt.lifetime).apply()
    }
}

/**
 * Checks an access code with the code server (the same transaction as Minik's AccessCodeCheck, on the game's second
 * Firebase app, [CodesFirebase]) and answers with a result code, never a translated text, so the window says the real
 * cause.
 *
 * - While the code server's options are missing (the owner has not registered the game in easycallandanswer yet) the
 *   answer is [Outcome.NOT_CONFIGURED] at once: nothing is asked and nothing crashes.
 * - A saved code that the device's Firestore copy no longer finds is asked again from the server: only the server's
 *   "no such code" refuses it.
 * - A new code whose counting the server refuses (PERMISSION_DENIED: the live rules need all four counters as whole
 *   numbers) still removes the ads when the code itself is valid and unlimited; a limited code must be counted, so it
 *   gets [Outcome.SETUP_PROBLEM].
 */
enum AccessCodeCheck {
    enum Outcome: Equatable {
        /** The code removes the ads (saved with its start and days left). */
        case ACCEPTED
        /** The server has no such code for this game, or it is malformed. */
        case INVALID
        /** Turned off. */
        case INACTIVE
        /** The redeem-by date passed, or its days are over. */
        case EXPIRED
        /** Used by as many players as it allows. */
        case LIMIT
        /** The server could not be reached. */
        case NO_CONNECTION
        /** The server refused to count a limited code (its document lacks counters the rules need). */
        case SETUP_PROBLEM
        /** This build has no code server options yet (CodesFirebase). */
        case NOT_CONFIGURED
        /** Any other failure. */
        case FAILED
    }

    struct Result {
        let outcome: Outcome
        var receipt: TokenRedemption.Receipt? = nil
        /** False when the code removed the ads without being counted (see [Outcome.SETUP_PROBLEM]). */
        var counted: Bool = true

        init(_ outcome: Outcome, _ receipt: TokenRedemption.Receipt? = nil, counted: Bool = true) {
            self.outcome = outcome
            self.receipt = receipt
            self.counted = counted
        }

        var accepted: Bool { return outcome == .ACCEPTED && receipt != nil }
        /** The server answered that the code gives no access: only these end a saved code's access. */
        var refused: Bool { return AccessCodeCheck.REFUSALS.contains(outcome) }
    }

    private static let REFUSALS: [Outcome] = [.INVALID, .INACTIVE, .EXPIRED, .LIMIT]

    /** The text for the code window. */
    static func messageRes(_ outcome: Outcome) -> AStringRes {
        switch outcome {
        case .ACCEPTED: return R.string.no_ads_code_accepted
        case .INVALID: return R.string.no_ads_code_invalid
        case .INACTIVE: return R.string.no_ads_code_inactive
        case .EXPIRED: return R.string.no_ads_code_expired
        case .LIMIT: return R.string.no_ads_code_limit
        case .NO_CONNECTION: return R.string.no_ads_code_no_connection
        case .SETUP_PROBLEM: return R.string.no_ads_code_setup_problem
        case .NOT_CONFIGURED: return R.string.no_ads_code_not_available
        case .FAILED: return R.string.no_ads_code_failed
        }
    }

    /**
     * The answer that needs no server: [Outcome.NOT_CONFIGURED] without the code server's options, [Outcome.INVALID]
     * for an empty code, else nil (ask the server).
     */
    static func precheck(configured: Bool, code: String) -> Outcome? {
        if !configured { return .NOT_CONFIGURED }
        if code.kotlinIsBlank { return .INVALID }
        return nil
    }

    static func outcomeOf(_ failure: TokenPolicy.Failure) -> Outcome {
        switch failure {
        case .INVALID: return .INVALID
        case .INACTIVE: return .INACTIVE
        case .EXPIRED: return .EXPIRED
        case .LIMIT: return .LIMIT
        }
    }

    /** No connection (Firebase's network errors) or another failure. */
    static func failureOutcome(_ error: Error?) -> Outcome {
        return outcomeOfKinds(kinds(error))
    }

    private static func isPermissionDenied(_ error: Error?) -> Bool {
        return kinds(error).contains("firestore:PERMISSION_DENIED")
    }

    /** gRPC's status names, which Firestore's error codes are (FIRFirestoreErrorCode). */
    private static let FIRESTORE_CODES = [
        "OK", "CANCELLED", "UNKNOWN", "INVALID_ARGUMENT", "DEADLINE_EXCEEDED", "NOT_FOUND", "ALREADY_EXISTS",
        "PERMISSION_DENIED", "RESOURCE_EXHAUSTED", "FAILED_PRECONDITION", "ABORTED", "OUT_OF_RANGE", "UNIMPLEMENTED",
        "INTERNAL", "UNAVAILABLE", "DATA_LOSS", "UNAUTHENTICATED",
    ]

    /**
     * Each error in the chain (NSUnderlyingErrorKey) as "network", "firestore:<code>" or "other": Firestore's errors
     * (domain FIRFirestoreErrorDomain), and as Android's FirebaseNetworkException / IOException the network errors of
     * Auth (FIRAuthErrorDomain 17020) and of URL loading.
     */
    static func kinds(_ error: Error?) -> [String] {
        var out: [String] = []
        var current: NSError? = error.map { $0 as NSError }
        while let e = current, out.count < 10 {
            if e.domain == "FIRFirestoreErrorDomain" {
                out.append("firestore:" + (e.code >= 0 && e.code < FIRESTORE_CODES.count ? FIRESTORE_CODES[e.code] : "CODE_\(e.code)"))
            } else if e.domain == NSURLErrorDomain || (e.domain == "FIRAuthErrorDomain" && e.code == 17020) {
                out.append("network")
            } else {
                out.append("other")
            }
            current = e.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return out
    }

    static func outcomeOfKinds(_ kinds: [String]) -> Outcome {
        return kinds.contains { $0 == "network" || $0 == "firestore:UNAVAILABLE" || $0 == "firestore:DEADLINE_EXCEEDED" }
            ? .NO_CONNECTION : .FAILED
    }

    /** Checks [code] on the codes app (signs in anonymously there for a new code). [onResult] runs on the main thread. */
    static func check(_ code: String, _ onResult: @escaping (Result) -> Void) {
        let entered = code.ktrim()
        if let outcome = precheck(configured: CodesFirebase.isConfigured, code: entered) { onResult(Result(outcome)); return }
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard let auth = CodesFirebase.auth(), let db = CodesFirebase.firestore() else { onResult(Result(.NOT_CONFIGURED)); return }
        let now: () -> Int64 = { NoAdsAccess.codeNow() }
        let saved = SavedCode()
        let isSaved = saved.code == entered && saved.startMillis(entered) != nil
        if auth.currentUser != nil || isSaved {
            check(saved, entered, db, auth.currentUser?.uid, now, onResult)
        } else {
            auth.signInAnonymously { result, error in
                DispatchQueue.main.async {
                    if let user = result?.user {
                        check(saved, entered, db, user.uid, now, onResult)
                    } else {
                        onResult(Result(failureOutcome(error)))
                    }
                }
            }
        }
        #else
        onResult(Result(.NOT_CONFIGURED))
        #endif
    }

    #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
    private static func check(_ saved: SavedCode, _ entered: String, _ db: Firestore, _ uid: String?,
                              _ now: @escaping () -> Int64, _ onResult: @escaping (Result) -> Void) {
        let appIds = [TripleShotStoreConfig.ACCESS_CODE_APP_ID]
        let start = saved.startMillis(entered)
        let existing = saved.code == entered && start != nil
        TokenRedemption(db, now).redeem(appIds: appIds, code: entered, uid: uid, existingCode: saved.code,
                                        localStartMillis: start) { receipt, error in
            if let receipt = receipt {
                saved.save(receipt)
                onResult(Result(.ACCEPTED, receipt))
                return
            }
            let reason = TokenRedemption.rejectedReason(error)
            if reason == .INVALID && existing {
                confirmOnServer(db, appIds, entered, start, now, onResult)
            } else if let reason = reason {
                onResult(Result(outcomeOf(reason)))
            } else if !existing && isPermissionDenied(error) {
                redeemUncounted(saved, db, appIds, entered, now, onResult)
            } else {
                onResult(Result(failureOutcome(error)))
            }
        }
    }

    private static func query(_ db: Firestore, _ appIds: [String], _ code: String) -> Query {
        var unique: [String] = []
        for id in appIds where !unique.contains(id) { unique.append(id) }
        return db.collection(TokenRedemption.COLLECTION).whereField("token", isEqualTo: code).whereField("app_id", in: unique).limit(to: 2)
    }

    /** The saved code was not found in the device's copy: only the server's answer refuses it. */
    private static func confirmOnServer(_ db: Firestore, _ appIds: [String], _ code: String, _ start: Int64?,
                                        _ now: @escaping () -> Int64, _ onResult: @escaping (Result) -> Void) {
        query(db, appIds, code).getDocuments(source: .server) { found, error in
            guard let found = found else { onResult(Result(failureOutcome(error))); return }
            if found.documents.count != 1 { onResult(Result(.INVALID)); return }
            let doc = found.documents[0]
            let failure = (try? TokenRedemption.decide(doc.data(), exists: true, code: code, appIds: appIds,
                                                       alreadyRedeemed: true, start: start, time: now()))?.failure
            onResult(Result(failure.map(outcomeOf) ?? .FAILED))
        }
    }

    /**
     * The server refused to count a new code (PERMISSION_DENIED): decides with the server's copy of the code. A valid
     * code without a limit removes the ads; a limited one cannot be counted, so it does not, and the player is told it
     * is a problem on our side.
     */
    private static func redeemUncounted(_ saved: SavedCode, _ db: Firestore, _ appIds: [String], _ code: String,
                                        _ now: @escaping () -> Int64, _ onResult: @escaping (Result) -> Void) {
        query(db, appIds, code).getDocuments(source: .server) { found, error in
            guard let found = found else { onResult(Result(failureOutcome(error))); return }
            if found.documents.count != 1 { onResult(Result(.INVALID)); return }
            let doc = found.documents[0]
            let data = doc.data()
            let time = now()
            guard let terms = try? TokenRedemption.terms(data),
                  let decision = try? TokenRedemption.decide(data, exists: true, code: code, appIds: appIds,
                                                             alreadyRedeemed: false, start: nil, time: time) else {
                onResult(Result(.FAILED))
                return
            }
            if let failure = decision.failure {
                onResult(Result(outcomeOf(failure)))
            } else if terms.maxUses > 0 {
                onResult(Result(.SETUP_PROBLEM))
            } else {
                let receipt = TokenRedemption.Receipt(
                    token: TokenRedemption.token(data, code: code, terms: terms, time: time), documentId: doc.documentID,
                    startedAtMillis: time, daysLeft: decision.daysLeft, lifetime: terms.lifetime
                )
                saved.save(receipt)
                onResult(Result(.ACCEPTED, receipt, counted: false))
            }
        }
    }
    #endif
}
