import Foundation

// Android app/build.gradle.kts (cc31da2): the build fields of "No ads", in one place.
//
// The other two places the owner fills in are project.yml, target MinikTripleShot:
// - MINIK_ADS_APPLICATION_IDENTIFIER / MINIK_INTERSTITIAL_AD_UNIT_IDENTIFIER: the AdMob ids (Google's TEST ids now);
// - TRIPLE_SHOT_CODES_FIREBASE_PLIST_PATH: easycallandanswer's GoogleService-Info.plist of this app (empty now).
enum TripleShotStoreConfig {
    // ===== App Store products that remove the ads (App Store Connect product ids, as Google Play's) =====
    /** Auto-renewable subscription, one month, in its own subscription group. */
    static let SUBSCRIPTION_PRODUCT_ID = "basketball_monthly"
    /** Non-consumable: no ads forever. */
    static let FULL_ACCESS_PRODUCT_ID = "basketball_full_access"

    // ===== Access codes ("I have a code"): Firestore of the Firebase project easycallandanswer =====
    /** Basketball's number among the apps in access_tokens.app_id. */
    static let ACCESS_CODE_APP_ID = "12"
    static let CODES_FIREBASE_PROJECT_ID = "easycallandanswer"
    /** The name the build gives easycallandanswer's plist inside the app (project.yml "Copy the access-code plist"). */
    static let CODES_FIREBASE_PLIST_RESOURCE = "CodesGoogleService-Info"
    /**
     * Codes of the game's own (Firestore access_tokens) in the No ads window. Off on iOS: App Review 3.1.1 allows no
     * unlock codes outside the App Store, so, as Minik Plus (docs/minik-plus-paywall-ios.md), iOS takes App Store
     * offer codes instead ([REDEEMS_APP_STORE_OFFER_CODES]). False also skips the launch check of a saved code.
     * Android keeps the Firebase codes.
     */
    static let OFFERS_ACCESS_CODES = false
    /** "I have a code" opens Apple's offer-code sheet (codes made in App Store Connect for the two products). */
    static let REDEEMS_APP_STORE_OFFER_CODES = true

    // ===== Apple 3.1.2: the links that go with the monthly plan =====
    /** Apple's standard licence agreement (EULA): the game has no terms of its own. */
    static let TERMS_OF_USE_URL = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
    /** Apple's page of the account's subscriptions, if the in-app sheet cannot open. */
    static let MANAGE_SUBSCRIPTIONS_URL = "https://apps.apple.com/account/subscriptions"
}
