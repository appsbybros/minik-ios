import CoreGraphics
import XCTest
@testable import MinikPlus

/// Android SequenceBridgeRulesTest (numberbridge, ff0c637): Number Bridge and Shape Bridge rounds are always
/// solvable, never ambiguous, harder level by level; and the bridge without pictures fits phones and tablets.
final class SequenceBridgeRulesTests: XCTestCase {
    private let runs = 400

    private func numberRounds(_ level: Int) -> [SequenceBridgeRound] {
        (0 ..< runs).map { index in
            var generator = LetterBridgeRandom(seed: UInt64(level * 1000 + index))
            return SequenceBridgeRules.pickRound(kind: .numbers, level: level, recent: [], using: &generator)
        }
    }

    private func shapeRounds(_ level: Int) -> [SequenceBridgeRound] {
        (0 ..< runs).map { index in
            var generator = LetterBridgeRandom(seed: UInt64(level * 1000 + index))
            return SequenceBridgeRules.pickRound(kind: .shapes, level: level, recent: [], using: &generator)
        }
    }

    func testEveryNumberBridgeCountsEvenlyAndHasItsBricks() throws {
        for level in 1 ... SequenceBridgeKind.numbers.maxLevel {
            let spec = SequenceBridgeRules.numberLevel(level)
            for round in numberRounds(level) {
                let numbers = try round.cells.map { try XCTUnwrap(Int($0)) }
                XCTAssertEqual(numbers.count, spec.length)
                let steps = Set(zip(numbers, numbers.dropFirst()).map { $1 - $0 })
                XCTAssertEqual(steps.count, 1, "one step in \(numbers)")
                XCTAssertTrue(spec.steps.contains(steps.first ?? 0), "a step of the level in \(numbers)")
                XCTAssertTrue(numbers.allSatisfy { (0 ... 100).contains($0) }, "0 to 100: \(numbers)")
                XCTAssertEqual(round.gaps.count, spec.gaps)
                // The tray: exactly the missing numbers plus the wrong ones, none of them on the bridge.
                XCTAssertEqual((round.gaps.map { round.cells[$0] } + round.distractors).sorted(), round.bricks.sorted())
                XCTAssertEqual(round.distractors.count, spec.distractors)
                XCTAssertTrue(round.distractors.allSatisfy { !round.cells.contains($0) })
                XCTAssertEqual(round.bricks.count, Set(round.bricks).count)
                XCTAssertEqual(round.kind, .numbers)
                XCTAssertEqual(round.level, level)
            }
        }
    }

    func testTheFirstLevelsUseSmallNumbers() {
        XCTAssertTrue(numberRounds(1).allSatisfy { $0.cells.allSatisfy { (1 ... 10).contains(Int($0) ?? -1) } })
        XCTAssertTrue(numberRounds(2).allSatisfy { $0.cells.allSatisfy { (1 ... 10).contains(Int($0) ?? -1) } })
        XCTAssertTrue(numberRounds(3).allSatisfy { $0.cells.allSatisfy { (0 ... 20).contains(Int($0) ?? -1) } })
        // The wrong numbers of level 1 are small numbers too.
        XCTAssertTrue(numberRounds(1).allSatisfy { $0.distractors.allSatisfy { (0 ... 10).contains(Int($0) ?? -1) } })
    }

    func testLevelOneNeverHidesTheFirstNumber() {
        let gaps = numberRounds(1).compactMap { $0.gaps.count == 1 ? $0.gaps[0] : nil }
        XCTAssertEqual(gaps.count, runs)
        XCTAssertFalse(gaps.contains(0))
        XCTAssertTrue(gaps.contains(1) && gaps.contains(2))
    }

    func testMissingNumbersComeAtTheStartInTheMiddleAndAtTheEnd() {
        let gaps = Set(numberRounds(2).compactMap { $0.gaps.first })
        XCTAssertEqual(gaps, [0, 1, 2, 3])
    }

    func testTwoMissingNumbersAreApartAtLevelFour() {
        XCTAssertTrue(numberRounds(4).allSatisfy { $0.gaps.count == 2 && $0.gaps[1] - $0.gaps[0] > 1 })
    }

