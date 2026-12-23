import Foundation

// Minik's Cinema ("הקולנוע של מיניק"), a Minik Plus game. Android cinema/CinemaFilm.kt and CinemaLibrary.kt
// (commits 0791f93, 93e089f and ecea8bc; Android main f322517). Everything here is plain Swift (no UI), so the
// film data is unit tested (Tests/ProductConfigurationTests/CinemaFilmTests.swift).
//
// One film is one folder of Resources/Cinema/films/<id>/ with its film.json, its video, its poster, its story
// pictures and, if it wants, its own feeling pictures (byte-identical to Android's assets/cinema/films). The game
// engine knows no film: a new film is a new folder.
//
// The film is in the language the child learns, Hebrew or English (the owner, 2026-12-15: "we do not teach the
// child Spanish"): its name, narration, questions, feeling names, feedback and closing message are kept in those
// two (CinemaFilms.contentLanguages). The game's instructions and buttons are the app's strings, in the menu language.

/// A text by language key ("he", "en", ...). `voice` holds, for a language, how Android's phone voice is given the
/// text when the plain spelling is said wrong (Hebrew vowel marks); `ssml` a spoken form with SSML for Google's
/// voice. iOS says Hebrew with the recorded Hila clips (tools/hebrew-speech, Cinema section), so it never sends
/// these Google-voice spellings to a voice; they are read so the data stays Android's, byte for byte.
struct CinemaTexts: Hashable, Sendable {
    let byLanguage: [String: String]
    var voice: [String: String] = [:]
    var ssml: [String: String] = [:]

    /// The text in `language`, else in the other Portuguese, else in English, else in any language there is.
    subscript(_ language: String) -> String {
        if let text = byLanguage[language], !text.isBlank { return text }
        let sibling: String? = language == "pt-BR" ? "pt-PT" : language == "pt-PT" ? "pt-BR" : nil
        if let sibling, let text = byLanguage[sibling], !text.isBlank { return text }
        if let text = byLanguage["en"], !text.isBlank { return text }
        return byLanguage.keys.sorted().compactMap { byLanguage[$0] }.first { !$0.isBlank } ?? ""
    }

    func has(_ language: String) -> Bool {
        !(byLanguage[language]?.isBlank ?? true)
    }

    /// Android Texts.spoken: the SSML form for a voice that reads it, else the spoken spelling, else the text.
    func spoken(_ language: String, readsSsml: Bool = false) -> String {
        if readsSsml, let text = ssml[language], !text.isBlank { return text }
        if let text = voice[language], !text.isBlank { return text }
        return self[language]
    }
}

/// One narration part: said from `atMs` after the film starts (later if the part before is still being said).
struct CinemaSentence: Hashable, Sendable {
    let atMs: Int
    let text: CinemaTexts
}

/// One answer of a feeling question: a feeling (`emotion`, any name, e.g. "sad" or "worried") and its name on the
/// card. Its picture is the film's own file `picture` (e.g. the friend's face in that film) or, without one, the
/// shared bank's picture of Minik: Resources/Cinema/emotions/<emotion>.webp.
struct CinemaEmotionOption: Hashable, Sendable {
    let emotion: String
    let name: CinemaTexts
    var picture: String? = nil
}

/// One feeling question: its answers (in the film data's order; the game mixes them), the right one, and what the
/// narrator says after the right answer (`feedback`, "That's right! ..."; nil: nothing, as in The Birthday Gift).
struct CinemaEmotionQuestion: Hashable, Sendable {
    let question: CinemaTexts
    let options: [CinemaEmotionOption]
    let answer: String
    var feedback: CinemaTexts? = nil
}

struct CinemaFilm: Hashable, Sendable {
    /// Lowercase letters, digits and "_", the same as its folder's name; completions are saved under it.
    let id: String
    /// Its place on the selection screen (smaller first).
    let order: Int
    let name: CinemaTexts
    /// File names in the film's folder.
    let poster: String
    let video: String
    /// The story read aloud with the film, part by part, each from its own moment of the film.
    let narration: [CinemaSentence]
    /// The story pictures in the order of the events (3 to 5): the first one belongs in place 1.
    let pictures: [String]
    /// The feeling questions, asked one after the other once the story is in order (one or more).
    let questions: [CinemaEmotionQuestion]
    /// Said (and shown) after the last question's right answer, before the success screen; nil: none.
    var closing: CinemaTexts? = nil

