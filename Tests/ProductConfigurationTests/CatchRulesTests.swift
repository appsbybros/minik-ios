import XCTest
@testable import MinikPlus

/// Android CatchRulesTest and LearningFocusTest's Catch part (f322517): the flying-Minik games' rules, the tasks of
/// every game and level, the choosing of targets, and the saved progress. Android's CatchSpeech.hebrewVoice tests
/// are not ported: the phone voice's spellings are not used on iOS (Hebrew is recorded; see the handoff).
final class CatchRulesTests: XCTestCase {
    private let runs = 400

    private func tasks(_ mode: CatchMode, _ level: Int, seed: UInt64 = 7, progress: CatchProgress? = nil) -> [CatchTask] {
        let random = CatchRandom(seed: seed)
        let start = progress ?? CatchProgress(level: level)
        return (0..<runs).map { _ in CatchRules.pickTask(mode, start, random) }
    }

    private func letters(_ s: String) -> [String] {
        s.map { String($0) }
    }

    // MARK: Every task of every game and level

    func testEveryTaskHasExactlyOneRightMinikAndNoTwoAlike() {
        for mode in CatchMode.allCases {
            for level in CatchRules.minLevel...CatchRules.maxLevel {
                for t in tasks(mode, level) {
                    XCTAssertEqual(t.rightIndices.count, 1, "\(mode) \(level) \(t)")
                    XCTAssertEqual(Set(t.choices.map(\.id)).count, t.choices.count, "\(mode) \(level) \(t)")
                    XCTAssertEqual(t.mode, mode)
                    XCTAssertEqual(t.level, level)
                    // UPPER I and lower l are the same stroke: never together, never one shown and the other flying.
                    let texts = t.choices.map(\.text) + t.shown.map(\.text)
                    XCTAssertFalse(texts.contains("I") && texts.contains("l"), "\(t)")
                }
            }
        }
    }

    func testCharactersPerLevelAsPlanned() {
        let expected: [CatchGameKind: [Int]] = [
            .letters: [3, 4, 5, 4, 5],
            .forms: [3, 4, 4, 4, 5],
            .numbers: [3, 4, 4, 5, 5],
            .shapes: [3, 4, 5, 4, 5]
        ]
        for mode in CatchMode.allCases {
            for level in 1...5 {
                let n = expected[mode.game]![level - 1]
                XCTAssertEqual(CatchRules.level(mode, level).characters, n, "\(mode) \(level)")
                XCTAssertTrue(tasks(mode, level).allSatisfy { $0.choices.count == n }, "\(mode) \(level)")
            }
        }
        // The owner's numbers for Catch the Letters: 3, 4 and 5 Minik on the first three levels.
        XCTAssertEqual((1...3).map { CatchRules.level(.hebrewLetters, $0).characters }, [3, 4, 5])
    }

    func testTheFloatGetsFasterButStaysGentle() {
        let speeds = (1...5).map { CatchRules.level(.hebrewLetters, $0).speed }
        XCTAssertEqual(speeds.first, 1)
        for i in 1..<speeds.count {
            XCTAssertGreaterThan(speeds[i], speeds[i - 1])
        }
        XCTAssertLessThanOrEqual(speeds.last ?? 0, 1.5)
    }

    func testTenTasksALevelExceptTheFormsIntroduction() {
        for mode in CatchMode.allCases {
            for level in 1...5 {
                let expected = mode.game == .forms && level == 1 ? CatchRules.introLetters(mode).count : 10
                XCTAssertEqual(CatchRules.level(mode, level).tasks, expected, "\(mode) \(level)")
            }
        }
        XCTAssertEqual(CatchRules.level(.hebrewForms, 1).tasks, 27)
        XCTAssertEqual(CatchRules.level(.englishForms, 1).tasks, 26)
    }

    // MARK: Hebrew letters

