import XCTest
@testable import MinikMultiPingPong

// Android cross/ControlsV36Test.kt (MinikCrossPong 0a88c47).
/// v36 report items 5/10 (one control difficulty, default Starter), 6.1 (full width), 6.2/18.5 (contact beside the racket,
/// automatic only at Beginner), 7 (backhand) and 18.4 (no switch to swinging while the ball is far away). Kotlin
/// `ModernEngine(difficulty, Control.TAP, 7, Random(21))` is iOS `MPEngine(level:target:seed:)` (Android EASY = iOS `.medium`,
/// Android STARTER = iOS `.easy`); MPEngine draws from its own MPRandom(seed:), so those are other seeded games checked by the
/// same rules.
final class ControlsV36Tests: XCTestCase {
    /// Kotlin `table(n, control)`: the local human and the first n - 1 of Kyra, Mia and Flare.
    private func table(_ n: Int, _ control: CrossControl) -> CrossEngine {
        var seats: [CrossSeat] = [humanSeat(0)]
        for (i, character) in ["kyra", "mia", "flare"].prefix(n - 1).enumerated() { seats.append(houseSeat(i + 1, character)) }
        return CrossEngine(seats: seats, control: control, target: 11, seed: 91)
    }

    /// Kotlin `flight?.let { !it.resolved && it.striker == MINIK && it.velocity.y > 0 && it.position.y >= .5 } == true`.
    private func pastTheNet(_ e: MPEngine) -> Bool {
        guard let f = e.flight else { return false }
        return !f.resolved && f.striker == .minik && f.velocity.y > 0 && f.position.y >= 0.5
    }

    private func hasSwing(_ events: [MPEvent]) -> Bool {
        events.contains { if case .swing = $0 { return true }; return false }
    }

    // Kotlin: theDefaultIsTheSecondOptionStarter
    func testTheDefaultIsTheSecondOptionStarter() {
        XCTAssertEqual([4, 1, 0, 3], MPControlChoice.order)
        XCTAssertEqual(MPControlChoice.order[1], MPControlChoice.defaultValue)
        XCTAssertEqual(CrossControl.starter, CrossControl.fromChoice(MPControlChoice.stored(nil)))
        // A value already chosen is kept, whatever it is.
        for v in MPControlChoice.order { XCTAssertEqual(v, MPControlChoice.stored(v)) }
        for v in MPControlChoice.order { XCTAssertEqual(v, MPControlChoice.at(MPControlChoice.position(v))) }
    }

    // Kotlin: handFollowsTheBallsSideOfTheBody
    func testHandFollowsTheBallsSideOfTheBody() {
        XCTAssertFalse(CrossStance.backhand(0, 0.1)); XCTAssertTrue(CrossStance.backhand(0, -0.1))
        XCTAssertEqual(0.27, CrossStance.hit(0, backhand: false), accuracy: 1e-9)
        XCTAssertEqual(-0.27, CrossStance.hit(0, backhand: true), accuracy: 1e-9)
        // The reach is the same on both sides of the body.
        for tol in [0.22, 0.28] {
            for d in [0.1, 0.3, 0.45] { XCTAssertEqual(CrossStance.reaches(0, d, tol), CrossStance.reaches(0, -d, tol), "\(tol)/\(d)") }
        }
        // The body can stand as far right of the arm's centre as it needs to (item 6.1).
        XCTAssertEqual(CrossStance.bodyLimit, CrossStance.body(CrossStance.anchorRight), accuracy: 1e-9)
        XCTAssertTrue(CrossStance.bodyLimit >= CrossGeometry.half)
    }

    // Kotlin: housePlayersPickTheShorterWalk
    func testHousePlayersPickTheShorterWalk() {
        // Forehand body now at .03; a ball at -.1 is a backhand (body .17) rather than a forehand (body -.37).
        XCTAssertTrue(CrossStance.houseBackhand(0.30, false, -0.10))
        XCTAssertFalse(CrossStance.houseBackhand(0.30, false, 0.45))
        // Already in a backhand stance (body .57): a ball further right stays a backhand.
        XCTAssertTrue(CrossStance.houseBackhand(0.30, true, 0.25))
        // A tie goes to the forehand.
        XCTAssertFalse(CrossStance.houseBackhand(0, false, 0))
    }

