import Foundation
#if canImport(FirebaseFirestore)
#if canImport(FirebaseCore)
import FirebaseCore
#endif
import FirebaseFirestore
#endif

// Port of billing/TokenRedemption.kt (Android cc31da2): the code server's redemption, copied there from subscriptionlib
// so it runs on the game's second Firestore ([CodesFirebase]). First claims and counters are committed together before
// access is granted.
//
// iOS: a Firestore document is its data dictionary (DocumentSnapshot.data()); Kotlin's getBoolean / getLong / getString
// / getDate become [bool] / [long] / [string] / [millis] below, and a field of the wrong type fails the check like the
// Kotlin getters' exceptions. This file never imports StoreKit (both frameworks name a type Transaction).

/** One access code document of easycallandanswer's access_tokens (subscriptionlib's AccessToken, without its UI). */
struct AccessToken: Equatable {
    let token: String
    let maxUses: Int64
    let tokensAlreadyUsed: Int64
    let createdAt: Date
    let expiresAt: Date
    let active: Bool
    let usedBy: [String]
    let accessType: String
    let appId: String
}

final class TokenRedemption {
    struct Receipt: Equatable {
        let token: AccessToken
        let documentId: String
        let startedAtMillis: Int64
        let daysLeft: Int64
        let lifetime: Bool
    }

    /** The code server's own "no" (Kotlin `class Rejected(reason) : Exception(reason.name)`). */
    struct Rejected: Error {
        let reason: TokenPolicy.Failure
    }

    /** A field of the code's document has another type than the rules expect (Kotlin's getters throw). */
    struct WrongField: Error {
        let field: String
    }

    static let COLLECTION = "access_tokens"
    /** The NSError a Firestore transaction carries a [Rejected] in. */
    static let REJECTED_DOMAIN = "TripleShot.TokenRedemption.Rejected"

    // MARK: Fields

    static func bool(_ data: [String: Any], _ field: String) throws -> Bool? {
        guard let value = data[field], !(value is NSNull) else { return nil }
        guard let flag = value as? Bool else { throw WrongField(field: field) }
        return flag
    }

    static func long(_ data: [String: Any], _ field: String) throws -> Int64? {
        guard let value = data[field], !(value is NSNull) else { return nil }
        guard let number = value as? NSNumber else { throw WrongField(field: field) }
        return number.int64Value
    }

    static func string(_ data: [String: Any], _ field: String) throws -> String? {
        guard let value = data[field], !(value is NSNull) else { return nil }
        guard let text = value as? String else { throw WrongField(field: field) }
        return text
    }

    /** Kotlin `getDate(field)?.time`: a Firestore Timestamp (or a Date) in milliseconds. */
    static func millis(_ data: [String: Any], _ field: String) throws -> Int64? {
        guard let value = data[field], !(value is NSNull) else { return nil }
        #if canImport(FirebaseFirestore)
        if let stamp = value as? Timestamp { return stamp.seconds &* 1000 &+ Int64(stamp.nanoseconds / 1_000_000) }
        #endif
        if let date = value as? Date { return Int64((date.timeIntervalSince1970 * 1000).rounded(.down)) }
        throw WrongField(field: field)
    }

    static func terms(_ data: [String: Any]) throws -> TokenPolicy.Terms {
        return TokenPolicy.Terms(
            active: try bool(data, "is_active") ?? false,
            lifetime: try bool(data, "already_installed_stays_with_token_always") ?? false,
            accessType: try string(data, "access_type") ?? "basic",
            expiresAtMillis: try millis(data, "expires_at"),
            freeDays: try long(data, "num_of_free_days_from_entering_token") ?? 0,
            maxUses: try long(data, "max_uses_per_token") ?? 0,
            used: try long(data, "num_of_tokens_already_used") ?? 0
        )
    }

    static func token(_ data: [String: Any], code: String, terms: TokenPolicy.Terms, time: Int64) -> AccessToken {
        let created: Int64? = (try? millis(data, "created_at")) ?? nil
        return AccessToken(
            token: code, maxUses: terms.maxUses, tokensAlreadyUsed: terms.used,
            createdAt: Date(timeIntervalSince1970: Double(created ?? time) / 1000),
            expiresAt: terms.expiresAtMillis.map { Date(timeIntervalSince1970: Double($0) / 1000) } ?? Date.distantFuture,
            active: terms.active,
            usedBy: (data["used_by"] as? [Any])?.compactMap { $0 as? String } ?? [],
            accessType: terms.accessType, appId: (data["app_id"] as? String) ?? ""
        )
    }

    /** The code is this game's and the one entered (else INVALID), then the code server's rules. */
    static func decide(_ data: [String: Any]?, exists: Bool, code: String, appIds: [String], alreadyRedeemed: Bool,
                       start: Int64?, time: Int64) throws -> TokenPolicy.Decision {
        guard exists, let data = data, (data["token"] as? String) == code,
              let appId = data["app_id"] as? String, appIds.contains(appId) else {
            return TokenPolicy.Decision(failure: .INVALID)
        }
        return TokenPolicy.evaluate(terms: try terms(data), alreadyRedeemed: alreadyRedeemed, startMillis: start, nowMillis: time)
    }

