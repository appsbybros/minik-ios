import XCTest
@testable import MinikMultiPingPong

// Android RemoteHitEaseTest.kt (MinikCrossPong df0d02f, online remote hits).

/// v36 round, online remote hits: the drawing-only ease around another phone's hit (RemoteHitEase, BallTrail).
final class RemoteHitEaseTests: XCTestCase {
    private func slope(_ f: (Double) -> Double, _ x: Double, _ h: Double = 1e-5) -> Double { (f(x + h) - f(x - h)) / (2 * h) }

    private func assertArray(_ expected: [Double], _ actual: [Double]?, _ accuracy: Double, file: StaticString = #filePath, line: UInt = #line) {
        guard let actual else { XCTFail("nil", file: file, line: line); return }
        XCTAssertEqual(expected.count, actual.count, file: file, line: line)
        for (e, a) in zip(expected, actual) { XCTAssertEqual(e, a, accuracy: accuracy, file: file, line: line) }
    }

    // Kotlin: theApproachStartsWithoutAJumpAndEndsAtRestOnTheRacket
    func testTheApproachStartsWithoutAJumpAndEndsAtRestOnTheRacket() {
        XCTAssertEqual(0, RemoteHitEase.approachWeight(RemoteHitEase.approach), accuracy: 1e-12)
        XCTAssertEqual(0, RemoteHitEase.approachWeight(1.0), accuracy: 0)
        XCTAssertEqual(1, RemoteHitEase.approachWeight(0.0), accuracy: 1e-12)
        XCTAssertEqual(1, RemoteHitEase.approachWeight(-0.3), accuracy: 0)
        XCTAssertEqual(0.5, RemoteHitEase.approachWeight(RemoteHitEase.approach / 2), accuracy: 1e-12)
        // Zero slope at both ends: no speed step entering the ease, and the ball comes to rest on the racket.
        XCTAssertEqual(0, slope({ RemoteHitEase.approachWeight($0) }, RemoteHitEase.approach - 1e-6, 1e-7), accuracy: 1e-3)
        XCTAssertEqual(0, slope({ RemoteHitEase.approachWeight($0) }, 1e-6, 1e-7), accuracy: 1e-3)
        // Monotonic toward the racket.
        var last = 0.0
        for i in stride(from: 160, through: 0, by: -1) {
            let w = RemoteHitEase.approachWeight(Double(i) / 1000)
            XCTAssertTrue(w >= last - 1e-12)
            last = w
        }
        // A shorter window (a late bounce) still runs from 0 to 1.
        XCTAssertEqual(0, RemoteHitEase.approachWeight(0.08, 0.08), accuracy: 1e-12)
        XCTAssertEqual(1, RemoteHitEase.approachWeight(0.0, 0.08), accuracy: 1e-12)
    }

    // Kotlin: theSlowDownMeetsTheTrueFlightWithTheSameSpeedAndNeverRunsAhead
    func testTheSlowDownMeetsTheTrueFlightWithTheSameSpeedAndNeverRunsAhead() {
        let soft = 0.08
        // Equal to the true time left before the slow-down, with the same slope where they meet (no speed step).
        XCTAssertEqual(0.3, RemoteHitEase.shownLeft(0.3, soft), accuracy: 0)
        XCTAssertEqual(soft, RemoteHitEase.shownLeft(soft, soft), accuracy: 1e-12)
        XCTAssertEqual(1, slope({ RemoteHitEase.shownLeft($0, soft) }, soft + 1e-4), accuracy: 1e-3)
        XCTAssertEqual(1, slope({ RemoteHitEase.shownLeft($0, soft) }, soft - 1e-6, 1e-7), accuracy: 1e-3)
        // Always behind the true ball (time left >= the true one), always ahead of the line, settling onto it.
        for i in -500...300 {
            let left = Double(i) / 1000, shown = RemoteHitEase.shownLeft(left, soft)
            XCTAssertTrue(shown >= left - 1e-12)
            XCTAssertTrue(shown > 0)
        }
        XCTAssertTrue(RemoteHitEase.shownLeft(-0.25, soft) < 0.004)
        // Speed only falls (slope never above 1) through the slow-down.
        for i in -400...80 { XCTAssertTrue(slope({ RemoteHitEase.shownLeft($0, soft) }, Double(i) / 1000) <= 1 + 1e-6) }
        // Without a slow-down it stops at the line.
        XCTAssertEqual(0.05, RemoteHitEase.shownLeft(0.05, 0), accuracy: 0)
        XCTAssertEqual(0, RemoteHitEase.shownLeft(-0.05, 0), accuracy: 0)
    }