    // Kotlin: onlyStarterAndStandardArmAndStarterArmsEarlier
    func testOnlyStarterAndStandardArmAndStarterArmsEarlier() {
        XCTAssertFalse(CrossTiming.armable(.beginner, wait: 0.1, distance: 0.1))
        XCTAssertFalse(CrossTiming.armable(.pro, wait: 0.1, distance: 0.1))
        XCTAssertTrue(CrossTiming.armable(.starter, wait: 0.38, distance: 1.0))
        XCTAssertFalse(CrossTiming.armable(.standard, wait: 0.38, distance: 1.0))
        XCTAssertTrue(CrossTiming.armable(.standard, wait: 1.0, distance: 0.25))
        XCTAssertFalse(CrossTiming.armable(.standard, wait: 1.0, distance: 0.5))
        XCTAssertTrue(CrossTiming.armable(.starter, wait: -0.2, distance: 0))
        XCTAssertFalse(CrossTiming.armable(.standard, wait: -0.2, distance: 0))
        // Bounced in front of the player: due within twice the early window.
        XCTAssertTrue(CrossTiming.armable(.standard, wait: 0.5, distance: 1.0, bounced: true))
        XCTAssertFalse(CrossTiming.armable(.standard, wait: 0.7, distance: 1.0, bounced: true))
    }

    /// 18.4 on every table: a tap while the ball is around the middle of the table neither arms nor swings, and drags keep moving
    /// the player; the same tap once the ball is close returns it.
    // Kotlin: noSwingWhileTheBallIsFarAwayOnAnyTable
    func testNoSwingWhileTheBallIsFarAwayOnAnyTable() {
        for n in 2...4 {
            for control in [CrossControl.starter, .standard] {
                let e = table(n, control)
                e.approaching(from: 1, to: 0, u: 0, v: 0.85)
                e.play(3.0) { e.geometry.toLocal(0, e.ballPosition).v >= 0 }
                XCTAssertFalse(e.canAimReturn(), "\(n)/\(control) mid-table")
                XCTAssertFalse(e.aimReturn(drag: 0, speed: 0, start: true), "\(n)/\(control) mid-table tap")
                let early = e.play(0.05)
                XCTAssertTrue(early.swings(0).isEmpty, "\(n)/\(control): no swing from a far ball")
                // Then, close: one tap returns it.
                var events = e.play(3.0) { e.canAimReturn() }
                XCTAssertTrue(e.canAimReturn(), "\(n)/\(control): becomes armable before the contact")
                XCTAssertTrue(e.aimReturn(drag: 0, speed: 0, start: true)); e.endTouch()
                events = e.play(1.5, into: events) { e.referee.striker == 0 }
                XCTAssertEqual(1, events.contacts(0).count, "\(n)/\(control)")
            }
        }
    }