    func testSkipCountingAndCountingDown() {
        XCTAssertTrue(numberRounds(5).allSatisfy { $0.cells.allSatisfy { (Int($0) ?? 1) % 2 == 0 } })
        let six = numberRounds(6)
        XCTAssertTrue(six.contains { $0.cells.allSatisfy { (Int($0) ?? 1) % 10 == 0 } })
        XCTAssertTrue(six.contains { $0.cells.contains { (Int($0) ?? 0) % 10 == 5 } })
        XCTAssertTrue(numberRounds(7).allSatisfy { (Int($0.cells[0]) ?? 0) > (Int($0.cells[$0.cells.count - 1]) ?? 0) })
    }

    func testWrongNumbersLookRight() {
        // A wrong brick is one more or one less than a missing number whenever such a number is free.
        for level in 1 ... SequenceBridgeKind.numbers.maxLevel {
            let spec = SequenceBridgeRules.numberLevel(level)
            for round in numberRounds(level) {
                let numbers = round.cells.compactMap { Int($0) }
                let answers = round.gaps.map { numbers[$0] }
                let step = numbers[1] - numbers[0]
                let range = SequenceBridgeRules.range(spec, step: step).range
                let free = answers.flatMap { [$0 - 1, $0 + 1] }.filter { range.contains($0) && !numbers.contains($0) }
                if !free.isEmpty {
                    XCTAssertTrue(
                        round.distractors.contains { d in answers.contains { abs($0 - (Int(d) ?? -99)) == 1 } },
                        "L\(level) \(numbers) \(round.distractors)"
                    )
                }
            }
        }
    }

    func testEveryShapeBridgeIsAPatternThatCanBeWorkedOut() {
        for level in 1 ... SequenceBridgeKind.shapes.maxLevel {
            let spec = SequenceBridgeRules.shapeLevel(level)
            for round in shapeRounds(level) {
                XCTAssertEqual(round.cells.count, spec.length)
                XCTAssertTrue(round.cells.allSatisfy { SequenceBridgeRules.isShapeToken($0) })
                // It repeats: one of the level's patterns.
                let period = spec.patterns.map(\.count).first { p in
                    round.cells.indices.allSatisfy { $0 < p || round.cells[$0] == round.cells[$0 - p] }
                }
                XCTAssertNotNil(period, "\(round.cells)")
                XCTAssertTrue((2 ... 3).contains(period ?? 0))
                // Every shape of the pattern is still on the bridge.
                let shown = Set(round.cells.indices.filter { !round.isGap($0) }.map { round.cells[$0] })
                XCTAssertEqual(Set(round.cells), shown)
                XCTAssertEqual(round.gaps.count, spec.gaps)
                XCTAssertEqual((round.gaps.map { round.cells[$0] } + round.distractors).sorted(), round.bricks.sorted())
                let answers = round.gaps.map { round.cells[$0] }
                XCTAssertTrue(round.distractors.allSatisfy { !answers.contains($0) })
            }
        }
    }

    func testNarrowPhonesGetFiveBricksAtMost() {
        XCTAssertEqual(SequenceBridgeRules.maxCells(screenWidth: 320), 5)
        XCTAssertEqual(SequenceBridgeRules.maxCells(screenWidth: 360), 6)
        for level in 1 ... SequenceBridgeKind.shapes.maxLevel {
            for index in 0 ..< 100 {
                var generator = LetterBridgeRandom(seed: UInt64(index))
                let round = SequenceBridgeRules.pickRound(kind: .shapes, level: level, recent: [], maxCells: 5, using: &generator)
                XCTAssertLessThanOrEqual(round.cells.count, 5)
                let shown = Set(round.cells.indices.filter { !round.isGap($0) }.map { round.cells[$0] })
                XCTAssertEqual(Set(round.cells), shown, "L\(level) \(round.cells)")
            }
        }
    }

    func testLevelOneAsksWhatComesNext() {
        XCTAssertTrue(shapeRounds(1).allSatisfy { $0.gaps == [4] })
    }

    func testOneColourLevelsDifferOnlyByShape() {
        for round in shapeRounds(5) {
            let colours = Set(round.cells.compactMap { $0.split(separator: ":").last.map(String.init) })
            XCTAssertEqual(colours.count, 1)
        }
    }

