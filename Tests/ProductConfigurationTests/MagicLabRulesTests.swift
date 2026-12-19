import XCTest
@testable import MinikPlus

/// Android LabRulesTest and LabVoiceTest (magiclab): units and stages, the saved progress, the tasks the maker
/// builds, and what the voice says when. The task maker's random numbers are SplitMix64 on iOS (Kotlin's Random
/// cannot be reproduced), so the checks are about every task, not about one seed's sequence.
final class MagicLabRulesTests: XCTestCase {
    private let config = LabConfig()

    private func alone(_ key: String = "k") -> TaskOutcome { TaskOutcome(key: key, tries: 1, helped: false) }
    private func missed(_ key: String = "k") -> TaskOutcome { TaskOutcome(key: key, tries: 3, helped: true) }

    private func runUnit(_ p: LabProgress, _ aloneCount: Int) -> (LabProgress, UnitEnd?) {
        var cur = p
        var end: UnitEnd?
        let size = config.unitSize(cur.current!)
        for i in 0 ..< size {
            let (next, e) = LabRules.afterTask(cur, i < aloneCount ? alone("k\(i)") : missed("k\(i)"), config: config)
            cur = next
            if i < size - 1 { XCTAssertNil(e) } else { end = e }
        }
        return (cur, end)
    }

    private func tasks(_ topic: LabTopic, _ stage: Int, _ n: Int = 120, seed: UInt64 = 1) -> [LabTask] {
        let maker = LabTaskMaker(random: MagicLabRandom(seed: seed))
        return (0 ..< n).map { maker.next(topic, stage: stage, LabProgress(topic: topic.ordinal, stage: stage), index: $0) }
    }

    private func word(picture: String?) -> LabWord {
        LabContent.words.first { $0.picture == picture }!
    }

    private func firstScalar(_ text: String) -> Unicode.Scalar? { text.unicodeScalars.first }

    // MARK: Units, stages and topics

    func testAUnitWithEnoughRightAloneMovesToTheNextStage() throws {
        let (p, end) = runUnit(LabProgress(), 4)
        let e = try XCTUnwrap(end)
        XCTAssertTrue(e.passed)
        XCTAssertTrue(e.stageUp)
        XCTAssertFalse(e.topicDone)
        XCTAssertEqual(p.topic, 0)
        XCTAssertEqual(p.stage, 1)
        XCTAssertEqual(p.unitTasks, 0)
        XCTAssertEqual(p.stars, 4)
    }

    func testAUnitWithTooFewStaysOnTheStageAndTakesNothingAway() throws {
        let (p, end) = runUnit(LabProgress(stage: 1, stars: 7), 3)
        XCTAssertFalse(try XCTUnwrap(end).passed)
        XCTAssertEqual(p.stage, 1)
        XCTAssertEqual(p.topic, 0)
        XCTAssertEqual(p.stars, 10)
        XCTAssertEqual(p.tasks, 6)
    }

    func testTheLastStageFinishesTheTopic() throws {
        let (p, end) = runUnit(LabProgress(stage: 1), 6)
        let e = try XCTUnwrap(end)
        XCTAssertTrue(e.topicDone)
        XCTAssertEqual(e.topic, .vowelA)
        XCTAssertEqual(p.topic, 1)
        XCTAssertEqual(p.stage, 0)
        XCTAssertTrue(p.done.contains(.vowelA))
        XCTAssertEqual(p.stats(.vowelA).stars, 3)
    }

    func testWordLevelsAreStages() throws {
        var p = LabProgress(topic: LabTopic.words.ordinal)
        for _ in 0 ..< 4 { p = runUnit(p, 6).0 }
        XCTAssertEqual(p.topic, LabTopic.words.ordinal)
        XCTAssertEqual(p.stage, 4)
        let (after, end) = runUnit(p, 6)
        XCTAssertTrue(try XCTUnwrap(end).topicDone)
        XCTAssertEqual(after.current, .sentences)
    }

    func testTheChallengeIsAlwaysWon() throws {
        let (p, end) = runUnit(LabProgress(topic: LabTopic.challenge.ordinal), 0)
        let e = try XCTUnwrap(end)
        XCTAssertEqual(e.size, 8)
        XCTAssertTrue(e.challengeWon)
        XCTAssertTrue(p.finished)
        // After the end, tasks are recorded but the path stays finished.
        let (q, e2) = LabRules.afterTask(p, alone(), config: config)
        XCTAssertNil(e2)
        XCTAssertTrue(q.finished)
    }

