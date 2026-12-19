import Foundation

/// Android ParentEmailStore: what the app remembers about the parents' email offer, only two flags,
/// never the address. Kept for the whole device (the offer is for the grown-up, not for one child), so
/// these keys are not in ChildProfileStoredKey.learnerKeys.
struct ParentEmailStore {
    static let offerShownKey = "minik.parent-email.v1.offer-shown-after-trial"
    static let signedUpKey = "minik.parent-email.v1.signed-up"

    let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    var state: ParentEmailRules.State {
        ParentEmailRules.State(
            offerShown: userDefaults.bool(forKey: Self.offerShownKey),
            signedUp: userDefaults.bool(forKey: Self.signedUpKey)
        )
    }

    func markOfferShown() {
        userDefaults.set(true, forKey: Self.offerShownKey)
    }

    func markSignedUp() {
        userDefaults.set(true, forKey: Self.signedUpKey)
    }
}