    func testHebrewLevelOneUsesTheFirstLettersOfTheLearningPathWithDifferentShapes() {
        let first = Set(letters(CatchRules.hebrewFirst))
        for t in tasks(.hebrewLetters, 1) {
            XCTAssertEqual(t.prompt, .byEar)
            XCTAssertTrue(t.choices.allSatisfy { first.contains($0.id) && $0.glyph == .print })
            for (i, a) in t.choices.enumerated() {
                for (j, b) in t.choices.enumerated() where i != j {
                    XCTAssertFalse(CatchRules.lookAlike(a, b), "\(a) \(b)")
                }
            }
        }
    }

    func testHebrewLevelTwoUsesMoreLettersStillDifferentShapes() {
        let all = tasks(.hebrewLetters, 2)
        let seen = Set(all.flatMap { $0.choices.map(\.id) })
        XCTAssertGreaterThanOrEqual(seen.count, 20)
        XCTAssertTrue(seen.allSatisfy { !CatchRules.isFinal($0) })
        for t in all {
            for (i, a) in t.choices.enumerated() {
                for (j, b) in t.choices.enumerated() where i != j {
                    XCTAssertFalse(CatchRules.lookAlike(a, b))
                }
            }
        }
    }

    func testHebrewLevelThreePutsTheSimilarLettersTogether() {
        for t in tasks(.hebrewLetters, 3) {
            guard let group = CatchRules.hebrewSimilar.first(where: { $0.contains(t.target) }) else {
                XCTFail("\(t.target) is in no group")
                continue
            }
            let ids = Set(t.choices.map(\.id))
            XCTAssertTrue(Set(letters(group)).isSubset(of: ids), "\(t)")
        }
        let targets = Set(tasks(.hebrewLetters, 3).map(\.target))
        XCTAssertEqual(targets, Set(letters(CatchRules.hebrewSimilar.joined())))
    }

    func testHebrewLevelFourAsksForFinalsBesideTheirLetters() {
        let base = ["ך": "כ", "ם": "מ", "ן": "נ", "ף": "פ", "ץ": "צ"]
        let all = tasks(.hebrewLetters, 4)
        XCTAssertEqual(Set(all.map(\.target)), Set(base.keys))
        for t in all {
            XCTAssertTrue(CatchRules.isFinal(t.target))
            XCTAssertTrue(t.choices.contains { $0.id == base[t.target] }, "\(t)")
        }
        // Said explicitly: "מצאו את האות" + "מ' סופית" (as the learning path says it).
        XCTAssertEqual(CatchRules.spokenLetter("ם", hebrew: true), "מ' סופית")
        XCTAssertEqual(CatchRules.spokenLetter("ץ", hebrew: true), "צ' סופית")
        XCTAssertEqual(CatchRules.spokenLetter("ש", hebrew: true), "ש")
    }

    func testHebrewLevelFiveUsesAllLettersAndFinals() {
        let targets = Set(tasks(.hebrewLetters, 5).map(\.target))
        XCTAssertEqual(CatchRules.hebrewAll.count, 27)
        XCTAssertGreaterThanOrEqual(targets.count, 25)
        XCTAssertTrue(targets.contains { CatchRules.isFinal($0) })
        // Each final right after its own letter, as the learning path orders them.
        XCTAssertEqual(Array(CatchRules.hebrewAll.prefix(13)), ["א", "ב", "ג", "ד", "ה", "ו", "ז", "ח", "ט", "י", "כ", "ך", "ל"])
    }

    // MARK: English letters

    func testEnglishLevelsOneAndTwoAreUpperThenLowerCase() {
        XCTAssertTrue(tasks(.englishLetters, 1).allSatisfy { $0.choices.allSatisfy { $0.glyph == .upper } })
        XCTAssertTrue(tasks(.englishLetters, 2).allSatisfy { $0.choices.allSatisfy { $0.glyph == .lower } })
        XCTAssertEqual(CatchRules.spokenLetter("m", hebrew: false), "M")
    }

