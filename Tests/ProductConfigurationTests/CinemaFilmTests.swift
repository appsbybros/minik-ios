import XCTest
@testable import MinikPlus

/// Android CinemaFilmTest (0791f93, 93e089f, 73c1a3a): the films are data, each folder of Resources/Cinema/films with
/// its film.json and media, the shared emotion pictures in Resources/Cinema/emotions. These tests read the app's files.
final class CinemaFilmTests: XCTestCase {

    private func library() throws -> CinemaLibrary {
        try XCTUnwrap(CinemaLibrary.bundled, "Resources/Cinema is in the app")
    }

    private func load(_ id: String) throws -> CinemaFilm {
        try XCTUnwrap(try library().films().first { $0.film.id == id }, id).film
    }

    func testEveryFilmFolderLoadsAndIsComplete() throws {
        let library = try library()
        let filmsRoot = library.root.appendingPathComponent(CinemaFilms.filmsFolder)
        let folders = try FileManager.default.contentsOfDirectory(atPath: filmsRoot.path).filter { !$0.hasPrefix(".") }
        XCTAssertFalse(folders.isEmpty)
        let emotions = library.root.appendingPathComponent(CinemaFilms.emotionsFolder)
        for folder in folders {
            let url = filmsRoot.appendingPathComponent(folder)
            let json = try String(contentsOf: url.appendingPathComponent(CinemaFilms.dataFile), encoding: .utf8)
            let film = try CinemaFilms.parse(json)
            XCTAssertEqual(film.id, folder, "the id is the folder's name")
            let problems = CinemaFilms.problems(
                film,
                fileExists: { FileManager.default.fileExists(atPath: url.appendingPathComponent($0).path) },
                emotionExists: { FileManager.default.fileExists(atPath: emotions.appendingPathComponent(CinemaFilms.emotionPicture($0)).path) }
            )
            XCTAssertEqual(problems, [], folder)
            XCTAssertTrue((CinemaFilms.minPictures...CinemaFilms.maxPictures).contains(film.pictureCount))
            XCTAssertFalse(film.questions.isEmpty)
            // Every text a film has is in exactly the two languages (no leftover languages that nothing shows).
            let all = [film.name] + film.narration.map(\.text) + film.questions.flatMap { q in
                [q.question] + (q.feedback.map { [$0] } ?? []) + q.options.map(\.name)
            } + (film.closing.map { [$0] } ?? [])
            for text in all {
                XCTAssertEqual(Set(text.byLanguage.keys), Set(CinemaFilms.contentLanguages), "\(film.id): \(text)")
                // A spoken spelling is the same Hebrew text with vowel marks (the screen shows the plain one).
                if let voice = text.voice["he"] {
                    let plain = String(String.UnicodeScalarView(voice.unicodeScalars.filter { !(0x0591...0x05C7).contains($0.value) }))
                        .replacingOccurrences(of: "מינק", with: "מיניק").replacingOccurrences(of: "רצא", with: "רצה")
                    XCTAssertEqual(plain.trimmingCharacters(in: CharacterSet(charactersIn: ".")),
                                   text["he"].trimmingCharacters(in: CharacterSet(charactersIn: ".")), "\(film.id): the voice says the shown text")
                }
            }
        }
        // None is left out.
        XCTAssertEqual(library.films().count, folders.count)
    }

    func testTheFourFilmsInTheLobby() throws {
        let films = try library().films().map(\.film)
        XCTAssertEqual(films.map(\.id), ["birthday_gift", "first_day_of_school", "new_friend_at_recess", "asking_for_help"])
        XCTAssertEqual(films.map(\.order), [1, 2, 3, 4])
        XCTAssertEqual(films.map { $0.name["he"] }, ["מתנת יום ההולדת", "היום הראשון בבית הספר", "חבר חדש בהפסקה", "מיניק מבקש עזרה"])
        XCTAssertEqual(films.map { $0.name["en"] },
                       ["The Birthday Gift", "Minik's First Day of School", "A New Friend at Recess", "Minik Asks for Help"])
    }

