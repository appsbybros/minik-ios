import XCTest
@testable import MinikPlus

/// Android GameSpeechTest (f322517, with 5dd4fbc): what the games say. An instruction once, waiting for the words to
/// end, and the language of numbers and shapes. Then what the Catch games say on iOS, and that every Hebrew sentence
/// they can say is listed for the recordings.
final class CatchGameSpeechTests: XCTestCase {
    // MARK: An instruction that stays the same is said in full once

    func testTheFirstQuestionSaysItAllThenOnlyWhatIsAsked() {
        let memory = CatchInstructionMemory()
        XCTAssertTrue(memory.sayFull("1|listenNumber"))
        XCTAssertFalse(memory.sayFull("1|listenNumber"))
        XCTAssertFalse(memory.sayFull("1|listenNumber"))
    }

    func testAnotherLevelOrKindOfQuestionSaysItAllAgain() {
        let memory = CatchInstructionMemory()
        XCTAssertTrue(memory.sayFull("2|listenNumber"))
        XCTAssertTrue(memory.sayFull("2|countNumber")) // another kind
        XCTAssertFalse(memory.sayFull("2|countNumber"))
        XCTAssertTrue(memory.sayFull("2|listenNumber")) // and back
        XCTAssertTrue(memory.sayFull("3|listenNumber")) // a new level
        XCTAssertFalse(memory.sayFull("3|listenNumber"))
    }

    func testStagesThatTakeTurnsKeepTheirOwnMemory() {
        let memory = CatchInstructionMemory()
        XCTAssertTrue(memory.sayFull("4", channel: "COUNT"))
        XCTAssertTrue(memory.sayFull("4", channel: "PAY"))
        XCTAssertFalse(memory.sayFull("4", channel: "COUNT"))
        XCTAssertFalse(memory.sayFull("4", channel: "PAY"))
        XCTAssertTrue(memory.sayFull("5", channel: "COUNT"))
    }

    func testAfterABreakItIsSaidInFullAgain() {
        let memory = CatchInstructionMemory()
        XCTAssertTrue(memory.sayFull("1|listenShape"))
        memory.forget()
        XCTAssertTrue(memory.sayFull("1|listenShape"))
        XCTAssertFalse(memory.sayFull("1|listenShape"))
    }

    // MARK: Going on after the words were said

    private final class FakeTime {
        var now: Int64 = 0
        var pending: [(Int64, () -> Void)] = []

        func schedule(_ delay: Int64, _ block: @escaping () -> Void) {
            pending.append((now + delay, block))
        }

        func advance(to t: Int64) {
            now = t
            while true {
                let due = pending.enumerated().filter { $0.element.0 <= now }.min { $0.element.0 < $1.element.0 }
                guard let due else { break }
                pending.remove(at: due.offset)
                due.element.1()
            }
        }
    }

    private func afterSpeech(_ time: FakeTime, min: Int64, max: Int64, gap: Int64 = 0, then: @escaping () -> Void) -> CatchAfterSpeech {
        CatchAfterSpeech(schedule: { time.schedule($0, $1) }, now: { time.now }, minMs: min, maxMs: max, gapMs: gap, then: then)
    }

    func testWaitsForTheWordsButNotLessThanTheUsualPause() {
        let time = FakeTime()
        var went = 0
        let wait = afterSpeech(time, min: 800, max: 5000) { went += 1 }
        time.advance(to: 300)
        wait.spoken() // a short word, said in 0.3 s
        time.advance(to: 799)
        XCTAssertEqual(went, 0)
        time.advance(to: 800)
        XCTAssertEqual(went, 1)
        time.advance(to: 6000) // the longest wait passes: nothing more
        XCTAssertEqual(went, 1)
    }

    func testALongWordIsSaidToTheEndBeforeGoingOn() {
        let time = FakeTime()
        var went = 0
        let wait = afterSpeech(time, min: 800, max: 5000) { went += 1 }
        time.advance(to: 2000)
        XCTAssertEqual(went, 0, "still speaking at 2 s: no next round yet")
        wait.spoken()
        XCTAssertEqual(went, 1)
        wait.spoken()
        time.advance(to: 9000)
        XCTAssertEqual(went, 1)
    }

    func testAGapFollowsTheWordsSoTheNextWordIsNotGluedToThem() {
        let time = FakeTime()
        var went = 0
        let wait = afterSpeech(time, min: 800, max: 6000, gap: 700) { went += 1 }
        time.advance(to: 2000)
        wait.spoken() // a long word ended at 2 s
        time.advance(to: 2699)
        XCTAssertEqual(went, 0)
        time.advance(to: 2700)
        XCTAssertEqual(went, 1)
    }

    func testWithoutAnEndFromTheVoiceItGoesOnAfterTheLongestWait() {
        let time = FakeTime()
        var went = 0
        _ = afterSpeech(time, min: 800, max: 5000) { went += 1 }
        time.advance(to: 4999)
        XCTAssertEqual(went, 0)
        time.advance(to: 5000)
        XCTAssertEqual(went, 1)
    }