    func testEnglishMixedLevelAcceptsTheLetterInEitherCase() {
        var upperRight = 0
        var lowerRight = 0
        for t in tasks(.englishLetters, 3) {
            XCTAssertTrue(Set(t.choices.map(\.glyph)).count == 2 || t.choices.contains { $0.text == "i" }, "\(t)")
            let right = t.choices[t.rightIndices[0]]
            XCTAssertEqual(right.id, t.target)
            if right.glyph == .upper { upperRight += 1 } else { lowerRight += 1 }
        }
        XCTAssertTrue(upperRight > 50 && lowerRight > 50, "\(upperRight) \(lowerRight)")
        // A task's right answer does not depend on the case.
        let t = CatchTask(
            mode: .englishLetters, level: 3, prompt: .byEar, target: "g",
            choices: [CatchItem(id: "g", glyph: .upper), CatchItem(id: "q", glyph: .lower)]
        )
        XCTAssertTrue(t.isRight(0))
        XCTAssertFalse(t.isRight(1))
        XCTAssertFalse(t.isRight(2))
        XCTAssertFalse(t.isRight(-1))
    }

    func testEnglishLevelFourIsMostlyBdpq() {
        let all = tasks(.englishLetters, 4)
        let bdpq: Set<String> = ["b", "d", "p", "q"]
        XCTAssertGreaterThan(all.filter { bdpq.contains($0.target) }.count, all.count / 2)
        for t in all where bdpq.contains(t.target) {
            XCTAssertEqual(Set(t.choices.map(\.id)), bdpq)
            XCTAssertTrue(t.choices.allSatisfy { $0.glyph == .lower })
        }
    }

    // MARK: Letter forms

    func testHebrewFormsIntroductionGoesThroughAllLettersInSmallGroups() {
        let random = CatchRandom(seed: 3)
        for i in 0..<27 {
            let t = CatchRules.pickTask(.hebrewForms, CatchProgress(level: 1, done: i), random)
            XCTAssertEqual(t.prompt, .meet)
            XCTAssertEqual(t.target, CatchRules.hebrewAll[i])
            XCTAssertEqual(t.shown.map(\.glyph), [.print, .cursive])
            XCTAssertTrue(t.shown.allSatisfy { $0.id == t.target })
            XCTAssertEqual(t.choices.count, 3)
            XCTAssertTrue(t.choices.allSatisfy { $0.glyph == .cursive })
            XCTAssertEqual(CatchInstruction.of(t), .meetCursive)
        }
        XCTAssertEqual(CatchRules.introGroup(CatchRules.hebrewAll, 1), ["א", "ב", "ג"])
        XCTAssertEqual(CatchRules.introGroup(CatchRules.hebrewAll, 26), Array(CatchRules.hebrewAll.suffix(3)))
    }

    func testHebrewFormsLevelsShowOneFormAndAskForTheOther() {
        for t in tasks(.hebrewForms, 2) {
            XCTAssertEqual(t.prompt, .shown)
            XCTAssertEqual(t.shown, [CatchItem(id: t.target, glyph: .print)])
            XCTAssertTrue(t.choices.allSatisfy { $0.glyph == .cursive })
            XCTAssertEqual(CatchInstruction.of(t), .findCursive)
        }
        for t in tasks(.hebrewForms, 3) {
            XCTAssertEqual(t.shown, [CatchItem(id: t.target, glyph: .cursive)])
            XCTAssertTrue(t.choices.allSatisfy { $0.glyph == .print })
            XCTAssertEqual(CatchInstruction.of(t), .findPrint)
        }
        for t in tasks(.hebrewForms, 4) {
            XCTAssertEqual(t.prompt, .byEar)
            XCTAssertTrue(t.shown.isEmpty)
            XCTAssertTrue(t.choices.allSatisfy { $0.glyph == .cursive })
            XCTAssertEqual(CatchInstruction.of(t), .listenCursive)
        }
        let five = tasks(.hebrewForms, 5)
        XCTAssertEqual(Set(five.map(\.prompt)), [.shown, .byEar])
        XCTAssertGreaterThan(five.filter { CatchRules.isFinal($0.target) }.count, runs / 5)
        // Level 5 brings look-alikes (in the form the Minik carry) together.
        let withAlike = five.filter { t in
            let right = t.choices[t.rightIndices[0]]
            return t.choices.contains { $0.id != t.target && CatchRules.lookAlike($0, right) }
        }
        XCTAssertGreaterThan(withAlike.count, runs / 4)
    }