    /// The owner's first film, word for word as in the plan ("הקולנוע של מיניק", 2026-12-10).
    func testTheBirthdayGiftIsTheOwnersText() throws {
        let film = try load("birthday_gift")
        XCTAssertEqual(film.narration.map { $0.text["he"] }, [
            "מיניק חגג יום הולדת וקיבל מכונית צעצוע במתנה.", "מיניק היה שמח מאוד!", "מיניק רץ בחדר עם המכונית.",
            "פתאום, המכונית נפלה ונשברה.", "מיניק הרגיש עצוב."
        ])
        XCTAssertEqual(film.narration.map { $0.text["en"] }, [
            "Minik celebrated his birthday and got a toy car as a present.", "Minik was very happy!",
            "Minik ran around the room with his toy car.", "Suddenly, the toy car fell and broke.", "Minik felt sad."
        ])
        let q = try XCTUnwrap(film.questions.first)
        XCTAssertEqual(film.questions.count, 1)
        XCTAssertEqual(q.question["he"], "איך מיניק הרגיש כשהמכונית נשברה?")
        XCTAssertEqual(q.question["en"], "How did Minik feel when his toy car broke?")
        XCTAssertEqual(q.options.map(\.emotion), ["happy", "sad", "angry"])
        XCTAssertEqual(q.options.map { $0.name["he"] }, ["שמח", "עצוב", "כועס"])
        XCTAssertTrue(q.options.allSatisfy { $0.picture == nil })
        XCTAssertEqual(q.answer, "sad")
        XCTAssertNil(q.feedback)
        XCTAssertNil(film.closing)
        XCTAssertEqual(film.pictures, (1...5).map { "story_\($0).webp" })
        XCTAssertEqual(film.narration.map(\.atMs), [200, 2300, 4300, 6300, 8000])
    }

    private func told(_ film: CinemaFilm, _ language: String) -> String {
        film.narration.map { $0.text[language] }.joined(separator: " ")
    }

    func testTheFirstDayOfSchoolIsTheOwnersText() throws {
        let film = try load("first_day_of_school")
        XCTAssertEqual(told(film, "he"), "מיניק התעורר בבוקר. היום הוא היום הראשון שלו בבית הספר! מיניק התארגן והכניס לתיק קופסת אוכל ובקבוק מים. "
                       + "הוא הגיע לבית הספר עם אמא ואבא, נפרד מהם והתרגש להיכנס.")
        let q = try XCTUnwrap(film.questions.first)
        XCTAssertEqual(q.answer, "excited")
        XCTAssertEqual(q.options.map { $0.name["he"] }, ["עצוב", "מתרגש", "כועס"])
        XCTAssertEqual(q.feedback?["he"], "נכון! מיניק התרגש לקראת היום הראשון שלו בבית הספר. טבעי להתרגש כשמתחילים משהו חדש!")
        XCTAssertEqual(q.options.map(\.picture), ["feeling_sad.webp", "feeling_excited.webp", "feeling_angry.webp"])
        XCTAssertNil(film.closing)
        // שלו said lightly on Google's voice only (73c1a3a): the SSML form is the shown text with tags.
        let sentence = film.narration[1].text
        XCTAssertEqual(sentence.spoken("he", readsSsml: true),
                       "<speak>היום הוא היום הראשון <prosody rate=\"fast\">שלו</prosody> בבית הספר!</speak>")
        XCTAssertEqual(sentence.spoken("he"), "היום הוא היום הראשון שלו בבית הספר!")
    }

    func testANewFriendAtRecessIsTheOwnersText() throws {
        let film = try load("new_friend_at_recess")
        XCTAssertEqual(told(film, "he"), "מיניק יצא לחצר בהפסקה. הוא ראה ילד עצוב שישב לבד על הספסל. מיניק הציע לו לשחק יחד. השניים שיחקו בכדור, והחבר שמח מאוד.")
        XCTAssertEqual(film.questions.map(\.answer), ["sad", "happy"])
        XCTAssertEqual(film.questions[1].question["he"], "איך הילד הרגיש כשמיניק הציע לו לשחק יחד?")
        for q in film.questions {
            XCTAssertEqual(q.options.map(\.emotion), ["happy", "sad", "surprised"])
            XCTAssertEqual(q.options.map(\.picture), ["feeling_happy.webp", "feeling_sad.webp", "feeling_surprised.webp"])
        }
        XCTAssertEqual(film.closing?["en"], "Minik noticed that his friend was sad and invited him to play. You can invite children who are sitting alone to play with you, too. "
                       + "You might even make a new friend!")
    }

