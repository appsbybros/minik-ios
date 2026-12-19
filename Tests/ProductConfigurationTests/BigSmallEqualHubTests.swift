import XCTest
@testable import MinikPlus

/// What the hub gets from Big · Small · Equal: the texts in every language, the spoken Hebrew, the saved place,
/// the attempts and their rewards, Learning Progress's fields and the QA scenes.
final class BigSmallEqualHubTests: XCTestCase {
    func testEveryLanguageHasEveryText() {
        for locale in InterfaceLocaleID.allCases {
            let copy = BigSmallEqualCopy(locale: locale)
            var texts = [copy.title, copy.menu, copy.drag, copy.level1, copy.level2, copy.level3, copy.mixed,
                         copy.finished, copy.hearInstructions, copy.skip, copy.close,
                         copy.progress(3, 8), copy.squares(4, 6)]
            texts += BigSmallEqualSign.allCases.map { copy.name(of: $0) }
            texts += (1...BigSmallEqualRules.mixed).map { copy.instruction(stage: $0) }
            for text in texts {
                XCTAssertFalse(text.isEmpty, locale.rawValue)
                XCTAssertFalse(text.hasPrefix("bigSmallEqual."), "\(locale.rawValue): \(text)")
                XCTAssertFalse(text.contains("%"), "\(locale.rawValue): \(text)")
            }
        }
    }

    func testEnglishAndHebrewTexts() {
        let en = BigSmallEqualCopy(locale: .english)
        XCTAssertEqual("Big · Small · Equal", en.title)
        XCTAssertEqual("Big · Small ·\nEqual", en.menu)
        XCTAssertEqual("Drag the right sign into the middle square.", en.drag)
        XCTAssertEqual("Compare the amounts. Drag the right sign into the middle square.", en.instruction(stage: 1))
        XCTAssertEqual("Now everything together! Drag the right sign into the middle square.", en.instruction(stage: 4))
        XCTAssertEqual("3 of 8 right answers to the next level", en.progress(3, 8))
        XCTAssertEqual("Left: 4. Right: 6.", en.squares(4, 6))
        XCTAssertEqual("Less than", en.name(of: .less))

        let he = BigSmallEqualCopy(locale: .hebrew)
        XCTAssertEqual("גדול • קטן • שווה", he.title)
        XCTAssertEqual("גררו את הסימן המתאים לריבוע האמצעי.", he.drag)
        XCTAssertEqual("מדהים! סיימתם את כל הרמות!", he.finished)
    }

    /// The four Hebrew texts the game says (one recording each), exactly as the recorder's list has them.
    func testHebrewSpokenTexts() {
        XCTAssertEqual(BigSmallEqualSpeech.expectedHebrewSpokenTexts, BigSmallEqualSpeech.allHebrewSpokenTexts())
        let speech = BigSmallEqualSpeech(screen: .hebrew)
        XCTAssertEqual(.hebrew, speech.spoken)
        XCTAssertEqual(BigSmallEqualSpeech.expectedHebrewSpokenTexts[1], speech.spokenInstruction(stage: 2))
        XCTAssertEqual(BigSmallEqualSpeech.expectedHebrewSpokenTexts[3], speech.spokenInstruction(stage: 4))
        XCTAssertEqual(.english, BigSmallEqualSpeech(screen: .english).spoken)
    }

    func testProgressIsSavedPerLearnedLanguage() throws {
        let suiteName = "BigSmallEqualHubTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let hebrew = BigSmallEqualUserDefaultsStore(language: .hebrew, defaults: defaults)
        let english = BigSmallEqualUserDefaultsStore(language: .english, defaults: defaults)

        XCTAssertEqual(BigSmallEqualProgress(), hebrew.load())
        hebrew.save(BigSmallEqualProgress(stage: 3, correct: 5))
        XCTAssertEqual("3,5", defaults.string(forKey: "minik.big-small-equal.progress.v1.he"))
        XCTAssertEqual(BigSmallEqualProgress(stage: 3, correct: 5), hebrew.load())
        XCTAssertEqual(BigSmallEqualProgress(), english.load())
        english.save(BigSmallEqualProgress(stage: 2, correct: 1))
        XCTAssertEqual("2,1", defaults.string(forKey: "minik.big-small-equal.progress.v1.en"))

        XCTAssertEqual(BigSmallEqualStoredKeys.progress(for: LanguageIdentifier(rawValue: "ar")), BigSmallEqualStoredKeys.englishProgress)
        XCTAssertEqual(
            Set(BigSmallEqualStoredKeys.learnerKeys.map(\.name)),
            ["minik.big-small-equal.progress.v1.he", "minik.big-small-equal.progress.v1.en"]
        )
        XCTAssertTrue(BigSmallEqualStoredKeys.learnerKeys.allSatisfy { $0.kind == .string })
    }