    func testEnglishFormsUpperAndLowerCase() {
        let intro = CatchRules.pickTask(.englishForms, CatchProgress(level: 1, done: 0), CatchRandom(seed: 1))
        XCTAssertEqual(intro.target, "a")
        XCTAssertEqual(intro.shown.map(\.text), ["A", "a"])
        XCTAssertEqual(CatchInstruction.of(intro), .meetLower)
        XCTAssertTrue(tasks(.englishForms, 2).allSatisfy { t in t.shown.count == 1 && t.shown[0].glyph == .upper && t.choices.allSatisfy { $0.glyph == .lower } })
        XCTAssertTrue(tasks(.englishForms, 3).allSatisfy { t in t.shown.count == 1 && t.shown[0].glyph == .lower && t.choices.allSatisfy { $0.glyph == .upper } })
        XCTAssertTrue(tasks(.englishForms, 4).allSatisfy { t in t.prompt == .byEar && t.choices.allSatisfy { $0.glyph == .lower } })
        let bdpq: Set<String> = ["b", "d", "p", "q"]
        XCTAssertGreaterThan(tasks(.englishForms, 5).filter { bdpq.contains($0.target) }.count, runs / 3)
    }

    func testAShownCapitalINeverFliesBesideALowerL() {
        let random = CatchRandom(seed: 11)
        for _ in 0..<2000 {
            let t = CatchRules.pickTask(.englishForms, CatchProgress(level: 2 + random.nextInt(4)), random)
            let texts = t.shown.map(\.text) + t.choices.map(\.text)
            XCTAssertFalse(texts.contains("I") && texts.contains("l"), "\(t)")
        }
    }

    // MARK: Numbers

    func testNumbersGrowFromFiveToTwentyAndToTwoDigits() {
        func targets(_ level: Int) -> [Int] { tasks(.numbers, level).compactMap { Int($0.target) } }
        XCTAssertTrue(targets(1).allSatisfy { (1...5).contains($0) })
        XCTAssertTrue(targets(2).allSatisfy { (1...10).contains($0) })
        XCTAssertTrue(targets(3).allSatisfy { (1...20).contains($0) })
        XCTAssertTrue(targets(3).contains { $0 > 10 })
        XCTAssertTrue(targets(4).allSatisfy { (10...59).contains($0) })
        XCTAssertTrue(targets(5).allSatisfy { (6...99).contains($0) })
        XCTAssertTrue(targets(5).contains { $0 > 60 })
        XCTAssertEqual(targets(1).count, runs)
    }

    func testCountingTasksShowAsManyObjectsAsTheAnswer() {
        let counting = (2...5).flatMap { tasks(.numbers, $0) }.filter { $0.prompt == .count }
        XCTAssertFalse(counting.isEmpty)
        for t in counting {
            XCTAssertEqual(t.count, Int(t.target))
            XCTAssertTrue((1...20).contains(t.count))
            XCTAssertTrue((0..<CatchRules.countKinds).contains(t.countKind))
            XCTAssertEqual(CatchInstruction.of(t), .countNumber)
        }
        XCTAssertTrue(tasks(.numbers, 1).allSatisfy { $0.prompt != .count })
        XCTAssertTrue(tasks(.numbers, 4).allSatisfy { $0.prompt != .count })
    }

