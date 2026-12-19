import XCTest
@testable import MinikMultiPingPong

// Android cross/TeamRoomEndTest.kt (MinikCrossPong 0a88c47).
// Name map: Kotlin `TeamRoomEnd` -> `CrossTeamRoomEnd`, `TAIL_MS` -> `tailMs`. Every case is pure rules and engine play; nothing
// of the Firebase CrossTeamRoom class is needed.

/// Final QA of the v36 round: an online team match never ended on screen (no result, the ball frozen in mid-air, Back said "The
/// match waits for you"). The room ends through CrossTeamRoomEnd; these tests play whole seven-point team matches built like
/// CrossTeamRoom's (teams by seat parity, tap targets) and check every rule the end relies on.
final class TeamRoomEndTests: XCTestCase {
    private func teamMatch(_ seed: Int64, _ players: Int) -> CrossEngine {
        let table = Array(houseTable("minik", "flare", "kyra", "mia").prefix(players))
        return CrossEngine(seats: table, control: .beginner, target: 7, seed: seed, teams: CrossTeams((0..<players).map { $0 % 2 }),
                           tapTargets: true)
    }

    /// Kotlin `TeamRoomEnd.TAIL_MS / 1000.0 + 3.0`.
    private var tailAndMore: Double { Double(CrossTeamRoomEnd.tailMs) / 1000 + 3 }

    // Kotlin: everyFinishedTeamMatchWritesAResultTheRoomRulesAccept
    func testEveryFinishedTeamMatchWritesAResultTheRoomRulesAccept() throws {
        for players in [3, 4] {
            for seed in Int64(1)...Int64(8) {
                let e = teamMatch(seed, players)
                e.play(900) { e.referee.winner != nil }
                let winner = try XCTUnwrap(e.referee.winner, "seed \(seed), \(players) players: no winner")
                let score = CrossTeamRoomEnd.score(e.referee)
                // cross-team.rules.json: result.left/right, exactly one side at 7 and the other below it.
                XCTAssertTrue(CrossTeamRoomEnd.accepted(score), "seed \(seed), \(players) players: \(score)")
                let teams = try XCTUnwrap(e.teams)
                XCTAssertEqual(teams.seats[winner], score.winningTeam, "the winning team is the referee's")
                XCTAssertEqual(score.left, e.referee.score(2))
                if players == 4 { XCTAssertEqual(score.right, e.referee.score(3)) }
            }
        }
    }

    // Kotlin: afterTheEndTheBallFinishesItsFlightAndNothingElseChanges
    func testAfterTheEndTheBallFinishesItsFlightAndNothingElseChanges() {
        for seed in Int64(1)...Int64(6) {
            let e = teamMatch(seed, 4)
            e.play(900) { e.referee.winner != nil }
            let referee = e.referee.exportState()
            // The drawn ball: after a decided point it falls away (CrossEngine.coast), unless the engine stops running.
            let beforePosition = e.renderBallPosition
            let beforeHeight = e.renderHeight
            e.play(tailAndMore)
            XCTAssertEqual(referee.scores, e.referee.exportState().scores, "seed \(seed): the end is final")
            XCTAssertEqual(referee.winner, e.referee.winner)
            XCTAssertEqual(referee.ralliesPlayed, e.referee.ralliesPlayed)
            XCTAssertEqual(CrossRallyPhase.resolved, e.referee.phase)
            XCTAssertFalse(e.referee.mayServe(e.referee.server), "nobody serves after the end")
            // Kotlin assertNotEquals on the pair (renderBallPosition, renderHeight).
            let unmoved = beforePosition == e.renderBallPosition && beforeHeight == e.renderHeight
            XCTAssertFalse(unmoved, "seed \(seed): the ball moved on after the end (it was frozen)")
        }
    }