    /// Two questions about Minik; the second without לו (the owner, round 4, 2026-12-16).
    func testMinikAsksForHelpIsTheOwnersText() throws {
        let film = try load("asking_for_help")
        XCTAssertEqual(told(film, "he"), "מיניק רצה למחוק טעות, אבל לא מצא את המחק שלו. הוא היה מודאג, אז הוא הרים את היד וביקש עזרה. המורה נתנה לו מחק, ומיניק נרגע.")
        XCTAssertEqual(film.questions.map { $0.question["he"] }, ["איך מיניק הרגיש כשלא מצא את המחק שלו?", "איך מיניק הרגיש אחרי שקיבל מחק?"])
        XCTAssertEqual(film.questions.map(\.answer), ["worried", "calm"])
        XCTAssertEqual(film.questions[1].feedback?["he"], "נכון! מיניק נרגע אחרי שהמורה עזרה לו.")
        for q in film.questions {
            XCTAssertEqual(q.options.map { $0.name["he"] }, ["מודאג", "רגוע", "כועס"])
            XCTAssertFalse(q.options.contains { ["happy", "proud"].contains($0.emotion) })
        }
        XCTAssertEqual(film.closing?["he"], "לפעמים אנחנו צריכים עזרה, וזה בסדר! גם אם קצת מתביישים, אפשר להרים את היד ולבקש עזרה מהמורה. לא חייבים להסתדר עם הכול לבד.")
    }

    func testTheEmotionBankIsShared() throws {
        let library = try library()
        for emotion in ["happy", "sad", "angry"] {
            XCTAssertTrue(FileManager.default.fileExists(atPath: library.emotionURL(emotion).path), emotion)
        }
    }

    // MARK: A film with 3 pictures, and broken films

    private func texts(_ word: String, skip: String? = nil) -> String {
        "{" + CinemaFilms.contentLanguages.filter { $0 != skip }.map { "\"\($0)\": \"\(word) \($0)\"" }.joined(separator: ", ") + "}"
    }

    private func filmJSON(pictures: Int, answer: String = "sad", skipLanguage: String? = nil, questions: String? = nil, closing: String = "") -> String {
        let pictureList = (1...pictures).map { "\"p\($0).webp\"" }.joined(separator: ", ")
        let defaultQuestions = """
        [ { "question": \(texts("question")),
            "options": [ { "emotion": "happy", "name": \(texts("happy")) }, { "emotion": "sad", "name": \(texts("sad")) } ],
            "answer": "\(answer)" } ]
        """
        return """
        { "id": "three_pictures", "order": 2, "name": \(texts("name", skip: skipLanguage)),
          "poster": "poster.webp", "video": "video.mp4",
          "narration": [ { "atMs": 0, "text": \(texts("one")) }, { "atMs": 2000, "text": \(texts("two")) },
                         { "atMs": 4000, "text": \(texts("three")) } ],
          "pictures": [\(pictureList)],
          "questions": \(questions ?? defaultQuestions)
          \(closing) }
        """
    }

    private let everyFile: (String) -> Bool = { _ in true }
    private let bank: (String) -> Bool = { ["happy", "sad", "angry"].contains($0) }

    func testAFilmWithThreePicturesIsValid() throws {
        let film = try CinemaFilms.parse(filmJSON(pictures: 3))
        XCTAssertEqual(film.pictureCount, 3)
        XCTAssertEqual(CinemaFilms.problems(film, fileExists: everyFile, emotionExists: bank), [])
        XCTAssertEqual(film.narration.map(\.atMs), [0, 2000, 4000])
        XCTAssertEqual(film.order, 2)
        XCTAssertNil(film.closing)
    }

    func testThreeToFivePicturesOnly() throws {
        for n in 3...5 {
            XCTAssertEqual(CinemaFilms.problems(try CinemaFilms.parse(filmJSON(pictures: n)), fileExists: everyFile, emotionExists: bank), [])
        }
        for n in [2, 6] {
            XCTAssertFalse(CinemaFilms.problems(try CinemaFilms.parse(filmJSON(pictures: n)), fileExists: everyFile, emotionExists: bank).isEmpty)
        }
    }

