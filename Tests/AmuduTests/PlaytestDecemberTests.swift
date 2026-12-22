import XCTest
@testable import MinikAmudu

/// Port of Android `PlaytestDecemberTest.kt` (3ef1ec6): the owner's playtest report of 2026-12-18 (Spud-bugs.pdf).
final class PlaytestDecemberTests: XCTestCase {
    private let feminine: Set<String> = ["הקופצנית", "המרחפת", "המצחיקה", "המחייכת", "המנצנצת", "קופצת", "רוקדת", "מנצנצת", "קטנטנה"]
    private let masculine: Set<String> = ["הקופצן", "המרחף", "המצחיק", "המחייך", "המנצנץ", "קופץ", "רוקד", "מנצנץ", "קטנטן"]

    func testANicknameInUseIsNeverSuggestedAgainInEitherGender() {
        let used = ["המצחיקה", "הצפרדע"]
        for seed in 0..<2000 {
            for female in [true, false, nil] as [Bool?] {
                let word = Words.uniqueSuggestion(seed, hebrew: true, used: used, female: female)
                XCTAssertFalse(Kotlin.isBlank(word))
                XCTAssertFalse(Words.taken(word, used), "\(seed) \(word)")
                XCTAssertNotEqual("המצחיק", word)
                XCTAssertNotEqual("הצפרדע", word)
            }
        }
        XCTAssertTrue(Words.taken("המצחיק", used))
        XCTAssertFalse(Words.taken("הפנדה", used))
        XCTAssertFalse(Words.choicesFor(hebrew: true, female: false, used: used).contains("המצחיק"))
        XCTAssertFalse(Words.choicesFor(hebrew: true, female: true, used: used).contains("המצחיקה"))
    }

    func testHouseSuggestionsMatchThePlayersGenderAtLeastFourTimesInFive() {
        for female in [false, true] {
            let gendered = (0..<4000).map { Words.uniqueSuggestion($0, hebrew: true, used: [], female: female) }
                .filter { feminine.contains($0) || masculine.contains($0) }
            let other = Double(gendered.filter { female ? masculine.contains($0) : feminine.contains($0) }.count) / Double(gendered.count)
            XCTAssertTrue(other >= 0.05 && other <= 0.20, "female=\(female) other=\(other)")
        }
        XCTAssertTrue(Words.choicesFor(hebrew: true, female: false, used: []).allSatisfy { !feminine.contains($0) })
        XCTAssertTrue(Words.choicesFor(hebrew: true, female: true, used: []).allSatisfy { !masculine.contains($0) })
    }

    func testTheEngineRejectsAWordAnotherPlayerAlreadyHas() throws {
        let e = try AmuduEngine(members: [Member("a", "minik", "A"), Member("b", "mia", "B"), Member("c", "flare", "C")],
                                config: GameConfig(participants: 3, rules: .nicknames, actionSeconds: 0), seed: 1)
        e.actor("c")!.suffixes.append("המצחיק")
        e.phase = .huddle
        e.huddleTarget = "b"
        XCTAssertFalse(e.propose("a", "המצחיקה"))
        XCTAssertFalse(e.propose("a", "המצחיק"))
        XCTAssertTrue(e.propose("a", "הפנדה"))
    }

    func testStepsLeftDropsTheTrailingZero() {
        XCTAssertEqual("4", StepCount.shown(4.0))
        XCTAssertEqual("4", StepCount.shown(3.96))
        XCTAssertEqual("2.5", StepCount.shown(2.5))
        XCTAssertEqual("1", StepCount.shown(1.02))
        XCTAssertEqual("0", StepCount.shown(-0.3))
        XCTAssertEqual("0.4", StepCount.shown(0.41))
    }

    func testAndromedaSpeedsUpOnlyHighUpAndKeepsThePath() {
        XCTAssertEqual(1.0, CallLob.timeWarp(.andromeda, CallLob.WARP_FROM), accuracy: 1e-9)
        XCTAssertEqual(1.0, CallLob.timeWarp(.park, 30.0), accuracy: 1e-9)
        XCTAssertTrue(CallLob.timeWarp(.andromeda, 20.0) > 1.4)
        func fly(_ warp: Bool) -> (Double, V) {
            var b = Ball(V(5.0, 5.0), 1.2, V(1.5, 0.8), CallLob.maximumVz(.andromeda), nil, bounces: 0, flightId: "f", launchAt: 0.0)
            var t = 0.0
            while b.height > 0.23 {
                let dt = 1.0 / 120
                BallFlight.advance(&b, warp ? dt * CallLob.timeWarp(.andromeda, b.height) : dt, ArenaScene.andromeda.gravity, V(0.0, 0.0))
                t += dt
            }
            return (t, b.position)
        }
        let (slow, at) = fly(false)
        let (fast, there) = fly(true)
        XCTAssertTrue(fast < slow * 0.85, "\(slow) -> \(fast)")
        XCTAssertTrue((at - there).length() < 0.05)
    }