    func testACancelledWaitNeverGoesOn() {
        let time = FakeTime()
        var went = 0
        let wait = afterSpeech(time, min: 800, max: 5000) { went += 1 }
        wait.cancel()
        wait.spoken()
        time.advance(to: 10000)
        XCTAssertEqual(went, 0)
    }

    // MARK: The language of the numbers and shapes

    func testNumbersAndShapesAreSaidInTheLanguageTheChildLearns() {
        XCTAssertTrue(CatchGameVoice.learnsHebrew(englishOnly: false, learnedLanguage: "he"))
        XCTAssertTrue(CatchGameVoice.learnsHebrew(englishOnly: false, learnedLanguage: "iw"))
        XCTAssertFalse(CatchGameVoice.learnsHebrew(englishOnly: false, learnedLanguage: "en"))
        XCTAssertFalse(CatchGameVoice.learnsHebrew(englishOnly: true, learnedLanguage: "he"))
        XCTAssertFalse(CatchGameVoice.learnsHebrew(englishOnly: false, learnedLanguage: nil))
    }

    func testEveryGameSpeaksTheLanguageTheChildLearns() {
        // "באנגלית כל משחק מדבר אנגלית": a child who learns English hears English, whatever the screen's language.
        let english = CatchGameVoice.spoken(englishOnly: false, learnedLanguage: "en", learned: "en-GB")
        XCTAssertFalse(english.hebrew)
        XCTAssertEqual(english.strings, .english)
        XCTAssertEqual(english.voiceTag, "en-GB")
        XCTAssertEqual(CatchGameVoice.spoken(englishOnly: false, learnedLanguage: "en", learned: nil).voiceTag, "en-US")
        // A child who learns Hebrew hears Hebrew, on an English screen too.
        let hebrew = CatchGameVoice.spoken(englishOnly: false, learnedLanguage: "he", learned: "he-IL")
        XCTAssertTrue(hebrew.hebrew)
        XCTAssertEqual(hebrew.strings, .hebrew)
        XCTAssertEqual(hebrew.voiceTag, "he-IL")
        // The English-only apps always speak English.
        let englishOnly = CatchGameVoice.spoken(englishOnly: true, learnedLanguage: "he", learned: "he-IL")
        XCTAssertFalse(englishOnly.hebrew)
        XCTAssertEqual(englishOnly.voiceTag, "en-US")
        // The voice never comes from the other language's tag.
        XCTAssertEqual(CatchGameVoice.voiceTag(hebrew: true, learned: "en-US"), "he-IL")
        XCTAssertEqual(CatchGameVoice.voiceTag(hebrew: false, learned: "he-IL"), "en-US")
    }

    // MARK: What the Catch games say (iOS)

    private func task(_ mode: CatchMode, level: Int, prompt: CatchPrompt, target: String, glyph: CatchGlyph) -> CatchTask {
        CatchTask(mode: mode, level: level, prompt: prompt, target: target, choices: [CatchItem(id: target, glyph: glyph)])
    }

    func testAHebrewLetterIsSaidInOneSentenceWithItsInstruction() {
        let speech = CatchGameSpeech(screen: .hebrew, learnsHebrew: true)
        let t = task(.hebrewLetters, level: 4, prompt: .byEar, target: "ם", glyph: .print)
        let full = speech.taskSpeech(t, full: true)
        XCTAssertEqual(full.map(\.text), ["מצאו את האות מ' סופית"])
        XCTAssertEqual(full.first?.languageTag, "he-IL")
        XCTAssertEqual(speech.taskSpeech(t, full: false).map(\.text), ["מ' סופית"])
    }

    func testOnAnEnglishScreenTheHebrewLetterFollowsTheEnglishSentence() {
        let speech = CatchGameSpeech(screen: .english, learnsHebrew: true)
        let t = task(.hebrewLetters, level: 1, prompt: .byEar, target: "ב", glyph: .print)
        let parts = speech.taskSpeech(t, full: true)
        XCTAssertEqual(parts.map(\.text), ["Find the letter", "ב"])
        XCTAssertEqual(parts.map(\.languageTag), ["en", "he-IL"])
    }

    func testEnglishLettersAreHandedToTheVoiceInLowerCase() {
        // Apple's voices say a lone capital as "Capital M" (LearningSpeechLetterName).
        let speech = CatchGameSpeech(screen: .english, learnsHebrew: false)
        let t = task(.englishLetters, level: 1, prompt: .byEar, target: "m", glyph: .upper)
        XCTAssertEqual(speech.taskSpeech(t, full: true).map(\.text), ["Find the letter", "m"])
    }