    func testPractisingAgainNeverMovesThePath() {
        let p = LabProgress(topic: 3, stage: 1, unitTasks: 2, unitAlone: 2)
        let q = LabRules.record(p, topic: .vowelA, alone("w:bed"), config: config, onPath: false)
        XCTAssertEqual(q.topic, 3)
        XCTAssertEqual(q.stage, 1)
        XCTAssertEqual(q.unitTasks, 2)
        XCTAssertTrue(q.topics.isEmpty)
        XCTAssertEqual(q.stars, 1)
        XCTAssertEqual(q.recent, ["w_bed"])
    }

    func testHelpAndTriesAreRecordedApart() {
        var p = LabProgress()
        p = LabRules.afterTask(p, TaskOutcome(key: "a", tries: 1, helped: true), config: config).0
        p = LabRules.afterTask(p, TaskOutcome(key: "b", tries: 2, helped: false), config: config).0
        p = LabRules.afterTask(p, TaskOutcome(key: "c", tries: 1, helped: false), config: config).0
        XCTAssertEqual(p.alone, 1)
        XCTAssertEqual(p.helped, 1)
        XCTAssertEqual(p.tries, 4)
        XCTAssertEqual(p.tasks, 3)
        XCTAssertEqual(p.unitAlone, 1)
        XCTAssertEqual(p.stats(.vowelA), TopicStats(tasks: 3, alone: 1, helped: 1, tries: 4))
        XCTAssertEqual(p.items["a"], ItemStats(seen: 1, missed: 1))
    }

    func testProgressSurvivesSaving() {
        var p = LabProgress(
            topic: 4, stage: 1, unitTasks: 3, unitAlone: 2, taught: [.vowelA, .vowelI], done: [.vowelA],
            namesUnderPictures: false
        )
        p = LabRules.afterTask(p, TaskOutcome(key: "w:מִ;x", tries: 2, helped: false), config: config).0
        XCTAssertEqual(LabProgress.parse(p.serialize()), p)
        XCTAssertEqual(LabProgress.parse(nil), LabProgress())
        XCTAssertEqual(LabProgress.parse("garbage"), LabProgress())
        XCTAssertEqual(LabProgress.parse("v=1;t=99;s=7").stage, 0)
        XCTAssertTrue(LabProgress.parse("v=1;t=99;s=7").finished)
    }

    func testPassThresholdIsConfigurable() {
        let strict = LabConfig(unitSize: 8, passAlone: 7)
        XCTAssertEqual(strict.passFor(.vowelI), 7)
        XCTAssertEqual(strict.passFor(.words), 7)
        XCTAssertEqual(strict.passFor(.challenge), 0)
    }

    /// A topic opened from the book before it was done is done once a practice unit is passed alone.
    func testCatchingUpOnAnOpenTopic() {
        let p = LabProgress(topic: LabTopic.words.ordinal, done: [.vowelA])
        let (q, end) = LabRules.practiceEnd(p, topic: .dagesh, alone: 4, size: 6, config: config, catchUp: true)
        XCTAssertTrue(q.done.contains(.dagesh))
        XCTAssertTrue(end.topicDone && end.stageUp)
        XCTAssertEqual(q.topic, p.topic)
        let (r, e2) = LabRules.practiceEnd(p, topic: .dagesh, alone: 3, size: 6, config: config, catchUp: true)
        XCTAssertFalse(r.done.contains(.dagesh))
        XCTAssertFalse(e2.topicDone)
        // Practising a topic already done never changes anything.
        let (s, e3) = LabRules.practiceEnd(p, topic: .vowelA, alone: 6, size: 6, config: config)
        XCTAssertEqual(s, p)
        XCTAssertFalse(e3.stageUp)
    }

    // MARK: The task maker