    func testTwoDigitNumbersFlyBesideTheirSwappedDigits() {
        XCTAssertTrue(CatchRules.numberMates(24).contains(42))
        XCTAssertTrue(CatchRules.numberMates(29).contains(92))
        XCTAssertTrue(CatchRules.numberMates(45).contains(54))
        XCTAssertTrue(CatchRules.numberMates(13).contains(3))
        XCTAssertTrue(CatchRules.numberMates(6).contains(9))
        XCTAssertFalse(CatchRules.numberMates(30).contains(3))
        XCTAssertTrue(CatchRules.numberMates(99).allSatisfy { (1...99).contains($0) })
        let withSwapped = tasks(.numbers, 4).filter { t in
            guard let n = Int(t.target) else { return false }
            return n % 10 != 0 && n / 10 != n % 10 && t.choices.contains { $0.id == String((n % 10) * 10 + n / 10) }
        }
        XCTAssertGreaterThan(withSwapped.count, runs / 2)
    }

    // MARK: Shapes

    func testShapesGrowFromFiveToElevenAndTurnOnTheLastLevels() {
        XCTAssertTrue(tasks(.shapes, 1).allSatisfy { $0.choices.allSatisfy { CatchRules.shapes.prefix(5).contains($0.id) } })
        XCTAssertTrue(tasks(.shapes, 2).allSatisfy { $0.choices.allSatisfy { CatchRules.shapes.prefix(7).contains($0.id) } })
        XCTAssertEqual(Set(tasks(.shapes, 3).flatMap { $0.choices.map(\.id) }), Set(CatchRules.shapes))
        XCTAssertTrue((1...3).flatMap { tasks(.shapes, $0) }.allSatisfy { $0.choices.allSatisfy { $0.rotation == 0 && $0.stretch == 1 } })
        let turned = (4...5).flatMap { tasks(.shapes, $0) }.flatMap(\.choices)
        XCTAssertTrue(turned.contains { $0.rotation != 0 })
        XCTAssertTrue(turned.filter { $0.id == "square" }.allSatisfy { abs($0.rotation) <= 10 && $0.stretch == 1 })
        XCTAssertTrue(turned.filter { $0.id == "circle" }.allSatisfy { $0.rotation == 0 && $0.stretch == 1 })
        for t in (1...5).flatMap({ tasks(.shapes, $0) }) {
            XCTAssertEqual(Set(t.choices.map(\.color)).count, t.choices.count)
            XCTAssertEqual(CatchInstruction.of(t), .listenShape)
        }
    }

    func testTheTrapezoidFliesOnlyOnTheAdvancedLevels() {
        XCTAssertEqual(CatchRules.shapes.last, "trapezoid")
        XCTAssertTrue((1...2).flatMap { tasks(.shapes, $0) }.allSatisfy { t in !t.choices.contains { $0.id == "trapezoid" } })
        for level in 3...5 {
            XCTAssertFalse(tasks(.shapes, level).filter { $0.target == "trapezoid" }.isEmpty, "level \(level)")
        }
        // Level 3 puts it beside the other four-sided shapes; turned, it stays a trapezoid (a little turn, a stretch).
        XCTAssertTrue(tasks(.shapes, 3).filter { $0.target == "trapezoid" }.allSatisfy { t in
            Set(["square", "rectangle", "rhombus"]).isSubset(of: Set(t.choices.map(\.id)))
        })
        let turned = (4...5).flatMap { tasks(.shapes, $0) }.flatMap(\.choices).filter { $0.id == "trapezoid" }
        XCTAssertFalse(turned.isEmpty)
        XCTAssertTrue(turned.allSatisfy { abs($0.rotation) <= 20 && $0.stretch >= 0.85 && $0.stretch <= 1.16 })
        XCTAssertTrue(CatchRules.lookAlike(CatchItem(id: "trapezoid", glyph: .shape), CatchItem(id: "rectangle", glyph: .shape)))
    }

