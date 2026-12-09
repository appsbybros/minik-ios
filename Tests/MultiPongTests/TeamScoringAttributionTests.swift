import XCTest
@testable import MinikMultiPingPong

// Android cross/TeamScoringAttributionTest.kt (MinikCrossPong 0a88c47; no-break point line 7a00c49).
/// Owner report v36 item 21.3: "our team's points seemed to go to the other team". Thousands of simulated team rallies (2 against
/// 2 and 2 against 1, house players only and with a scripted local player); for every rally the player who failed is worked out
/// again from the raw ball events (contacts, bounces, nets), independently of the referee, and the point must go to the other
/// team: every member +1, nobody else anything, and the local team message must agree.
final class TeamScoringAttributionTests: XCTestCase {
    private final class Tally {
        var rallies = 0
        var local = 0
        var swingsThatMissed = 0
        var houseMisses = 0
        var kinds: [CrossRallyKind: Int] = [:]
    }

    /// The player who failed this rally, from the events alone.
    private final class Witness {
        private let g: CrossGeometry
        var striker = -1
        var serve = false
        var bounces: [(Int, MPPoint)] = []
        var swungWithoutContact = Set<Int>()
        init(_ g: CrossGeometry) { self.g = g }
        func contact(_ seat: Int, _ served: Bool) {
            striker = seat
            serve = served
            bounces.removeAll()
            swungWithoutContact.remove(seat)
        }
        func failed() -> Int {
            if serve {
                guard let own = bounces.first else { return striker }
                if own.0 != striker || !g.inServeZone(striker, own.1) { return striker }
                guard bounces.count > 1 else { return striker }
                let second = bounces[1]
                return second.0 == striker ? striker : second.0
            }
            guard let first = bounces.first else { return striker }
            return first.0 // the striker's own side is the striker's fault; anybody else's court makes them responsible
        }
        func reset() {
            striker = -1
            serve = false
            bounces.removeAll()
            swungWithoutContact.removeAll()
        }
    }

    private let names = ["Ana", "Ben", "Cleo", "Dov"]

    private func play(_ e: CrossEngine, _ script: BeginnerScript?, _ rallies: Int, _ t: Tally) throws {
        let teams = try XCTUnwrap(e.teams)
        let w = Witness(e.geometry)
        var steps = 0
        while e.referee.ralliesPlayed < rallies && e.referee.winner == nil && steps < rallies * 120 * 40 {
            steps += 1
            script?.step()
            e.advance(CrossEngine.step)
            let events = e.drainEvents()
            for (i, ev) in events.enumerated() {
                switch ev {
                case let .swing(seat, _):
                    if e.referee.receiver == seat && e.seats[seat].kind == .house { w.swungWithoutContact.insert(seat) }
                case let .contact(seat, _, _, _):
                    w.contact(seat, i + 1 < events.count && events[i + 1] == .served(seat: seat))
                case let .bounce(owner, point):
                    w.bounces.append((owner, point))
                case let .rally(o):
                    let failed = w.failed()
                    XCTAssertEqual(failed, o.loser, "rally \(o.rallyId): \(o)")
                    XCTAssertEqual(w.striker, o.striker, "\(o)")
                    let expected = (0..<e.players).map { teams.same($0, failed) ? 0 : 1 }
                    XCTAssertEqual(expected, o.deltas, "rally \(o.rallyId): the other team scores: \(o)")
                    let localSeat = e.localSeat ?? 0
                    let text = try XCTUnwrap(CrossText.teamOutcome(e, local: localSeat, names: names, false))
                    XCTAssertEqual(!teams.same(localSeat, failed), text.hasSuffix(": your team\u{00A0}+1"), text)
                    XCTAssertEqual(teams.same(localSeat, failed), text.hasSuffix(": the other team\u{00A0}+1"), text)
                    // The message names who missed or erred (owner report v36 item 21.3).
                    XCTAssertTrue(failed == localSeat ? text.hasPrefix("You") : text.contains(names[failed]), text)
                    if o.kind == .missed, let receiver = o.receiver, e.seats[receiver].kind == .house {
                        t.houseMisses += 1
                        if w.swungWithoutContact.contains(receiver) { t.swingsThatMissed += 1 }
                    }
                    if let local = e.localSeat, failed == local { t.local += 1 }
                    t.rallies += 1
                    t.kinds[o.kind, default: 0] += 1
                    w.reset()
                default:
                    break
                }
            }
            // Team members always share one score.
            for a in e.geometry.seats {
                for b in e.geometry.seats where teams.same(a, b) { XCTAssertEqual(e.referee.score(a), e.referee.score(b)) }
            }
        }
    }

    // Kotlin: everyTeamRallyScoresForTheTeamThatDidNotFail
    func testEveryTeamRallyScoresForTheTeamThatDidNotFail() throws {
        let t = Tally()
        for seed in Int64(1)...Int64(6) {
            try play(CrossEngine(seats: houseTable("minik", "flare", "kyra", "mia"), control: .beginner, target: 400, seed: seed,
                                 teams: CrossTeams([0, 1, 0, 1])!, tapTargets: true), nil, 250, t)
            try play(CrossEngine(seats: houseTable("minik", "flare", "kyra"), control: .standard, target: 400, seed: seed,
                                 teams: CrossTeams([0, 1, 0])!), nil, 250, t)
        }
        for seed in 1...4 {
            for tap in [false, true] {
                let e = CrossEngine(seats: localTable("minik", "flare", "kyra"), control: .beginner, target: 400, seed: Int64(seed),
                                    teams: CrossTeams([0, 1, 0, 1])!, tapTargets: tap)
                try play(e, BeginnerScript(e, seed: Int32(seed), missRate: 0.2), 150, t)
            }
        }
        print("team attribution: \(t.rallies) rallies, \(t.kinds), local player failed \(t.local), house misses \(t.houseMisses) of which the house player swung at the ball \(t.swingsThatMissed)")
        XCTAssertTrue(t.rallies > 3500, "\(t.rallies)")
        XCTAssertTrue(Set(t.kinds.keys) == Set(CrossRallyKind.allCases), "every way a rally ends occurred: \(t.kinds)")
        XCTAssertTrue(t.local > 50, "the scripted player took part: \(t.local)")
    }
}