    var pictureCount: Int { pictures.count }
}

/// Why a film.json cannot be read (Android's IllegalArgumentException with its reason).
struct CinemaFilmError: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

enum CinemaFilms {
    /// The languages the app ships.
    static let languages = ["en", "he", "am", "ar", "de", "es", "fr", "nl", "pt-BR", "pt-PT", "ru"]

    /// The languages a film is told in: the two the app teaches. Every text of a film has both.
    static let contentLanguages = ["he", "en"]
    /// Android `REQUIRED_LANGUAGES`: the languages a film must have to be shown in this app. Minik Plus English
    /// bundles no Hebrew (its films lose their Hebrew texts when it is built, Scripts/english_only_bundle.py; the
    /// owner, 2026-12-23).
    #if MINIK_PLUS_ENGLISH
    static let requiredLanguages = ["en"]
    #else
    static let requiredLanguages = contentLanguages
    #endif

    static let minPictures = 3
    static let maxPictures = 5
    static let minOptions = 2
    static let maxOptions = 4

    /// Where the films and the shared emotion pictures are, under the app's Resources/Cinema folder.
    static let filmsFolder = "films"
    static let emotionsFolder = "emotions"
    static let dataFile = "film.json"

    /// The emotion picture of the shared bank: emotions/<emotion>.webp.
    static func emotionPicture(_ emotion: String) -> String { "\(emotion).webp" }

    /// The language key of a locale: Hebrew is "he" (Android may say "iw"), Portuguese "pt-BR" or "pt-PT".
    static func languageKey(_ language: String, country: String?) -> String {
        switch language.lowercased() {
        case "iw", "he": return "he"
        case "pt": return country?.uppercased() == "PT" ? "pt-PT" : "pt-BR"
        default: return language.lowercased()
        }
    }

    /// The films' language for this child: Hebrew when the child learns Hebrew (`learnedLanguage` "he" or "iw"),
    /// otherwise English; the English-only apps always English. The menu's language does not change it.
    static func contentLanguage(englishOnly: Bool, learnedLanguage: String?) -> String {
        guard !englishOnly, let language = learnedLanguage?.lowercased(), language == "he" || language == "iw" else {
            return "en"
        }
        return "he"
    }