    func testVowelTasksAskOnlyTheTopicsVowel() throws {
        for topic in LabTopic.allCases where topic.vowel != nil {
            for stage in 0 ... 1 {
                for t in tasks(topic, stage) {
                    XCTAssertEqual(t.kind, .soundPicture)
                    XCTAssertEqual(t.guided, stage == 0)
                    let target = try XCTUnwrap(LabNikud.firstSyllable(t.target))
                    XCTAssertEqual(target.vowel, topic.vowel)
                    XCTAssertEqual(t.options.count, 3)
                    XCTAssertEqual(t.correct.count, 1)
                    XCTAssertEqual(t.target, word(picture: t.options[t.answer].picture).first?.text)
                    for (i, o) in t.options.enumerated() {
                        let w = try XCTUnwrap(word(picture: o.picture).first)
                        XCTAssertEqual(w.letter, target.letter, "same letter")
                        if i != t.answer { XCTAssertNotEqual(w.vowel, target.vowel, "\(o.text) also starts with \(t.target)") }
                    }
                    // Two distractors with two different vowels.
                    XCTAssertEqual(Set(t.options.compactMap { word(picture: $0.picture).first?.vowel }).count, 3)
                }
            }
        }
    }

    func testBothMarksOfAVowelAreAsked() {
        let a = Set(tasks(.vowelA, 0, 200).compactMap { LabNikud.firstSyllable($0.target)?.mark })
        XCTAssertEqual(a, [.kamatz, .patach])
        let u = Set(tasks(.vowelU, 1, 200).compactMap { LabNikud.firstSyllable($0.target)?.mark })
        XCTAssertEqual(u, [.shuruk, .kubutz])
    }

    func testNothingUntaughtIsShown() throws {
        // Before the shva topic no target has a shva; before the dagesh topic none needs the dagesh rule.
        for topic in LabTopic.allCases where topic.ordinal < LabTopic.dagesh.ordinal {
            for stage in 0 ..< topic.stages {
                for t in tasks(topic, stage, 80) {
                    XCTAssertFalse(LabNikud.contains(t.target, LabNikud.shva), "\(t.target) in \(topic)")
                    if t.kind == .wordPicture {
                        XCTAssertTrue(try XCTUnwrap(LabContent.words.first { $0.pointed == t.target }).simple, t.target)
                    }
                    if t.kind == .soundPicture, let syl = LabNikud.firstSyllable(t.target), "בכפ".unicodeScalars.contains(syl.letter) {
                        XCTAssertTrue(syl.dagesh, "rafe \(t.target) before the dagesh")
                    }
                }
            }
        }
        // The potions come after the five vowels, and the mixed practice too.
        XCTAssertTrue(LabTopic.potions.ordinal > LabTopic.vowelU.ordinal && LabTopic.mixed.ordinal > LabTopic.vowelU.ordinal)
    }

    func testPotionsAcceptEveryMarkOfTheVowel() throws {
        for stage in 0 ... 1 {
            for t in tasks(.potions, stage) {
                XCTAssertTrue(t.bottles)
                XCTAssertEqual(t.options.count, stage == 0 ? 3 : 4)
                let vowel = try XCTUnwrap(t.made(t.options[t.answer])).vowel
                for (i, o) in t.options.enumerated() {
                    XCTAssertEqual(o.mark?.vowel == vowel, t.correct.contains(i))
                }
                let letter = try XCTUnwrap(firstScalar(t.target))
                XCTAssertTrue(LabContent.potionLetters.unicodeScalars.contains(letter), t.target)
                if stage == 1 { XCTAssertEqual(word(picture: t.picture).first?.vowel, vowel) }
            }
        }
    }

    func testDageshChoicesTestTheDot() throws {
        for stage in 0 ... 1 {
            for t in tasks(.dagesh, stage) {
                XCTAssertEqual(Set(t.options.map { "\($0.text)\($0.dagesh)" }).count, t.options.count)
                switch t.kind {
                case .soundSyllable, .pictureSyllable:
                    let right = try XCTUnwrap(LabNikud.firstSyllable(t.options[t.answer].text))
                    // The same vowel with the other dagesh is always a choice.
                    XCTAssertTrue(t.options.contains { o in
                        guard let s = LabNikud.firstSyllable(o.text) else { return false }
                        return s.vowel == right.vowel && s.dagesh != right.dagesh
                    }, t.target)
                case .dageshPotion:
                    let right = t.options[t.answer]
                    XCTAssertTrue(t.options.contains { $0.mark == right.mark && $0.dagesh != right.dagesh })
                default:
                    XCTFail("\(t.kind) in the dagesh topic")
                }
            }
        }
    }