    func testABridgeSeenLatelyIsNotRepeated() {
        var generator = LetterBridgeRandom(seed: 7)
        var recent: [String] = []
        var seen: [String] = []
        for _ in 1 ... 6 {
            let round = SequenceBridgeRules.pickRound(kind: .numbers, level: 1, recent: recent, using: &generator)
            recent = SequenceBridgeRules.rememberRecent(recent, round: round)
            seen.append(round.signature)
        }
        XCTAssertEqual(seen.count, Set(seen).count)
        XCTAssertLessThanOrEqual(
            (0 ..< 30).reduce(recent) { list, index in
                var generator = LetterBridgeRandom(seed: UInt64(100 + index))
                let round = SequenceBridgeRules.pickRound(kind: .numbers, level: 3, recent: list, using: &generator)
                return SequenceBridgeRules.rememberRecent(list, round: round)
            }.count,
            SequenceBridgeRules.recentRounds
        )
    }

    func testTheSameSeedMakesTheSameBridges() {
        for kind in SequenceBridgeKind.allCases {
            var first = LetterBridgeRandom(seed: 20_261_212)
            var second = LetterBridgeRandom(seed: 20_261_212)
            for level in 1 ... kind.maxLevel {
                XCTAssertEqual(
                    SequenceBridgeRules.pickRound(kind: kind, level: level, recent: [], using: &first),
                    SequenceBridgeRules.pickRound(kind: kind, level: level, recent: [], using: &second)
                )
            }
        }
    }

    func testTheHintCountsUpToTheGap() {
        let round = SequenceBridgeRound(
            kind: .numbers, level: 2, cells: ["3", "4", "5", "6"], gaps: [2], bricks: ["5", "7"], distractors: ["7"]
        )
        XCTAssertEqual(SequenceBridgeRules.hintCells(round, gap: 2) { !round.isGap($0) }, [0, 1])
        let first = SequenceBridgeRound(
            kind: .numbers, level: 2, cells: ["3", "4", "5", "6"], gaps: [0], bricks: ["3", "7"], distractors: ["7"]
        )
        // The first number is missing: count down to it from the far end.
        XCTAssertEqual(SequenceBridgeRules.hintCells(first, gap: 0) { !first.isGap($0) }, [3, 2, 1])
    }

    func testOneMissingBrickMakesAGoodBridgeOnlyWithoutMistakes() throws {
        let round = try XCTUnwrap(numberRounds(2).first)
        XCTAssertEqual(SequenceBridgeRules.goodMaxWrong(round), 0)
        let progress = LetterBridgeProgress(level: 2, stars: 0, hardInRow: 0)
        let maxLevel = SequenceBridgeKind.numbers.maxLevel
        XCTAssertFalse(progress.afterBridge(wrongDrops: 1, pictures: round.bricks.count, maxLevel: maxLevel, goodMaxWrong: 0).earnedStar)
        XCTAssertTrue(progress.afterBridge(wrongDrops: 0, pictures: round.bricks.count, maxLevel: maxLevel, goodMaxWrong: 0).earnedStar)
        XCTAssertEqual(
            LetterBridgeProgress(level: 2, stars: 2, hardInRow: 0)
                .afterBridge(wrongDrops: 0, pictures: 3, maxLevel: maxLevel, goodMaxWrong: 0).change,
            .up
        )
        XCTAssertEqual(SequenceBridgeRules.goodMaxWrong(try XCTUnwrap(numberRounds(4).first)), 1)
        // The Number Bridge goes past the Letter Bridge's level 5 (8 levels), the Shape Bridge stops at 5.
        let five = LetterBridgeProgress(level: 5, stars: 2, hardInRow: 0)
        XCTAssertEqual(five.afterBridge(wrongDrops: 0, pictures: 3, maxLevel: maxLevel, goodMaxWrong: 0).progress.level, 6)
        XCTAssertEqual(
            five.afterBridge(wrongDrops: 0, pictures: 3, maxLevel: SequenceBridgeKind.shapes.maxLevel, goodMaxWrong: 0).progress.level,
            5
        )
        XCTAssertEqual(LetterBridgeProgress.parse("8,1,0", maxLevel: maxLevel).level, 8)
        XCTAssertEqual(LetterBridgeProgress.parse("9,1,0", maxLevel: maxLevel).level, 8)
    }