    func testShapesLevelThreePutsLookAlikeShapesTogether() {
        let similar = tasks(.shapes, 3).filter { $0.target == "square" }
        XCTAssertFalse(similar.isEmpty)
        XCTAssertTrue(similar.allSatisfy { Set(["rectangle", "rhombus"]).isSubset(of: Set($0.choices.map(\.id))) })
        // Levels 1 and 2 keep them apart.
        for t in tasks(.shapes, 1) + tasks(.shapes, 2) {
            for (i, a) in t.choices.enumerated() {
                for (j, b) in t.choices.enumerated() where i != j {
                    XCTAssertFalse(CatchRules.lookAlike(a, b))
                }
            }
        }
    }

    // MARK: Choosing the next target

    func testTheLastTargetsAreNotAskedAgainAtOnce() {
        let random = CatchRandom(seed: 5)
        var progress = CatchProgress(level: 2)
        var asked: [String] = []
        for _ in 0..<300 {
            let t = CatchRules.pickTask(.hebrewLetters, progress, random)
            asked.append(t.target)
            var next = progress.afterTask(.hebrewLetters, target: t.target, wrongTaps: 0).progress
            next.level = 2
            next.done = 0
            progress = next
        }
        for i in 3..<asked.count {
            XCTAssertFalse(asked[(i - 3)..<i].contains(asked[i]), "\(i) \(asked[(i - 3)...i])")
        }
    }

    func testAMissedLetterIsAskedMoreOften() {
        let candidates = letters(CatchRules.hebrew)
        let random = CatchRandom(seed: 9)
        let missed = CatchProgress(misses: ["ש": CatchRules.maxMisses])
        let plain = CatchProgress()
        let withMiss = (0..<3000).filter { _ in CatchRules.chooseTarget(candidates, missed, random) == "ש" }.count
        let without = (0..<3000).filter { _ in CatchRules.chooseTarget(candidates, plain, random) == "ש" }.count
        XCTAssertGreaterThan(withMiss, 3 * without, "\(withMiss) vs \(without)")
    }

    func testLettersVaryOverALevel() {
        // Android checks one seed (6 or more letters of 10 tasks); here the average of twenty seeds.
        var total = 0
        for seed in 21..<41 {
            let random = CatchRandom(seed: UInt64(seed))
            var progress = CatchProgress(level: 1)
            var targets: [String] = []
            for _ in 0..<10 {
                let t = CatchRules.pickTask(.hebrewLetters, progress, random)
                targets.append(t.target)
                progress = progress.afterTask(.hebrewLetters, target: t.target, wrongTaps: 0).progress
            }
            XCTAssertGreaterThanOrEqual(Set(targets).count, 4)
            total += Set(targets).count
        }
        XCTAssertGreaterThanOrEqual(total, 6 * 20)
    }

    // MARK: Progress

    func testProgressMovesAfterEveryTaskAndFinishesTheLevel() {
        var p = CatchProgress()
        XCTAssertFalse(p.hasPlayed)
        for i in 1..<10 {
            let r = p.afterTask(.hebrewLetters, target: "א", wrongTaps: 0)
            XCTAssertFalse(r.levelDone)
            p = r.progress
            XCTAssertEqual(p.done, i)
        }
        XCTAssertTrue(p.hasPlayed)
        let end = p.afterTask(.hebrewLetters, target: "ב", wrongTaps: 0)
        XCTAssertTrue(end.levelDone)
        XCTAssertEqual(end.progress.level, 2)
        XCTAssertEqual(end.progress.done, 0)
        XCTAssertEqual(end.progress.finished, [1])
    }