    // Kotlin: aGuestRestoringTheFinalCheckpointKeepsTheResultWhileItsEngineRuns
    func testAGuestRestoringTheFinalCheckpointKeepsTheResultWhileItsEngineRuns() throws {
        let host = teamMatch(3, 4)
        host.play(900) { host.referee.winner != nil }
        let seats = [houseSeat(0, "minik"), humanSeat(1), houseSeat(2, "kyra"), houseSeat(3, "mia")]
        let guest = CrossEngine(seats: seats, control: .beginner, target: 7, seed: 3, networked: true, teams: CrossTeams([0, 1, 0, 1]),
                                tapTargets: true)
        guest.authoritative = false
        try guest.restoreState(host.exportState(), preserveInput: true)
        guest.play(tailAndMore)
        XCTAssertEqual(host.referee.winner, guest.referee.winner)
        XCTAssertEqual(CrossTeamRoomEnd.score(host.referee), CrossTeamRoomEnd.score(guest.referee))
        let hostTeams = try XCTUnwrap(host.teams)
        let hostWinner = try XCTUnwrap(host.referee.winner)
        let won = hostTeams.same(hostWinner, 1)
        XCTAssertEqual(won ? CrossStatus.youWon : CrossStatus.matchOver, guest.status)
    }

    // Kotlin: theResultIsReadBackFromTheRoom
    func testTheResultIsReadBackFromTheRoom() {
        let room: [String: Any] = ["left": Int64(7), "right": Int64(3), "at": Int64(1)]
        XCTAssertEqual(CrossTeamRoomEnd.Score(left: 7, right: 3), CrossTeamRoomEnd.read(room))
        XCTAssertNil(CrossTeamRoomEnd.read(nil))
        let half: [String: Any] = ["left": Int64(7)]
        XCTAssertNil(CrossTeamRoomEnd.read(half))
        XCTAssertNil(CrossTeamRoomEnd.read("7:3"))
        XCTAssertEqual(1, CrossTeamRoomEnd.Score(left: 2, right: 7).winningTeam)
        XCTAssertEqual(0, CrossTeamRoomEnd.Score(left: 7, right: 6).winningTeam)
        XCTAssertFalse(CrossTeamRoomEnd.accepted(CrossTeamRoomEnd.Score(left: 8, right: 6)))
        XCTAssertFalse(CrossTeamRoomEnd.accepted(CrossTeamRoomEnd.Score(left: 7, right: 7)))
    }

    // Kotlin: theResultCardComesAfterTheTailOnEveryPhone
    func testTheResultCardComesAfterTheTailOnEveryPhone() {
        let s = CrossTeamRoomEnd.Score(left: 1, right: 7)
        XCTAssertFalse(CrossTeamRoomEnd.resultDue("playing", score: s, seenAt: 1000, now: 9000), "still playing")
        XCTAssertFalse(CrossTeamRoomEnd.resultDue("finished", score: nil, seenAt: 1000, now: 9000), "no result yet")
        XCTAssertFalse(CrossTeamRoomEnd.resultDue("finished", score: s, seenAt: 0, now: 9000), "not seen yet")
        XCTAssertFalse(CrossTeamRoomEnd.resultDue("finished", score: s, seenAt: 1000, now: 1000 + CrossTeamRoomEnd.tailMs - 1),
                       "the deciding point first")
        XCTAssertTrue(CrossTeamRoomEnd.resultDue("finished", score: s, seenAt: 1000, now: 1000 + CrossTeamRoomEnd.tailMs))
        XCTAssertTrue(CrossTeamRoomEnd.runs("finished"), "the engine keeps running after the end")
        XCTAssertTrue(CrossTeamRoomEnd.runs("playing"))
        XCTAssertFalse(CrossTeamRoomEnd.runs("lobby"))
    }

    // Kotlin: theCardListsTheWinnersFirstAndBackLeavesAFinishedRoomAtOnce
    func testTheCardListsTheWinnersFirstAndBackLeavesAFinishedRoomAtOnce() {
        let rows = CrossTeamRoomEnd.rows(CrossTeamRoomEnd.Score(left: 1, right: 7), localTeam: 0)
        XCTAssertEqual([1, 0], rows.map { $0.team })
        XCTAssertEqual([7, 1], rows.map { $0.score })
        XCTAssertEqual([true, false], rows.map { $0.won })
        XCTAssertEqual([false, true], rows.map { $0.mine })
        XCTAssertTrue(CrossTeamRoomEnd.leavesAtOnce("finished"))
        XCTAssertFalse(CrossTeamRoomEnd.leavesAtOnce("playing"), "during the match Back still asks (the table waits)")
        XCTAssertFalse(CrossTeamRoomEnd.leavesAtOnce("lobby"))
        XCTAssertTrue(CrossTeamRoomEnd.rematchOpensRoom(host: true), "the host opens the new room")
        XCTAssertFalse(CrossTeamRoomEnd.rematchOpensRoom(host: false), "a guest enters the new code")
    }
}