    func testTheBridgeWithoutPicturesFitsPhonesAndTablets() {
        let screens: [(CGFloat, CGFloat)] = [(320, 560), (360, 640), (393, 713), (412, 870), (600, 960), (800, 1200)]
        for font: CGFloat in [1, 1.3] {
            let text: (CGFloat, CGFloat) -> CGFloat = { _, scale in (21 * 1.3 + 4 + 2 * 16 * 1.35) * scale * font }
            for (width, height) in screens {
                for slots in 3 ... SequenceBridgeRules.maxCells(screenWidth: width) {
                    for bricks in 2 ... 4 {
                        for rtl in [false, true] {
                            let l = LetterBridgeGeometry.layout(
                                width: width,
                                height: height,
                                pictures: slots,
                                bricks: bricks,
                                rtl: rtl,
                                showPictures: false,
                                textHeight: text
                            )
                            let name = "\(width)x\(height) slots=\(slots) bricks=\(bricks) rtl=\(rtl) font=\(font)"
                            let screen = LetterBridgeBox(left: 0, top: 0, right: l.width, bottom: l.height)
                            XCTAssertTrue(l.pictures.isEmpty, name)
                            XCTAssertEqual(l.slots.count, slots, name)
                            XCTAssertEqual(l.bricks.count, bricks, name)
                            for box in [l.panel, l.tray, l.minik, l.flag, l.pill] + l.slots + l.bricks {
                                XCTAssertTrue(screen.contains(box), "\(name) \(box)")
                            }
                            XCTAssertTrue(l.panel.contains(l.text), "\(name) text")
                            for slot in l.slots {
                                XCTAssertGreaterThan(slot.top, l.panel.bottom, "\(name) slot below the panel")
                                XCTAssertLessThan(slot.bottom, l.tray.top, "\(name) slot above the tray")
                                XCTAssertFalse(slot.overlaps(l.minik), "\(name) slot/Minik")
                                XCTAssertFalse(slot.overlaps(l.flag), "\(name) slot/flag")
                            }
                            XCTAssertGreaterThanOrEqual(l.brickSize, 46, "\(name) bricks big enough")
                            XCTAssertGreaterThanOrEqual(l.slotSize, 33, "\(name) slots big enough")
                        }
                    }
                }
            }
        }
    }
}

/// The games' place per child and learned language, the QA scenes, the menu cards, what is reported, and the
/// texts in both catalogs.
final class SequenceBridgeHubTests: XCTestCase {
    func testProgressAndRecentBridgesAreSavedPerGameAndLanguage() throws {
        let suiteName = "SequenceBridgeHubTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let numbersHebrew = SequenceBridgeUserDefaultsStore(kind: .numbers, language: .hebrew, defaults: defaults)
        let numbersEnglish = SequenceBridgeUserDefaultsStore(kind: .numbers, language: .english, defaults: defaults)
        let shapesHebrew = SequenceBridgeUserDefaultsStore(kind: .shapes, language: .hebrew, defaults: defaults)
        XCTAssertEqual(numbersHebrew.loadProgress(), LetterBridgeProgress())
        XCTAssertEqual(numbersHebrew.loadRecent(), [])

        numbersHebrew.saveProgress(LetterBridgeProgress(level: 7, stars: 1, hardInRow: 0))
        numbersHebrew.saveRecent(["1|2|3@2", "4|5|6|7@0"])
        XCTAssertEqual(defaults.string(forKey: "minik.number-bridge.progress.v1.he"), "7,1,0")
        XCTAssertEqual(defaults.string(forKey: "minik.number-bridge.recent.v1.he"), "1|2|3@2;4|5|6|7@0")
        XCTAssertEqual(numbersHebrew.loadProgress(), LetterBridgeProgress(level: 7, stars: 1, hardInRow: 0))
        XCTAssertEqual(numbersHebrew.loadRecent(), ["1|2|3@2", "4|5|6|7@0"])
        // In English, and in the other game, everything starts from the beginning (Android a9a3f88).
        XCTAssertEqual(numbersEnglish.loadProgress(), LetterBridgeProgress())
        XCTAssertEqual(shapesHebrew.loadProgress(), LetterBridgeProgress())
        // The Shape Bridge has 5 levels: a saved 7 is read as 5.
        defaults.set("7,0,0", forKey: "minik.shape-bridge.progress.v1.he")
        XCTAssertEqual(shapesHebrew.loadProgress().level, 5)

        XCTAssertEqual(SequenceBridgeStoredKeys.parseRecent(nil), [])
        XCTAssertEqual(SequenceBridgeStoredKeys.parseRecent(""), [])
        XCTAssertEqual(SequenceBridgeStoredKeys.parseRecent("a|b@1,3;; ;c@0"), ["a|b@1,3", "c@0"])

        XCTAssertEqual(Set(SequenceBridgeStoredKeys.learnerKeys.map(\.name)), [
            "minik.number-bridge.progress.v1.he", "minik.number-bridge.recent.v1.he",
            "minik.number-bridge.progress.v1.en", "minik.number-bridge.recent.v1.en",
            "minik.shape-bridge.progress.v1.he", "minik.shape-bridge.recent.v1.he",
            "minik.shape-bridge.progress.v1.en", "minik.shape-bridge.recent.v1.en"
        ])
        XCTAssertTrue(SequenceBridgeStoredKeys.learnerKeys.allSatisfy { $0.kind == .string })
    }

