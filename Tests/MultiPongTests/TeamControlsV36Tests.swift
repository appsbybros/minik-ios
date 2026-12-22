import XCTest
@testable import MinikMultiPingPong

// Android cross/TeamControlsV36Test.kt (MinikCrossPong 0a88c47).
/// v36 follow-up: team games follow the one app-wide control level. A simulated player uses the same engine calls the team
/// court makes (tapTargets): footwork, a tap near the ball at Starter/Standard, a swipe through the ball at Pro and for every
/// smash, a double tap for a set.

/// Kotlin `Player`: one simulated team player. `setEvery`: double-tap a set on every n-th incoming ball (0 = never).
private final class TeamControlsPlayer {
    let e: CrossEngine
    let setEvery: Int
    var tapped = "", swiped = "", lifted = "", balls = 0, lastBall = ""

    init(_ e: CrossEngine, setEvery: Int = 0) {
        self.e = e
        self.setEvery = setEvery
    }

    /// A swipe up through `at` (view frame), as CrossCourt sends it.
    func swipe(_ at: MPPoint) {
        let g = e.geometry
        e.touch(g.fromView(0, at + MPPoint(0, 0.07)))
        e.touch(g.fromView(0, at - MPPoint(0, 0.07)), drag: MPPoint(0, -40), velocity: MPPoint(0.15, -1.1), down: false)
        e.endTouch()
    }

    func step() {
        let g = e.geometry
        if e.paused || e.referee.winner != nil { return }
        if e.status == .yourServe {
            if e.control == .pro { swipe(g.toView(0, e.serveSpot(0))) }
            else { e.touch(g.fromLocal(1, 0, 0.8)); e.touch(g.fromLocal(1, 0, 0.8), down: false); e.endTouch() }
            return
        }
        if e.predictedReceiver != 0 { return }
        let key = "\(e.referee.rallyId)/\(e.referee.hits)"
        // A footwork drag (the court cancels the set wait for a drag).
        if key != lastBall { lastBall = key; balls += 1; e.touch(e.restingPaddle, drag: MPPoint(20, 0), down: false); e.endTouch() }
        let ball = g.toLocal(0, e.ballPosition)
        if e.receivingSet {
            // Smash: a swipe up through the bounced ball, at every level.
            if swiped != key && e.referee.mayStrike(0) && g.inStrikeZone(0, e.ballPosition) && ball.v >= 0.9 {
                swiped = key
                swipe(g.toView(0, e.ballPosition))
            }
            if let plan = e.localContactPoint {
                let anchor = CrossStance.anchor(g.toLocal(0, plan).u - 0.12).mpClamp(CrossStance.anchorLeft, CrossStance.anchorRight)
                e.moveOnly(g.fromLocal(0, anchor, CrossGeometry.homeDepth))
            }
            return
        }
        guard let plan = e.localContactPoint else { return }
        let u = g.toLocal(0, plan).u
        let want = CrossStance.anchor(u - 0.12).mpClamp(CrossStance.anchorLeft, CrossStance.anchorRight)
        let at = g.toLocal(0, e.restingPaddle)
        e.moveOnly(g.fromLocal(0, at.u + (want - at.u).mpClamp(-0.02, 0.02), at.v))
        guard let wait = e.localWait else { return }
        if setEvery > 0 && balls % setEvery == 0 && lifted != key && (0.05...0.35).contains(wait) && e.teamFlight?.friendlyHits == 0 {
            // Double tap: the first tap reaches the engine as a touch, the second arms the set (CrossCourt.raisedTap).
            lifted = key; e.touch(e.restingPaddle); e.touch(e.restingPaddle, down: false); e.endTouch(); e.liftToTeammate(); return
        }
        switch e.control {
        case .starter, .standard:
            if tapped != key && e.canAimReturn() && wait < 0.2 {
                tapped = key; e.touch(e.restingPaddle); e.touch(e.restingPaddle, down: false); e.endTouch()
            }
        case .pro:
            if swiped != key && g.inStrikeZone(0, e.ballPosition) && ball.v >= 0.95 && e.referee.mayStrike(0) {
                swiped = key
                swipe(g.toView(0, e.ballPosition))
            }
        case .beginner: break
        }
    }
}

