import XCTest
@testable import MinikPlus

/// Android CinemaRulesTest (0791f93, 93e089f, d0821e4): putting the story in order, one game from the film to success,
/// the mixing, the gold star and the narration's timing. The films are the app's own (Resources/Cinema).
final class CinemaRulesTests: XCTestCase {

    // MARK: Putting the story in order

    func testARightPictureStaysAndAWrongOneGoesBack() throws {
        var order = try XCTUnwrap(CinemaStoryOrder(count: 5))
        XCTAssertEqual(order.drop(picture: 2, place: 0), .wrong)
        XCTAssertFalse(order.isPlaced(2))
        XCTAssertEqual(order.placedCount, 0)
        XCTAssertEqual(order.drop(picture: 0, place: 0), .right)
        XCTAssertTrue(order.isPlaced(0))
        XCTAssertEqual(order.placedCount, 1)
        XCTAssertEqual(order.emptyPlaces, [1, 2, 3, 4])
    }

    func testAFilledPlaceOrAPlacedPictureTakesNothingMore() throws {
        var order = try XCTUnwrap(CinemaStoryOrder(count: 4))
        _ = order.drop(picture: 1, place: 1)
        XCTAssertEqual(order.drop(picture: 2, place: 1), .taken)
        XCTAssertEqual(order.drop(picture: 1, place: 1), .taken)
        XCTAssertEqual(order.drop(picture: 1, place: 3), .taken)
        XCTAssertEqual(order.placedCount, 1)
    }

    func testAllPicturesInTheirPlacesCompleteTheStory() throws {
        for n in 3...5 {
            var order = try XCTUnwrap(CinemaStoryOrder(count: n))
            for i in (0..<n).reversed() {
                XCTAssertFalse(order.isComplete)
                XCTAssertEqual(order.drop(picture: i, place: i), .right)
            }
            XCTAssertTrue(order.isComplete)
            XCTAssertEqual(order.emptyPlaces, [])
        }
    }

    func testAStoryHasThreeToFivePictures() {
        XCTAssertNil(CinemaStoryOrder(count: 2))
        XCTAssertNil(CinemaStoryOrder(count: 6))
    }

    // MARK: One game: watching, ordering, the questions, success

    private func load(_ id: String) throws -> CinemaFilm {
        let library = try XCTUnwrap(CinemaLibrary.bundled, "Resources/Cinema is in the app")
        return try XCTUnwrap(library.films().first { $0.film.id == id }, id).film
    }

    private func session(_ film: CinemaFilm, seed: UInt64, previous: [[String]]? = nil) throws -> CinemaSession {
        var random = ToyStoreSeededRandom(seed: seed)
        return try XCTUnwrap(CinemaSession(film: film, random: &random, previousOrders: previous))
    }

    func testWatchAgainKeepsThePlacedPictures() throws {
        let game = try session(load("birthday_gift"), seed: 7)
        XCTAssertFalse(game.canWatchAgain, "no Watch again during the first viewing")
        game.startViewing()
        XCTAssertEqual(game.stage, .watch)
        game.viewingFinished()
        XCTAssertEqual(game.stage, .order)
        XCTAssertTrue(game.canWatchAgain)
        XCTAssertEqual(try game.drop(picture: 0, place: 0), .right)
        XCTAssertEqual(try game.drop(picture: 2, place: 2), .right)
        // Watch again: the film plays from the start and ends; the activity and the places stay as they were.
        game.startViewing()
        game.viewingFinished()
        XCTAssertEqual(game.viewings, 2)
        XCTAssertEqual(game.stage, .order)
        XCTAssertTrue(game.order.isPlaced(0) && game.order.isPlaced(2))
        XCTAssertEqual(game.order.placedCount, 2)
    }

    func testTheWholePathFromTheFilmToSuccess() throws {
        let film = try load("birthday_gift")
        let game = try session(film, seed: 11)
        game.startViewing()
        game.viewingFinished()
        XCTAssertEqual(try game.drop(picture: 4, place: 0), .wrong)
        XCTAssertEqual(game.wrongDrops, 1)
        for i in 0..<film.pictureCount { XCTAssertEqual(try game.drop(picture: i, place: i), .right) }
        XCTAssertTrue(game.order.isComplete)
        try game.toQuestion()
        XCTAssertEqual(game.stage, .emotion)
        XCTAssertTrue(game.canWatchAgain, "Watch again is there for the question too")
        XCTAssertFalse(try game.answer("happy"))
        XCTAssertFalse(try game.answer("angry"))
        XCTAssertEqual(game.stage, .emotion, "a wrong answer lets the child try again")
        XCTAssertEqual(game.wrongAnswers, 2)
        XCTAssertTrue(try game.answer("sad"))
        XCTAssertEqual(game.stage, .success)
        XCTAssertTrue(game.isComplete, "one question: the film is finished")
        XCTAssertFalse(game.canWatchAgain)
    }