    /// 6.2/18.5: the contact is near the end of the arm (beside the drawn racket), and the swing starts only a short wind-up
    /// before it, for every level that does not swipe. Without input only Beginner returns.
    // Kotlin: contactIsBesideTheRacketAndAutomaticOnlyAtBeginner
    func testContactIsBesideTheRacketAndAutomaticOnlyAtBeginner() {
        for n in 2...4 {
            for control in CrossControl.allCases {
                for u in [-0.25, 0.0, 0.25] {
                    let e = table(n, control)
                    e.incoming(from: 1, to: 0, u: u)
                    let path = e.geometry.toLocal(0, e.ballAfter(25))
                    // Stand with the ball on the forehand side, in reach.
                    e.moveOnly(e.geometry.fromLocal(0, path.u, CrossGeometry.homeDepth)); e.endTouch()
                    var events: [CrossEvent] = []
                    var swingAt = -1.0, contactAt = -1.0, t = 0.0
                    while t < 2.0 && e.referee.striker != 0 {
                        if (control == .starter || control == .standard) && e.canAimReturn() && events.swings(0).isEmpty {
                            e.aimReturn(drag: 0, speed: 0, start: true)
                        }
                        e.advance(CrossEngine.step); t += CrossEngine.step
                        let now = e.drainEvents(); events += now
                        if swingAt < 0 && !now.swings(0).isEmpty { swingAt = t }
                        if contactAt < 0 && !now.contacts(0).isEmpty { contactAt = t }
                    }
                    if control == .pro {
                        XCTAssertTrue(events.contacts(0).isEmpty, "\(n)/\(u): Pro needs a swipe")
                        continue
                    }
                    XCTAssertEqual(1, events.contacts(0).count, "\(n)/\(control)/\(u)")
                    guard let contact = events.contacts(0).first else { continue }
                    let at = e.geometry.toLocal(0, contact.point)
                    XCTAssertTrue(at.v >= CrossGeometry.reach - 0.13, "\(n)/\(control)/\(u) contact depth \(at.v)")
                    XCTAssertTrue(contactAt - swingAt <= CrossEngine.localWindup + 0.02, "\(n)/\(control)/\(u) wind-up \(contactAt - swingAt)")
                }
            }
        }
        for n in 2...4 {
            for control in [CrossControl.starter, .standard, .pro] {
                let e = table(n, control)
                e.incoming(from: 1, to: 0)
                XCTAssertTrue(e.play(2.5) { e.referee.resolved }.contacts(0).isEmpty, "\(n)/\(control): no automatic return")
            }
        }
    }

    /// 7: a ball on the body's left is returned with the backhand, and aiming works exactly as with the forehand.
    // Kotlin: backhandReturnsAndAimsLikeTheForehand
    func testBackhandReturnsAndAimsLikeTheForehand() {
        for n in 3...4 {
            for control in [CrossControl.beginner, .starter, .standard] {
                for backhand in [false, true] {
                    for target in 1..<n {
                        let e = table(n, control)
                        e.incoming(from: 2, to: 0, u: 0)
                        let path = e.geometry.toLocal(0, e.ballAfter(25))
                        let body = backhand ? path.u + CrossStance.hand : path.u - CrossStance.hand
                        e.moveOnly(e.geometry.fromLocal(0, CrossStance.anchor(body), CrossGeometry.homeDepth)); e.endTouch()
                        let aim = e.geometry.fromLocal(target, 0, 0.8)
                        var events: [CrossEvent] = []
                        var t = 0.0
                        if control == .beginner { e.touch(aim) }
                        while t < 2.0 && e.referee.striker != 0 {
                            if control != .beginner && e.canAimReturn() && events.swings(0).isEmpty {
                                e.aimReturn(drag: 0, speed: 0, start: true, target: aim)
                            }
                            e.advance(CrossEngine.step); t += CrossEngine.step; events += e.drainEvents()
                        }
                        e.endTouch()
                        XCTAssertEqual(1, events.contacts(0).count, "\(n)/\(control)/\(backhand)/\(target)")
                        XCTAssertEqual(backhand, e.stroke(0).left, "\(n)/\(control)/\(backhand)/\(target) hand")
                        XCTAssertEqual(target, e.predictedReceiver, "\(n)/\(control)/\(backhand)/\(target) aim")
                    }
                }
            }
        }
    }

    /// 6.1: the player walks right of centre as far as the left.
    // Kotlin: footworkReachesBothSides
    func testFootworkReachesBothSides() {
        for n in 2...4 {
            for control in CrossControl.allCases {
                let e = table(n, control)
                let right = e.geometry.fromLocal(0, CrossStance.anchorRight, CrossGeometry.homeDepth); e.moveOnly(right)
                XCTAssertEqual(right, e.restingPaddle, "\(n)/\(control)")
                XCTAssertEqual(CrossStance.bodyLimit, e.localBody(), accuracy: 1e-9)
                let left = e.geometry.fromLocal(0, -CrossStance.bodyLimit + CrossStance.hand, CrossGeometry.homeDepth); e.moveOnly(left)
                XCTAssertEqual(-CrossStance.bodyLimit, e.localBody(), accuracy: 1e-9)
                // A ball at the right edge of the arm is in reach from the right side.
                XCTAssertTrue(CrossStance.reaches(CrossStance.bodyLimit, CrossGeometry.half,
                                                  CrossTiming.tolerance(control, e.physics.tapSpatialTolerance)), "\(n)/\(control)")
            }
        }
    }