final class TeamControlsV36Tests: XCTestCase {
    /// Kotlin `teamMatch(control, players = 4, seed = 5)`: seats 0 and 2 against 1 (and 3), court taps pick targets.
    private func teamMatch(_ control: CrossControl, _ players: Int = 4, seed: Int64 = 5) -> CrossEngine {
        var seats: [CrossSeat] = [humanSeat(0)]
        for (i, character) in ["kyra", "mia", "flare"].prefix(players - 1).enumerated() { seats.append(houseSeat(i + 1, character)) }
        let teams = CrossTeams((0..<players).map { $0 == 0 || $0 == 2 ? 0 : 1 })
        return CrossEngine(seats: seats, control: control, target: 7, seed: seed, teams: teams, tapTargets: true)
    }

    /// Kotlin `engine(local, control)` of the online test: four humans, `local` on this phone.
    private func onlineEngine(_ local: Int, _ control: CrossControl) -> CrossEngine {
        CrossEngine(seats: (0...3).map { humanSeat($0, $0 == local ? .local : .remote) }, control: control, target: 7, seed: 15,
                    networked: true, teams: CrossTeams([0, 1, 0, 1]), tapTargets: true)
    }

    /// A whole team match at every level and table: the player returns, sets and smashes; at the tapping levels no ball
    /// reaching the player is missed.
    // Kotlin: teamMatchesPlayAtEveryLevel
    func testTeamMatchesPlayAtEveryLevel() {
        for control in CrossControl.allCases {
            for players in 3...4 {
                let e = teamMatch(control, players)
                let p = TeamControlsPlayer(e, setEvery: 3)
                var events: [CrossEvent] = []
                var t = 0.0
                while t < 90 && e.referee.winner == nil {
                    p.step(); e.advance(CrossEngine.step); events += e.drainEvents(); t += CrossEngine.step
                }
                let rallies = events.rallies()
                let missed = rallies.filter { $0.receiver == 0 && $0.kind == .missed }.count
                let summary = rallies.map { outcome -> String in
                    let receiver = outcome.receiver.map { String($0) } ?? "null"
                    return "\(outcome.kind):\(outcome.striker)>" + receiver
                }
                let sets = e.teamFlight.map { String($0.sets) } ?? "null"
                let smashes = e.teamFlight.map { String($0.smashes) } ?? "null"
                let what = "\(control)/\(players): balls=\(p.balls) contacts=\(events.contacts(0).count) sets=" + sets + " smashes=" + smashes +
                    " rallies=\(summary)"
                print(what)
                XCTAssertTrue(events.contacts(0).count >= 4, what)
                XCTAssertTrue((e.teamFlight?.sets ?? 0) >= 1, what)
                if control != .pro { XCTAssertEqual(0, missed, what) }
            }
        }
    }

