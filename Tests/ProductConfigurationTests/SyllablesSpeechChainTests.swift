import XCTest
@testable import MinikPlus

/// Android SpeechChainTest: the level-2 bug the owner heard (2026-12-15): after a wrong answer and then a right one,
/// each part of the word was said twice ("שו שו, קו קו, לד לד"). These tests play the screen's steps in order with a
/// fake clock.
final class SyllablesSpeechChainTests: XCTestCase {
    /// Delayed steps, run in time order (as the screen's timers).
    private final class Steps {
        var now = 0
        private var pending: [(at: Int, order: Int, step: () -> Void)] = []
        private var made = 0

        func post(_ delay: Int, _ step: @escaping () -> Void) {
            made += 1
            pending.append((now + delay, made, step))
        }

        func runAll() {
            while let next = pending.min(by: { ($0.at, $0.order) < ($1.at, $1.order) }) {
                pending.removeAll { $0.order == next.order }
                now = next.at
                next.step()
            }
        }
    }

    /// The screen's run of the parts: `claps` starts it; it counts the parts said.
    private final class Screen {
        let chain = SyllablesSpeechChain()
        let steps: Steps
        let parts: Int
        var partsSaid = 0

        init(steps: Steps, parts: Int) {
            self.steps = steps
            self.parts = parts
        }

        func stopChain() {
            chain.next()
        }

        func claps() {
            let id = chain.current
            func part(_ i: Int) {
                guard chain.isCurrent(id), i < parts else { return }
                partsSaid += 1
                steps.post(400) { part(i + 1) }
            }
            steps.post(280) { part(0) }
        }
    }

    func testARightAnswerJustAfterTheHintsWordClapsThePartsOnce() {
        let steps = Steps()
        let screen = Screen(steps: steps, parts: 3) // שו-קו-לד
        // The wrong answer's hint: a new chain says the word; when it ends, the claps start after a pause (420 ms).
        screen.stopChain()
        steps.post(900) { steps.post(420, screen.chain.guarded { screen.claps() }) }
        steps.post(1000) {
            // The right answer, inside that pause: a new chain claps the parts once more after 450 ms.
            screen.stopChain()
            steps.post(450, screen.chain.guarded { screen.claps() })
        }
        steps.runAll()
        XCTAssertEqual(screen.partsSaid, 3, "each part said once")
    }

    func testWithoutTheGuardThePartsWereSaidTwice() {
        // The old code: the hint's delayed step started the claps without checking its chain.
        let steps = Steps()
        let screen = Screen(steps: steps, parts: 3)
        screen.stopChain()
        steps.post(900) { steps.post(420) { screen.claps() } }
        steps.post(1000) {
            screen.stopChain()
            steps.post(450) { screen.claps() }
        }
        steps.runAll()
        XCTAssertEqual(screen.partsSaid, 6)
    }

    /// iOS also ties the first speech of a word to its chain: a right answer within 0.45 s of a new word used to have
    /// its claps cancelled by that speech on Android, and the next word never came.
    func testARightAnswerBeforeTheWordIsSaidStillClapsAndGoesOn() {
        let steps = Steps()
        let screen = Screen(steps: steps, parts: 2)
        var nextWord = false
        screen.stopChain() // the new word
        steps.post(450, screen.chain.guarded {
            screen.stopChain() // the word's own speech starts a new run
        })
        steps.post(200) {
            screen.stopChain() // the right answer
            steps.post(450, screen.chain.guarded {
                screen.claps()
                steps.post(1500) { nextWord = true }
            })
        }
        steps.runAll()
        XCTAssertEqual(screen.partsSaid, 2)
        XCTAssertTrue(nextWord)
    }

    func testAStepRunsOnlyInItsOwnChain() {
        let chain = SyllablesSpeechChain()
        var ran = 0
        let step = chain.guarded { ran += 1 }
        step()
        XCTAssertEqual(ran, 1)
        chain.next()
        step()
        XCTAssertEqual(ran, 1)
        let id = chain.current
        XCTAssertTrue(chain.isCurrent(id))
        chain.next()
        XCTAssertFalse(chain.isCurrent(id))
    }
}