    // Kotlin: theOutgoingOffsetShrinksLinearlyToTheFirstBounce
    func testTheOutgoingOffsetShrinksLinearlyToTheFirstBounce() {
        XCTAssertEqual(1, RemoteHitEase.departWeight(0.02, 0.02, 0.40), accuracy: 1e-12)
        XCTAssertEqual(0.5, RemoteHitEase.departWeight(0.21, 0.02, 0.40), accuracy: 1e-12)
        XCTAssertEqual(0, RemoteHitEase.departWeight(0.40, 0.02, 0.40), accuracy: 1e-12)
        XCTAssertEqual(0, RemoteHitEase.departWeight(0.55, 0.02, 0.40), accuracy: 0)
        // Constant rate: equal steps of flight time take equal shares (no acceleration).
        let a = RemoteHitEase.departWeight(0.10, 0, 0.40) - RemoteHitEase.departWeight(0.11, 0, 0.40)
        let b = RemoteHitEase.departWeight(0.30, 0, 0.40) - RemoteHitEase.departWeight(0.31, 0, 0.40)
        XCTAssertEqual(a, b, accuracy: 1e-12)
        // A first frame at or after the bounce draws nothing off the path.
        XCTAssertEqual(0, RemoteHitEase.departWeight(0.4, 0.4, 0.4), accuracy: 0)
    }

    // Kotlin: theOutgoingShareStepsFrameByFrameWithoutAJumpWhenTheFlightClockIsCorrected
    func testTheOutgoingShareStepsFrameByFrameWithoutAJumpWhenTheFlightClockIsCorrected() {
        // An even clock: the same straight line as departWeight.
        var k = 1.0, t = 0.02
        while t < 0.38 {
            k = RemoteHitEase.departStep(k, 1 / 60.0, 0.40 - t)
            t += 1 / 60.0
            XCTAssertEqual(RemoteHitEase.departWeight(t, 0.02, 0.40), k, accuracy: 1e-9)
        }
        // A checkpoint moves the flight 60 ms back (more time left): the share does not jump, it only slows.
        k = 0.6
        let before = k
        k = RemoteHitEase.departStep(k, 1 / 60.0, 0.30)
        XCTAssertTrue((0.0...(before / 60 / 0.30 + 1e-12)).contains(before - k))
        // Or 60 ms on (less time left): still one frame's share, and none left at the bounce.
        k = RemoteHitEase.departStep(0.6, 1 / 60.0, 0.05)
        XCTAssertEqual(0.6 * (1 - (1 / 60.0) / 0.05), k, accuracy: 1e-12)
        XCTAssertEqual(0, RemoteHitEase.departStep(0.2, 1 / 60.0, 0.01), accuracy: 0)
        XCTAssertEqual(0, RemoteHitEase.departStep(0.2, 0, 0), accuracy: 0)
        // No time passing keeps the share.
        XCTAssertEqual(0.6, RemoteHitEase.departStep(0.6, 0, 0.2), accuracy: 0)
    }

    // Kotlin: aReleasedBallRejoinsItsFlightSmoothly
    func testAReleasedBallRejoinsItsFlightSmoothly() {
        XCTAssertEqual(1, RemoteHitEase.releaseWeight(0), accuracy: 1e-12)
        XCTAssertEqual(0.5, RemoteHitEase.releaseWeight(RemoteHitEase.release / 2), accuracy: 1e-12)
        XCTAssertEqual(0, RemoteHitEase.releaseWeight(RemoteHitEase.release), accuracy: 1e-12)
        XCTAssertEqual(0, RemoteHitEase.releaseWeight(5), accuracy: 0)
        XCTAssertEqual(0, slope({ RemoteHitEase.releaseWeight($0) }, 1e-6, 1e-7), accuracy: 1e-3)
    }

    // Kotlin: theExpectedWaitIsLearnedAndBounded
    func testTheExpectedWaitIsLearnedAndBounded() {
        var wait = RemoteHitEase.firstWait
        for _ in 0..<30 { wait = RemoteHitEase.learn(wait, 0.24) }
        XCTAssertEqual(0.24, wait, accuracy: 1e-3)
        XCTAssertEqual(0.08, RemoteHitEase.soft(wait), accuracy: 1e-3)
        // An outlier counts only up to the hold limit; the slow-down never exceeds its cap.
        XCTAssertTrue(RemoteHitEase.learn(0.2, 9) <= 0.2 + (RemoteHitEase.holdLimit - 0.2) * 0.3 + 1e-12)
        XCTAssertEqual(RemoteHitEase.softMax, RemoteHitEase.soft(2), accuracy: 0)
        XCTAssertEqual(0, RemoteHitEase.soft(-1), accuracy: 0)
        // A wait of 0 (the hit arrives as the ball reaches the line) keeps the ball resting on the racket at the line.
        XCTAssertEqual(0, RemoteHitEase.soft(0), accuracy: 0)
    }