    func testNumbersAndShapesAreSaidInTheLearnedLanguageWhateverTheScreen() {
        // A child who learns Hebrew on a Hebrew screen: the whole sentence in Hebrew.
        let hebrew = CatchGameSpeech(screen: .hebrew, learnsHebrew: true)
        let number = task(.numbers, level: 4, prompt: .byEar, target: "29", glyph: .number)
        XCTAssertEqual(hebrew.taskSpeech(number, full: true).map(\.text), ["מצאו את המספר עשרים ותשע"])
        XCTAssertEqual(hebrew.taskSpeech(number, full: false).map(\.text), ["עשרים ותשע"])
        let shape = task(.shapes, level: 1, prompt: .byEar, target: "triangle", glyph: .shape)
        XCTAssertEqual(hebrew.taskSpeech(shape, full: true).map(\.text), ["מצאו את המשולש!"])
        XCTAssertEqual(hebrew.taskSpeech(shape, full: false).map(\.text), ["משולש"])
        // On another screen (the owner, 2026-12-22; Android 1.25.8) the instruction is in the screen's language,
        // and only the number or the shape's name in Hebrew.
        let onEnglish = CatchGameSpeech(screen: .english, learnsHebrew: true)
        let parts = onEnglish.taskSpeech(number, full: true)
        XCTAssertEqual(parts.map(\.text), ["Find the number", "עשרים ותשע"])
        XCTAssertEqual(parts.map(\.languageTag), ["en", "he-IL"])
        XCTAssertEqual(onEnglish.taskSpeech(number, full: false).map(\.text), ["עשרים ותשע"])
        XCTAssertEqual(onEnglish.taskSpeech(shape, full: true).map(\.text), ["Find the shape", "משולש"])
        XCTAssertEqual(onEnglish.taskSpeech(shape, full: false).map(\.text), ["משולש"])
        let counting = task(.numbers, level: 2, prompt: .count, target: "4", glyph: .number)
        XCTAssertEqual(onEnglish.taskSpeech(counting, full: true).map(\.text), ["Count and catch the correct number!"])
        let onFrench = CatchGameSpeech(screen: .french, learnsHebrew: true)
        XCTAssertEqual(onFrench.taskSpeech(shape, full: true).map(\.text), [onFrench.spokenCopy.sayFindTheShape, "משולש"])
        XCTAssertTrue(CatchGameVoice.explainsInScreenLanguage(learnsHebrew: true, screen: .english))
        XCTAssertFalse(CatchGameVoice.explainsInScreenLanguage(learnsHebrew: true, screen: .hebrew))
        XCTAssertFalse(CatchGameVoice.explainsInScreenLanguage(learnsHebrew: false, screen: .hebrew))
        let english = CatchGameSpeech(screen: .hebrew, learnsHebrew: false)
        XCTAssertEqual(english.taskSpeech(number, full: true).map(\.text), ["Find the number 29"])
        XCTAssertEqual(english.taskSpeech(shape, full: true).map(\.text), ["Find the triangle!"])
        // A counting task shows the objects: the short form says nothing.
        let count = task(.numbers, level: 2, prompt: .count, target: "4", glyph: .number)
        XCTAssertTrue(english.taskSpeech(count, full: false).isEmpty)
    }

    func testEveryHebrewSentenceIsListedForTheRecordings() {
        let all = Set(CatchGameSpeech.allHebrewSpokenTexts())
        XCTAssertTrue(all.contains("מצאו את האות א"))
        XCTAssertTrue(all.contains("מצאו את האות מ' סופית"))
        XCTAssertTrue(all.contains("מצאו בכתב את האות צ' סופית"))
        XCTAssertTrue(all.contains("מצאו את המספר תשעים ותשע"))
        XCTAssertTrue(all.contains("כל הכבוד! סיימתם את רמה ארבע!"))
        XCTAssertTrue(all.contains("מצאו את הטרפז!"))
        XCTAssertTrue(all.contains("נסו שוב!"))
        // Every sentence a Hebrew task can say is in the list.
        let speech = CatchGameSpeech(screen: .hebrew, learnsHebrew: true)
        for mode in [CatchMode.hebrewLetters, .hebrewForms, .numbers, .shapes] {
            for level in 1...5 {
                let random = CatchRandom(seed: UInt64(level))
                var progress = CatchProgress(level: level)
                for _ in 0..<60 {
                    let t = CatchRules.pickTask(mode, progress, random)
                    for full in [true, false] {
                        for part in speech.taskSpeech(t, full: full) {
                            XCTAssertTrue(all.contains(part.text), "\(mode) \(level): \(part.text)")
                        }
                    }
                    for part in speech.praise(t, encouragement: true, pick: 0) + speech.tryAgain(t, index: 0) + speech.tryAgain(t, index: 1) {
                        XCTAssertTrue(all.contains(part.text), "\(mode) \(level): \(part.text)")
                    }
                    progress = progress.afterTask(mode, target: t.target, wrongTaps: 0).progress
                    progress.level = level
                }
            }
        }
        for level in 1...5 {
            for part in speech.levelEnd(level) {
                XCTAssertTrue(all.contains(part.text), part.text)
            }
        }
        XCTAssertTrue(all.contains(speech.welcomeBack().first?.text ?? "-"))
        // No text carries points or direction marks: the recordings are filed under the plain text.
        for text in all {
            XCTAssertFalse(text.unicodeScalars.contains { (0x0591...0x05C7).contains($0.value) }, text)
            XCTAssertFalse(text.contains("\u{2068}") || text.contains("\u{2069}"), text)
        }
    }
}
