import CoreGraphics
import XCTest
@testable import MinikPlus

/// Android BigSmallEqualRulesTest (81a1d4d, 60a0d89): the levels, the exercises and the things' places in the
/// squares (the owner's spec, 2026-12-10). The exercises come from the game's own seeded generator here, so the
/// tests check the same properties over the same numbers of seeds, not Kotlin's exact numbers.
final class BigSmallEqualRulesTests: XCTestCase {
    private func run(_ progress: BigSmallEqualProgress, _ n: Int, seed: Int) -> [BigSmallEqualExercise] {
        let maker = BigSmallEqualExerciseMaker(random: BigSmallEqualRandom(seed: UInt64(seed)))
        return (0..<n).map { _ in maker.next(progress) }
    }

    private func pairs<T>(_ items: [T]) -> [(T, T)] {
        Array(zip(items, items.dropFirst()))
    }

    // MARK: Levels

    func testEightRightAnswersFinishALevelThenTheMixFollows() {
        var p = BigSmallEqualProgress()
        var events: [BigSmallEqualEvent] = []
        for _ in 0..<(4 * BigSmallEqualRules.correctPerLevel) {
            let r = BigSmallEqualRules.afterCorrect(p)
            events.append(r.event)
            p = r.progress
        }
        let at = events.enumerated().filter { $0.element != .none }.map { "\($0.offset + 1) \($0.element)" }
        XCTAssertEqual(["8 levelUp", "16 levelUp", "24 finishedAll", "32 mixedSet"], at)
        XCTAssertEqual(BigSmallEqualProgress(stage: BigSmallEqualRules.mixed, correct: 0), p)
        XCTAssertTrue(p.isMixed)
    }

    func testEachStageCountsItsOwnRightAnswers() {
        XCTAssertEqual(BigSmallEqualProgress(stage: 1, correct: 7), BigSmallEqualRules.afterCorrect(BigSmallEqualProgress(stage: 1, correct: 6)).progress)
        XCTAssertEqual(BigSmallEqualProgress(stage: 2, correct: 0), BigSmallEqualRules.afterCorrect(BigSmallEqualProgress(stage: 1, correct: 7)).progress)
        XCTAssertEqual(BigSmallEqualProgress(stage: 3, correct: 0), BigSmallEqualRules.afterCorrect(BigSmallEqualProgress(stage: 2, correct: 7)).progress)
        XCTAssertEqual(.finishedAll, BigSmallEqualRules.afterCorrect(BigSmallEqualProgress(stage: 3, correct: 7)).event)
        XCTAssertEqual(BigSmallEqualProgress(stage: 4, correct: 3), BigSmallEqualRules.afterCorrect(BigSmallEqualProgress(stage: 4, correct: 2)).progress)
    }

    func testProgressIsSavedAndReadBack() {
        XCTAssertEqual(BigSmallEqualProgress(), BigSmallEqualProgress.parse(nil))
        XCTAssertEqual(BigSmallEqualProgress(), BigSmallEqualProgress.parse(""))
        XCTAssertEqual(BigSmallEqualProgress(), BigSmallEqualProgress.parse("x,y"))
        XCTAssertEqual(BigSmallEqualProgress(stage: 2, correct: 5), BigSmallEqualProgress.parse("2,5"))
        XCTAssertEqual(BigSmallEqualProgress(stage: 4, correct: 7), BigSmallEqualProgress.parse("9,99"))
        XCTAssertEqual(BigSmallEqualProgress(stage: 1, correct: 0), BigSmallEqualProgress.parse("0,-3"))
        for p in [BigSmallEqualProgress(stage: 1, correct: 0), BigSmallEqualProgress(stage: 3, correct: 7), BigSmallEqualProgress(stage: 4, correct: 2)] {
            XCTAssertEqual(p, BigSmallEqualProgress.parse(p.serialized))
        }
        XCTAssertEqual("3,7", BigSmallEqualProgress(stage: 3, correct: 7).serialized)
    }

    func testTheSignIsReadLeftToRight() {
        XCTAssertEqual(.less, BigSmallEqualSign.of(4, 6))
        XCTAssertEqual(.greater, BigSmallEqualSign.of(6, 4))
        XCTAssertEqual(.equal, BigSmallEqualSign.of(5, 5))
        XCTAssertEqual(.less, BigSmallEqualSign.of(0, 1))
    }