    /// Reads a film.json (the format is Android CinemaFilms.parse's). Throws `CinemaFilmError` (with the reason)
    /// when something required is missing or of the wrong kind.
    static func parse(_ json: String) throws -> CinemaFilm {
        let value: Any
        do {
            value = try JSONSerialization.jsonObject(with: Data(json.utf8), options: [.fragmentsAllowed])
        } catch {
            throw CinemaFilmError(message: "film.json is not JSON: \(error.localizedDescription)")
        }
        guard let root = value as? [String: Any] else { throw CinemaFilmError(message: "film.json must be one { } object") }

        func fail(_ message: String) -> CinemaFilmError { CinemaFilmError(message: message) }

        func text(_ value: Any?, _ what: String) throws -> CinemaTexts {
            guard let map = value as? [String: Any] else { throw fail("\"\(what)\" must be an object of languages") }
            func spoken(_ kind: String) throws -> [String: String] {
                guard let found = map[kind], !(found is NSNull) else { return [:] }
                guard let languages = found as? [String: Any] else {
                    throw fail("\"\(what)\": \"\(kind)\" must be an object of languages")
                }
                var out: [String: String] = [:]
                for (language, text) in languages {
                    guard let text = text as? String else { throw fail("\"\(what)\" \(kind) \"\(language)\" must be a text") }
                    out[language] = text
                }
                return out
            }
            var byLanguage: [String: String] = [:]
            for (language, text) in map where language != "voice" && language != "ssml" {
                guard let text = text as? String else { throw fail("\"\(what)\" in \"\(language)\" must be a text") }
                byLanguage[language] = text
            }
            return CinemaTexts(byLanguage: byLanguage, voice: try spoken("voice"), ssml: try spoken("ssml"))
        }
        func string(_ key: String) throws -> String {
            guard let value = root[key] as? String else { throw fail("\"\(key)\" must be a text") }
            return value
        }
        func number(_ value: Any?) -> Double? {
            guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
            return number.doubleValue
        }

        guard let narrationList = root["narration"] as? [Any] else { throw fail("\"narration\" must be a list") }
        var narration: [CinemaSentence] = []
        for (i, item) in narrationList.enumerated() {
            guard let m = item as? [String: Any] else { throw fail("narration \(i + 1) must be an object") }
            guard let at = number(m["atMs"]) else { throw fail("narration \(i + 1) needs \"atMs\"") }
            narration.append(CinemaSentence(atMs: Int(at), text: try text(m["text"], "narration \(i + 1)")))
        }
        guard let pictureList = root["pictures"] as? [Any] else { throw fail("\"pictures\" must be a list") }
        let pictures = try pictureList.map { item -> String in
            guard let name = item as? String else { throw fail("\"pictures\" must list file names") }
            return name
        }
        guard let questionList = root["questions"] as? [Any] else { throw fail("\"questions\" must be a list") }
        var questions: [CinemaEmotionQuestion] = []
        for (q, item) in questionList.enumerated() {
            let what = "question \(q + 1)"
            guard let m = item as? [String: Any] else { throw fail("\(what) must be an object") }
            guard let optionList = m["options"] as? [Any] else { throw fail("\(what): \"options\" must be a list") }
            var options: [CinemaEmotionOption] = []
            for (i, option) in optionList.enumerated() {
                guard let om = option as? [String: Any] else { throw fail("\(what) option \(i + 1) must be an object") }
                guard let emotion = om["emotion"] as? String else { throw fail("\(what) option \(i + 1) needs \"emotion\"") }
                let name = try text(om["name"], "\(what) option \(i + 1) name")
                var picture: String?
                if let found = om["picture"], !(found is NSNull) {
                    guard let file = found as? String else { throw fail("\(what) option \(i + 1): \"picture\" must be a file name") }
                    picture = file
                }
                options.append(CinemaEmotionOption(emotion: emotion, name: name, picture: picture))
            }
            let question = try text(m["question"], what)
            guard let answer = m["answer"] as? String else { throw fail("\(what) needs \"answer\"") }
            var feedback: CinemaTexts?
            if let found = m["feedback"], !(found is NSNull) {
                feedback = try text(found, "\(what) feedback")
            }
            questions.append(CinemaEmotionQuestion(question: question, options: options, answer: answer, feedback: feedback))
        }
        var closing: CinemaTexts?
        if let found = root["closing"], !(found is NSNull) {
            closing = try text(found, "closing")
        }
        return CinemaFilm(
            id: try string("id"),
            order: number(root["order"]).map { Int($0) } ?? 0,
            name: try text(root["name"], "name"),
            poster: try string("poster"),
            video: try string("video"),
            narration: narration,
            pictures: pictures,
            questions: questions,
            closing: closing
        )
    }

    /// What is wrong with `film` (empty when it can be shown): `fileExists` answers for a file of the film's own
    /// folder, `emotionExists` for an emotion of the shared bank. A film with problems is never shown.
    static func problems(
        _ film: CinemaFilm,
        fileExists: (String) -> Bool,
        emotionExists: (String) -> Bool
    ) -> [String] {
        var out: [String] = []
        if film.id.isEmpty || film.id.range(of: "^[a-z0-9_]+$", options: .regularExpression) == nil {
            out.append("id \"\(film.id)\": use lowercase letters, digits and _")
        }
        func texts(_ t: CinemaTexts, _ what: String) {
            let missing = requiredLanguages.filter { !t.has($0) }
            if !missing.isEmpty { out.append("\(what): missing \(missing.joined(separator: ", "))") }
        }
        texts(film.name, "name")
        for file in [film.poster, film.video] where !fileExists(file) { out.append("missing file \(file)") }
        if film.narration.isEmpty { out.append("no narration") }
        for (i, sentence) in film.narration.enumerated() {
            texts(sentence.text, "narration \(i + 1)")
            if sentence.atMs < 0 { out.append("narration \(i + 1): atMs below 0") }
        }
        if zip(film.narration, film.narration.dropFirst()).contains(where: { $1.atMs < $0.atMs }) {
            out.append("narration: atMs must not go down")
        }
        if !(minPictures...maxPictures).contains(film.pictures.count) {
            out.append("pictures: \(film.pictures.count), must be \(minPictures) to \(maxPictures)")
        }
        if Set(film.pictures).count != film.pictures.count { out.append("pictures: the same file twice") }
        for file in film.pictures where !fileExists(file) { out.append("missing file \(file)") }
        if film.questions.isEmpty { out.append("no question") }
        for (q, question) in film.questions.enumerated() {
            let what = "question \(q + 1)"
            texts(question.question, what)
            if let feedback = question.feedback { texts(feedback, "\(what) feedback") }
            let options = question.options
            if !(minOptions...maxOptions).contains(options.count) {
                out.append("\(what) options: \(options.count), must be \(minOptions) to \(maxOptions)")
            }
            if Set(options.map(\.emotion)).count != options.count { out.append("\(what) options: the same emotion twice") }
            for option in options {
                if let picture = option.picture {
                    if !fileExists(picture) { out.append("\(what): missing file \(picture)") }
                } else if !emotionExists(option.emotion) {
                    out.append("\(what): emotion \"\(option.emotion)\" has no picture in \(emotionsFolder)")
                }
                texts(option.name, "\(what) option \(option.emotion)")
            }
            if !options.contains(where: { $0.emotion == question.answer }) {
                out.append("\(what): answer \"\(question.answer)\" is not one of the options")
            }
        }
        if let closing = film.closing { texts(closing, "closing") }
        return out
    }
}

