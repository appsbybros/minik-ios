import XCTest
@testable import MinikPlus

/// What the Cinema says and keeps: where the parts of a sentence said in one breath start in its recording, the Hila
/// clip of every Hebrew text it says (tools/hebrew-speech, its Cinema section), each child's gold stars per learning
/// language (Android a9a3f88), and the points of an answer.
final class CinemaSpeechTests: XCTestCase {

    // MARK: Parts said in one breath (CinemaVoiceTiming)

    /// 10 ms windows: `pattern` of (loud?, windows).
    private func levels(_ pattern: [(Bool, Int)]) -> [Double] {
        pattern.flatMap { loud, count in Array(repeating: loud ? -12.0 : -60.0, count: count) }
    }

    func testThePartAfterTheCommaStartsWhereTheCommasPauseEnds() {
        // Quiet start, "…ואבא," (1 s), the comma's pause (0.35 s), a short gap between words (50 ms), "נפרד מהם…".
        let clip = levels([(false, 14), (true, 100), (false, 35), (true, 60), (false, 5), (true, 80), (false, 20)])
        let starts = CinemaVoiceTiming.partStarts(levels: clip, partLengths: [32, 24])
        XCTAssertEqual(starts.count, 1)
        XCTAssertEqual(starts[0], 1.49, accuracy: 0.001)
    }

    func testTheLongestPausesAreTheCommasInOrder() {
        // Three parts: two comma pauses (0.3 s, 0.4 s) and a shorter pause between words (0.1 s) before them.
        let clip = levels([(true, 50), (false, 10), (true, 50), (false, 30), (true, 70), (false, 40), (true, 40)])
        let starts = CinemaVoiceTiming.partStarts(levels: clip, partLengths: [10, 10, 10])
        XCTAssertEqual(starts.count, 2)
        XCTAssertEqual(starts[0], 1.4, accuracy: 0.001)
        XCTAssertEqual(starts[1], 2.5, accuracy: 0.001)
    }

    func testWithoutAPauseThePartsStartByTheirLength() {
        let clip = levels([(false, 10), (true, 200), (false, 10)])
        let starts = CinemaVoiceTiming.partStarts(levels: clip, partLengths: [30, 10])
        XCTAssertEqual(starts.count, 1)
        // 0.1 s of quiet, then 2 s of speech: three quarters of it before the second part.
        XCTAssertEqual(starts[0], 0.1 + 2.0 * 0.75, accuracy: 0.001)
        XCTAssertEqual(CinemaVoiceTiming.partStarts(levels: clip, partLengths: [30]), [])
    }

    // MARK: Hila's clips

    /// Every Hebrew text the cinema says: each narration group (the parts after a comma said with the part before,
    /// as CinemaGame says them), each question, feedback and closing message, and the two instructions.
    private func hebrewTexts() throws -> [String] {
        let library = try XCTUnwrap(CinemaLibrary.bundled)
        var texts = [CinemaCopy(locale: .hebrew).chooseFilm, CinemaCopy(locale: .hebrew).putInOrder]
        for film in library.films().map(\.film) {
            let parts = film.narration.map { $0.text["he"] }
            var first = 0
            while first < parts.count {
                var end = first + 1
                while end < parts.count, parts[end - 1].trimmingCharacters(in: .whitespaces).hasSuffix(",") { end += 1 }
                texts.append(parts[first..<end].joined(separator: " "))
                first = end
            }
            for question in film.questions {
                texts.append(question.question["he"])
                if let feedback = question.feedback { texts.append(feedback["he"]) }
            }
            if let closing = film.closing { texts.append(closing["he"]) }
        }
        return texts
    }

