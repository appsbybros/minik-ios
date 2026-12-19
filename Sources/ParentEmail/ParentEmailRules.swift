import Foundation

/// Android ParentEmailRules (5700e01): the parents' "worksheets by email" offer, its rules as plain
/// Swift (unit tested in ParentEmailRulesTests). The offer is shown once, right after a grown-up starts
/// the free week (behind the grown-up check), never as a condition for it; skipping is easy and keeps
/// it in the Parent Area; signing up hides it for good. The address goes to the Firebase function
/// minikParentSignup (Android server/parent-signup, 2bc569f), which emails it to the Minik mailbox and
/// sends the parent a welcome email with printable worksheets. Nothing about the child is sent, and
/// the app never stores the address.
enum ParentEmailRules {
    static let endpoint = "https://europe-west1-easycallandanswer.cloudfunctions.net/minikParentSignup"
    static let formID = "minik-parent-signup"
    /// The version of the club box's wording (parentEmail.club). Change it with the wording, here and
    /// in Android's tools/parent_email_strings.py.
    static let clubConsentVersion = "2026-12-16"
    /// The app languages the server knows (server/parent-signup/functions/handler.mjs APP_LANGUAGES).
    static let appLanguageCodes: Set<String> = ["he", "en", "ar", "de", "es", "fr", "nl", "pt-BR", "pt-PT", "ru", "am"]
    static let maxEmail = 254
    /// Android ParentEmailClient TIMEOUT_MS: 15 seconds to connect and 15 to read.
    static let timeout: TimeInterval = 15

    /// Where the parent met the offer.
    enum Place: String, Equatable, Sendable {
        case afterTrial = "after_trial"
        case parentsArea = "parents_area"
    }

    enum Action: String, Equatable, Sendable {
        case signup
        case seen
        case skipped
    }

    /// How a sign-up ended; each failure has its own message that says the real cause.
    enum Outcome: Equatable, Sendable {
        case sent
        case invalidEmail
        case offline
        case server
        case limit
        case refused
    }

    /// What the app remembers (no address): whether the offer was shown after the free week, and
    /// whether the parent signed up.
    struct State: Equatable, Sendable {
        var offerShown: Bool
        var signedUp: Bool
    }

    /// Android PARENT_EMAIL: on in Minik Plus and Minik Plus English only.
    static func isEnabled(for product: ProductVariant) -> Bool {
        product == .minikPlus || product == .minikPlusEnglish
    }

    /// Right after the free week starts: only once, and never after signing up.
    static func offerAfterFreeWeek(enabled: Bool, state: State) -> Bool {
        enabled && !state.offerShown && !state.signedUp
    }

    /// The Parent Area keeps the offer until the parent signs up.
    static func entryInParentsArea(enabled: Bool, state: State) -> Bool {
        enabled && !state.signedUp
    }

    // MARK: - The address

    private static let label = "[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?"
    // The same rule as the server (handler.mjs validEmail): one @, a domain with a dot and a top-level
    // part of at least two letters; no spaces, quotes, brackets or commas. \A and \z: the whole text,
    // as Kotlin's Regex.matches (ICU's $ would also match before a final line break).
    private static let emailExpression: NSRegularExpression? = try? NSRegularExpression(
        pattern: "\\A[A-Za-z0-9._%+\\-']+@" + label + "(?:\\." + label + ")*\\.[A-Za-z]{2,}\\z"
    )

    static func isValidEmail(_ value: String) -> Bool {
        let length = value.utf16.count
        guard length > 0, length <= maxEmail, !value.contains(".."),
              let expression = emailExpression else { return false }
        let range = NSRange(location: 0, length: length)
        guard let match = expression.firstMatch(in: value, options: [], range: range) else { return false }
        return match.range.location == 0 && match.range.length == length
    }