    // MARK: Level 1: school things

    func testLevelOneShowsOneSchoolThingInBothSquaresAndNoNumbers() {
        for seed in 0..<20 {
            for step in 0..<BigSmallEqualRules.correctPerLevel {
                let range = BigSmallEqualRules.range(.objects, step: step)
                for e in run(BigSmallEqualProgress(stage: 1, correct: step), 30, seed: seed) {
                    XCTAssertEqual(.objects, e.kind)
                    XCTAssertNotNil(e.thing, "a level 1 exercise has its school thing")
                    XCTAssertTrue((0...BigSmallEqualRules.maxObjects).contains(e.left) && (0...BigSmallEqualRules.maxObjects).contains(e.right))
                    XCTAssertTrue(range.contains(e.left))
                    XCTAssertTrue(range.contains(e.right))
                }
            }
        }
    }

    func testLevelOneStartsWithSmallAmountsAndGrowsToTen() {
        let first = (0..<50).flatMap { run(BigSmallEqualProgress(stage: 1, correct: 0), 12, seed: $0) }
        XCTAssertTrue(first.allSatisfy { (1...4).contains($0.left) && (1...4).contains($0.right) })
        let early = (0..<50).flatMap { seed in
            (0..<BigSmallEqualRules.firstStepWithZero).flatMap { run(BigSmallEqualProgress(stage: 1, correct: $0), 12, seed: seed) }
        }
        XCTAssertFalse(early.contains { $0.left == 0 || $0.right == 0 }, "no empty square in the first answers")
        let last = (0..<50).flatMap { run(BigSmallEqualProgress(stage: 1, correct: 7), 12, seed: $0) }
        XCTAssertTrue(last.contains { $0.left == 10 || $0.right == 10 })
        XCTAssertTrue(last.contains { $0.left == 0 || $0.right == 0 }, "an empty square (zero) comes up later")
        // The most things only grows from one answer to the next.
        let maxes = BigSmallEqualRules.objectsMaxByStep
        XCTAssertEqual(BigSmallEqualRules.correctPerLevel, maxes.count)
        XCTAssertTrue(pairs(maxes).allSatisfy { $0.1 >= $0.0 })
        XCTAssertEqual(BigSmallEqualRules.maxObjects, maxes.last)
    }

    func testThingsAreNeverZeroAgainstZero() {
        // Two empty squares would show no school thing at all; one empty square (0 against some) is fine (60a0d89).
        for stage in [1, BigSmallEqualRules.mixed] {
            for seed in 0..<40 {
                let things = run(BigSmallEqualProgress(stage: stage, correct: 7), 120, seed: seed).filter { $0.kind == .objects }
                XCTAssertFalse(things.contains { $0.left == 0 && $0.right == 0 })
                if stage == 1 {
                    XCTAssertTrue(things.contains { $0.answer == .equal })
                }
            }
        }
    }

    func testLevelOneChangesTheThingEveryTimeAndUsesAllTen() {
        let all = (0..<10).flatMap { run(BigSmallEqualProgress(stage: 1, correct: 5), 40, seed: $0) }
        XCTAssertEqual(Set(BigSmallEqualThing.allCases), Set(all.compactMap(\.thing)))
        for seed in 0..<10 {
            for (a, b) in pairs(run(BigSmallEqualProgress(stage: 1, correct: 5), 40, seed: seed)) {
                XCTAssertNotEqual(a.thing, b.thing)
            }
        }
    }

    // MARK: Levels 2 and 3: numbers

    func testLevelTwoComparesNumbersFromZeroToTen() {
        let all = (0..<20).flatMap { run(BigSmallEqualProgress(stage: 2, correct: $0 % 8), 30, seed: $0) }
        XCTAssertTrue(all.allSatisfy { $0.kind == .numbers && $0.thing == nil })
        XCTAssertTrue(all.allSatisfy { (0...10).contains($0.left) && (0...10).contains($0.right) })
        XCTAssertTrue(all.contains { $0.left == 0 || $0.right == 0 })
        XCTAssertTrue(all.contains { $0.left == 10 || $0.right == 10 })
    }

