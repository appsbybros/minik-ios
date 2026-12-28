import XCTest
@testable import MinikPlus

/// Android ParentEmailRulesTest (5700e01): when the parents' email offer shows, which addresses pass,
/// what is sent, what each answer means. The real endpoint is never called here.
final class ParentEmailRulesTests: XCTestCase {
    private typealias Rules = ParentEmailRules

    func testTheClubSentenceNeverEndsWithOneWordAlone() {
        XCTAssertEqual("und auch über unsere anderen\u{00A0}Produkte.",
                       MinikPretty.keepingLastTwoWordsTogether("und auch über unsere anderen Produkte."))
        XCTAssertEqual("מוצרים נוספים\u{00A0}שלנו.", MinikPretty.keepingLastTwoWordsTogether("מוצרים נוספים שלנו."))
        XCTAssertEqual("Produkte.", MinikPretty.keepingLastTwoWordsTogether("Produkte."))
    }

    func testTheOfferShowsOnceAfterTheFreeWeekAndStaysInTheParentsAreaUntilSignUp() {
        let fresh = Rules.State(offerShown: false, signedUp: false)
        XCTAssertTrue(Rules.offerAfterFreeWeek(enabled: true, state: fresh))
        XCTAssertFalse(Rules.offerAfterFreeWeek(enabled: false, state: fresh))
        // Seen once (skipped): never again after a free week, still in the Parent Area.
        let skipped = Rules.State(offerShown: true, signedUp: false)
        XCTAssertFalse(Rules.offerAfterFreeWeek(enabled: true, state: skipped))
        XCTAssertTrue(Rules.entryInParentsArea(enabled: true, state: skipped))
        // Signed up (from either place): gone everywhere.
        let done = Rules.State(offerShown: false, signedUp: true)
        XCTAssertFalse(Rules.offerAfterFreeWeek(enabled: true, state: done))
        XCTAssertFalse(Rules.entryInParentsArea(enabled: true, state: done))
        XCTAssertFalse(Rules.entryInParentsArea(enabled: false, state: skipped))
    }

    func testOnlyMinikPlusAndMinikPlusEnglishHaveTheOffer() {
        XCTAssertTrue(Rules.isEnabled(for: .minikPlus))
        XCTAssertTrue(Rules.isEnabled(for: .minikPlusEnglish))
        XCTAssertFalse(Rules.isEnabled(for: .minikMath))
        XCTAssertFalse(Rules.isEnabled(for: .minikPingPong))
    }

    func testOnlyRealLookingAddressesPass() {
        let rlm = "\u{200F}", lrm = "\u{200E}"
        for good in ["a@b.co", "first.last+minik@mail.example.org", rlm + "parent@example.com" + lrm, "  parent@example.com ",
                     "\u{2066}o'brien@example.co.uk\u{2069}"] {
            XCTAssertNotNil(Rules.cleanEmail(good), good)
        }
        XCTAssertEqual("parent@example.com", Rules.cleanEmail(rlm + " parent@example.com" + lrm + " "))
        let bad = ["", "parent", "parent@", "@example.com", "parent@example", "a b@example.com", "a@b@c.com",
                   "a@b..com", "a,b@example.com", "\"a\"@example.com", "<a@example.com>", "a@example.com\nBcc: x@example.com",
                   String(repeating: "x", count: 250) + "@example.com", "הורה@דוגמה.קום", "parent@example.c0m",
                   "parent@-example.com"]
        for value in bad {
            XCTAssertNil(Rules.cleanEmail(value), value)
        }
        // The rule covers the whole text: a final line break fails it (cleanEmail trims it first).
        XCTAssertFalse(Rules.isValidEmail("parent@example.com\n"))
        XCTAssertEqual("parent@example.com", Rules.cleanEmail("parent@example.com\n"))
    }

