import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ads/AdCadenceTest.kt (Android cc31da2), test by test.
/** The free game's ad rule (owner, 2026-12-29): after a finished game, at most every 4 minutes, not in the first 2. */
final class AdCadenceTests: XCTestCase {
    private let minute: Int64 = 60_000
    private var longAfterStart: Int64 { return 30 * minute }

    private func decide(_ finished: Bool, _ noAds: Bool, _ sinceStart: Int64, _ sinceAd: Int64?) -> AdCadence.Decision {
        return AdCadence.decide(finishedGame: finished, noAdsAccess: noAds, millisSinceColdStart: sinceStart, millisSinceLastAd: sinceAd)
    }

    func testTheOwnersNumbers() {
        XCTAssertEqual(4 * minute, AdCadence.MIN_MILLIS_BETWEEN_ADS)
        XCTAssertEqual(2 * minute, AdCadence.QUIET_MILLIS_AFTER_COLD_START)
    }

    func testAFinishedGameShowsAnAd() {
        XCTAssertEqual(.SHOW, decide(true, false, longAfterStart, nil))
        XCTAssertEqual(.SHOW, decide(true, false, longAfterStart, 10 * minute))
    }

    func testOnlyAfterAFinishedGame() {
        // Leaving a match in the middle, opening a screen from Home, starting the first game: never an ad.
        XCTAssertEqual(.NO_FINISHED_GAME, decide(false, false, longAfterStart, nil))
    }

    func testNeverWithNoAdsAccess() {
        XCTAssertEqual(.NO_ADS_ACCESS, decide(true, true, longAfterStart, nil))
        XCTAssertEqual(.NO_ADS_ACCESS, decide(false, true, 0, 0))
    }

    func testNoneInTheFirstTwoMinutesAfterAColdStart() {
        XCTAssertEqual(.COLD_START, decide(true, false, 0, nil))
        XCTAssertEqual(.COLD_START, decide(true, false, 2 * minute - 1, nil))
        XCTAssertEqual(.SHOW, decide(true, false, 2 * minute, nil))
    }

    func testAtMostOneEveryFourMinutes() {
        XCTAssertEqual(.TOO_SOON, decide(true, false, longAfterStart, 0))
        XCTAssertEqual(.TOO_SOON, decide(true, false, longAfterStart, 4 * minute - 1))
        XCTAssertEqual(.SHOW, decide(true, false, longAfterStart, 4 * minute))
    }

    func testTimeSinceTheLastAdTakesTheShorterClock() {
        // Same process: the uptime clock.
        XCTAssertEqual(90_000, AdCadence.millisSinceLastAd(nowElapsed: 100_000, lastElapsed: 10_000, nowWall: 5_000_000, lastWall: 4_000_000))
        // After a restart only the saved wall time is known: closing and reopening never shortens the gap.
        XCTAssertEqual(60_000, AdCadence.millisSinceLastAd(nowElapsed: 1_000, lastElapsed: nil, nowWall: 1_060_000, lastWall: 1_000_000))
        // The wall clock was set back: a saved time in the future is ignored.
        XCTAssertNil(AdCadence.millisSinceLastAd(nowElapsed: 1_000, lastElapsed: nil, nowWall: 1_000_000, lastWall: 2_000_000))
        XCTAssertNil(AdCadence.millisSinceLastAd(nowElapsed: 1_000, lastElapsed: nil, nowWall: 1_000_000, lastWall: nil))
    }

    func testARestartRightAfterAnAdStillWaitsTheFullGap() {
        let since = AdCadence.millisSinceLastAd(nowElapsed: 3 * minute, lastElapsed: nil, nowWall: 3 * minute, lastWall: 0)
        XCTAssertEqual(.TOO_SOON, decide(true, false, 3 * minute, since))
    }

    // MARK: iOS: the ad settings

    /** The adapter accepts only the family settings (Sources/GoogleMobileAdsInterstitialService.swift). */
    func testTheAdConfigurationIsAlwaysFamilySafe() throws {
        let configuration = try XCTUnwrap(GameEndAds.configuration())
        XCTAssertTrue(configuration.isChildDirected)
        XCTAssertTrue(configuration.treatsUserAsUnderAgeOfConsent)
        XCTAssertEqual(configuration.maximumContentRating, .general)
        XCTAssertFalse(configuration.allowsPersonalizedAds)
        XCTAssertTrue(configuration.applicationIdentifier.hasPrefix("ca-app-pub-"))
        XCTAssertTrue(configuration.interstitialAdUnitIdentifier.hasPrefix("ca-app-pub-"))
    }

    func testNoAdIdsMeansNoAds() {
        // A bundle without the Info.plist keys (this test bundle) gives no configuration: the SDK is never started.
        XCTAssertNil(GameEndAds.configuration(Bundle(for: AdCadenceTests.self)))
    }
}