    func testFindTheShva() {
        for t in tasks(.shva, 0) where t.kind == .findShva {
            XCTAssertEqual(t.options.filter { LabNikud.contains($0.text, LabNikud.shva) }.count, 1)
            XCTAssertTrue(LabNikud.contains(t.options[t.answer].text, LabNikud.shva))
            XCTAssertNil(t.targetSay)
        }
        let aloneTasks = tasks(.shva, 1)
        XCTAssertTrue(aloneTasks.allSatisfy { !$0.guided })
        XCTAssertTrue(aloneTasks.contains { $0.kind == .chunksPicture })
    }

    /// Without שְׁזִיף, מְנוֹרָה and מְכוֹנִית the shva part still has more words than the "not again within" window,
    /// and every task kind of it (both stages) finds three different pictures.
    func testTheShvaPartHasEnoughWords() {
        XCTAssertGreaterThan(LabContent.shvaWords.count, config.recentSize)
        for stage in 0 ... 1 {
            for t in tasks(.shva, stage, 200) where t.kind != .findShva {
                XCTAssertEqual(Set(t.options.map(\.picture)).count, 3)
                XCTAssertTrue(LabContent.shvaWords.contains { $0.picture == t.options[t.answer].picture }, t.target)
            }
        }
        let asked = Set(tasks(.shva, 1, 300).filter { $0.kind != .findShva }.map(\.key))
        XCTAssertGreaterThanOrEqual(asked.count, 10)
    }

    func testReadingChoicesGetCloser() {
        for level in 1 ... 5 {
            for t in tasks(.words, level - 1, 60) {
                XCTAssertEqual(Set(t.options.map(\.picture)).count, 3)
                let right = word(picture: t.options[t.answer].picture)
                XCTAssertEqual(t.target, right.pointed)
                XCTAssertFalse(t.guided)
                if level == 1 { XCTAssertEqual(Set(t.options.compactMap { firstScalar($0.text) }).count, 3, t.target) }
                let first = firstScalar(right.plain)
                let sameLetterWords = LabContent.words.filter { firstScalar($0.plain) == first }.count
                if level == 5 && sameLetterWords >= 3 {
                    XCTAssertGreaterThanOrEqual(t.options.filter { firstScalar($0.text) == first }.count, 2, t.target)
                }
            }
        }
    }

    func testSentencesMatchTheirLevel() throws {
        for level in 1 ... 5 {
            for t in tasks(.sentences, level - 1, 40) {
                let s = try XCTUnwrap(LabContent.sentences.first { $0.pointed == t.target })
                XCTAssertEqual(s.level, level)
                XCTAssertEqual(t.options[t.answer].picture, LabContent.scenePicture(s.scene))
            }
        }
    }

    func testTheRightAnswerMoves() {
        for topic in LabTopic.allCases {
            let places = tasks(topic, 0, 60).map(\.answer)
            XCTAssertGreaterThan(Set(places).count, 1, "\(topic) always in one place")
            for i in 2 ..< places.count {
                XCTAssertFalse(places[i] == places[i - 1] && places[i] == places[i - 2], "\(topic): three times in place \(places[i])")
            }
        }
    }

    func testRecentWordsAreNotAskedAgain() {
        let maker = LabTaskMaker(random: MagicLabRandom(seed: 5))
        var p = LabProgress()
        var keys: [String] = []
        for i in 0 ..< 30 {
            let t = maker.next(.vowelI, stage: 0, p, index: i)
            XCTAssertFalse(p.recent.suffix(5).contains(LabProgress.safeKey(t.key)), "\(t.key) again")
            keys.append(t.key)
            p = LabRules.afterTask(p, TaskOutcome(key: t.key, tries: 1, helped: false), config: config).0
        }
        XCTAssertGreaterThan(Set(keys).count, 8)
    }

    func testTheChallengeMixesEverythingAlone() {
        let maker = LabTaskMaker(random: MagicLabRandom(seed: 9))
        let p = LabProgress(topic: LabTopic.challenge.ordinal)
        let list = (0 ..< 8).map { maker.next(.challenge, stage: 0, p, index: $0) }
        XCTAssertTrue(list.allSatisfy { !$0.guided })
        XCTAssertGreaterThanOrEqual(Set(list.map(\.kind)).count, 5)
    }

    // MARK: What the voice says (LabVoiceTest)

