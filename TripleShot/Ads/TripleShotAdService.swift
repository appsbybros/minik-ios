import Foundation

// The provider types of the shared Google Mobile Ads adapter (Sources/GoogleMobileAdsInterstitialService.swift, which
// this target compiles as one extra source). The Minik apps declare them in Sources/MinikAds.swift, which also holds
// their whole ad policy (ProductVariant, MinikCommerceController, ...) and cannot be compiled here; these are the same
// declarations, word for word, so the adapter compiles unchanged and Sources/ stays as it is for the other apps.
// Triple Shot's policy is its own: AdCadence (when) and GameEndAds (how).

enum MinikAdContentRating: String, Equatable, Sendable {
    case general = "G"
}

struct MinikAdProviderConfiguration: Equatable, Sendable {
    let applicationIdentifier: String
    let interstitialAdUnitIdentifier: String
    let isChildDirected: Bool
    let treatsUserAsUnderAgeOfConsent: Bool
    let maximumContentRating: MinikAdContentRating
    let allowsPersonalizedAds: Bool
}

enum MinikInterstitialPresentationResult: Equatable, Sendable {
    case presented
    case unavailable
    case failed
}

protocol MinikInterstitialAdService: Sendable {
    func configure(_ configuration: MinikAdProviderConfiguration) async -> Bool
    func presentInterstitial() async -> MinikInterstitialPresentationResult
    /// Returns once the presented interstitial has closed (at once when none is on screen).
    func waitUntilDismissed() async
    /// An interstitial is loaded and could be shown now (Android `interstitialAd != null`).
    func isInterstitialReady() async -> Bool
}

extension MinikInterstitialAdService {
    func waitUntilDismissed() async {}
    func isInterstitialReady() async -> Bool { false }
}

actor UnconfiguredMinikInterstitialAdService: MinikInterstitialAdService {
    func configure(_ configuration: MinikAdProviderConfiguration) async -> Bool {
        false
    }

    func presentInterstitial() async -> MinikInterstitialPresentationResult {
        .unavailable
    }
}