    func testTheAnswerMustBeOneOfTheOptions() throws {
        let problems = CinemaFilms.problems(try CinemaFilms.parse(filmJSON(pictures: 4, answer: "angry")), fileExists: everyFile, emotionExists: bank)
        XCTAssertTrue(problems.contains { $0.contains("answer") }, "\(problems)")
    }

    func testHebrewAndEnglishMustBeThereAndNothingElseIsNeeded() throws {
        let noHebrew = CinemaFilms.problems(try CinemaFilms.parse(filmJSON(pictures: 4, skipLanguage: "he")), fileExists: everyFile, emotionExists: bank)
        XCTAssertTrue(noHebrew.contains { $0.contains("name") && $0.contains("he") }, "\(noHebrew)")
        let noEnglish = CinemaFilms.problems(try CinemaFilms.parse(filmJSON(pictures: 4, skipLanguage: "en")), fileExists: everyFile, emotionExists: bank)
        XCTAssertTrue(noEnglish.contains { $0.contains("name") && $0.contains("en") }, "\(noEnglish)")
    }

    func testAMissingMediaFileOrEmotionPictureLeavesTheFilmOut() throws {
        let film = try CinemaFilms.parse(filmJSON(pictures: 4))
        XCTAssertTrue(CinemaFilms.problems(film, fileExists: { $0 != "p2.webp" }, emotionExists: bank).contains { $0.contains("p2.webp") })
        XCTAssertTrue(CinemaFilms.problems(film, fileExists: { $0 != "video.mp4" }, emotionExists: bank).contains { $0.contains("video.mp4") })
        XCTAssertTrue(CinemaFilms.problems(film, fileExists: everyFile, emotionExists: { $0 != "sad" }).contains { $0.contains("sad") })
    }

    func testAFilmWithTwoQuestionsItsOwnFeelingPicturesAndAClosingMessage() throws {
        let twoQuestions = """
        [ { "question": \(texts("first")),
            "options": [ { "emotion": "worried", "name": \(texts("worried")), "picture": "feeling_worried.webp" },
                         { "emotion": "calm", "name": \(texts("calm")), "picture": "feeling_calm.webp" },
                         { "emotion": "angry", "name": \(texts("angry")) } ],
            "answer": "worried",
            "feedback": { "he": "נכון! מיניק היה מודאג.", "en": "That's right!", "voice": { "he": "נָכוֹן! מיניק היה מודאג." } } },
          { "question": \(texts("second")),
            "options": [ { "emotion": "calm", "name": \(texts("calm")), "picture": "feeling_calm.webp" },
                         { "emotion": "worried", "name": \(texts("worried")), "picture": "feeling_worried.webp" } ],
            "answer": "calm" } ]
        """
        let film = try CinemaFilms.parse(filmJSON(pictures: 5, questions: twoQuestions, closing: ", \"closing\": \(texts("bye"))"))
        XCTAssertEqual(CinemaFilms.problems(film, fileExists: everyFile, emotionExists: bank), [])
        XCTAssertEqual(film.questions.count, 2)
        let q1 = film.questions[0]
        XCTAssertEqual(q1.options.map(\.picture), ["feeling_worried.webp", "feeling_calm.webp", nil])
        XCTAssertEqual(q1.feedback?["he"], "נכון! מיניק היה מודאג.")
        XCTAssertEqual(q1.feedback?.spoken("he"), "נָכוֹן! מיניק היה מודאג.")
        XCTAssertEqual(q1.feedback?.spoken("en"), "That's right!")
        XCTAssertEqual(Set(q1.feedback?.byLanguage.keys.map { $0 } ?? []), ["he", "en"])
        XCTAssertNil(film.questions[1].feedback)
        XCTAssertEqual(film.closing?["en"], "bye en")
        XCTAssertTrue(CinemaFilms.problems(film, fileExists: { $0 != "feeling_calm.webp" }, emotionExists: bank).contains { $0.contains("feeling_calm.webp") })
        XCTAssertTrue(CinemaFilms.problems(film, fileExists: everyFile, emotionExists: { $0 != "angry" }).contains { $0.contains("angry") })
        XCTAssertEqual(CinemaFilms.problems(film, fileExists: everyFile, emotionExists: { $0 == "angry" }), [])
    }

