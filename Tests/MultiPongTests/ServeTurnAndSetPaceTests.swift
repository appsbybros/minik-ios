import XCTest
@testable import MinikMultiPingPong

// Android cross/ServeTurnAndSetPaceTest.kt (MinikCrossPong 0a88c47).
// Name map: Kotlin `AimMap.EDGE_U` -> `CrossAimMap.edgeU`, `CrossEngine.SERVE_DEPTH` -> `CrossEngine.serveDepth`,
// `e.control.difficulty` -> `e.control.level`.

/// Owner report v36 items 21.6 (no implausible swerve at a serve's own bounce) and 21.7 (no extremely slow sets).
final class ServeTurnAndSetPaceTests: XCTestCase {
    private let maxTurn = CrossShots.maxServeTurn + 1e-9

    // Kotlin: aServesOwnBounceKeepsItsDirectionUpToABelievableSpin
    func testAServesOwnBounceKeepsItsDirectionUpToABelievableSpin() {
        var random = MPKotlinRandom(intSeed: 4)
        var asked = 0, given = 0, straights = 0, exact = 0
        for players in 2...4 {
            let g = CrossGeometry(players)
            for server in g.seats {
                for to in g.seats where to != server {
                    for _ in 0..<40 {
                        let startU = random.nextDouble(-0.2, 0.2)
                        let start = g.fromLocal(server, startU, CrossEngine.serveDepth)
                        let secondU = random.nextDouble(-CrossAimMap.edgeU, CrossAimMap.edgeU)
                        let secondV = random.nextDouble(0.72, 0.95)
                        let second = g.fromLocal(to, secondU, secondV)
                        let straight = CrossShots.serveBounce(g, server: server, start: start, second: second, depth: 0.78)
                        XCTAssertTrue(g.inServeZone(server, straight))
                        // Straight on whenever the serve zone holds that line, otherwise as nearly as it allows.
                        let bend: Double = abs(CrossShots.turn(start, straight, second))
                        XCTAssertTrue(bend <= maxTurn, "\(players) players, \(server) to \(to): \(bend)")
                        straights += 1
                        if bend < 1e-9 { exact += 1 }
                        for spin in [-1.0, -0.4, 0.7, 1.0] {
                            let first = CrossShots.serveBounce(g, server: server, start: start, second: second, depth: 0.78, spin: spin)
                            XCTAssertTrue(g.inServeZone(server, first))
                            let turn = CrossShots.turn(start, first, second)
                            XCTAssertTrue(abs(turn) <= maxTurn, "\(turn)")
                            if bend < 1e-9 { XCTAssertTrue(turn * spin >= 0 || abs(turn) < Double.pi / 180, "the spin's side") }
                            asked += 1
                            if abs(turn - spin * CrossShots.serveSpin) < 1.5 * Double.pi / 180 { given += 1 }
                        }
                    }
                }
            }
        }
        // The serve zone leaves room for the full spin in most cases; elsewhere the bounce goes as far as the zone allows.
        XCTAssertTrue(given > asked * 7 / 10, "\(given) of \(asked)")
        XCTAssertTrue(exact > straights * 8 / 10, "\(exact) of \(straights)")
    }

    // Kotlin: houseServesNeverSwerveMoreThanTheLimitAndStillVary
    func testHouseServesNeverSwerveMoreThanTheLimitAndStillVary() throws {
        let e = CrossEngine(seats: houseTable("kyra", "mia", "june", "minik"), control: .beginner, target: 7, seed: 1)
        var turns: [Double] = []
        for players in 3...4 {
            let g = CrossGeometry(players)
            for character in ["kyra", "flare", "minik", "coach67"] {
                for server in g.seats {
                    let house = CrossHouse(g, physics: e.physics, seat: server, profile: houseSeat(server, character).profile,
                                           control: e.control.level, seed: Int64(31 * server + players))
                    let start = g.fromLocal(server, 0, CrossEngine.serveDepth)
                    for _ in 0..<60 {
                        let plan = house.serve(start, allowFault: false)
                        XCTAssertTrue(g.inServeZone(server, plan.first))
                        let second = try XCTUnwrap(plan.second)
                        let turn = CrossShots.turn(start, plan.first, second)
                        XCTAssertTrue(abs(turn) <= maxTurn, "\(character) \(server): \(turn * 180 / Double.pi)")
                        turns.append(abs(turn) * 180 / Double.pi)
                    }
                }
            }
        }
        // Spin is kept: a good share of serves bend visibly, in both directions on the table.
        let bent = turns.filter { $0 > 8 }.count
        XCTAssertTrue(bent > turns.count / 5, "\(bent) of \(turns.count)")
        XCTAssertTrue(turns.filter { $0 < 3 }.count > turns.count / 10)
    }

