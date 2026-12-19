import Foundation

/// QA captures of the parents' email offer: launch with
/// `-MinikScreenshotScene minikqa.parentemail.<state>` (after the free week) or
/// `minikqa.parentemail.<state>.parents` (from the Parent Area), with `-AppleLanguages (he)` and so on.
/// The card shows over the hub in a set state; a fake server answers (the network is never used) and
/// the device's flags are not touched. The Parent Area's entry: the existing `parents` scene.
enum ParentEmailQAScene: String, CaseIterable {
    /// The empty form.
    case form
    /// A wrong address: the cause above "I want the gift!".
    case errorEmail = "error.email"
    /// The other causes, above "Try again".
    case errorOffline = "error.offline"
    case errorServer = "error.server"
    case errorLimit = "error.limit"
    case errorRefused = "error.refused"
    /// "Sending…" with the spinner.
    case sending
    /// "Sent!".
    case done

    static let prefix = "minikqa.parentemail"
    static let parentsSuffix = ".parents"
    /// The QA scenes' own flags, emptied at launch.
    static let defaultsSuite = "minik.parent-email.qa"

    struct Setup: Equatable {
        let scene: ParentEmailQAScene
        let place: ParentEmailRules.Place
    }

    static func setup(from value: String) -> Setup? {
        var raw = value
        var place = ParentEmailRules.Place.afterTrial
        if raw.hasSuffix(parentsSuffix) {
            raw = String(raw.dropLast(parentsSuffix.count))
            place = .parentsArea
        }
        guard let scene = ParentEmailQAScene(rawValue: raw) else { return nil }
        return Setup(scene: scene, place: place)
    }

    static var current: Setup? {
        StoreScreenshotScene.value(after: prefix).flatMap { setup(from: $0) }
    }

    /// The offer for a QA launch, already showing the scene; nil on every other launch.
    @MainActor
    static func makeOffer() -> ParentEmailOffer? {
        guard let setup = current, let defaults = UserDefaults(suiteName: defaultsSuite) else { return nil }
        defaults.removePersistentDomain(forName: defaultsSuite)
        let offer = ParentEmailOffer(store: ParentEmailStore(userDefaults: defaults), client: ParentEmailClient.offline)
        let session = offer.present(setup.place)
        switch setup.scene {
        case .form:
            break
        case .errorEmail:
            session.showForQA(email: "parent@example", phase: .form, error: .invalidEmail)
        case .errorOffline:
            session.showForQA(email: "parent@example.com", phase: .form, error: .offline)
        case .errorServer:
            session.showForQA(email: "parent@example.com", phase: .form, error: .server)
        case .errorLimit:
            session.showForQA(email: "parent@example.com", phase: .form, error: .limit)
        case .errorRefused:
            session.showForQA(email: "parent@example.com", phase: .form, error: .refused)
        case .sending:
            session.showForQA(email: "parent@example.com", phase: .sending, error: nil)
        case .done:
            session.showForQA(email: "parent@example.com", phase: .done, error: nil)
        }
        return offer
    }
}