    func testLevelThreeMixesCloseFarAndEqualNumbersFromTenToTwenty() {
        let all = (0..<20).flatMap { run(BigSmallEqualProgress(stage: 3, correct: $0 % 8), 30, seed: $0) }
        XCTAssertTrue(all.allSatisfy { $0.kind == .bigNumbers && $0.thing == nil })
        XCTAssertTrue(all.allSatisfy { (10...20).contains($0.left) && (10...20).contains($0.right) })
        let gaps = all.map { abs($0.left - $0.right) }
        XCTAssertTrue(gaps.allSatisfy { $0 == 0 || $0 <= BigSmallEqualRules.close || $0 >= BigSmallEqualRules.far }, "only close, far or equal")
        let close = gaps.filter { (1...BigSmallEqualRules.close).contains($0) }.count
        let far = gaps.filter { $0 >= BigSmallEqualRules.far }.count
        let equal = gaps.filter { $0 == 0 }.count
        XCTAssertTrue(close > 0 && far > 0 && equal > 0)
        // Close and far take turns from a small deck: about as many of each.
        XCTAssertLessThanOrEqual(abs(close - far), all.count / 20)
    }

    // MARK: Every level: balance and variety

    func testTheThreeSignsAreBalanced() {
        for stage in 1...BigSmallEqualRules.mixed {
            for seed in 0..<10 {
                let answers = run(BigSmallEqualProgress(stage: stage, correct: 4), 600, seed: seed).map(\.answer)
                for sign in BigSmallEqualSign.allCases {
                    XCTAssertEqual(200, answers.filter { $0 == sign }.count)
                }
                // Every six exercises hold two of each sign.
                for start in stride(from: 0, to: answers.count, by: 6) {
                    let block = answers[start..<min(start + 6, answers.count)]
                    for sign in BigSmallEqualSign.allCases {
                        XCTAssertEqual(2, block.filter { $0 == sign }.count)
                    }
                }
            }
        }
    }

    func testNoSignMoreThanTwiceInARow() {
        let window = BigSmallEqualRules.maxSameSignInARow + 1
        for stage in 1...BigSmallEqualRules.mixed {
            for seed in 0..<40 {
                let answers = run(BigSmallEqualProgress(stage: stage, correct: seed % 8), 300, seed: seed).map(\.answer)
                for start in 0...(answers.count - window) {
                    let signs = answers[start..<(start + window)]
                    XCTAssertGreaterThan(Set(signs).count, 1, "run of \(Array(signs))")
                }
            }
        }
    }

    func testTheSignsAreNotAFixedPattern() {
        // Not a repeating cycle such as < = > < = > ...
        let answers = run(BigSmallEqualProgress(stage: 2, correct: 0), 60, seed: 7).map(\.answer)
        let triples = Set(stride(from: 0, to: answers.count, by: 3).map { answers[$0..<min($0 + 3, answers.count)].map(\.rawValue).joined(separator: ",") })
        XCTAssertNotEqual(1, triples.count)
        let firstSix = Set((0..<30).map { seed in
            run(BigSmallEqualProgress(stage: 2, correct: 0), 6, seed: seed).map(\.answer.rawValue).joined(separator: ",")
        })
        XCTAssertGreaterThan(firstSix.count, 10, "different children get different orders")
    }

    func testNeverTheSameExerciseTwiceInARow() {
        for stage in 1...BigSmallEqualRules.mixed {
            for seed in 0..<30 {
                for step in [0, 3, 7] {
                    for (a, b) in pairs(run(BigSmallEqualProgress(stage: stage, correct: step), 200, seed: seed)) {
                        XCTAssertFalse(b.sameAs(a), "\(a) then \(b)")
                        if a.kind == b.kind {
                            XCTAssertFalse(
                                min(a.left, a.right) == min(b.left, b.right) && max(a.left, a.right) == max(b.left, b.right),
                                "the same two numbers the other way round: \(a) then \(b)"
                            )
                        }
                    }
                }
            }
        }
    }