    @MainActor
    func testEveryHebrewTextHasItsOwnRecording() throws {
        let texts = try hebrewTexts()
        XCTAssertEqual(texts.count, 31)
        XCTAssertTrue(texts.contains("הוא הגיע לבית הספר עם אמא ואבא, נפרד מהם והתרגש להיכנס."), "said in one breath")
        let recorded = texts.filter { CinemaVoice.wholeClip($0, languageTag: "he-IL") != nil }
        if recorded.isEmpty {
            throw XCTSkip("The Cinema's Hila clips are not recorded yet (tools/hebrew-speech record).")
        }
        for text in texts {
            XCTAssertNotNil(CinemaVoice.wholeClip(text, languageTag: "he-IL"), text)
        }
    }

    @MainActor
    func testTheInstructionsAreSaidInTheInterfaceLanguage() {
        XCTAssertEqual(CinemaCopy(locale: .hebrew).chooseFilm, "בחרו סרט")
        XCTAssertEqual(CinemaCopy(locale: .hebrew).putInOrder, "סדרו את התמונות לפי סדר האירועים בסיפור.")
        XCTAssertEqual(CinemaVoice.contentTag("he"), "he-IL")
        XCTAssertEqual(CinemaVoice.contentTag("en"), "en-US")
    }

    // MARK: Gold stars per child and learning language

    func testHebrewAndEnglishKeepTheirOwnStars() throws {
        XCTAssertEqual(CinemaProgressRepository.key(learnsHebrew: true, englishOnly: false), CinemaProgressRepository.key)
        XCTAssertEqual(CinemaProgressRepository.key(learnsHebrew: false, englishOnly: false), CinemaProgressRepository.englishKey)
        // The English-only app keeps its English stars under the first key, as Android does.
        XCTAssertEqual(CinemaProgressRepository.key(learnsHebrew: false, englishOnly: true), CinemaProgressRepository.key)

        let suite = "CinemaSpeechTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let hebrew = CinemaProgressRepository(learnedLanguage: .hebrew, englishOnly: false, userDefaults: defaults)
        let english = CinemaProgressRepository(learnedLanguage: .english, englishOnly: false, userDefaults: defaults)
        hebrew.save("birthday_gift")
        XCTAssertEqual(hebrew.load(), "birthday_gift")
        XCTAssertNil(english.load())
        english.save("asking_for_help")
        XCTAssertEqual(hebrew.load(), "birthday_gift")
        XCTAssertEqual(english.load(), "asking_for_help")
        // Each child has its own stars: ChildProfileStore swaps both keys with the learner.
        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let names = Set(ChildProfileStoredKey.learnerKeys(for: product).map(\.name))
            XCTAssertTrue(names.isSuperset(of: [CinemaProgressRepository.key, CinemaProgressRepository.englishKey]), "\(product)")
        }
    }

    // MARK: Points and streak

    func testARightAnswerIsAPointAndAWrongOneEndsTheStreak() throws {
        let right = CinemaAnswer(kind: .order(film: "birthday_gift"), correct: true, firstTry: true, countsInLearningProgress: true, language: "he")
        let wrong = CinemaAnswer(kind: .feeling(answer: "sad", chosen: "happy"), correct: false, firstTry: true, countsInLearningProgress: true, language: "en")
        let event = try XCTUnwrap(CinemaRewardMapper.rewardEvent(sourceEventID: UUID(), product: .minikPlus, answer: right, occurredAt: Date()))
        XCTAssertEqual(event.reason, .correctAnswer)
        XCTAssertEqual(CinemaRewardMapper.rewardEvent(sourceEventID: UUID(), product: .minikPlusEnglish, answer: wrong, occurredAt: Date())?.reason,
                       .incorrectAnswer)
        XCTAssertNil(CinemaRewardMapper.rewardEvent(sourceEventID: UUID(), product: .minikMath, answer: right, occurredAt: Date()))
        let policy = RewardPolicy.androidCinemaReference
        XCTAssertEqual(policy.rules[.correctAnswer], RewardRule(pointsDelta: 1, streakEffect: .increment))
        XCTAssertEqual(policy.rules[.incorrectAnswer], RewardRule(pointsDelta: 0, streakEffect: .reset))
    }
}