    func testDropsAreGradedAttemptsAndRewards() throws {
        let round = SequenceBridgeRound(
            kind: .numbers, level: 2, cells: ["3", "4", "5", "6"], gaps: [2], bricks: ["5", "7"], distractors: ["7"]
        )
        let right = SequenceBridgeAttempt(round: round, language: .hebrew, slot: 2, label: "5", isCorrect: true, attemptIndex: 1)
        let wrong = SequenceBridgeAttempt(round: round, language: .english, slot: 2, label: "7", isCorrect: false, attemptIndex: 1)

        let data = try XCTUnwrap(SequenceBridgeProgressReporting.attemptData(for: right))
        XCTAssertEqual(data.itemID, ActivityItemID(rawValue: "numberBridge.he.5"))
        XCTAssertEqual(data.result, .correct)
        XCTAssertEqual(data.activityFamily, .pairs)
        XCTAssertEqual(data.skillID, SequenceBridgeProgressReporting.skillID(for: .numbers))
        XCTAssertEqual(SequenceBridgeProgressReporting.attemptData(for: wrong)?.itemID, ActivityItemID(rawValue: "numberBridge.en.5"))

        let policy = RewardPolicy.androidSequenceBridgeReference
        XCTAssertEqual(policy.rules[.correctAnswer], RewardRule(pointsDelta: 1, streakEffect: .increment))
        XCTAssertEqual(policy.rules[.incorrectAnswer], RewardRule(pointsDelta: 0, streakEffect: .reset))

        for product in [ProductVariant.minikPlus, .minikPlusEnglish] {
            let correctEvent = try XCTUnwrap(
                SequenceBridgeProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(correctEvent.context.activityID, ProgressActivityID(rawValue: "language.numberBridge"))
            XCTAssertEqual(SequenceBridgeRewardMapper.rewardEvent(for: correctEvent)?.reason, .correctAnswer)
            // The Letter Bridge's mapper leaves it alone, and the other way round.
            XCTAssertNil(LetterBridgeRewardMapper.rewardEvent(for: correctEvent))
            let wrongEvent = try XCTUnwrap(
                SequenceBridgeProgressReporting.activityEvent(for: wrong, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertEqual(SequenceBridgeRewardMapper.rewardEvent(for: wrongEvent)?.reason, .incorrectAnswer)
        }
        for product in [ProductVariant.minikMath, .minikPingPong] {
            let event = try XCTUnwrap(
                SequenceBridgeProgressReporting.activityEvent(for: right, product: product, sessionID: ActivitySessionID())
            )
            XCTAssertNil(SequenceBridgeRewardMapper.rewardEvent(for: event))
        }

        let shapes = SequenceBridgeRound(
            kind: .shapes, level: 3,
            cells: ["#star:red", "#star:red", "#heart:blue", "#star:red", "#star:red", "#heart:blue"],
            gaps: [5], bricks: ["#heart:blue", "#circle:green"], distractors: ["#circle:green"]
        )
        let shape = SequenceBridgeAttempt(round: shapes, language: .hebrew, slot: 5, label: "#heart:blue", isCorrect: true, attemptIndex: 1)
        XCTAssertEqual(SequenceBridgeProgressReporting.attemptData(for: shape)?.itemID, ActivityItemID(rawValue: "shapeBridge.he.AAB"))
        XCTAssertEqual(
            SequenceBridgeProgressReporting.activityEvent(for: shape, product: .minikPlus, sessionID: ActivitySessionID())?.context.activityID,
            ProgressActivityID(rawValue: "language.shapeBridge")
        )
    }

    /// Android LearningAnswers.bridgeAnswer (03112d5), for the hub's Learning Progress.
    func testLearningProgressAnswers() {
        XCTAssertEqual(SequenceBridgeProgressReporting.pattern(of: ["a", "b", "a", "b", "a"]), "AB")
        XCTAssertEqual(SequenceBridgeProgressReporting.pattern(of: ["a", "a", "b", "a", "a", "b"]), "AAB")
        XCTAssertEqual(SequenceBridgeProgressReporting.pattern(of: ["x", "y", "y", "x", "y", "y"]), "ABB")
        XCTAssertEqual(SequenceBridgeProgressReporting.pattern(of: ["x", "y", "z", "x", "y", "z"]), "ABC")

        func answer(_ cells: [String], gap: Int) -> (game: String, skill: String, item: String)? {
            let round = SequenceBridgeRound(kind: .numbers, level: 1, cells: cells, gaps: [gap], bricks: [cells[gap]], distractors: [])
            return SequenceBridgeProgressReporting.learningAnswer(for: SequenceBridgeAttempt(
                round: round, language: .hebrew, slot: gap, label: cells[gap], isCorrect: true, attemptIndex: 1
            ))
        }
        XCTAssertEqual(answer(["3", "4", "5"], gap: 2)?.item, "1-10")
        XCTAssertEqual(answer(["3", "4", "5"], gap: 2)?.skill, "NUMBER_ORDER")
        XCTAssertEqual(answer(["11", "12", "13"], gap: 1)?.item, "11-20")
        XCTAssertEqual(answer(["21", "22", "23"], gap: 1)?.item, "21+")
        XCTAssertEqual(answer(["9", "8", "7"], gap: 1)?.item, "down")
        XCTAssertEqual(answer(["10", "15", "20"], gap: 1)?.item, "5")
        XCTAssertEqual(answer(["10", "15", "20"], gap: 1)?.skill, "SKIP_COUNT")
        XCTAssertEqual(answer(["10", "15", "20"], gap: 1)?.game, "NUMBER_BRIDGE")
        XCTAssertEqual(SequenceBridgeProgressReporting.step(of: SequenceBridgeRound(
            kind: .numbers, level: 7, cells: ["9", "8"], gaps: [0], bricks: ["9"], distractors: []
        )), -1)
    }

    func testQAScenesParse() {
        XCTAssertEqual(
            SequenceBridgeQAScene.parse("done.he.l3", kind: .numbers),
            SequenceBridgeQAScene(kind: .numbers, state: .done, language: .hebrew, level: 3)
        )
        XCTAssertEqual(
            SequenceBridgeQAScene.parse("start", kind: .shapes),
            SequenceBridgeQAScene(kind: .shapes, state: .start, language: nil, level: nil)
        )
        // Level 8 is the Number Bridge's top; the Shape Bridge stops at 5.
        XCTAssertEqual(SequenceBridgeQAScene.parse("levelup.en.l8", kind: .numbers)?.level, 8)
        XCTAssertNil(SequenceBridgeQAScene.parse("levelup.en.l8", kind: .shapes)?.level)
        XCTAssertNil(SequenceBridgeQAScene.parse("finished", kind: .numbers))
        XCTAssertNil(SequenceBridgeQAScene.parse(nil, kind: .numbers))
        // The run check passes scene ids through this pattern.
        let pattern = try? NSRegularExpression(pattern: "^[A-Za-z0-9.+@\\ _-]*$")
        for kind in SequenceBridgeKind.allCases {
            for state in SequenceBridgeQAScene.State.allCases {
                let id = "\(SequenceBridgeQAScene.prefix(for: kind)).\(state.rawValue).he.l2"
                XCTAssertNotNil(pattern?.firstMatch(in: id, range: NSRange(id.startIndex..., in: id)), id)
            }
        }
        // Not taken for each other, nor for the Letter Bridge's scenes.
        XCTAssertFalse(SequenceBridgeQAScene.numbersPrefix.hasPrefix(LetterBridgeQAScene.prefix + "."))
        XCTAssertFalse(SequenceBridgeQAScene.shapesPrefix.hasPrefix(LetterBridgeQAScene.prefix + "."))
    }

    func testTheCardsShowNumbersAndAPattern() {
        XCTAssertEqual(SequenceBridgeCardArt.cardBricks(for: .numbers), ["1", "2", "3"])
        XCTAssertEqual(
            SequenceBridgeCardArt.cardBricks(for: .shapes),
            ["#triangle:red", "#circle:blue", "#triangle:red"]
        )
    }

    @MainActor
    func testAGameStartsWithItsBricksAndTheRightInstruction() {
        let store = SequenceBridgeMemoryStore(progress: LetterBridgeProgress(level: 4, stars: 0, hardInRow: 0))
        let game = SequenceBridgeGame(
            kind: .numbers, language: .english, store: store,
            generator: LetterBridgeRandom(seed: 20_261_212), playsMedia: false
        )
        XCTAssertNil(game.round)
        game.startIfNeeded(boardWidth: 320)
        guard let round = game.round else { return XCTFail("no bridge") }
        XCTAssertEqual(round.level, 4)
        XCTAssertEqual(round.cells.count, 5)
        XCTAssertEqual(game.bricks.map(\.letter), round.bricks)
        XCTAssertEqual(game.given.map(\.id), round.cells.indices.filter { !round.isGap($0) })
        XCTAssertEqual(game.filled, round.cells.indices.map { !round.isGap($0) })
        XCTAssertEqual(game.instructionKey, "sequenceBridge.numbers.instructionMany")
        XCTAssertEqual(game.titleKey, "sequenceBridge.numbers.title")
        XCTAssertEqual(store.recent, [round.signature])
        game.stop()

        let shapes = SequenceBridgeGame(
            kind: .shapes, language: .hebrew, store: SequenceBridgeMemoryStore(),
            generator: LetterBridgeRandom(seed: 1), playsMedia: false
        )
        shapes.startIfNeeded(boardWidth: 393)
        XCTAssertEqual(shapes.round?.gaps, [4])
        XCTAssertEqual(shapes.instructionKey, "sequenceBridge.shapes.instructionOne")
        shapes.stop()
    }

    func testEveryHebrewTextCanBeListed() {
        let texts = SequenceBridgeSpeechTexts.hebrewTexts()
        XCTAssertEqual(texts.count, SequenceBridgeSpeechTexts.interfaceKeys.count + 101)
        XCTAssertTrue(texts.contains("איזה מספר חסר? גררו אותו למקום שלו בגשר"))
        XCTAssertTrue(texts.contains("100"))
    }

    func testStringsAreInBothCatalogs() throws {
        let keys = [
            "sequenceBridge.numbers.title",
            "sequenceBridge.numbers.menu",
            "sequenceBridge.numbers.instructionOne",
            "sequenceBridge.numbers.instructionMany",
            "sequenceBridge.numbers.brick %@",
            "sequenceBridge.shapes.title",
            "sequenceBridge.shapes.menu",
            "sequenceBridge.shapes.instructionOne",
            "sequenceBridge.shapes.instructionMany",
            "sequenceBridge.shapes.brick"
        ] + LetterBridgeCelebration.shortPraiseKeys
        let all = try catalogStrings(variant: "All")
        let englishOnly = try catalogStrings(variant: "EnglishOnly")
        for key in keys {
            let allLocales = try XCTUnwrap(localizations(all[key]), key)
            let englishOnlyLocales = try XCTUnwrap(localizations(englishOnly[key]), key)
            XCTAssertTrue(allLocales.isSuperset(of: ["en", "he", "ar", "ru"]), key)
            XCTAssertFalse(englishOnlyLocales.contains("he"), key)
        }
    }

    private func localizations(_ entry: Any?) -> Set<String>? {
        guard let entry = entry as? [String: Any],
              let localizations = entry["localizations"] as? [String: Any] else {
            return nil
        }
        return Set(localizations.keys)
    }

    private func catalogStrings(variant: String, file: StaticString = #filePath) throws -> [String: Any] {
        let repoRoot = URL(fileURLWithPath: "\(file)")
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = repoRoot
            .appendingPathComponent("Resources")
            .appendingPathComponent("Localization")
            .appendingPathComponent(variant)
            .appendingPathComponent("Localizable.xcstrings")
        let data = try Data(contentsOf: url)
        let catalog = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(catalog["strings"] as? [String: Any])
    }
}