    /// 6.1: a drag that turned into an aim moves the player again once that ball has gone. Footwork stays off while the ball is
    /// coming and through the swing; it is back once the return is on its way and the swing has finished.
    // Kotlin: aimEndsWhenTheBallHasGone
    func testAimEndsWhenTheBallHasGone() {
        for n in 2...4 {
            for control in [CrossControl.starter, .standard] {
                let e = table(n, control)
                e.approaching(from: 1, to: 0)
                var aimed = false, returned = false, guardSteps = 0
                while guardSteps < 120 * 6 && !(returned && e.aimOver) {
                    guardSteps += 1
                    if !returned { XCTAssertFalse(e.aimOver, "\(n)/\(control): aim over while the ball is coming") }
                    if !aimed && e.canAimReturn() { aimed = e.aimReturn(drag: 0, speed: 0, start: true) }
                    if aimed && e.stroke(0).contacted { returned = true }
                    if returned && e.stroke(0).active { XCTAssertFalse(e.aimOver, "\(n)/\(control): aim over during the swing") }
                    e.advance(CrossEngine.step)
                }
                XCTAssertTrue(aimed, "\(n)/\(control): aimed"); XCTAssertTrue(returned, "\(n)/\(control): returned")
                XCTAssertTrue(e.aimOver, "\(n)/\(control): the ball has gone, the swing ended")
                // The player can walk again at once.
                let right = e.geometry.fromLocal(0, CrossStance.anchorRight, CrossGeometry.homeDepth); e.moveOnly(right)
                XCTAssertEqual(right, e.restingPaddle, "\(n)/\(control): walks after the return")
            }
        }
        // The classic 2-player game (Kotlin Difficulty EASY and STARTER: iOS `.medium` and `.easy`).
        for level in [MPLevel.medium, .easy] {
            let e = MPEngine(level: level, target: 7, seed: 21)
            var aimed = false, returned = false, guardSteps = 0
            while guardSteps < 120 * 20 && !(returned && e.aimOver) {
                guardSteps += 1
                if e.awaitingServe { e.touch(MPPoint(0.5, 0.3)); e.endTouch() }
                var coming = false
                if let f = e.flight { coming = !f.resolved && f.striker == .minik }
                if coming && !aimed, let f = e.flight {
                    e.moveOnly(MPPoint(f.position.x.mpClamp(0.02, 0.98), e.restingPaddle.y))
                    if e.canAimReturn() { aimed = e.aimReturn(0, movement: MPPoint(0, 0), start: true) }
                }
                if aimed && !returned { XCTAssertFalse(e.aimOver, "\(level): aim over while the ball is coming") }
                if aimed && e.childStroke.contacted { returned = true }
                e.advance(1.0 / 120)
            }
            XCTAssertTrue(aimed, "\(level): aimed"); XCTAssertTrue(returned, "\(level): returned")
            XCTAssertTrue(e.aimOver, "\(level): the ball has gone, the swing ended")
        }
    }

    /// 10: the daily challenge plays the chosen level, team stages included.
    // Kotlin: dailyChallengeUsesTheChosenLevel
    func testDailyChallengeUsesTheChosenLevel() throws {
        for (i, s) in CrossJourney.stages.enumerated() {
            for control in CrossControl.allCases {
                let p = CrossPractice(step: i, control: control)
                XCTAssertEqual(control, p.engine.control, s.id)
                let restored = try CrossPractice.restore(p.save(), control: control)
                XCTAssertEqual(p.control, restored.engine.control, s.id)
            }
        }
    }