    /// Ordered, then the questions one after the other.
    private func ordered(_ film: CinemaFilm, seed: UInt64) throws -> CinemaSession {
        let game = try session(film, seed: seed)
        game.startViewing()
        game.viewingFinished()
        for i in 0..<film.pictureCount { _ = try game.drop(picture: i, place: i) }
        try game.toQuestion()
        return game
    }

    func testTwoQuestionsOneAfterTheOther() throws {
        for id in ["new_friend_at_recess", "asking_for_help"] {
            let film = try load(id)
            let game = try ordered(film, seed: 4)
            XCTAssertEqual(game.questionIndex, 0)
            XCTAssertFalse(game.isLastQuestion)
            XCTAssertEqual(game.question, film.questions[0])
            let first = film.questions[0]
            let second = film.questions[1]
            let wrong = try XCTUnwrap(first.options.first { $0.emotion != first.answer }).emotion
            XCTAssertFalse(try game.answer(wrong))
            XCTAssertEqual(game.questionIndex, 0)
            XCTAssertFalse(game.questionAnswered)
            XCTAssertTrue(try game.answer(first.answer))
            XCTAssertTrue(game.questionAnswered)
            XCTAssertEqual(game.stage, .emotion)
            XCTAssertFalse(game.isComplete, "\(id) is not finished after the first question")
            XCTAssertTrue(game.canWatchAgain, "Watch again stays during the questions")
            XCTAssertThrowsError(try game.answer(first.answer), "an answered question takes no more answers")
            try game.nextQuestion()
            XCTAssertEqual(game.questionIndex, 1)
            XCTAssertTrue(game.isLastQuestion)
            XCTAssertEqual(game.question, second)
            XCTAssertEqual(game.options.map(\.emotion).sorted(), second.options.map(\.emotion).sorted())
            // The first question's answer is wrong now (sad, then happy; worried, then calm).
            XCTAssertFalse(try game.answer(first.answer))
            XCTAssertEqual(game.wrongAnswers, 2)
            XCTAssertTrue(try game.answer(second.answer))
            XCTAssertEqual(game.stage, .success)
            XCTAssertTrue(game.isComplete, "\(id) is finished after the last question")
            XCTAssertFalse(game.canWatchAgain)
        }
    }

    func testTheNextQuestionWaitsForTheRightAnswer() throws {
        let game = try ordered(load("new_friend_at_recess"), seed: 9)
        XCTAssertThrowsError(try game.nextQuestion(), "the next question comes only after the right answer")
        XCTAssertTrue(try game.answer("sad"))
        try game.nextQuestion()
        XCTAssertThrowsError(try game.nextQuestion(), "no question after the last one")
    }

    func testEachFilmAsksItsOwnQuestions() throws {
        let films = try ["birthday_gift", "first_day_of_school", "new_friend_at_recess", "asking_for_help"].map(load)
        XCTAssertEqual(films.map(\.questions.count), [1, 1, 2, 2])
        XCTAssertEqual(films.map { $0.questions[0].answer }, ["sad", "excited", "sad", "worried"])
        for film in films {
            let game = try ordered(film, seed: 21)
            for (i, question) in film.questions.enumerated() {
                XCTAssertEqual(Set(game.options.map(\.emotion)), Set(question.options.map(\.emotion)))
                XCTAssertTrue(try game.answer(question.answer))
                if i < film.questions.count - 1 { try game.nextQuestion() }
            }
            XCTAssertTrue(game.isComplete, film.id)
        }
    }

    func testTheQuestionComesOnlyWhenTheStoryIsInOrder() throws {
        let film = try load("birthday_gift")
        let game = try session(film, seed: 3)
        game.startViewing()
        game.viewingFinished()
        _ = try game.drop(picture: 0, place: 0)
        XCTAssertThrowsError(try game.toQuestion(), "the question must wait for the whole story")
        XCTAssertThrowsError(try session(film, seed: 3).drop(picture: 0, place: 0), "nothing is placed during the first viewing")
    }

    // MARK: Mixing