    func testWrongTapsAreRememberedAndFirstTriesForgiveThem() {
        var p = CatchProgress().afterTask(.hebrewLetters, target: "ד", wrongTaps: 2).progress
        XCTAssertEqual(p.misses["ד"], 2)
        p = p.afterTask(.hebrewLetters, target: "ד", wrongTaps: 0).progress
        XCTAssertEqual(p.misses["ד"], 1)
        p = p.afterTask(.hebrewLetters, target: "ד", wrongTaps: 0).progress
        XCTAssertNil(p.misses["ד"])
        p = p.afterTask(.hebrewLetters, target: "ר", wrongTaps: 50).progress
        XCTAssertEqual(p.misses["ר"], CatchRules.maxMisses)
    }

    func testLastLevelStaysTheLastAndAllAreFinished() {
        let r = CatchProgress(level: 5, done: 9, finished: [1, 2, 3, 4]).afterTask(.shapes, target: "star", wrongTaps: 0)
        XCTAssertTrue(r.levelDone)
        XCTAssertEqual(r.progress.level, 5)
        XCTAssertEqual(r.progress.finished, [1, 2, 3, 4, 5])
    }

    func testFinishedLevelsCanBePlayedAgainAndTheNextOneIsOpen() {
        let p = CatchProgress(level: 3, done: 4, finished: [1, 2])
        XCTAssertTrue(p.isOpen(1) && p.isOpen(2) && p.isOpen(3))
        XCTAssertFalse(p.isOpen(4))
        XCTAssertFalse(p.isOpen(5))
        XCTAssertFalse(p.isOpen(0))
        let again = p.startLevel(1)
        XCTAssertEqual(again.level, 1)
        XCTAssertEqual(again.done, 0)
        XCTAssertEqual(again.finished, [1, 2])
        XCTAssertEqual(p.startOver(), CatchProgress(level: 1, done: 0, finished: [1, 2], misses: p.misses, recent: p.recent))
    }

    func testProgressIsSavedAndResumed() {
        let p = CatchProgress(level: 3, done: 4, finished: [1, 2], misses: ["ב": 2, "ם": 1], recent: ["ב", "ם", "ש"])
        let saved = p.serialized
        XCTAssertEqual(saved, "1|3|4|1.2|ב:2;ם:1|ב,ם,ש")
        XCTAssertEqual(CatchProgress.parse(saved, mode: .hebrewLetters), p)
        let numbers = CatchProgress(level: 5, done: 9, finished: [1, 2, 3, 4], misses: ["29": 3], recent: ["29", "92"])
        XCTAssertEqual(CatchProgress.parse(numbers.serialized, mode: .numbers), numbers)
        // Android's own saved text reads the same (its misses in the order they were missed).
        XCTAssertEqual(CatchProgress.parse("1|3|4|1.2|ם:1;ב:2|ב,ם,ש", mode: .hebrewLetters), p)
        // Nothing saved, or something broken: the game starts at the beginning.
        XCTAssertEqual(CatchProgress.parse(nil, mode: .shapes), CatchProgress())
        XCTAssertEqual(CatchProgress.parse("garbage", mode: .shapes), CatchProgress())
        XCTAssertEqual(CatchProgress.parse("2|3|4|||", mode: .shapes), CatchProgress())
        // Out of range values are clamped.
        let clamped = CatchProgress.parse("1|9|99|0.1.7|x:99||", mode: .shapes)
        XCTAssertEqual(clamped.level, 5)
        XCTAssertEqual(clamped.done, 9)
        XCTAssertEqual(clamped.finished, [1])
        XCTAssertEqual(clamped.misses["x"], CatchRules.maxMisses)
        // The forms' introduction keeps its place in the alphabet (27 tasks).
        XCTAssertEqual(CatchProgress.parse("1|1|20||||", mode: .hebrewForms).done, 20)
    }

