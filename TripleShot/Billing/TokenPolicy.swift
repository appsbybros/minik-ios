import Foundation

// Port of billing/TokenPolicy.kt (Android cc31da2), statement by statement: the code server's rules for one access
// code, copied there from subscriptionlib's TokenPolicy. Redemption deadlines and access duration are independent;
// lifetime is an explicit flag. Kotlin's Long arithmetic wraps on overflow; the wrapping operators keep that.
enum TokenPolicy {
    static let FREE_FOREVER: Int64 = -10000
    private static let DAY_MS: Int64 = 86_400_000

    struct Terms: Equatable {
        var active: Bool
        var lifetime: Bool
        var accessType: String
        var expiresAtMillis: Int64?
        var freeDays: Int64
        var maxUses: Int64 = 0
        var used: Int64 = 0
    }

    enum Failure: Int, Equatable {
        case INVALID, INACTIVE, EXPIRED, LIMIT
    }

    struct Decision: Equatable {
        var daysLeft: Int64 = 0
        var failure: Failure? = nil
    }

    static func evaluate(terms: Terms, alreadyRedeemed: Bool, startMillis: Int64?, nowMillis: Int64) -> Decision {
        if !["basic", "premium"].contains(terms.accessType) || terms.maxUses < 0 || terms.used < 0 {
            return Decision(failure: .INVALID)
        }
        if !terms.active && !(alreadyRedeemed && terms.lifetime) {
            return Decision(failure: .INACTIVE)
        }
        if !alreadyRedeemed, let expires = terms.expiresAtMillis, nowMillis >= expires {
            return Decision(failure: .EXPIRED)
        }
        // Missing/zero limits retain their historical meaning of no configured cap.
        if !alreadyRedeemed && terms.maxUses > 0 && terms.used >= terms.maxUses {
            return Decision(failure: .LIMIT)
        }
        if terms.lifetime { return Decision(daysLeft: FREE_FOREVER) }
        let daysLeft = remainingDays(startMillis: startMillis ?? nowMillis, freeDays: terms.freeDays, nowMillis: nowMillis)
        return daysLeft > 0 ? Decision(daysLeft: daysLeft) : Decision(failure: .EXPIRED)
    }

    static func remainingDays(startMillis: Int64, freeDays: Int64, nowMillis: Int64) -> Int64 {
        if freeDays <= 0 { return 0 }
        let duration = freeDays > Int64.max / DAY_MS ? Int64.max : freeDays &* DAY_MS
        let expires = startMillis > Int64.max &- duration ? Int64.max : startMillis &+ duration
        if nowMillis >= expires { return 0 }
        let remaining = (nowMillis < 0 && expires > Int64.max &+ nowMillis) ? Int64.max : expires &- nowMillis
        return min(remaining / DAY_MS + (remaining % DAY_MS == 0 ? 0 : 1), freeDays)
    }
}
