import Foundation

// Port of ads/AdCadence.kt (Android cc31da2), statement by statement.
//
// When the free game may show an ad (owner, 2026-12-29). One interstitial after a FINISHED game of any mode, when the
// player leaves its result (to the menu, or to the next game); never during a match or while a question is open
// (the only place that asks is the result's exit). Pure logic, unit-tested (Tests/TripleShotTests/AdCadenceTests.swift).
enum AdCadence {
    /** At most one ad every 4 minutes. */
    static let MIN_MILLIS_BETWEEN_ADS: Int64 = 4 * 60_000

    /** No ad in the first 2 minutes after a cold start of the app. */
    static let QUIET_MILLIS_AFTER_COLD_START: Int64 = 2 * 60_000

    enum Decision: Equatable {
        /** Show the ad (if one is loaded; otherwise the game just continues). */
        case SHOW
        /** The player has no-ads access: the monthly plan, the one-time purchase or a valid code. */
        case NO_ADS_ACCESS
        /** The player is not leaving the result of a finished game. */
        case NO_FINISHED_GAME
        /** The app started less than [QUIET_MILLIS_AFTER_COLD_START] ago. */
        case COLD_START
        /** The last ad was shown less than [MIN_MILLIS_BETWEEN_ADS] ago. */
        case TOO_SOON
    }

    static func decide(finishedGame: Bool, noAdsAccess: Bool, millisSinceColdStart: Int64, millisSinceLastAd: Int64?) -> Decision {
        if noAdsAccess { return .NO_ADS_ACCESS }
        if !finishedGame { return .NO_FINISHED_GAME }
        if millisSinceColdStart < QUIET_MILLIS_AFTER_COLD_START { return .COLD_START }
        if let since = millisSinceLastAd, since < MIN_MILLIS_BETWEEN_ADS { return .TOO_SOON }
        return .SHOW
    }

    /**
     * Time since the last ad: the shorter of the uptime clock (same process) and the saved wall clock (after a
     * restart), so closing and reopening the app never shortens the gap. A time in the future (a clock set back) is
     * ignored; null when no ad was shown yet.
     */
    static func millisSinceLastAd(nowElapsed: Int64, lastElapsed: Int64?, nowWall: Int64, lastWall: Int64?) -> Int64? {
        let byUptime = lastElapsed.map { nowElapsed - $0 }.flatMap { $0 >= 0 ? $0 : nil }
        let byWall = lastWall.map { nowWall - $0 }.flatMap { $0 >= 0 ? $0 : nil }
        return [byUptime, byWall].compactMap { $0 }.min()
    }
}