    func testTheAppAndLanguagesAreSentAsTheServerKnowsThem() {
        XCTAssertEqual("plus", Rules.appCode(.minikPlus))
        XCTAssertEqual("plus-english", Rules.appCode(.minikPlusEnglish))
        XCTAssertEqual("he", Rules.languageCode(tag: "iw"))
        XCTAssertEqual("he", Rules.languageCode(tag: "he-IL"))
        XCTAssertEqual("pt-BR", Rules.languageCode(tag: "pt-BR"))
        XCTAssertEqual("pt-PT", Rules.languageCode(tag: "pt-PT"))
        XCTAssertEqual("ar", Rules.languageCode(tag: "ar"))
        XCTAssertEqual("en", Rules.languageCode(tag: "ja"))
        XCTAssertEqual("en", Rules.languageCode(tag: nil))
        XCTAssertEqual("en", Rules.languageCode(nil))
        XCTAssertEqual("he", Rules.learningCode("iw"))
        XCTAssertEqual("he", Rules.learningCode(LanguageIdentifier.hebrew.rawValue))
        XCTAssertEqual("en", Rules.learningCode("en"))
        XCTAssertEqual("en", Rules.learningCode(nil))
        // Every menu language of the app is one the server knows, sent as itself.
        for locale in InterfaceLocaleID.allCases {
            XCTAssertTrue(Rules.appLanguageCodes.contains(Rules.languageCode(locale)), locale.rawValue)
            XCTAssertEqual(locale.rawValue, Rules.languageCode(locale))
        }
    }