    func testSignsAreGradedAttemptsAndRewards() throws {
        let exercise = BigSmallEqualExercise(kind: .numbers, left: 4, right: 6)
        let right = BigSmallEqualAttempt(exercise: exercise, chosen: .less, isCorrect: true, attemptIndex: 2, stage: 2, spokenHebrew: true)
        let wrong = BigSmallEqualAttempt(exercise: exercise, chosen: .greater, isCorrect: false, attemptIndex: 1, stage: 2, spokenHebrew: false)

        let data = try XCTUnwrap(BigSmallEqualProgressReporting.attemptData(for: right))
        XCTAssertEqual(data.itemID, ActivityItemID(rawValue: "bigSmallEqual.numbers.4.6"))
        XCTAssertEqual(data.result, .correct)
        XCTAssertEqual(data.activityFamily, .pairs)
        XCTAssertEqual(data.skillID, BigSmallEqualProgressReporting.skillID)

        let policy = RewardPolicy.androidBigSmallEqualReference
        XCTAssertEqual(policy.rules[.correctAnswer], RewardRule(pointsDelta: 1, streakEffect: .increment))
        XCTAssertEqual(policy.rules[.incorrectAnswer], RewardRule(pointsDelta: 0, streakEffect: .reset))

        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let correctEvent = try XCTUnwrap(
                BigSmallEqualProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(correctEvent.context.activityID, ProgressActivityID(rawValue: "language.bigSmallEqual"))
            XCTAssertEqual(BigSmallEqualRewardMapper.rewardEvent(for: correctEvent)?.reason, .correctAnswer)
            let wrongEvent = try XCTUnwrap(
                BigSmallEqualProgressReporting.activityEvent(for: wrong, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(BigSmallEqualRewardMapper.rewardEvent(for: wrongEvent)?.reason, .incorrectAnswer)
        }
        for product in [ProductVariant.minikMath, .minikPingPong] {
            let event = try XCTUnwrap(
                BigSmallEqualProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertNil(BigSmallEqualRewardMapper.rewardEvent(for: event))
        }
    }

    /// Android LearningAnswers.bseAnswer (856ec95).
    func testLearningProgressFields() {
        let things = BigSmallEqualExercise(kind: .objects, left: 3, right: 3, thing: .ruler)
        let wrong = BigSmallEqualAttempt(exercise: things, chosen: .greater, isCorrect: false, attemptIndex: 1, stage: 1, spokenHebrew: true)
        XCTAssertEqual("objects", wrong.learningItem)
        XCTAssertEqual("equal_greater", wrong.learningChosen)
        XCTAssertTrue(wrong.isFirstTry)
        let big = BigSmallEqualExercise(kind: .bigNumbers, left: 18, right: 11)
        let right = BigSmallEqualAttempt(exercise: big, chosen: .greater, isCorrect: true, attemptIndex: 2, stage: 4, spokenHebrew: false)
        XCTAssertEqual("big_numbers", right.learningItem)
        XCTAssertNil(right.learningChosen)
        XCTAssertFalse(right.isFirstTry)
    }

    func testQAScenesParse() {
        XCTAssertEqual(BigSmallEqualQAScene.parse("hover.he.s3"), BigSmallEqualQAScene(state: .hover, locale: .hebrew, stage: 3))
        XCTAssertEqual(BigSmallEqualQAScene.parse("right"), BigSmallEqualQAScene(state: .right, locale: nil, stage: nil))
        XCTAssertEqual(BigSmallEqualQAScene.parse("start.ar.s4"), BigSmallEqualQAScene(state: .start, locale: .arabic, stage: 4))
        XCTAssertEqual(BigSmallEqualQAScene.parse("card.pt-BR"), BigSmallEqualQAScene(state: .card, locale: .portugueseBrazil, stage: nil))
        XCTAssertEqual(BigSmallEqualQAScene.parse("start.s9")?.stage, nil)
        XCTAssertNil(BigSmallEqualQAScene.parse("nothing"))
        XCTAssertNil(BigSmallEqualQAScene.parse(nil))
        XCTAssertEqual(BigSmallEqualQAScene.parse("numbers")?.progress, BigSmallEqualProgress(stage: 2, correct: 3))
        XCTAssertEqual(BigSmallEqualQAScene.parse("laststar.s2")?.progress, BigSmallEqualProgress(stage: 2, correct: 7))
        XCTAssertEqual(BigSmallEqualQAScene.parse("finished")?.progress.stage, BigSmallEqualRules.mixed)
    }

    func testSignMotionFollowsAndroidsInterpolators() {
        let start = Date(timeIntervalSince1970: 0)
        let snap = BigSmallEqualChannel.tween(from: 0, to: 100, start: start, duration: 0.22, easing: .overshoot(1.2))
        XCTAssertEqual(0, snap.value(at: start), accuracy: 0.001)
        XCTAssertGreaterThan(snap.value(at: start.addingTimeInterval(0.16)), 100, "the snap overshoots a little")
        XCTAssertEqual(100, snap.value(at: start.addingTimeInterval(1)), accuracy: 0.001)
        let wobble = BigSmallEqualChannel.keyframes([0, -8, 8, -4, 4, 0], start: start, duration: 0.36, easing: .accelerateDecelerate)
        XCTAssertEqual(0, wobble.value(at: start.addingTimeInterval(0.36)), accuracy: 0.001)
        XCTAssertLessThan(wobble.value(at: start.addingTimeInterval(0.08)), 0)
        XCTAssertEqual(start.addingTimeInterval(0.36), wobble.end)
        XCTAssertEqual(7, BigSmallEqualChannel.fixed(7).value(at: start))
    }
}