    /// A single tap anywhere in the Starter/Standard window returns the ball in a team game: the wait for a possible second tap
    /// never lets the ball pass.
    // Kotlin: aSingleTapReturnsInATeamGame
    func testASingleTapReturnsInATeamGame() throws {
        for control in [CrossControl.starter, .standard] {
            for players in 3...4 {
                for tapAt in [0.30, 0.20, 0.15, 0.10, 0.05, 0.0] {
                    let e = teamMatch(control, players)
                    e.incoming(from: 1, to: 0, u: 0.05)
                    let plan = try XCTUnwrap(e.localContactPoint)
                    let u = e.geometry.toLocal(0, plan).u
                    e.moveOnly(e.geometry.fromLocal(0, CrossStance.anchor(u - CrossStance.hand), CrossGeometry.homeDepth))
                    var events: [CrossEvent] = []
                    var tapped = false, t = 0.0
                    while t < 2.0 && e.referee.striker != 0 && !e.referee.resolved {
                        if !tapped, let w = e.localWait, w <= tapAt {
                            tapped = true; e.touch(e.restingPaddle); e.touch(e.restingPaddle, down: false); e.endTouch()
                        }
                        e.advance(CrossEngine.step); t += CrossEngine.step; events += e.drainEvents()
                    }
                    XCTAssertEqual(1, events.contacts(0).count, "\(control)/\(players) tap at \(tapAt)")
                    let flight = try XCTUnwrap(e.teamFlight)
                    XCTAssertEqual(0, flight.sets, "\(control)/\(players) tap at \(tapAt): a return, not a set")
                }
            }
        }
        // Without a tap nothing returns, at every level but Beginner.
        for control in [CrossControl.starter, .standard, .pro] {
            let e = teamMatch(control)
            e.incoming(from: 1, to: 0, u: 0.05)
            let plan = try XCTUnwrap(e.localContactPoint)
            let u = e.geometry.toLocal(0, plan).u
            e.touch(e.geometry.fromLocal(0, CrossStance.anchor(u - CrossStance.hand), CrossGeometry.homeDepth), drag: MPPoint(20, 0), down: false)
            e.endTouch()
            XCTAssertTrue(e.play(2.5) { e.referee.resolved }.contacts(0).isEmpty, "\(control): no automatic team return")
        }
    }

    /// A double tap still sets at every level: the second tap arrives while the first one's return is pending.
    // Kotlin: aDoubleTapSetsAtEveryLevel
    func testADoubleTapSetsAtEveryLevel() throws {
        for control in CrossControl.allCases {
            for gap in [0.06, 0.16] {
                let e = teamMatch(control)
                e.incoming(from: 1, to: 0, v: 0.7, pace: 0.65)
                let plan = try XCTUnwrap(e.localContactPoint)
                let u = e.geometry.toLocal(0, plan).u
                e.moveOnly(e.geometry.fromLocal(0, CrossStance.anchor(u - CrossStance.hand), CrossGeometry.homeDepth))
                e.play(3.0) { (e.localWait ?? 9.0) <= 0.3 }
                e.touch(e.restingPaddle); e.play(0.06); e.touch(e.restingPaddle, down: false); e.endTouch(); e.play(gap)
                XCTAssertEqual(1, e.referee.hits, "\(control)/\(gap): no return before the second tap")
                XCTAssertTrue(e.liftToTeammate(), "\(control)/\(gap)")
                e.play(0.9) { e.referee.hits > 1 || e.referee.resolved }
                let flight = try XCTUnwrap(e.teamFlight)
                XCTAssertEqual(1, flight.sets, "\(control)/\(gap): the double tap sets")
            }
        }
    }

    /// Online team rooms: each phone plays its own app-wide level. A guest's return at any level is accepted by a host playing
    /// another level.
    // Kotlin: anOnlineTeamGuestAtAnyLevelIsAcceptedByTheHost
    func testAnOnlineTeamGuestAtAnyLevelIsAcceptedByTheHost() throws {
        for guestControl in CrossControl.allCases {
            for hostControl in [CrossControl.beginner, .pro] {
                let guest = onlineEngine(0, guestControl)
                guest.authoritative = false
                guest.incoming(from: 1, to: 0, u: 0.05)
                let host = onlineEngine(1, hostControl)
                try host.restoreState(guest.exportState())
                let p = TeamControlsPlayer(guest)
                guest.play(2.0) { p.step(); return guest.localStrike() != nil || guest.referee.resolved }
                guard let strike = guest.localStrike() else {
                    XCTFail("\(guestControl) guest returned")
                    continue
                }
                let wire = CrossStrike.read(strike.wire())
                XCTAssertTrue(host.applyRemoteStrike(0, wire, rallyId: wire.rallyId, hitIndex: wire.hitIndex), "\(guestControl) guest / \(hostControl) host")
                XCTAssertEqual(0, host.referee.striker)
            }
        }
    }
}
