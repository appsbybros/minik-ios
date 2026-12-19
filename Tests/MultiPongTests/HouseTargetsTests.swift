import XCTest
@testable import MinikMultiPingPong

// Android cross/HouseTargetsTest.kt (MinikCrossPong 0a88c47).
// Name map: Kotlin `HouseTargets` -> `CrossHouseTargets`, `HouseTargets.LIMIT` -> `CrossHouseTargets.limit`.

/// Owner report v36 item 21.5: after five hits in a row that do not go to a person's court, the next house hit does.
final class HouseTargetsTests: XCTestCase {
    // Kotlin: theFifthHitPastAPersonMakesThemDue
    func testTheFifthHitPastAPersonMakesThemDue() {
        let t = CrossHouseTargets(players: 4, humans: [0])
        let everyone = [0, 1, 2, 3]
        for i in 0..<4 {
            t.hit(1 + i % 3)
            XCTAssertNil(t.due(everyone))
        }
        t.hit(nil) // a ball that reaches no court (a fault) went past them too
        XCTAssertEqual(5, t.counts[0])
        XCTAssertEqual(0, t.due(everyone))
        XCTAssertNil(t.due([1, 2]), "only a hitter who may aim at them is bound")
        t.hit(3)
        XCTAssertEqual(0, t.due(everyone))
        t.hit(0)
        XCTAssertEqual(0, t.counts[0])
        XCTAssertNil(t.due(everyone))
        // The person's own hit does not go to their own court either.
        for _ in 0..<5 { t.hit(2) }
        XCTAssertEqual(0, t.due(everyone))
        XCTAssertEqual([5, 0, 0, 0], t.counts)
    }

    // Kotlin: withSeveralPeopleTheMostOverdueComesFirst
    func testWithSeveralPeopleTheMostOverdueComesFirst() {
        let t = CrossHouseTargets(players: 4, humans: [0, 2])
        let all = [0, 1, 2, 3]
        t.hit(2)
        for _ in 0..<5 { t.hit(1) }           // seat 0: 6, seat 2: 5
        XCTAssertEqual(0, t.due(all))
        XCTAssertEqual(2, t.due([1, 2, 3]))
        t.hit(0)
        for _ in 0..<4 { t.hit(3) }           // seat 0: 4, seat 2: 10
        XCTAssertEqual(2, t.due(all))
        let tie = CrossHouseTargets(players: 3, humans: [1, 2])
        for _ in 0..<5 { tie.hit(0) }
        XCTAssertEqual(1, tie.due([0, 1, 2]), "a tie goes to the lower seat")
        let houseOnly = CrossHouseTargets(players: 3, humans: [])
        for _ in 0..<20 { houseOnly.hit(nil) }
        XCTAssertNil(houseOnly.due([0, 1, 2]), "house seats are never due")
    }

    // Kotlin: countsTravelWithTheCheckpoint
    func testCountsTravelWithTheCheckpoint() throws {
        let t = CrossHouseTargets(players: 4, humans: [0, 2])
        t.restore([7, 9, 3, 1])
        XCTAssertEqual([7, 0, 3, 0], t.counts)
        t.restore([1, 2, 3])
        XCTAssertEqual([0, 0, 0, 0], t.counts, "a checkpoint for another table starts from 0")
        t.restore([-4, 0, 5000, 0])
        XCTAssertEqual([0, 0, 1000, 0], t.counts)
        let e = CrossEngine(seats: localTable("minik", "flare", "kyra"), control: .beginner, target: 99, seed: 3)
        let script = BeginnerScript(e, seed: 3)
        for _ in 0..<(120 * 40) {
            script.step()
            e.advance(CrossEngine.step)
        }
        let state = e.exportState()
        let counts = try XCTUnwrap(state.houseTargets)
        XCTAssertEqual(4, counts.count)
        let read = try CrossState.read(state.wire())
        XCTAssertEqual(state, read)
        var older = state.wire()
        older.removeValue(forKey: "houseTargets")
        XCTAssertNil(try CrossState.read(older).houseTargets)
        let copy = CrossEngine(seats: localTable("minik", "flare", "kyra"), control: .beginner, target: 99, seed: 4)
        try copy.restoreState(state)
        XCTAssertEqual(state.houseTargets, copy.exportState().houseTargets)
    }

    private final class Runs {
        var hits = 0
        var dueHits = 0
        var longest = 0
        var histogram = Array(repeating: 0, count: 16)
    }