    func testTheTrayNeverShowsTheStoryInOrder() {
        var random = ToyStoreSeededRandom(seed: 2026)
        for n in 3...5 {
            var seen = Set<[Int]>()
            for _ in 0..<3000 {
                let order = CinemaRules.trayOrder(n, using: &random)
                XCTAssertEqual(order.sorted(), Array(0..<n))
                XCTAssertNotEqual(order, Array(0..<n), "the story's own order")
                XCTAssertLessThanOrEqual(order.enumerated().filter { $0.offset == $0.element }.count, 1, "\(order)")
                seen.insert(order)
            }
            // Every mix the rule allows comes up: no picture or one in its own spot (5, 17 and 89 of them).
            XCTAssertEqual(seen.count, [3: 5, 4: 17, 5: 89][n], "the mixes of \(n) pictures")
        }
    }

    func testTheAnswersAreMixedEveryGame() throws {
        let options = try load("birthday_gift").questions[0].options
        var random = ToyStoreSeededRandom(seed: 5)
        var previous: [String]?
        var firstPlaces: [String: Int] = [:]
        for _ in 0..<600 {
            let mixed = CinemaRules.shuffledOptions(options, using: &random, avoid: previous.map { [$0] } ?? []).map(\.emotion)
            XCTAssertEqual(mixed.sorted(), ["angry", "happy", "sad"])
            XCTAssertNotEqual(mixed, previous, "never the same order twice running")
            firstPlaces[mixed[0], default: 0] += 1
            previous = mixed
        }
        XCTAssertEqual(Set(firstPlaces.keys), ["happy", "sad", "angry"])
        XCTAssertTrue(firstPlaces.values.allSatisfy { $0 > 100 }, "\(firstPlaces)")
    }

    func testANewGameMixesTheAnswersAgain() throws {
        let birthday = try load("birthday_gift")
        let first = try session(birthday, seed: 1)
        let second = try session(birthday, seed: 1, previous: first.optionOrders.map { $0.map(\.emotion) })
        XCTAssertNotEqual(first.options.map(\.emotion), second.options.map(\.emotion))
        let help = try load("asking_for_help")
        for seed in UInt64(1)...200 {
            let a = try session(help, seed: seed)
            let b = try session(help, seed: seed + 1000, previous: a.optionOrders.map { $0.map(\.emotion) })
            for i in 0...1 {
                XCTAssertNotEqual(a.optionOrders[i].map(\.emotion), b.optionOrders[i].map(\.emotion), "question \(i + 1), seed \(seed)")
            }
        }
    }

    /// Each question's answers are mixed on their own: the second question never shows the first one's order.
    func testTheNextQuestionMixesItsAnswersAgain() throws {
        let film = try load("new_friend_at_recess")
        var firstPlaces: [String: Int] = [:]
        for seed in UInt64(1)...600 {
            let orders = try session(film, seed: seed).optionOrders.map { $0.map(\.emotion) }
            XCTAssertNotEqual(orders[0], orders[1], "seed \(seed)")
            XCTAssertEqual(orders[1].sorted(), ["happy", "sad", "surprised"])
            firstPlaces[orders[1][0], default: 0] += 1
        }
        XCTAssertEqual(Set(firstPlaces.keys), ["happy", "sad", "surprised"])
        XCTAssertTrue(firstPlaces.values.allSatisfy { $0 > 120 }, "\(firstPlaces)")
    }

    func testTwoAnswersStillChangeTheirOrderAfterTheQuestionBefore() throws {
        let options = Array(try load("asking_for_help").questions[0].options.prefix(2))
        var random = ToyStoreSeededRandom(seed: 8)
        for _ in 0..<100 {
            // Two answers have two orders: the question before counts, the last game's order cannot be kept out too.
            let mixed = CinemaRules.shuffledOptions(options, using: &random, avoid: [["worried", "calm"], ["calm", "worried"]])
            XCTAssertEqual(mixed.map(\.emotion), ["calm", "worried"])
        }
    }

    // MARK: The gold star

    func testAFinishedFilmIsSavedForTheStar() {
        XCTAssertEqual(CinemaRules.parseCompleted(nil), [])
        XCTAssertEqual(CinemaRules.parseCompleted(""), [])
        let once = CinemaRules.withCompleted(nil, "birthday_gift")
        XCTAssertEqual(once, "birthday_gift")
        XCTAssertEqual(CinemaRules.withCompleted(once, "birthday_gift"), once)
        let two = CinemaRules.withCompleted(once, "a_rainy_day")
        XCTAssertEqual(CinemaRules.parseCompleted(two), ["birthday_gift", "a_rainy_day"])
        XCTAssertEqual(two, "a_rainy_day,birthday_gift")
        XCTAssertEqual(CinemaRules.parseCompleted(" x, ,y,"), ["x", "y"])
    }

