import Foundation

// Port of ads/GameEndAds.kt (Android cc31da2).
//
// The free game's only ad: an AdMob interstitial after a finished game ([AdCadence] decides when). No banners: they
// would cover the court.
//
// Family-safe and never personalized, as on Android and in the Minik apps: the shared adapter
// (Sources/GoogleMobileAdsInterstitialService.swift) refuses any configuration that is not child-directed,
// under-age-of-consent, rated G and non-personalized, and sets the SDK's request configuration to the child treatment,
// the G rating and personalization disabled (iOS's npa=1). The app never asks for tracking permission and never reads
// the advertising identifier, so no ATT prompt is needed. A player with no-ads access never starts the ads SDK.
//
// The game tells [gameFinished] when a result appears; every way out of a result goes through [afterGame], which shows
// the ad first when it may (and a loaded one exists) and then continues. If no ad is ready, the game just continues.
//
// iOS differences (the shared adapter, not Android's InterstitialAd):
// - The ids come from the Info.plist (GADApplicationIdentifier and MinikInterstitialAdUnitIdentifier), set in ONE
//   place: project.yml, target MinikTripleShot, MINIK_ADS_APPLICATION_IDENTIFIER / MINIK_INTERSTITIAL_AD_UNIT_IDENTIFIER.
// - The adapter loads the next ad itself as soon as one closes or fails, and reports no load error codes. A failed
//   load is asked again after 15 s, 30 s and 60 s, then every 5 minutes (Android: 15/30/60 s, and 5 minutes after
//   "no fill" only).
// - With no ad loaded, the adapter's presentation asks for one and answers "unavailable" without showing anything;
//   [preload] uses that only while no other load can be running, so an ad never opens outside [afterGame].
// - No ads in unit tests and App Store screenshot captures (Android: none in instrumented tests).
enum GameEndAds {
    private static let TAG = "GameEndAds"
    private static let PREFS = "swish_ads"
    private static let KEY_LAST_AD_WALL = "last_ad_wall_millis"
    private static let NO_FILL_COOLDOWN_MS: Int64 = 5 * 60_000
    /** The ad screen must open within this time, or the game continues without it. */
    private static let SHOW_TIMEOUT_MS: Int64 = 5_000
    /** After an ad closes the adapter loads the next one itself; [preload] stays out of the way meanwhile. */
    private static let ADAPTER_RELOAD_GRACE_MS: Int64 = 60_000

    private static let main = AHandler(ALooper.getMainLooper())
    private static var coldStartElapsed = ASystemClock.elapsedRealtime()
    private static var lastShownElapsed: Int64? = nil
    private static var lastClosedElapsed: Int64? = nil
    private static var finishedGame = false
    private static let service: any MinikInterstitialAdService = ProductionMinikInterstitialAdServiceFactory.make()
    private static var loading = false
    private static var sdkStarted = false
    private static var showing = false
    private static var retryCount = 0
    private static var retryScheduled = false
    private static var cooldownUntil: Int64 = 0

    /** False in unit tests (the test host is the app) and App Store captures: an ad would cover the screens. */
    private static var enabled = true

    /** One way out of a result: [proceed] runs once, after the ad or without it. */
    private final class Exit {
        private let proceed: () -> Void
        private var continued = false
        var opened = false
        init(_ proceed: @escaping () -> Void) { self.proceed = proceed }
        func continueOnce() {
            if continued { return }
            continued = true
            GameEndAds.showing = false
            proceed()
        }
    }

    /** Called once at launch (TripleShotApp.onCreate): the cold start the quiet time counts from. */
    static func onColdStart() {
        coldStartElapsed = ASystemClock.elapsedRealtime()
        enabled = !runningTests() && !TripleShotScreenshot.isActive
        if enabled && !NoAdsAccess.hasNoAds() { start() }
    }

    /** A game's result is on screen: the next way out of it may show an ad. */
    static func gameFinished() {
        finishedGame = true
    }