    func testASignUpCarriesTheAddressAndTheBoxAPingCarriesNeither() {
        let signUp = Rules.requestJSON(action: .signup, place: .afterTrial, app: "plus", language: "he", learning: "he",
                                       email: "parent@example.com", club: true)
        XCTAssertEqual(#"{"form":"minik-parent-signup","action":"signup","place":"after_trial","app":"plus","lang":"he","#
            + #""learning":"he","email":"parent@example.com","club":true,"consentVersion":"2026-12-28"}"#, signUp)
        XCTAssertEqual("2026-12-28", Rules.clubConsentVersion)
        let noClub = Rules.requestJSON(action: .signup, place: .parentsArea, app: "plus", language: "en", learning: "en",
                                       email: "p@example.com")
        XCTAssertTrue(noClub.hasSuffix(#""club":false}"#), noClub)
        XCTAssertTrue(noClub.contains(#""place":"parents_area""#), noClub)
        let seen = Rules.requestJSON(action: .seen, place: .afterTrial, app: "plus-english", language: "en", learning: "en",
                                     email: "ignored@example.com", club: true)
        XCTAssertEqual(#"{"form":"minik-parent-signup","action":"seen","place":"after_trial","app":"plus-english","lang":"en","learning":"en"}"#, seen)
        let skipped = Rules.requestJSON(action: .skipped, place: .parentsArea, app: "plus", language: "ar", learning: "he")
        XCTAssertEqual(#"{"form":"minik-parent-signup","action":"skipped","place":"parents_area","app":"plus","lang":"ar","learning":"he"}"#, skipped)
        // Quotes and control characters can never break the request.
        XCTAssertTrue(Rules.requestJSON(action: .signup, place: .afterTrial, app: "plus", language: "he", learning: "he",
                                        email: "a\"b\n").contains(#"a\"b\u000a"#))
        XCTAssertTrue(Rules.requestJSON(action: .signup, place: .afterTrial, app: "plus", language: "he", learning: "he",
                                        email: #"a\b"#).contains(#""a\\b""#))
    }

    func testTheContextNamesTheAppTheMenuLanguageAndTheLearnedLanguage() {
        let context = ParentEmailRequestContext(app: "plus", language: "ru", learning: "he")
        XCTAssertEqual(#"{"form":"minik-parent-signup","action":"seen","place":"parents_area","app":"plus","lang":"ru","learning":"he"}"#,
                       context.json(.seen, place: .parentsArea))
        let english = ParentEmailRequestContext.current(product: .minikPlusEnglish, interfaceLocale: .german)
        XCTAssertEqual("plus-english", english.app)
        XCTAssertEqual("de", english.language)
        XCTAssertEqual("en", english.learning)
    }

    func testEachServerAnswerHasItsOwnMessage() {
        XCTAssertEqual(.sent, Rules.outcomeFor(status: 200, body: #"{"ok":true}"#))
        XCTAssertEqual(.limit, Rules.outcomeFor(status: 429, body: #"{"error":"limit"}"#))
        XCTAssertEqual(.invalidEmail, Rules.outcomeFor(status: 400, body: #"{"error":"email"}"#))
        XCTAssertEqual(.refused, Rules.outcomeFor(status: 401, body: #"{"error":"app"}"#))
        XCTAssertEqual(.refused, Rules.outcomeFor(status: 400, body: #"{"error":"fields"}"#))
        XCTAssertEqual(.server, Rules.outcomeFor(status: 502, body: #"{"error":"send"}"#))
        XCTAssertEqual(.server, Rules.outcomeFor(status: 500, body: nil))
        XCTAssertEqual(.offline, Rules.outcomeFor(urlErrorCode: .notConnectedToInternet))
        XCTAssertEqual(.offline, Rules.outcomeFor(urlErrorCode: .cannotFindHost))
        XCTAssertEqual(.server, Rules.outcomeFor(urlErrorCode: .timedOut))
    }

    func testTheStoreKeepsTwoFlagsAndNeverTheAddress() {
        let suite = "ParentEmailRulesTests.store"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let store = ParentEmailStore(userDefaults: defaults)
        XCTAssertEqual(Rules.State(offerShown: false, signedUp: false), store.state)
        store.markOfferShown()
        XCTAssertEqual(Rules.State(offerShown: true, signedUp: false), store.state)
        store.markSignedUp()
        XCTAssertEqual(Rules.State(offerShown: true, signedUp: true), store.state)
        XCTAssertEqual(Set([ParentEmailStore.offerShownKey, ParentEmailStore.signedUpKey]),
                       Set(defaults.persistentDomain(forName: suite)?.keys.map { $0 } ?? []))
        defaults.removePersistentDomain(forName: suite)
    }

    func testTheQAScenesAreNamedByStateAndPlace() {
        XCTAssertEqual(ParentEmailQAScene.Setup(scene: .form, place: .afterTrial), ParentEmailQAScene.setup(from: "form"))
        XCTAssertEqual(ParentEmailQAScene.Setup(scene: .errorEmail, place: .parentsArea),
                       ParentEmailQAScene.setup(from: "error.email.parents"))
        XCTAssertEqual(ParentEmailQAScene.Setup(scene: .done, place: .parentsArea), ParentEmailQAScene.setup(from: "done.parents"))
        XCTAssertNil(ParentEmailQAScene.setup(from: "error"))
    }

    /// A fake server answers each sign-up; a sent sign-up is remembered, a failure is not, and the
    /// card shows "Try again" after a failure but not after a wrong address.
    @MainActor
    func testASignUpWithAFakeServer() async {
        let suite = "ParentEmailRulesTests.offer"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let answers = FakeAnswers([.server, .sent])
        let offer = ParentEmailOffer(
            store: ParentEmailStore(userDefaults: defaults),
            client: ParentEmailClient(fakeServer: { json in await answers.next(json) })
        )
        XCTAssertTrue(offer.showAfterFreeWeek(product: .minikPlus))
        XCTAssertFalse(offer.showAfterFreeWeek(product: .minikPlus))
        guard let session = offer.session else { return XCTFail("no offer") }
        let context = ParentEmailRequestContext(app: "plus", language: "en", learning: "he")

        session.email = "parent@"
        XCTAssertFalse(session.send(context: context))
        XCTAssertEqual(.invalidEmail, session.error)
        XCTAssertEqual(.send, session.sendTitle)
        session.email = "\u{200F}parent@example.com "
        session.emailChanged()
        XCTAssertNil(session.error)

        XCTAssertTrue(session.send(context: context))
        XCTAssertEqual(.sending, session.phase)
        XCTAssertEqual(.sending, session.sendTitle)
        await waitUntil { session.phase != .sending }
        XCTAssertEqual(.server, session.error)
        XCTAssertEqual(.retry, session.sendTitle)
        XCTAssertFalse(offer.state.signedUp)

        session.club = true
        XCTAssertTrue(session.send(context: context))
        await waitUntil { session.phase != .sending }
        XCTAssertEqual(.done, session.phase)
        await waitUntil { offer.state.signedUp }
        XCTAssertTrue(offer.state.signedUp)
        XCTAssertFalse(Rules.entryInParentsArea(enabled: true, state: offer.state))
        let sent = await answers.received
        XCTAssertEqual(2, sent.count)
        XCTAssertTrue(sent[1].contains(#""email":"parent@example.com","club":true,"consentVersion":"2026-12-28""#), sent[1])
        // The address is never kept.
        let kept = defaults.persistentDomain(forName: suite)?.values.map { "\($0)" } ?? []
        XCTAssertFalse(kept.contains { $0.contains("example.com") })

        session.leave(skipped: false, context: context)
        XCTAssertNil(offer.session)
        defaults.removePersistentDomain(forName: suite)
    }

    @MainActor
    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<100 where !condition() {
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
    }
}

/// The fake server's answers, in order, and the bodies it received ("seen" counts included).
private actor FakeAnswers {
    private var answers: [ParentEmailRules.Outcome]
    private(set) var received: [String] = []

    init(_ answers: [ParentEmailRules.Outcome]) {
        self.answers = answers
    }

    func next(_ json: String) -> ParentEmailRules.Outcome {
        received.append(json)
        return answers.isEmpty ? .sent : answers.removeFirst()
    }
}