    // MARK: The narration's timing

    /// Plays a film with `starts` and speech lasting `durations`; returns each sentence's (start, end).
    private func play(_ starts: [Int], _ durations: [Int], gap: Int = 250) -> [(Int, Int)] {
        let timeline = CinemaNarrationTimeline(startsMs: starts, gapMs: gap)
        var said: [(Int, Int)] = []
        var endsAt = -1
        var t = 0
        while !timeline.isDone && t < 120_000 {
            if timeline.speaking >= 0 && t >= endsAt { timeline.finished(timeline.speaking, nowMs: t) }
            if let i = timeline.due(t) {
                timeline.started(i)
                endsAt = t + durations[i]
                said.append((t, endsAt))
            }
            t += 10
        }
        XCTAssertTrue(timeline.isDone)
        return said
    }

    func testEachSentenceStartsAtItsMomentWhenTheVoiceIsQuick() {
        let said = play([200, 2300, 4300, 6300, 8000], [1500, 1000, 1400, 1400, 900])
        XCTAssertEqual(said.map(\.0), [200, 2300, 4300, 6300, 8000])
    }

    func testALongSentenceIsNeverCutOrOverlapped() {
        let starts = [200, 2300, 4300, 6300, 8000]
        let said = play(starts, [3600, 1500, 2600, 2500, 1500])
        XCTAssertEqual(said.count, 5)
        for i in 1..<said.count {
            XCTAssertGreaterThanOrEqual(said[i].0, said[i - 1].1 + 250, "sentence \(i) starts after \(i - 1) ended")
            XCTAssertGreaterThanOrEqual(said[i].0, starts[i], "sentence \(i) not before its moment")
        }
    }

    func testNothingIsDueBeforeItsMomentOrWhileSpeaking() {
        let timeline = CinemaNarrationTimeline(startsMs: [1000, 1200])
        XCTAssertNil(timeline.due(999))
        XCTAssertEqual(timeline.due(1000), 0)
        timeline.started(0)
        XCTAssertNil(timeline.due(5000))
        timeline.finished(0, nowMs: 5000)
        XCTAssertNil(timeline.due(5100), "a short pause between sentences")
        XCTAssertEqual(timeline.due(5250), 1)
        timeline.started(1)
        XCTAssertFalse(timeline.isDone)
        timeline.finished(1, nowMs: 6000)
        XCTAssertTrue(timeline.isDone)
        XCTAssertNil(timeline.due(9000))
    }

    func testASilentVoiceDoesNotStopTheStoryForLong() throws {
        let library = try XCTUnwrap(CinemaLibrary.bundled)
        for film in library.films().map(\.film) {
            let texts = film.narration.map(\.text) + film.questions.flatMap { [$0.question] + ($0.feedback.map { [$0] } ?? []) }
                + (film.closing.map { [$0] } ?? [])
            let longest = texts.flatMap { t in CinemaFilms.contentLanguages.map { t[$0] } }.map(CinemaNarrationTimeline.patienceMs).max() ?? 0
            XCTAssertTrue((5000...15000).contains(longest), "\(film.id): \(longest)")
        }
        XCTAssertEqual(CinemaNarrationTimeline.patienceMs("Hello"), 2500 + 110 * 5)
    }

    /// The new films' narration parts start at their scenes (the owner's videos: 10.03 s, 10.03 s and 9.49 s).
    func testTheNarrationPartsMeetTheirScenes() throws {
        let cuts: [String: ([Int], Int)] = [
            "first_day_of_school": ([2000, 4000, 6000, 8000], 10_030),
            "new_friend_at_recess": ([2000, 3917, 6000, 7958], 10_030),
            "asking_for_help": ([1458, 3458, 5458, 7458], 9_490)
        ]
        for (id, (sceneCuts, length)) in cuts {
            let starts = try load(id).narration.map(\.atMs)
            XCTAssertEqual(starts.sorted(), starts)
            XCTAssertTrue(starts.allSatisfy { (0..<(length - 1000)).contains($0) }, id)
            for cut in sceneCuts.suffix(2) {
                XCTAssertTrue(starts.contains { ((cut - 250)..<cut).contains($0) }, "\(id): a part just before the cut at \(cut)")
            }
            let said = play(starts, starts.map { _ in 2600 })
            for i in 1..<said.count { XCTAssertGreaterThanOrEqual(said[i].0, starts[i]) }
        }
    }