    /// Invisible direction marks, which phones add when text is copied from right-to-left screens.
    static func isBidiMark(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x200E, 0x200F, 0x202A...0x202E, 0x2066...0x2069:
            return true
        default:
            return false
        }
    }

    /// The typed address, cleaned (direction marks and outer spaces removed), or nil when it is not an
    /// address.
    static func cleanEmail(_ raw: String) -> String? {
        var scalars = String.UnicodeScalarView()
        for scalar in raw.unicodeScalars where !isBidiMark(scalar) {
            scalars.append(scalar)
        }
        let cleaned = String(scalars).trimmingCharacters(in: .whitespacesAndNewlines)
        return isValidEmail(cleaned) ? cleaned : nil
    }

    // MARK: - What is sent

    /// The server's name for this app (Android appCode by flavour: plus, plus-english-only).
    static func appCode(_ product: ProductVariant) -> String {
        product == .minikPlusEnglish ? "plus-english" : "plus"
    }

    /// The app's (menu) language as the server knows it; anything else is sent as English.
    static func languageCode(_ locale: InterfaceLocaleID?) -> String {
        guard let locale, appLanguageCodes.contains(locale.rawValue) else { return "en" }
        return locale.rawValue
    }

    /// The same for a language tag such as "iw", "he-IL" or "pt-PT" (Android languageCode(Locale)).
    static func languageCode(tag: String?) -> String {
        languageCode(tag.flatMap { InterfaceLocaleID(languageTag: $0) })
    }

    /// The language the child learns: Hebrew or English.
    static func learningCode(_ language: String?) -> String {
        let code = language?.lowercased()
        return code == "he" || code == "iw" ? "he" : "en"
    }

    /// The server's answer, by its HTTP status and its error word.
    static func outcomeFor(status: Int, body: String?) -> Outcome {
        if (200...299).contains(status) { return .sent }
        if status == 429 { return .limit }
        if status == 400, body?.contains("\"email\"") == true { return .invalidEmail }
        if (400...499).contains(status) { return .refused }
        return .server
    }

    /// A request that never reached the server. Android: UnknownHostException (no network, the name
    /// could not be looked up) is "offline"; any other failure, a timeout included, is "server".
    static func outcomeFor(urlErrorCode code: URLError.Code) -> Outcome {
        switch code {
        case .notConnectedToInternet, .cannotFindHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff:
            return .offline
        default:
            return .server
        }
    }

    private static func quote(_ text: String) -> String {
        var result = "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"":
                result += "\\\""
            case "\\":
                result += "\\\\"
            default:
                if scalar.value < 0x20 {
                    result += String(format: "\\u%04x", scalar.value)
                } else {
                    result.unicodeScalars.append(scalar)
                }
            }
        }
        result += "\""
        return result
    }

    /// The request body, with Android's field order. A sign-up carries the address and the club box;
    /// "seen" and "skipped" carry neither.
    static func requestJSON(
        action: Action,
        place: Place,
        app: String,
        language: String,
        learning: String,
        email: String? = nil,
        club: Bool = false
    ) -> String {
        var fields: [(String, String)] = [
            ("form", quote(formID)),
            ("action", quote(action.rawValue)),
            ("place", quote(place.rawValue)),
            ("app", quote(app)),
            ("lang", quote(language)),
            ("learning", quote(learning))
        ]
        if action == .signup {
            fields.append(("email", quote(email ?? "")))
            fields.append(("club", club ? "true" : "false"))
            if club { fields.append(("consentVersion", quote(clubConsentVersion))) }
        }
        return "{" + fields.map { quote($0.0) + ":" + $0.1 }.joined(separator: ",") + "}"
    }
}

/// The app, menu language and learned language a request names (Android ParentEmailClient.body).
struct ParentEmailRequestContext: Equatable, Sendable {
    let app: String
    let language: String
    let learning: String

    /// The menu language is the one the screens show (the parent's email is written in it); the
    /// learned language is the current child's.
    static func current(product: ProductVariant, interfaceLocale: InterfaceLocaleID) -> ParentEmailRequestContext {
        let learned = LearnedLanguageRepository().load(for: ProductConfiguration.configuration(for: product))
        return ParentEmailRequestContext(
            app: ParentEmailRules.appCode(product),
            language: ParentEmailRules.languageCode(interfaceLocale),
            learning: ParentEmailRules.learningCode(learned?.rawValue)
        )
    }

    func json(
        _ action: ParentEmailRules.Action,
        place: ParentEmailRules.Place,
        email: String? = nil,
        club: Bool = false
    ) -> String {
        ParentEmailRules.requestJSON(
            action: action,
            place: place,
            app: app,
            language: language,
            learning: learning,
            email: email,
            club: club
        )
    }
}
