import Foundation
import XCTest
@testable import MinikPlus

/// Android BridgeRulesTest (4b834e9: the video only for a full pill, a short praise otherwise) and
/// GameSpeechTest (InstructionMemory, AfterSpeech), on the bridges' copies.
final class LetterBridgeCelebrationTests: XCTestCase {
    private func celebration(
        _ progress: LetterBridgeProgress,
        wrong: Int,
        pictures: Int = 3,
        maxLevel: Int = LetterBridgeRules.maxLevel
    ) -> LetterBridgeCelebration {
        LetterBridgeCelebration.of(progress.afterBridge(wrongDrops: wrong, pictures: pictures, maxLevel: maxLevel))
    }

    func testOnlyTheBridgeThatFillsThePillPlaysTheVideo() {
        // The first and second star: a short praise.
        XCTAssertEqual(celebration(LetterBridgeProgress(level: 1, stars: 0, hardInRow: 0), wrong: 0), .short)
        XCTAssertEqual(celebration(LetterBridgeProgress(level: 1, stars: 1, hardInRow: 0), wrong: 1), .short)
        // The third star moves the child up: the video.
        XCTAssertEqual(celebration(LetterBridgeProgress(level: 1, stars: 2, hardInRow: 0), wrong: 0), .video)
        // At the top level a full pill starts again: the video too.
        XCTAssertEqual(
            celebration(LetterBridgeProgress(level: LetterBridgeRules.maxLevel, stars: 2, hardInRow: 0), wrong: 0),
            .video
        )
        // No star (too many mistakes) and a level down: short, no video.
        XCTAssertEqual(celebration(LetterBridgeProgress(level: 2, stars: 2, hardInRow: 0), wrong: 2), .short)
        XCTAssertEqual(celebration(LetterBridgeProgress(level: 2, stars: 0, hardInRow: 1), wrong: 3), .short)
        // The Number Bridge's stricter good bridge (no mistake when one brick was missing).
        XCTAssertEqual(
            LetterBridgeCelebration.of(
                LetterBridgeProgress(level: 1, stars: 2, hardInRow: 0).afterBridge(wrongDrops: 1, pictures: 1, goodMaxWrong: 0)
            ),
            .short
        )
    }

    func testTheShortPraiseNeverRepeatsTheLastOne() {
        var generator = LetterBridgeRandom(seed: 3)
        var last = -1
        var said: Set<Int> = []
        for _ in 0 ..< 300 {
            let next = LetterBridgeCelebration.shortPraise(after: last, using: &generator)
            XCTAssertTrue(LetterBridgeCelebration.shortPraiseKeys.indices.contains(next))
            XCTAssertNotEqual(next, last)
            said.insert(next)
            last = next
        }
        XCTAssertEqual(said, Set(LetterBridgeCelebration.shortPraiseKeys.indices))
        XCTAssertEqual(LetterBridgeCelebration.shortPraiseKeys, ["Great job!", "Awesome!", "Success!"])
    }

    // MARK: - An instruction that stays the same is said in full once

    func testTheFirstBridgeSaysItAllThenNotAgain() {
        var memory = LetterBridgeInstructionMemory()
        XCTAssertTrue(memory.sayFull("level 1"))
        XCTAssertFalse(memory.sayFull("level 1"))
        XCTAssertTrue(memory.sayFull("level 2"))
        XCTAssertTrue(memory.sayFull("level 2|many"))
        XCTAssertFalse(memory.sayFull("level 2|many"))
        XCTAssertTrue(memory.sayFull("4", channel: "COUNT"))
        XCTAssertTrue(memory.sayFull("4", channel: "PAY"))
        XCTAssertFalse(memory.sayFull("4", channel: "COUNT"))
        memory.forget()
        XCTAssertTrue(memory.sayFull("level 2|many"))
    }

    // MARK: - Going on after the words were said

    private var waits: [LetterBridgeAfterSpeech] = []

    private final class FakeTime {
        var now: TimeInterval = 0
        var pending: [(at: TimeInterval, block: @MainActor () -> Void)] = []

        func schedule(_ delay: TimeInterval, _ block: @escaping @MainActor () -> Void) {
            pending.append((now + delay, block))
        }

        @MainActor
        func advance(to time: TimeInterval) {
            now = time
            while let index = pending.indices.filter({ pending[$0].at <= now }).min(by: { pending[$0].at < pending[$1].at }) {
                let due = pending.remove(at: index)
                due.block()
            }
        }
    }

    @MainActor
    private func makeWait(
        _ time: FakeTime,
        min: TimeInterval = 0.8,
        max: TimeInterval = 5,
        gap: TimeInterval = 0,
        went: @escaping @MainActor () -> Void
    ) -> LetterBridgeAfterSpeech {
        let wait = LetterBridgeAfterSpeech(
            minDelay: min,
            maxDelay: max,
            gap: gap,
            now: { time.now },
            schedule: { delay, block in time.schedule(delay, block) },
            then: went
        )
        // Its timers hold it weakly, as the game's do: the game keeps it (nextBridgeWait), so the test does too.
        waits.append(wait)
        return wait
    }

    @MainActor
    func testWaitsForTheWordsButNotLessThanTheUsualPause() {
        let time = FakeTime()
        var went = 0
        let wait = makeWait(time) { went += 1 }
        time.advance(to: 0.3)
        wait.spoken()
        time.advance(to: 0.79)
        XCTAssertEqual(went, 0)
        time.advance(to: 0.8)
        XCTAssertEqual(went, 1)
        time.advance(to: 6)
        XCTAssertEqual(went, 1)
    }

    @MainActor
    func testALongSentenceIsSaidToTheEndBeforeGoingOn() {
        let time = FakeTime()
        var went = 0
        let wait = makeWait(time) { went += 1 }
        time.advance(to: 2)
        XCTAssertEqual(went, 0)
        wait.spoken()
        XCTAssertEqual(went, 1)
        wait.spoken()
        time.advance(to: 9)
        XCTAssertEqual(went, 1)
    }

    @MainActor
    func testAGapFollowsTheWords() {
        let time = FakeTime()
        var went = 0
        let wait = makeWait(time, max: 6, gap: 0.7) { went += 1 }
        time.advance(to: 2)
        wait.spoken()
        time.advance(to: 2.69)
        XCTAssertEqual(went, 0)
        time.advance(to: 2.7)
        XCTAssertEqual(went, 1)
    }

    @MainActor
    func testWithoutAnEndFromTheVoiceItGoesOnAfterTheLongestWait() {
        let time = FakeTime()
        var went = 0
        let wait = makeWait(time) { went += 1 }
        time.advance(to: 4.99)
        XCTAssertEqual(went, 0)
        time.advance(to: 5)
        XCTAssertEqual(went, 1)
        wait.cancel()
    }

    @MainActor
    func testACancelledWaitNeverGoesOn() {
        let time = FakeTime()
        var went = 0
        let wait = makeWait(time) { went += 1 }
        wait.cancel()
        wait.spoken()
        time.advance(to: 10)
        XCTAssertEqual(went, 0)
    }
}