    /// A Starter and a Standard learner finish a daily return stage by tapping in time, never automatically.
    // Kotlin: dailyReturnStageNeedsTapsAtStarterAndStandard
    func testDailyReturnStageNeedsTapsAtStarterAndStandard() throws {
        for control in [CrossControl.starter, .standard] {
            let step = try XCTUnwrap(CrossJourney.stages.firstIndex { $0.id == "return" })
            let p = CrossPractice(step: step, control: control)
            p.start()
            var guardSteps = 0
            while !p.ended && guardSteps < 120 * 120 {
                guardSteps += 1
                let e = p.engine
                if !e.paused && e.predictedReceiver == 0 {
                    let at = e.geometry.toLocal(0, e.ballPosition)
                    e.touch(e.geometry.fromLocal(0, at.u + CrossStance.hand - 0.05, CrossGeometry.homeDepth), down: false)
                    if e.canAimReturn() {
                        let wait = try XCTUnwrap(e.localWait)
                        if wait < 0.2 { e.touch(e.restingPaddle); e.touch(e.restingPaddle, down: false) }
                    }
                }
                p.advance(CrossEngine.step)
            }
            XCTAssertTrue(p.won, "\(control): \(p.successes)/\(p.goal) misses=\(p.mistakes)")
            let idle = CrossPractice(step: step, control: control)
            idle.start()
            for _ in 0..<(120 * 30) { idle.advance(CrossEngine.step) }
            XCTAssertEqual(0, idle.successes, "\(control): no return without a tap")
        }
    }

    /// 18.4 in the classic 2-player game (friendly games and knockout pairs): no tap or aim just past the net.
    // Kotlin: classicGameWaitsUntilTheBallIsClose
    func testClassicGameWaitsUntilTheBallIsClose() throws {
        for c in [CrossControl.starter, .standard] {
            XCTAssertFalse(CrossTiming.classicArmable(c, y: 0.55, vy: 0.5, bounced: false), "\(c)")
            XCTAssertTrue(CrossTiming.classicArmable(c, y: 0.70, vy: 0.5, bounced: false), "\(c)")
            XCTAssertTrue(CrossTiming.classicArmable(c, y: 0.90, vy: 0.5, bounced: true), "\(c)")
        }
        // Kotlin Difficulty EASY and STARTER: iOS `.medium` and `.easy`.
        for level in [MPLevel.medium, .easy] {
            let e = MPEngine(level: level, target: 7, seed: 21)
            var guardSteps = 0
            while guardSteps < 6000 && !pastTheNet(e) {
                guardSteps += 1
                if e.awaitingServe { e.touch(MPPoint(0.5, 0.3)); e.endTouch() }
                e.advance(1.0 / 120)
            }
            let f = try XCTUnwrap(e.flight, "\(level)")
            XCTAssertTrue(f.position.y < 0.6, "\(level): found \(f.position)")
            XCTAssertFalse(e.canAimReturn(), "\(level) just past the net")
            // The court sends a Starter/Standard tap during a rally as aimReturn (ModernCourt.standardTouch).
            _ = e.drainEvents()
            XCTAssertFalse(e.aimReturn(0, movement: MPPoint(0, 0), start: true)); e.endTouch()
            XCTAssertFalse(hasSwing(e.drainEvents()), "\(level): no swing from a far ball")
        }
    }

    // Kotlin: localPlanUsesTheTableSize
    func testLocalPlanUsesTheTableSize() throws {
        // The planned contact is measured on the real flight: farther on the 2-player table's long arm than on 4.
        var waits: [Double] = []
        for n in 2...4 {
            let e = table(n, .starter)
            e.approaching(from: 1, to: 0)
            waits.append(try XCTUnwrap(e.localWait, "\(n)"))
        }
        XCTAssertTrue(waits.allSatisfy { $0 > 0 }, "\(waits)")
        XCTAssertTrue(abs(waits[0] - waits[2]) > 1e-6, "\(waits)")
    }
}