    /// The full instruction the first time, then only the sound (the owner: once or twice is enough).
    func testTheInstructionIsSaidInFullOnceThenOnlyTheSound() {
        let memory = InstructionMemory()
        let list = tasks(.vowelA, 0, 6)
        let said = list.map { TaskSpeech.of($0, full: memory.sayFull($0, mixed: false), byButton: false) }
        XCTAssertTrue(said[0].instruction)
        XCTAssertTrue(said.dropFirst().allSatisfy { !$0.instruction })
        // With the sound, the sound itself is still said every time.
        for (t, s) in zip(list, said) { XCTAssertEqual(s.sound, t.targetSay) }
    }

    /// Each kind of task is said in full the first time it appears in a topic, then not again.
    func testANewKindOfTaskIsSaidInFullAgain() {
        let memory = InstructionMemory()
        for stage in 0 ... 1 {
            var heard = Set<LabInstruction>()
            for t in tasks(.dagesh, stage, 8) {
                XCTAssertEqual(memory.sayFull(t, mixed: false), heard.insert(t.instruction).inserted, "\(stage) \(t.instruction)")
            }
        }
        // Another topic: everything is new.
        XCTAssertTrue(memory.sayFull(tasks(.shva, 0, 1)[0], mixed: false))
    }

    func testEnteringOrALessonStartsAgain() {
        let memory = InstructionMemory()
        let t = tasks(.vowelI, 1, 1)[0]
        XCTAssertTrue(memory.sayFull(t, mixed: false))
        XCTAssertFalse(memory.sayFull(t, mixed: false))
        memory.reset()
        XCTAssertTrue(memory.sayFull(t, mixed: false))
    }

    /// The big challenge and practising every topic done mix the kinds: the instruction is said every time.
    func testMixedTasksAlwaysGetTheWholeInstruction() {
        let memory = InstructionMemory()
        let maker = LabTaskMaker(random: MagicLabRandom(seed: 4))
        let p = LabProgress(topic: LabTopic.challenge.ordinal)
        for i in 0 ..< 16 { XCTAssertTrue(memory.sayFull(maker.next(.challenge, stage: 0, p, index: i), mixed: false)) }
        let t = tasks(.vowelA, 1, 1)[0]
        for _ in 0 ..< 3 { XCTAssertTrue(memory.sayFull(t, mixed: true)) }
    }

    func testReadingAloneSaysNothingButTheSpeakerSaysItAll() {
        let t = tasks(.words, 0, 1)[0]
        XCTAssertFalse(t.guided)
        XCTAssertEqual(TaskSpeech.of(t, full: false, byButton: false), TaskSpeech(instruction: false, sound: nil))
        XCTAssertEqual(TaskSpeech.of(t, full: true, byButton: false), TaskSpeech(instruction: true, sound: nil))
        XCTAssertEqual(TaskSpeech.of(t, full: false, byButton: true), TaskSpeech(instruction: true, sound: t.targetSay))
    }

    func testWithoutEncouragementOnlyWhatComesNextIsSaid() {
        XCTAssertEqual(LabVoice.unitSpeech(encourage: true, wellDone: "Well done!", next: "Now read alone!"), "Well done! Now read alone!")
        XCTAssertEqual(LabVoice.unitSpeech(encourage: false, wellDone: "Well done!", next: "Now read alone!"), "Now read alone!")
        XCTAssertEqual(LabVoice.unitSpeech(encourage: true, wellDone: "Well done!", next: nil), "Well done!")
        XCTAssertEqual(LabVoice.unitSpeech(encourage: false, wellDone: "Well done!", next: nil), "")
    }

    /// The next task waits for both the animation and the voice, in either order, and starts once.
    func testTheNextTaskWaitsForTheVoice() {
        var runs = 0
        let a = WhenAllDone(["time", "voice"]) { runs += 1 }
        a.done("time")
        a.done("time")
        XCTAssertEqual(runs, 0)
        a.done("voice")
        XCTAssertEqual(runs, 1)
        a.done("voice")
        XCTAssertEqual(runs, 1)
        XCTAssertTrue(a.isDone)

        let b = WhenAllDone(["time", "voice"]) { runs += 1 }
        b.done("voice")
        b.cancel()
        b.done("time")
        XCTAssertEqual(runs, 1)

        var empty = 0
        _ = WhenAllDone([]) { empty += 1 }
        XCTAssertEqual(empty, 1)
        XCTAssertGreaterThan(LabVoice.maxSpeechSeconds("מִינִיק שׁוֹתֶה מַיִם."), LabVoice.maxSpeechSeconds("מִי"))
    }
}