    func testEachGameAndLanguageSavesApart() {
        let keys = CatchMode.allCases.map(\.androidKey)
        XCTAssertEqual(Set(keys).count, keys.count)
        XCTAssertEqual(CatchMode.of(.letters, learnsHebrew: true), .hebrewLetters)
        XCTAssertEqual(CatchMode.of(.forms, learnsHebrew: false), .englishForms)
        XCTAssertEqual(CatchMode.of(.numbers, learnsHebrew: true), .numbers)
        // iOS keeps each game's progress per learned language (Android: the letters' modes apart, numbers and
        // shapes once per child); the key list names every one, and ChildProfileStore swaps them per child.
        let stored = CatchGameStoredKeys.learnerKeys.map(\.name)
        XCTAssertEqual(Set(stored).count, stored.count)
        XCTAssertEqual(stored.count, CatchGameKind.allCases.count * 2)
        for game in CatchGameKind.allCases {
            XCTAssertNotEqual(CatchGameStoredKeys.progress(game, learnsHebrew: true), CatchGameStoredKeys.progress(game, learnsHebrew: false))
            XCTAssertTrue(stored.contains(CatchGameStoredKeys.progress(game, learnsHebrew: true)))
            XCTAssertTrue(stored.contains(CatchGameStoredKeys.progress(game, learnsHebrew: false)))
        }
        XCTAssertEqual(CatchGameStoredKeys.progress(.letters, learnsHebrew: true), "minik.catch-letters.progress.v1.he")
    }

    // MARK: What is written

    func testTheWrittenInstructionNeverNamesTheAnswer() {
        // Every instruction is one of the fixed sentences; the letters' games are told apart only by their form.
        for mode in CatchMode.allCases {
            for level in 1...5 {
                for t in tasks(mode, level).prefix(40) {
                    let i = CatchInstruction.of(t)
                    switch mode.game {
                    case .letters: XCTAssertEqual(i, .listenLetter)
                    case .numbers: XCTAssertTrue(i == .listenNumber || i == .countNumber)
                    case .shapes: XCTAssertEqual(i, .listenShape)
                    case .forms: XCTAssertNotEqual(i, .listenLetter)
                    }
                }
            }
        }
    }

    // MARK: A Learning Progress focused round (Android LearningFocusTest; not wired on iOS yet)

    func testAFocusedCatchRoundAsksThePairInTurnAlwaysTogetherBesideKnownLetters() {
        let known = ["א", "ש", "ל", "מ", "ת"]
        for i in 0..<CatchRules.focusTasks {
            guard let t = CatchRules.focusedTask(.hebrewLetters, level: 2, focus: ["ב", "כ"], known: known, index: i, random: CatchRandom(seed: UInt64(i + 1))) else {
                XCTFail("no task")
                continue
            }
            XCTAssertEqual(t.target, i % 2 == 0 ? "ב" : "כ")
            let ids = t.choices.map(\.id)
            XCTAssertTrue(Set(["ב", "כ"]).isSubset(of: Set(ids)))
            XCTAssertGreaterThanOrEqual(ids.count, 4)
            XCTAssertEqual(Set(ids).count, ids.count)
            XCTAssertTrue(ids.filter { $0 != "ב" && $0 != "כ" }.allSatisfy { known.contains($0) })
            XCTAssertEqual(t.rightIndices.count, 1)
        }
    }

    func testWithTooFewKnownLettersTheRestComeFromTheAlphabetAndEnglishIsKeptSmall() {
        guard let t = CatchRules.focusedTask(.englishLetters, level: 3, focus: ["B", "d"], known: [], index: 0, random: CatchRandom(seed: 1)) else {
            return XCTFail("no task")
        }
        XCTAssertEqual(t.target, "b")
        let ids = t.choices.map(\.id)
        XCTAssertTrue(Set(["b", "d"]).isSubset(of: Set(ids)))
        XCTAssertGreaterThanOrEqual(ids.count, 4)
        XCTAssertNil(CatchRules.focusedTask(.hebrewLetters, level: 1, focus: ["x"], known: [], index: 0, random: CatchRandom(seed: 1)))
    }
}