    private func drop(_ catcherAt: V, human: Bool = true) throws -> AmuduEngine {
        let e = try AmuduEngine(members: [Member("a", "minik", "A"), Member("b", "mia", "B", bot: !human)],
                                config: GameConfig(participants: 2, actionSeconds: 0), seed: 3)
        e.phase = .air
        e.called = "b"
        e.thrower = "a"
        e.actor("a")!.position = V(3.0, 3.0)
        let b = e.actor("b")!
        b.position = catcherAt
        b.facing = V(0.0, -1.0)
        b.nextThink = 1e9
        e.ball = Ball(V(12.0, 9.0), 6.0, V(0.0, 0.0), 0.0, nil, bounces: 0, flightId: "call-1", launchAt: 0.0)
        return e
    }

    private func runUntil(_ e: AmuduEngine, _ stop: (AmuduEngine) -> Bool) {
        var guardCount = 0
        while !stop(e) && guardCount < 2400 {
            guardCount += 1
            e.tick(1.0 / 240)
        }
    }

    private func heightAt(_ e: AmuduEngine, _ z: Double) {
        runUntil(e) { $0.ball.height <= z || $0.phase != .air }
    }

    func testAFailedNameCallCatchSaysWhy() throws {
        let early = try drop(V(12.0, 9.0))
        heightAt(early, 5.9)
        _ = early.command("b", "1", .catchBall)
        runUntil(early) { $0.phase != .air }
        XCTAssertEqual("pickup_early", early.infoCode)
        XCTAssertTrue(early.infoUntil - early.time > 4.0)
        let late = try drop(V(12.6, 9.0))
        heightAt(late, 0.6)
        _ = late.command("b", "1", .catchBall)
        runUntil(late) { $0.phase != .air }
        XCTAssertEqual("pickup_late", late.infoCode)
        let far = try drop(V(13.6, 9.0))
        heightAt(far, 2.6)
        _ = far.command("b", "1", .catchBall)
        runUntil(far) { $0.phase != .air }
        XCTAssertEqual("pickup_far", far.infoCode)
        let slipped = try drop(V(12.0, 9.0))
        heightAt(slipped, 2.6)
        _ = slipped.command("b", "1", .catchBall)
        slipped.actor("b")!.catchRoll = 0.9999
        slipped.actor("b")!.catchProbability = 0.5
        runUntil(slipped) { $0.phase != .air }
        XCTAssertEqual("pickup_slipped", slipped.infoCode)
        let none = try drop(V(12.0, 9.0))
        runUntil(none) { $0.phase != .air }
        XCTAssertEqual("air_hit", none.infoCode)
        let bot = try drop(V(13.6, 9.0), human: false)
        heightAt(bot, 2.6)
        _ = bot.command("b", "1", .catchBall)
        runUntil(bot) { $0.phase != .air }
        XCTAssertEqual("pickup", bot.infoCode)
    }

    func testABallBesideThePlayerCanBeCaught() throws {
        // 8.2: a well-timed tap with the ball just outside the old reach now counts.
        let e = try drop(V(12.0 + GameConfig().ball.catchRadius + 0.06, 9.0))
        heightAt(e, 2.6)
        _ = e.command("b", "1", .catchBall)
        e.actor("b")!.catchRoll = 0.0
        runUntil(e) { $0.phase != .air }
        XCTAssertEqual("air_catch", e.infoCode)
    }

    func testABallThatBouncedIsNeverCaught() throws {
        var tagged = 0
        for seed in Int64(1)...Int64(40) {
            let e = try AmuduEngine(members: [Member("a", "minik", "A"), Member("b", "gaya", "B")],
                                    config: GameConfig(participants: 2, actionSeconds: 0, allowGroundHit: true), seed: seed)
            e.phase = .flight
            e.frozen = true
            e.thrower = "a"
            e.actor("a")!.position = V(3.0, 9.0)
            let b = e.actor("b")!
            b.position = V(12.0, 9.0)
            b.facing = V(-1.0, 0.0)
            b.nextThink = 1e9
            // Thrown into the ground just short of b: it rebounds to chest height (about 1.8) as it reaches b.
            e.ball = Ball(V(9.0, 9.0), 0.6, V(6.0, 0.0), -20.0, nil, bounces: 0, flightId: "f\(seed)", launchAt: 0.0)
            var bounced = false
            var guardCount = 0
            while e.phase == .flight && guardCount < 1200 {
                guardCount += 1
                if e.ball.bounces > 0 && !bounced {
                    bounced = true
                    _ = e.command("b", "c", .catchBall)
                    e.actor("b")!.catchRoll = 0.0
                }
                e.tick(1.0 / 240)
            }
            XCTAssertTrue(bounced)
            XCTAssertNotEqual("tag_catch", e.infoCode, "seed \(seed)")
            if e.infoCode == "tagged" { tagged += 1 }
        }
        // Most rebounds reach b: with ground contact allowed that is a tag, never a catch.
        XCTAssertTrue(tagged >= 30, "tagged=\(tagged)")
    }