    func testAFilmNeedsAQuestionAndWholeTexts() throws {
        XCTAssertTrue(CinemaFilms.problems(try CinemaFilms.parse(filmJSON(pictures: 3, questions: "[]")), fileExists: everyFile, emotionExists: bank)
            .contains { $0.contains("no question") })
        let noEnglishClosing = try CinemaFilms.parse(filmJSON(pictures: 3, closing: ", \"closing\": { \"he\": \"שלום\" }"))
        XCTAssertTrue(CinemaFilms.problems(noEnglishClosing, fileExists: everyFile, emotionExists: bank).contains { $0.contains("closing") && $0.contains("en") })
        let oneOption = "[ { \"question\": \(texts("q")), \"options\": [ { \"emotion\": \"sad\", \"name\": \(texts("sad")) } ], \"answer\": \"sad\" } ]"
        XCTAssertTrue(CinemaFilms.problems(try CinemaFilms.parse(filmJSON(pictures: 3, questions: oneOption)), fileExists: everyFile, emotionExists: bank)
            .contains { $0.contains("options") })
    }

    func testABrokenFileSaysWhy() {
        XCTAssertThrowsError(try CinemaFilms.parse(#"{ "id": "x", "name": { "en": "X" } "#)) { error in
            XCTAssertFalse("\(error)".isEmpty)
        }
        XCTAssertThrowsError(try CinemaFilms.parse(#"{ "id": "x" }"#)) { error in
            XCTAssertTrue("\(error)".contains("\"narration\""), "\(error)")
        }
        XCTAssertThrowsError(try CinemaFilms.parse(filmJSON(pictures: 3, questions: "[ { \"question\": \(texts("q")), \"options\": [] } ]"))) { error in
            XCTAssertTrue("\(error)".contains("answer"), "\(error)")
        }
    }

    // MARK: Languages

    func testTheFilmIsInTheLanguageTheChildLearns() {
        XCTAssertEqual(CinemaFilms.contentLanguage(englishOnly: false, learnedLanguage: "he"), "he")
        XCTAssertEqual(CinemaFilms.contentLanguage(englishOnly: false, learnedLanguage: "iw"), "he")
        XCTAssertEqual(CinemaFilms.contentLanguage(englishOnly: false, learnedLanguage: "en"), "en")
        XCTAssertEqual(CinemaFilms.contentLanguage(englishOnly: true, learnedLanguage: "he"), "en")
        XCTAssertEqual(CinemaFilms.contentLanguage(englishOnly: false, learnedLanguage: nil), "en")
    }

    func testLanguageKeysOfTheAppsLocales() {
        XCTAssertEqual(CinemaFilms.languageKey("iw", country: "IL"), "he")
        XCTAssertEqual(CinemaFilms.languageKey("he", country: nil), "he")
        XCTAssertEqual(CinemaFilms.languageKey("pt", country: "BR"), "pt-BR")
        XCTAssertEqual(CinemaFilms.languageKey("pt", country: "PT"), "pt-PT")
        XCTAssertEqual(CinemaFilms.languageKey("pt", country: ""), "pt-BR")
        XCTAssertEqual(CinemaFilms.languageKey("de", country: "DE"), "de")
        for language in ["en", "iw", "am", "ar", "de", "es", "fr", "nl", "ru"] {
            XCTAssertTrue(CinemaFilms.languages.contains(CinemaFilms.languageKey(language, country: nil)), language)
        }
    }

    func testAMissingTextFallsBackToTheOtherPortugueseThenEnglish() {
        let t = CinemaTexts(byLanguage: ["en": "Hello", "pt-BR": "Olá"])
        XCTAssertEqual(t["pt-PT"], "Olá")
        XCTAssertEqual(t["de"], "Hello")
        XCTAssertEqual(t["pt-BR"], "Olá")
        XCTAssertEqual(t.spoken("en"), "Hello")
    }
}