    static func receipt(_ data: [String: Any]?, exists: Bool, documentId: String, code: String, appIds: [String],
                        claimed: Bool, start: Int64?, time: Int64) throws -> Receipt {
        let decision = try decide(data, exists: exists, code: code, appIds: appIds, alreadyRedeemed: claimed, start: start, time: time)
        if let failure = decision.failure { throw Rejected(reason: failure) }
        let fields = data ?? [:]
        let terms = try TokenRedemption.terms(fields)
        return Receipt(token: token(fields, code: code, terms: terms, time: time), documentId: documentId,
                       startedAtMillis: start ?? time, daysLeft: decision.daysLeft, lifetime: terms.lifetime)
    }

    /** The [Rejected] reason in [error] or its causes (a Firestore transaction hands it back as an NSError). */
    static func rejectedReason(_ error: Error?) -> TokenPolicy.Failure? {
        var current: Error? = error
        var depth = 0
        while let e = current, depth < 10 {
            if let rejected = e as? Rejected { return rejected.reason }
            let ns = e as NSError
            if ns.domain == REJECTED_DOMAIN { return TokenPolicy.Failure(rawValue: ns.code) }
            current = ns.userInfo[NSUnderlyingErrorKey] as? Error
            depth += 1
        }
        return nil
    }

    static func rejectedError(_ reason: TokenPolicy.Failure) -> NSError {
        return NSError(domain: REJECTED_DOMAIN, code: reason.rawValue, userInfo: [NSLocalizedDescriptionKey: "\(reason)"])
    }

    #if canImport(FirebaseFirestore)
    private let db: Firestore
    private let now: () -> Int64

    init(_ db: Firestore, _ now: @escaping () -> Int64 = { ASystem.currentTimeMillis() }) {
        self.db = db
        self.now = now
    }

    func redeem(appIds: [String], code: String, uid: String?, existingCode: String?, localStartMillis: Int64?,
                onResult: @escaping (Receipt?, Error?) -> Void) {
        let entered = code.ktrim()
        if entered.isEmpty { onResult(nil, Rejected(reason: .INVALID)); return }
        let existing = existingCode == entered && localStartMillis != nil
        var unique: [String] = []
        for id in appIds where !unique.contains(id) { unique.append(id) }
        let now = self.now
        let db = self.db
        db.collection(TokenRedemption.COLLECTION).whereField("token", isEqualTo: entered)
            .whereField("app_id", in: unique).limit(to: 2)
            .getDocuments(source: existing ? .default : .server) { found, error in
                guard let found = found else { onResult(nil, error); return }
                if found.documents.count != 1 {
                    onResult(nil, Rejected(reason: .INVALID)); return
                }
                let document = found.documents[0]
                if existing {
                    // Accepted installations keep their start date and never consume another slot.
                    do {
                        let accepted = try TokenRedemption.receipt(document.data(), exists: true, documentId: document.documentID,
                                                                   code: entered, appIds: appIds, claimed: true,
                                                                   start: localStartMillis, time: now())
                        onResult(accepted, nil)
                    } catch {
                        onResult(nil, error)
                    }
                    return
                }
                guard let uid = uid, !uid.kotlinIsBlank else {
                    onResult(nil, NSError(domain: "TripleShot.TokenRedemption", code: 1, userInfo: [
                        NSLocalizedDescriptionKey: "A signed-in user is required for a new redemption"]))
                    return
                }
                let tokenRef = document.reference
                let claimRef = tokenRef.collection("claims").document(uid)
                db.runTransaction({ transaction, errorPointer -> Any? in
                    do {
                        let fresh = try transaction.getDocument(tokenRef)
                        let claim = try transaction.getDocument(claimRef)
                        let claimData = claim.data() ?? [:]
                        let claimed = (claimData["used_claimed"] as? Bool) == true
                        let start: Int64? = claimed ? ((try? TokenRedemption.millis(claimData, "created_at")) ?? localStartMillis) : nil
                        let freshData = fresh.data()
                        // Swift: no `try` inside the right side of && (an autoclosure); the same short-circuit order.
                        if claimed && start == nil {
                            let terms = try TokenRedemption.terms(freshData ?? [:])
                            if !terms.lifetime { throw Rejected(reason: .INVALID) }
                        }
                        let accepted = try TokenRedemption.receipt(freshData, exists: fresh.exists, documentId: fresh.documentID,
                                                                   code: entered, appIds: appIds, claimed: claimed,
                                                                   start: start, time: now())
                        if !claimed {
                            transaction.setData(["used_claimed": true, "created_at": FieldValue.serverTimestamp()],
                                                forDocument: claimRef, merge: true)
                            transaction.updateData(["num_of_tokens_already_used": FieldValue.increment(Int64(1))],
                                                   forDocument: tokenRef)
                        }
                        return ReceiptBox(accepted)
                    } catch let rejected as Rejected {
                        errorPointer?.pointee = TokenRedemption.rejectedError(rejected.reason)
                        return nil
                    } catch {
                        errorPointer?.pointee = error as NSError
                        return nil
                    }
                }, completion: { result, error in
                    if let box = result as? ReceiptBox { onResult(box.receipt, nil) } else { onResult(nil, error) }
                })
            }
    }
    #endif
}

/** A Receipt through Firestore's `Any?` transaction result. */
private final class ReceiptBox {
    let receipt: TokenRedemption.Receipt
    init(_ receipt: TokenRedemption.Receipt) { self.receipt = receipt }
}