    /// Plays the host's game on a guest: snapshots every 20 host ticks (12 a second), each arriving `delayMs` later.
    private func watchOnGuest(_ e: AmuduEngine, _ delayMs: Double, _ check: (AmuduEngine, Int) -> Void) throws {
        let pub = MotionPublication()
        let first = pub.encode(e, AmuduCodec.shared(e), true)
        let guest = try AmuduCodec.create(first)
        let p = SnapshotPlayback()
        p.accept(guest, first, 1000, delayMs / 1000)
        var inbox: [(Double, Node)] = []
        var hostBounces = 0
        var nextRender = 1000.0
        for tick in 1...(240 * 3) {
            e.tick(1.0 / 240)
            let wall = 1000 + Double(tick) * 1000.0 / 240
            if tick % 20 == 0 { inbox.append((wall + delayMs, pub.encode(e, AmuduCodec.shared(e), true))) }
            while let next = inbox.first, next.0 <= wall {
                inbox.removeFirst()
                p.accept(guest, next.1, Int64(next.0), delayMs / 1000)
                hostBounces = Kotlin.toInt(AmuduCodec.node(next.1["ball"]).num("bounces"))
            }
            while nextRender <= wall {
                p.render(guest, Int64(nextRender))
                nextRender += 1000.0 / 60
                check(guest, hostBounces)
            }
        }
    }

    func testAGuestNeverShowsABounceBeforeTheHost() throws {
        // 12, online: on a friend's phone the ball must not bounce first and then end up caught.
        for delay in [20.0, 60.0, 150.0] {
            var lastHeight = Double.greatestFiniteMagnitude
            var shownBounce = false
            try watchOnGuest(try drop(V(13.4, 9.0)), delay) { guest, hostBounces in
                let b = guest.ball
                // Only while a catch can still happen: after the ground the ball just rolls towards the pick-up.
                if b.holder == nil && (guest.phase == .air || guest.phase == .flight) {
                    XCTAssertTrue(b.bounces <= hostBounces, "delay \(delay): the guest showed bounce \(b.bounces) before the host's \(hostBounces)")
                    // It never steps back up while it falls.
                    if b.bounces == 0 && !shownBounce {
                        XCTAssertTrue(b.height <= lastHeight + 1e-6, "delay \(delay): \(lastHeight) -> \(b.height)")
                        lastHeight = b.height
                    }
                }
                if b.holder == nil && b.bounces > 0 { shownBounce = true }
            }
            XCTAssertTrue(shownBounce, "delay \(delay): the bounce is shown once the host reports it")
        }
    }

    func testTheRecordedNamesAreFoundBeforeANickname() {
        XCTAssertEqual("מיה", SpokenNames.split("מיה")?.name)
        XCTAssertEqual("", SpokenNames.split("מיה")?.rest)
        XCTAssertEqual("מיה", SpokenNames.split(" מיה המצחיקה ")?.name)
        XCTAssertEqual("המצחיקה", SpokenNames.split(" מיה המצחיקה ")?.rest)
        XCTAssertEqual("מיניק", SpokenNames.split("מיניק הגדול")?.name)
        XCTAssertEqual("הגדול", SpokenNames.split("מיניק הגדול")?.rest)
        XCTAssertNil(SpokenNames.split("מיניקו"))
        XCTAssertNil(SpokenNames.split("Mia"))
        XCTAssertEqual(AmuduCharacters.get("mia").name(hebrew: true), SpokenNames.miaHebrew)
    }

    func testEveryNewTextHasSixLanguages() {
        for (key, values) in SpudPlaytestText.copy {
            XCTAssertEqual(values.count, 6, key)
            XCTAssertEqual(key, values[0], key)
            XCTAssertTrue(values.allSatisfy { !Kotlin.isBlank($0) }, key)
            let lines = key.filter { $0 == "\n" }.count
            XCTAssertEqual(lines, values.map { v in v.filter { $0 == "\n" }.count }.min(), key)
            XCTAssertEqual(key.contains("{0}"), values.allSatisfy { $0.contains("{0}") }, key)
        }
    }
}