    // Kotlin: inPlayEveryServeOfEveryTableTurnsWithinTheLimit
    func testInPlayEveryServeOfEveryTableTurnsWithinTheLimit() {
        let tables: [(lineup: [String], seats: [CrossSeat], teams: CrossTeams?)] = [
            (["kyra", "mia", "june", "minik"], houseTable("kyra", "mia", "june", "minik"), nil),
            (["flare", "gaya", "amber"], houseTable("flare", "gaya", "amber"), nil),
            (["minik", "flare", "kyra", "mia"], houseTable("minik", "flare", "kyra", "mia"), CrossTeams([0, 1, 0, 1])),
        ]
        for table in tables {
            let e = CrossEngine(seats: table.seats, control: .beginner, target: 999, seed: 6, teams: table.teams)
            var start: MPPoint? = nil
            var first: MPPoint? = nil
            var served = 0
            var contact: MPPoint? = nil
            for _ in 0..<(120 * 600) {
                e.advance(CrossEngine.step)
                for event in e.drainEvents() {
                    switch event {
                    case let .contact(_, _, point, _):
                        contact = point
                        start = nil
                        first = nil
                    case .served:
                        start = contact
                    case let .bounce(_, point):
                        guard let s = start else { continue }
                        if let f = first {
                            served += 1
                            XCTAssertTrue(abs(CrossShots.turn(s, f, point)) <= maxTurn, "\(table.lineup)")
                            start = nil
                        } else {
                            first = point
                        }
                    default:
                        break
                    }
                }
            }
            XCTAssertTrue(served > 20, "\(table.lineup): \(served)")
        }
    }

    // Kotlin: setsBetweenHousePlayersFlyLikeReturnsAndSetsForPeopleStayBelowTheCap
    func testSetsBetweenHousePlayersFlyLikeReturnsAndSetsForPeopleStayBelowTheCap() {
        XCTAssertEqual(CrossShots.quickSetMin, CrossShots.setTime(0.4, quick: true), accuracy: 0)
        XCTAssertEqual(1.45, CrossShots.setTime(1.3, quick: true), accuracy: 1e-12)
        XCTAssertEqual(CrossShots.quickSetMax, CrossShots.setTime(2.4, quick: true), accuracy: 0)
        XCTAssertEqual(CrossShots.setMin, CrossShots.setTime(0.4, quick: false), accuracy: 0)
        XCTAssertEqual(CrossShots.setMax, CrossShots.setTime(2.4, quick: false), accuracy: 0)
        // In play: the receiving bounce of every set between house players comes within the quick window.
        let e = CrossEngine(seats: houseTable("minik", "flare", "kyra", "mia"), control: .beginner, target: 999, seed: 12,
                            teams: CrossTeams([0, 1, 0, 1]))
        var t = 0.0
        var setAt: Double? = nil
        var setTo: Int? = nil
        var times: [Double] = []
        for _ in 0..<(120 * 600) {
            e.advance(CrossEngine.step)
            t += CrossEngine.step
            for event in e.drainEvents() {
                switch event {
                case .contact:
                    setAt = nil
                    setTo = nil
                case let .bounce(owner, _):
                    if let at = setAt, owner == setTo {
                        times.append(t - at)
                        setAt = nil
                    }
                default:
                    break
                }
            }
            let flight = e.teamFlight
            if setAt == nil && setTo == nil, let receiver = flight?.setReceiver, e.referee.phase == .toReceiver {
                setAt = t - CrossEngine.step
                setTo = receiver
            }
        }
        print("house sets: n=\(times.count) min=\(String(describing: times.min())) max=\(String(describing: times.max()))")
        XCTAssertTrue(times.count > 30)
        XCTAssertTrue(times.allSatisfy { $0 <= CrossShots.quickSetMax + 3 * CrossEngine.step }, "\(String(describing: times.max()))")
    }

    // Kotlin: aRaisedPassStillRisesHighForTheSmash
    func testARaisedPassStillRisesHighForTheSmash() {
        let g = CrossGeometry(4)
        let e = CrossEngine(seats: houseTable("minik", "flare", "kyra", "mia"), control: .beginner, target: 7, seed: 1)
        let from = g.fromLocal(0, 0, 1.0)
        let to = g.fromLocal(2, 0, CrossShots.setDepth)
        for quick in [true, false] {
            let launch = CrossShots.raisedPass(g, e.physics, from: from, height: CrossShots.contactHeight, target: to,
                                               pace: CrossShots.basePace(e.physics), quick: quick)
            let apex: Double = CrossShots.contactHeight + launch.lift * launch.lift / (2 * e.physics.gravity)
            XCTAssertTrue(apex > 0.7, "quick \(quick): apex \(apex)")
        }
    }
}