    /// Plays a scripted local player at seat 0 with house players; every house hit made while seat 0 is due must be forecast
    /// for seat 0's court, unless it is the house player's own fault (a ball that reaches no court).
    private func play(_ e: CrossEngine, _ seconds: Double, _ runs: Runs, _ seed: Int) {
        let script = BeginnerScript(e, seed: Int32(seed), missRate: 0.15)
        var since = 0
        var log: [String] = []
        for _ in 0..<Int(seconds * 120) {
            script.step()
            e.advance(CrossEngine.step)
            var contactSeat: Int? = nil
            for event in e.drainEvents() {
                if case let .contact(seat, _, _, _) = event { contactSeat = seat }
            }
            guard let seat = contactSeat else { continue }
            if e.referee.phase != .serveOwn && e.referee.phase != .toReceiver { continue }
            let to = e.predictedReceiver
            let raised = e.teamFlight?.setReceiver != nil ? "(set)" : ""
            let shown = to.map { String($0) } ?? "null"
            log.append("r\(e.referee.rallyId)h\(e.referee.hits):\(seat)->\(shown)\(raised)")
            if log.count > 14 { log.removeFirst() }
            runs.hits += 1
            // A team serve always goes to the other team, so the person's own teammate never serves to them.
            let teamServe = e.referee.hits == 0 && e.teams?.same(seat, 0) == true
            if since >= CrossHouseTargets.limit && e.kind(seat) == .house && !teamServe {
                runs.dueHits += 1
                XCTAssertTrue(to == 0 || to == nil,
                              "seat \(seat) hit while seat 0 was due (\(since)): forecast \(String(describing: to)); teams \(String(describing: e.teams)); \(log)")
            }
            since = to == 0 ? 0 : since + 1
            runs.longest = max(runs.longest, since)
            if to != 0 { runs.histogram[min(since, 15)] += 1 }
        }
    }

    // Kotlin: houseHitsNeverLeaveThePersonOutBeyondTheLimit
    func testHouseHitsNeverLeaveThePersonOutBeyondTheLimit() {
        let single = Runs()
        for seed in 1...4 {
            play(CrossEngine(seats: localTable("minik", "flare", "kyra"), control: .beginner, target: 999, seed: Int64(seed)), 300, single, seed)
            play(CrossEngine(seats: localTable("mia", "june"), control: .standard, target: 999, seed: Int64(seed)), 300, single, seed)
        }
        let team = Runs()
        for seed in 1...4 {
            for tap in [true, false] {
                let e = CrossEngine(seats: localTable("minik", "flare", "kyra"), control: .beginner, target: 999, seed: Int64(seed),
                                    teams: CrossTeams([0, 1, 0, 1]), tapTargets: tap)
                play(e, 300, team, seed)
            }
        }
        print("house targets, 3/4 players: \(single.hits) hits, \(single.dueHits) while due, longest run \(single.longest)")
        print("house targets, team 2v2: \(team.hits) hits, \(team.dueHits) while due, longest run \(team.longest)")
        XCTAssertTrue(single.hits > 800 && team.hits > 800, "\(single.hits), \(team.hits)")
        XCTAssertTrue(single.dueHits > 20 && team.dueHits > 20, "the limit was exercised: \(single.dueHits), \(team.dueHits)")
        // A run can only pass the limit through the house player's own faults and the person's own serve.
        XCTAssertTrue(single.longest <= CrossHouseTargets.limit + 3, "\(single.longest)")
        XCTAssertTrue(team.longest <= CrossHouseTargets.limit + 3, "\(team.longest)")
    }

    // Kotlin: teamHouseTargetsNoLongerFollowAFixedRotation
    func testTeamHouseTargetsNoLongerFollowAFixedRotation() {
        // All-house 2 against 2: the receivers of good shots must not repeat one short cycle (the old (rally + hits) mod 2).
        let e = CrossEngine(seats: houseTable("minik", "flare", "kyra", "mia"), control: .beginner, target: 999, seed: 9,
                            teams: CrossTeams([0, 1, 0, 1]))
        var receivers: [Int] = []
        for _ in 0..<(120 * 900) {
            e.advance(CrossEngine.step)
            let contact = e.drainEvents().contains { event in
                if case .contact = event { return true }
                return false
            }
            if contact, let to = e.predictedReceiver { receivers.append(to) }
        }
        let firstReceivers = receivers.prefix(80).map { String($0) }.joined()
        print("team receivers (\(receivers.count)): \(firstReceivers)")
        XCTAssertTrue(receivers.count > 300, "\(receivers.count)")
        // Kotlin compares the characters of receivers.joinToString(""): one digit per seat, so the list itself.
        for period in 2...6 {
            let repeating = receivers.indices.filter { $0 >= period && receivers[$0] == receivers[$0 - period] }.count
            XCTAssertTrue(Double(repeating) < Double(receivers.count) * 0.8, "period \(period): \(repeating) of \(receivers.count)")
        }
    }
}