    /// The owner, 2026-12-21: the film can be paused. The sentence cut off by the pause is said again from its start.
    func testASentenceCutOffByAPauseIsSaidAgainFromItsStart() {
        let timeline = CinemaNarrationTimeline(startsMs: [200, 2300, 4300, 5000], joined: [false, false, false, true])
        XCTAssertEqual(timeline.interrupt(), -1, "nothing was being said")
        XCTAssertEqual(timeline.due(200), 0)
        timeline.started(0)
        timeline.finished(0, nowMs: 1500)
        XCTAssertEqual(timeline.due(2300), 1)
        timeline.started(1)
        XCTAssertEqual(timeline.interrupt(), 1, "paused while sentence 2 is said")
        XCTAssertFalse(timeline.filmMustWait(4400), "the film does not wait for a voice that stopped")
        XCTAssertEqual(timeline.due(2600), 1, "sentence 2 again, at once")
        timeline.started(1)
        timeline.finished(1, nowMs: 3500)
        // A joined part the voice had reached: the whole breath is said again, from the part before the comma.
        XCTAssertEqual(timeline.due(4300), 2)
        timeline.started(2)
        timeline.reached(3)
        XCTAssertEqual(timeline.interrupt(), 2)
        XCTAssertEqual(timeline.next, 2)
        XCTAssertEqual(timeline.due(5100), 2)
        timeline.started(2)
        XCTAssertTrue(timeline.filmMustWait(5100), "the joined part waits for the voice again")
        timeline.reached(3)
        timeline.finished(2, nowMs: 6000)
        XCTAssertTrue(timeline.isDone)
    }

    func testTheFilmWaitsForALongSentenceThenGoesOn() {
        let timeline = CinemaNarrationTimeline(startsMs: [200, 2300, 4300])
        XCTAssertEqual(timeline.due(200), 0)
        timeline.started(0)
        XCTAssertFalse(timeline.filmMustWait(2299), "the next moment has not come")
        XCTAssertTrue(timeline.filmMustWait(2300), "the next moment came while sentence 1 is still said")
        XCTAssertNil(timeline.due(2300), "never over the sentence before")
        timeline.finished(0, nowMs: 2310)
        XCTAssertFalse(timeline.filmMustWait(2310), "the voice is free: the film goes on")
        XCTAssertNil(timeline.due(2400), "a short breath first")
        XCTAssertEqual(timeline.due(2560), 1)
        timeline.started(1)
        timeline.finished(1, nowMs: 3000)
        XCTAssertFalse(timeline.filmMustWait(4300), "a short sentence: no waiting")
        XCTAssertEqual(timeline.due(4300), 2)
        timeline.started(2)
        XCTAssertFalse(timeline.filmMustWait(9000), "after the last sentence nothing waits")
    }

    /// "…עם אמא ואבא," + "נפרד מהם…": the part after the comma is said in the same breath, and the film waits at its
    /// moment until the voice reaches its first word.
    func testAPartAfterACommaIsSaidInTheSameBreathAndStillStartsItsScene() {
        let timeline = CinemaNarrationTimeline(startsMs: [200, 5850, 7850, 9000], joined: [false, false, true, false])
        XCTAssertEqual(timeline.group(0), 0...0)
        XCTAssertEqual(timeline.group(1), 1...2, "the comma part and the part after it")
        timeline.started(0)
        timeline.finished(0, nowMs: 2000)
        XCTAssertEqual(timeline.due(5850), 1)
        timeline.started(1)
        XCTAssertNil(timeline.due(7850), "the joined part is not said on its own")
        XCTAssertTrue(timeline.filmMustWait(7850), "its moment came before the voice reached it: the film waits")
        timeline.reached(2)
        XCTAssertEqual(timeline.next, 3, "three sentences started")
        XCTAssertFalse(timeline.filmMustWait(7900), "the voice reached it: the film goes on")
        XCTAssertTrue(timeline.filmMustWait(9000), "the next sentence waits for the whole breath to end")
        timeline.finished(1, nowMs: 9500)
        XCTAssertEqual(timeline.due(9800), 3)
    }

    func testAJoinedPartTheVoiceNeverReportedCountsAsSaidWhenTheBreathEnds() {
        let timeline = CinemaNarrationTimeline(startsMs: [0, 1000, 2000], joined: [false, true, true])
        XCTAssertEqual(timeline.group(0), 0...2)
        timeline.started(0)
        timeline.reached(1)
        timeline.finished(0, nowMs: 2500)
        XCTAssertTrue(timeline.isDone)
        XCTAssertEqual(timeline.next, 3)
    }
}