    /**
     * The player leaves a result (or any screen: then nothing happens). Shows the ad when [AdCadence] allows and one
     * is loaded, and runs [proceed] once it is closed; otherwise runs [proceed] at once (after the adapter's quick
     * "is one loaded?" answer). While an ad is open, a second tap is ignored: the ad's own closing continues.
     */
    static func afterGame(_ activity: AActivity, _ proceed: @escaping () -> Void) {
        if showing { return }
        let finished = finishedGame
        finishedGame = false
        let decision = AdCadence.decide(
            finishedGame: finished,
            noAdsAccess: NoAdsAccess.hasNoAds(),
            millisSinceColdStart: ASystemClock.elapsedRealtime() - coldStartElapsed,
            millisSinceLastAd: millisSinceLastAd()
        )
        if finished { ALog.i(TAG, "After a finished game: \(decision)") }
        if decision != .SHOW || !enabled {
            if decision != .NO_ADS_ACCESS && enabled { start(); preload() }
            proceed()
            return
        }
        if !sdkStarted || loading {
            // Not loaded yet (the SDK is starting, or a load is on its way): never wait for it.
            start()
            proceed()
            return
        }
        showing = true
        let exit = Exit(proceed)
        let adService = service
        Task { @MainActor in
            guard await adService.isInterstitialReady() else {
                // Not loaded (offline, no fill, still loading): never wait for it.
                exit.continueOnce()
                preload()
                return
            }
            main.postDelayed({ if !exit.opened { exit.continueOnce() } }, SHOW_TIMEOUT_MS)
            let result = await adService.presentInterstitial()
            if result == .presented {
                exit.opened = true
                markShown()
                await adService.waitUntilDismissed()
                lastClosedElapsed = ASystemClock.elapsedRealtime()
            } else {
                ALog.w(TAG, "Ad failed to show: \(result)")
                lastClosedElapsed = ASystemClock.elapsedRealtime()
            }
            exit.continueOnce()
        }
    }

    /** The player removed the ads: a loaded ad is never shown (AdCadence answers NO_ADS_ACCESS first). */
    static func onNoAdsAccessChanged(_ hasNoAds: Bool) {
        if !hasNoAds && enabled { start() }
    }

    /** Starts the ads SDK (once), with the family settings, and loads the first ad. */
    private static func start() {
        if sdkStarted || !enabled { return }
        guard let configuration = configuration() else {
            ALog.w(TAG, "No ad ids in the Info.plist: no ads")
            return
        }
        sdkStarted = true
        loading = true
        let adService = service
        Task { @MainActor in
            let loaded = await adService.configure(configuration)
            loading = false
            if loaded { retryCount = 0 } else { scheduleRetry() }
        }
    }

    /**
     * The adapter's configuration from the Info.plist: Google's test ids until the owner's (project.yml), always
     * child-directed, under the age of consent, rated G and never personalized.
     */
    static func configuration(_ bundle: Bundle = .main) -> MinikAdProviderConfiguration? {
        let application = ((bundle.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String) ?? "").ktrim()
        let unit = ((bundle.object(forInfoDictionaryKey: "MinikInterstitialAdUnitIdentifier") as? String) ?? "").ktrim()
        if application.isEmpty || unit.isEmpty || application.hasPrefix("$(") || unit.hasPrefix("$(") { return nil }
        return MinikAdProviderConfiguration(
            applicationIdentifier: application,
            interstitialAdUnitIdentifier: unit,
            isChildDirected: true,
            treatsUserAsUnderAgeOfConsent: true,
            maximumContentRating: .general,
            allowsPersonalizedAds: false
        )
    }

    private static func preload() {
        if !sdkStarted || loading || !enabled { return }
        let now = ASystemClock.elapsedRealtime()
        if now < cooldownUntil { return }
        if let closed = lastClosedElapsed, now - closed < ADAPTER_RELOAD_GRACE_MS { return }
        if NoAdsAccess.hasNoAds() { return }
        loading = true
        let adService = service
        Task { @MainActor in
            if await adService.isInterstitialReady() {
                loading = false
                retryCount = 0
                return
            }
            // Nothing is loaded and no other load runs: the adapter asks for an ad and shows nothing.
            _ = await adService.presentInterstitial()
            let ready = await adService.isInterstitialReady()
            loading = false
            if ready { retryCount = 0 } else { scheduleRetry() }
        }
    }

    private static func scheduleRetry() {
        if retryScheduled { return }
        retryScheduled = true
        let delay: Int64
        switch retryCount {
        case 0: delay = 15_000
        case 1: delay = 30_000
        case 2: delay = 60_000
        default: delay = NO_FILL_COOLDOWN_MS
        }
        retryCount = min(retryCount + 1, 10)
        main.postDelayed({ retryScheduled = false; preload() }, delay)
    }

    private static func markShown() {
        lastShownElapsed = ASystemClock.elapsedRealtime()
        getSharedPreferences(PREFS, MODE_PRIVATE).edit().putLong(KEY_LAST_AD_WALL, ASystem.currentTimeMillis()).apply()
    }

    private static func millisSinceLastAd() -> Int64? {
        let prefs = getSharedPreferences(PREFS, MODE_PRIVATE)
        let lastWall: Int64? = prefs.contains(KEY_LAST_AD_WALL) ? prefs.getLong(KEY_LAST_AD_WALL, 0) : nil
        return AdCadence.millisSinceLastAd(nowElapsed: ASystemClock.elapsedRealtime(), lastElapsed: lastShownElapsed,
                                           nowWall: ASystem.currentTimeMillis(), lastWall: lastWall)
    }

    /** The unit tests run inside the app (TripleShotTests is hosted in MinikTripleShot). */
    private static func runningTests() -> Bool {
        return ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil || NSClassFromString("XCTestCase") != nil
    }
}