    func testTheMixAfterTheLevelsTakesAllThreeKinds() {
        for seed in 0..<20 {
            let all = run(BigSmallEqualProgress(stage: BigSmallEqualRules.mixed, correct: 0), 90, seed: seed)
            let kinds = all.map(\.kind)
            for kind in BigSmallEqualKind.allCases {
                XCTAssertEqual(30, kinds.filter { $0 == kind }.count)
            }
            // The things in the mix use level 1's full range.
            for e in all where e.kind == .objects {
                XCTAssertTrue((0...10).contains(e.left) && (0...10).contains(e.right) && e.thing != nil)
            }
            for e in all where e.kind != .objects {
                XCTAssertNil(e.thing)
            }
            // A new deck does not start with the kind the last ended with.
            for (i, pair) in pairs(kinds).enumerated() where (i + 1) % 3 == 0 {
                XCTAssertNotEqual(pair.0, pair.1)
            }
        }
    }

    // MARK: The things' places in the squares

    func testRowsAreNeatAndAtMostFiveLong() {
        XCTAssertEqual([], BigSmallEqualGrid.rows(0, columns: 5))
        XCTAssertEqual([4, 3], BigSmallEqualGrid.rows(7, columns: 5))
        XCTAssertEqual([5, 5], BigSmallEqualGrid.rows(10, columns: 5))
        XCTAssertEqual([5, 4], BigSmallEqualGrid.rows(9, columns: 5))
        XCTAssertEqual([2, 2], BigSmallEqualGrid.rows(4, columns: 2))
        XCTAssertEqual([4, 3, 3], BigSmallEqualGrid.rows(10, columns: 4))
        for n in 1...10 {
            for k in 1...5 {
                let r = BigSmallEqualGrid.rows(n, columns: k)
                XCTAssertEqual(n, r.reduce(0, +))
                XCTAssertTrue(r.allSatisfy { $0 <= k })
                XCTAssertTrue(pairs(r).allSatisfy { $0.0 >= $0.1 } && r[0] - r[r.count - 1] <= 1, "the longer rows first, and at most one apart")
            }
        }
    }

    func testBothSquaresShowTheirThingsAtOneSizeInsideAndApart() {
        let leftInner = BigSmallEqualBox(10, 10, 130, 130)
        let rightInner = BigSmallEqualBox(200, 10, 320, 130)
        for thing in BigSmallEqualThing.allCases {
            for a in 0...10 {
                for b in 0...10 {
                    let boxes = BigSmallEqualGrid.layout(left: a, right: b, aspect: thing.aspect, leftInner: leftInner, rightInner: rightInner)
                    let l = boxes.left
                    let r = boxes.right
                    XCTAssertEqual(a, l.count)
                    XCTAssertEqual(b, r.count)
                    let all = l + r
                    guard let firstBox = all.first else { continue }
                    // One size for every thing of the exercise, in its own shape.
                    let w = firstBox.width
                    let h = firstBox.height
                    XCTAssertTrue(all.allSatisfy { abs($0.width - w) < 0.01 && abs($0.height - h) < 0.01 })
                    XCTAssertEqual(thing.aspect, w / h, accuracy: 0.01)
                    XCTAssertTrue(l.allSatisfy { leftInner.contains($0) })
                    XCTAssertTrue(r.allSatisfy { rightInner.contains($0) })
                    for side in [l, r] {
                        for i in side.indices {
                            for j in side.indices where j > i {
                                XCTAssertFalse(side[i].overlaps(side[j]))
                            }
                        }
                        // Rows of at most five.
                        let rows = Dictionary(grouping: side) { Int($0.centerY * 10) }.values
                        XCTAssertTrue(rows.allSatisfy { $0.count <= BigSmallEqualRules.maxInRow })
                    }
                    // Big enough to count on a phone's square (120 points inside), even ten of them.
                    XCTAssertTrue(min(w, h) >= 10 && max(w, h) >= 24, "\(thing) \(a) \(b): \(w)x\(h)")
                }
            }
        }
    }

    // MARK: The seeded generator (the QA screens)

    func testASeedAlwaysGivesTheSameExercises() {
        let progress = BigSmallEqualProgress(stage: BigSmallEqualRules.mixed, correct: 0)
        XCTAssertEqual(run(progress, 30, seed: 20_261_219), run(progress, 30, seed: 20_261_219))
        XCTAssertNotEqual(run(progress, 30, seed: 1), run(progress, 30, seed: 2))
    }
}