    // Kotlin: timeToTheContactLine
    func testTimeToTheContactLine() throws {
        XCTAssertEqual(0.25, try XCTUnwrap(RemoteHitEase.timeToLine(0.5, 1.2, 0.8)), accuracy: 1e-12)
        XCTAssertEqual(-0.1, try XCTUnwrap(RemoteHitEase.timeToLine(0.92, 1.2, 0.8)), accuracy: 1e-12)
        XCTAssertNil(RemoteHitEase.timeToLine(0.5, 0, 0.8))
        XCTAssertNil(RemoteHitEase.timeToLine(0.5, -1, 0.8))
    }

    // Kotlin: theTrailGivesTheDrawnFlightAMomentAgo
    func testTheTrailGivesTheDrawnFlightAMomentAgo() {
        let t = BallTrail(4)
        XCTAssertNil(t.at(1))
        t.add(1.0, 0, 0, 0); t.add(1.1, 1, 2, 0.5)
        assertArray([0.5, 1, 0.25], t.at(1.05), 1e-12)
        assertArray([0, 0, 0], t.at(0.5), 0)   // clamped to the oldest
        assertArray([1, 2, 0.5], t.at(2), 0)   // and to the newest
        // The same time replaces its sample; old samples fall out at capacity.
        t.add(1.1, 3, 3, 0)
        XCTAssertEqual(2, t.size)
        t.add(1.2, 4, 4, 0); t.add(1.3, 5, 5, 0); t.add(1.4, 6, 6, 0)
        XCTAssertEqual(4, t.size)
        assertArray([3, 3, 0], t.at(1), 0)
        assertArray([5.5, 5.5, 0], t.at(1.35), 1e-9)
        t.clear()
        XCTAssertEqual(0, t.size)
        XCTAssertNil(t.at(1.2))
    }

    // Kotlin: aWaitingBallIsDrawnOnTheRacketAndLeavesFromItWithoutAJump
    func testAWaitingBallIsDrawnOnTheRacketAndLeavesFromItWithoutAJump() {
        // The drawn ball as the courts compose it: lerp(flight, racket, weight) while waiting; racket + offset * weight after.
        let racket = [100.0, 50.0]
        func flight(_ t: Double) -> [Double] { [200 - 600 * t, 300 - 900 * t] }   // reaches the line at t = .25
        func waiting(_ t: Double) -> [Double] {
            let w = RemoteHitEase.approachWeight(RemoteHitEase.shownLeft(0.25 - t, 0))
            let p = flight(t)
            return [p[0] + (racket[0] - p[0]) * w, p[1] + (racket[1] - p[1]) * w]
        }
        let held = waiting(0.25 + 0.30)   // the hit arrives 0.3 s after the line: still on the racket
        XCTAssertEqual(0, abs(held[0] - racket[0]) + abs(held[1] - racket[1]), accuracy: 1e-9)
        // Easing in, no frame step is a jump: at most 2.5 flight steps (the swerve onto a racket 56 px off the path), at 60
        // frames a second; resting on the racket, none.
        var prev = waiting(0)
        for f in 1...40 {
            let p = waiting(Double(f) / 60)
            XCTAssertTrue(hypot(p[0] - prev[0], p[1] - prev[1]) <= hypot(600.0, 900.0) / 60 * 2.5)
            prev = p
        }
        XCTAssertEqual(0, hypot(waiting(0.40)[0] - waiting(0.30)[0], waiting(0.40)[1] - waiting(0.30)[1]), accuracy: 1e-9)
        // Leaving: the first frame is on the racket.
        let truth = [140.0, 60.0], offset = [held[0] - truth[0], held[1] - truth[1]]
        let k = RemoteHitEase.departWeight(0, 0, 0.35)
        XCTAssertEqual(racket[0], truth[0] + offset[0] * k, accuracy: 1e-9)
        XCTAssertEqual(racket[1], truth[1] + offset[1] * k, accuracy: 1e-9)
    }
}