/// A film found in the app's resources, with the folder its media are in.
struct CinemaFilmEntry: Hashable, Sendable {
    let film: CinemaFilm
    let folder: URL

    func file(_ name: String) -> URL { folder.appendingPathComponent(name) }
    var videoURL: URL { file(film.video) }

    /// An answer's picture: the film's own file, or the shared bank's picture of Minik for its emotion.
    func emotionURL(_ option: CinemaEmotionOption, library: CinemaLibrary) -> URL {
        option.picture.map(file) ?? library.emotionURL(option.emotion)
    }
}

/// The cinema's films: every folder of Resources/Cinema/films that has a film.json, read and checked
/// (`CinemaFilms.problems`). A film with a missing file or text is left out, so the child never sees an empty or
/// broken poster. Nothing here names a film: a new folder is a new poster (Android CinemaLibrary).
struct CinemaLibrary: Sendable {
    /// The app's Resources/Cinema folder (a folder reference in project.yml, so the films keep their folders).
    let root: URL

    static let resourceFolder = "Cinema"

    static var bundled: CinemaLibrary? {
        Bundle.main.url(forResource: resourceFolder, withExtension: nil).map(CinemaLibrary.init(root:))
    }

    func emotionURL(_ emotion: String) -> URL {
        root.appendingPathComponent(CinemaFilms.emotionsFolder).appendingPathComponent(CinemaFilms.emotionPicture(emotion))
    }

    func films() -> [CinemaFilmEntry] {
        let manager = FileManager.default
        let filmsRoot = root.appendingPathComponent(CinemaFilms.filmsFolder)
        let emotions = Set((try? manager.contentsOfDirectory(atPath: root.appendingPathComponent(CinemaFilms.emotionsFolder).path)) ?? [])
        let folders = (try? manager.contentsOfDirectory(atPath: filmsRoot.path)) ?? []
        return folders.compactMap { name -> CinemaFilmEntry? in
            let folder = filmsRoot.appendingPathComponent(name, isDirectory: true)
            let files = Set((try? manager.contentsOfDirectory(atPath: folder.path)) ?? [])
            guard files.contains(CinemaFilms.dataFile),
                  let data = try? Data(contentsOf: folder.appendingPathComponent(CinemaFilms.dataFile)),
                  let json = String(data: data, encoding: .utf8),
                  let film = try? CinemaFilms.parse(json) else { return nil }
            var problems = CinemaFilms.problems(film, fileExists: { files.contains($0) },
                                                emotionExists: { emotions.contains(CinemaFilms.emotionPicture($0)) })
            if film.id != name { problems.append("id \"\(film.id)\" is not the folder's name \"\(name)\"") }
            return problems.isEmpty ? CinemaFilmEntry(film: film, folder: folder) : nil
        }
        .sorted { ($0.film.order, $0.film.id) < ($1.film.order, $1.film.id) }
    }
}

private extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}
