import Foundation

/// Android ParentEmailDialog's companion: which offer is up, the one sign-up in flight and the two
/// remembered flags. RootView draws the offer's card over everything (ParentEmailOverlay); the
/// Parent Area's entry reads `state` and hides once the parent has signed up.
@MainActor
final class ParentEmailOffer: ObservableObject {
    static let shared: ParentEmailOffer = ParentEmailQAScene.makeOffer() ?? ParentEmailOffer(
        // App Store screenshot captures never reach the network.
        client: StoreScreenshotScene.name == nil ? ParentEmailClient() : ParentEmailClient.offline
    )

    /// The offer on screen, if any.
    @Published private(set) var session: ParentEmailSession?
    @Published private(set) var state: ParentEmailRules.State

    private let store: ParentEmailStore
    private let client: ParentEmailClient
    /// One sign-up at a time, also when the offer is closed and opened again while it runs.
    private var signUpInFlight: Task<ParentEmailRules.Outcome, Never>?

    init(store: ParentEmailStore = ParentEmailStore(), client: ParentEmailClient = ParentEmailClient()) {
        self.store = store
        self.client = client
        self.state = store.state
    }

    /// Right after the free week starts (the grown-up has just passed the check): the offer, once, in
    /// Minik Plus and Minik Plus English. Returns false when it is not shown; the app goes on either
    /// way, and nothing waits for the network.
    @discardableResult
    func showAfterFreeWeek(product: ProductVariant) -> Bool {
        guard ParentEmailRules.offerAfterFreeWeek(enabled: ParentEmailRules.isEnabled(for: product), state: store.state),
              session == nil else { return false }
        store.markOfferShown()
        state = store.state
        present(.afterTrial)
        return true
    }

    /// From the Parent Area (already behind the grown-up check).
    func showFromParentsArea() {
        guard session == nil else { return }
        present(.parentsArea)
    }

    @discardableResult
    func present(_ place: ParentEmailRules.Place) -> ParentEmailSession {
        let shown = ParentEmailSession(place: place, offer: self)
        if let running = signUpInFlight {
            shown.follow(running)
        }
        session = shown
        return shown
    }

    func close(_ closing: ParentEmailSession) {
        if session === closing { session = nil }
    }

    /// The daily "seen" / "skipped" totals (no ids); a failure is dropped.
    func count(_ action: ParentEmailRules.Action, place: ParentEmailRules.Place, context: ParentEmailRequestContext) {
        let json = context.json(action, place: place)
        let client = self.client
        Task { _ = await client.send(json) }
    }

    /// Sends the address, or joins the sign-up already running. A sent sign-up is remembered at once,
    /// even when the card was closed meanwhile.
    func signUp(
        email: String,
        club: Bool,
        place: ParentEmailRules.Place,
        context: ParentEmailRequestContext
    ) -> Task<ParentEmailRules.Outcome, Never> {
        if let running = signUpInFlight { return running }
        let json = context.json(.signup, place: place, email: email, club: club)
        let client = self.client
        let task = Task<ParentEmailRules.Outcome, Never> {
            let outcome = await client.send(json)
            self.finishSignUp(outcome)
            return outcome
        }
        signUpInFlight = task
        return task
    }

    private func finishSignUp(_ outcome: ParentEmailRules.Outcome) {
        signUpInFlight = nil
        if outcome == .sent {
            store.markSignedUp()
            state = store.state
        }
    }
}

/// One showing of the offer (Android ParentEmailDialog's state): the form, sending, or sent.
@MainActor
final class ParentEmailSession: ObservableObject {
    enum Phase: Equatable {
        case form
        case sending
        case done
    }

    let place: ParentEmailRules.Place
    @Published var email = ""
    @Published var club = false
    @Published private(set) var phase: Phase = .form
    /// The cause of the last failure, shown right above the button.
    @Published private(set) var error: ParentEmailRules.Outcome?

    private weak var offer: ParentEmailOffer?
    private var seenCounted = false
    private var left = false

    init(place: ParentEmailRules.Place, offer: ParentEmailOffer) {
        self.place = place
        self.offer = offer
    }

    var isAfterTrial: Bool { place == .afterTrial }

    /// The send button's words: "Sending…", "Try again" after a failure (not after a wrong address),
    /// otherwise "I want the gift!".
    var sendTitle: SendTitle {
        if phase == .sending { return .sending }
        if let error, error != .invalidEmail, error != .sent { return .retry }
        return .send
    }

    enum SendTitle: Equatable {
        case send
        case sending
        case retry
    }

    /// Counted once, when the offer first appears (a daily total on the server, no ids).
    func appeared(context: ParentEmailRequestContext) {
        guard !seenCounted else { return }
        seenCounted = true
        offer?.count(.seen, place: place, context: context)
    }

    /// Android maxLength 254; typing again hides "check the email address".
    func emailChanged() {
        if email.count > ParentEmailRules.maxEmail {
            email = String(email.prefix(ParentEmailRules.maxEmail))
        }
        if error == .invalidEmail { error = nil }
    }

    /// Returns false when the address is not an address (the field takes the focus again).
    @discardableResult
    func send(context: ParentEmailRequestContext) -> Bool {
        guard phase == .form, let offer else { return true }
        guard let address = ParentEmailRules.cleanEmail(email) else {
            error = .invalidEmail
            return false
        }
        error = nil
        follow(offer.signUp(email: address, club: club, place: place, context: context))
        return true
    }

    /// Shows "Sending…" until the sign-up answers, then "Sent!" or the cause above "Try again".
    func follow(_ task: Task<ParentEmailRules.Outcome, Never>) {
        phase = .sending
        Task {
            let outcome = await task.value
            self.phase = outcome == .sent ? .done : .form
            self.error = outcome == .sent ? nil : outcome
        }
    }

    /// "Skip" (counted) or the done button; the app goes on where it was.
    func leave(skipped: Bool, context: ParentEmailRequestContext) {
        guard !left else { return }
        left = true
        if skipped { offer?.count(.skipped, place: place, context: context) }
        offer?.close(self)
    }

    /// QA scenes only (ParentEmailQAScene): the card in a set state.
    func showForQA(email: String, phase: Phase, error: ParentEmailRules.Outcome?) {
        self.email = email
        self.phase = phase
        self.error = error
    }
}
