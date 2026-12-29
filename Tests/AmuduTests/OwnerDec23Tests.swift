import XCTest
@testable import MinikAmudu

/// Port of Android `OwnerDec23Test.kt` (Spud 0.37): the owner's remarks of 2026-12-23: speed, the nickname time and
/// its room rules, apostrophes, automatic catch.
final class OwnerDec23Tests: XCTestCase {
    override func tearDown() {
        AppText.configure("en")
        super.tearDown()
    }

    func testEveryoneRunsFasterAndHousePlayersDifferMore() throws {
        XCTAssertEqual(5.2, try GameConfig().moveSpeed)
        XCTAssertEqual(0.64, Skills(3, 3, 1, 3).runFactor, accuracy: 1e-9)
        XCTAssertEqual(1.36, Skills(3, 3, 5, 3).runFactor, accuracy: 1e-9)
        // The slowest and fastest house players: twice as far apart as before (0.72-1.28).
        let factors = AmuduCharacters.all.map { $0.qualities.runFactor }
        XCTAssertGreaterThanOrEqual((factors.max() ?? 0) - (factors.min() ?? 0), 0.7)
    }

    func testALongRunInOneDirectionGetsFasterAndAStopOrTurnStartsAgain() {
        let a = GameActor(member: Member("me", "minik", "Me"), position: V(5.0, 5.0))
        a.move = V(1.0, 0.0)
        var t = 0.0
        while t < Sprint.STEADY - 0.01 {
            Sprint.update(a, t)
            XCTAssertEqual(1.0, a.pace, accuracy: 1e-9, "the first two seconds are as before")
            t += 0.05
        }
        while t < Sprint.STEADY + Sprint.RAMP + 0.3 {
            Sprint.update(a, t)
            t += 0.05
        }
        XCTAssertEqual(Sprint.TOP, a.pace, accuracy: 1e-9)
        // A gentle curve keeps the speed; a sharp turn starts a new run.
        a.move = V(0.95, 0.31).unit()
        Sprint.update(a, t)
        XCTAssertEqual(Sprint.TOP, a.pace, accuracy: 1e-9)
        a.move = V(-1.0, 0.0)
        Sprint.update(a, t + 0.05)
        XCTAssertEqual(1.0, a.pace, accuracy: 1e-9)
        a.move = V(0.0, 0.0)
        Sprint.update(a, t + 0.1)
        XCTAssertEqual(1.0, a.pace, accuracy: 1e-9)
        XCTAssertLessThan(a.runSince, 0)
        // A walk (a small push of the joystick) never sprints.
        a.move = V(0.4, 0.0)
        for i in 0...120 { Sprint.update(a, t + Double(i) * 0.05) }
        XCTAssertEqual(1.0, a.pace, accuracy: 1e-9)
    }

    func testTheSprintTravelsToOtherPhonesAndTheirPredictionUsesIt() throws {
        let e = try AmuduEngine(members: [Member("a", "minik", "A"), Member("me", "mia", "Me")], config: GameConfig(participants: 2), seed: 5)
        let me = try XCTUnwrap(e.actor("me"))
        me.pace = 1.45
        me.runSince = 1.0
        me.runDir = V(1.0, 0.0)
        let back = try XCTUnwrap(try AmuduCodec.create(AmuduCodec.checkpoint(e)).actor("me"))
        XCTAssertEqual(1.45, back.pace, accuracy: 1e-9)
        XCTAssertEqual(1.0, back.runSince, accuracy: 1e-9)
        XCTAssertEqual(1.0, back.runDir.x, accuracy: 1e-9)
        me.move = V(1.0, 0.0)
        me.actuallyMoving = true
        me.position = V(3.0, 5.0)
        func travelled(_ pace: Double) -> Double {
            me.pace = pace
            var n = AmuduCodec.node(AmuduCodec.node(AmuduCodec.shared(e)["actors"])["me"])
            n["motionAt"] = e.time
            return AmuduCodec.vector(MotionState.actor(n, e.config, e.time + 0.5, true, falling: true)["position"]).x - me.position.x
        }
        XCTAssertEqual(1.45, travelled(1.45) / travelled(1.0), accuracy: 0.02)
    }

    func testTwoMinutesToChooseButTheRoomRulesStillGetThirtySeconds() throws {
        let wire = AmuduCodec.config(try GameConfig())
        // The room rules allow at most 30 (0.35-0.36 sent 39 and could not open a room); the real time travels apart.
        XCTAssertEqual(30.0, wire["huddleSeconds"] as? Double)
        XCTAssertEqual(120.0, wire["nicknameSeconds"] as? Double)
        XCTAssertEqual(120.0, try AmuduCodec.readConfig(wire).huddleSeconds)
        XCTAssertEqual(20.0, AmuduCodec.config(try GameConfig(huddleSeconds: 20.0))["huddleSeconds"] as? Double)
    }

    func testANicknameMayHaveAGereshOrApostropheInside() {
        for word in ["ג'ירפה", "ג׳ירפה", "ג’ירפה", "O'Neil", "צ'יפס"] { XCTAssertTrue(Words.validSuggestion(word), word) }
        for word in ["'abc", "a''b", "ab cd", "a-b", "'", "http://x"] { XCTAssertFalse(Words.validSuggestion(word), word) }
        // Every kind of apostrophe is the same word.
        XCTAssertEqual(Words.normalize("ג'ירפה"), Words.normalize("ג׳ירפה"))
        XCTAssertEqual("ג'ירפה", Words.tidy("ג׳ירפה"))
        XCTAssertEqual(Words.proposalKey(Words.tidy("צ’יפס")), Words.proposalKey(Words.tidy("צ'יפס")))
    }

    func testAnApostropheTravelsAsALetterTheRoomRulesAccept() throws {
        let wire = Words.toWire("ג׳ירפה")
        XCTAssertFalse(wire.contains("'"))
        XCTAssertTrue(wire.unicodeScalars.allSatisfy { Words.isLetter($0) }, "the rules allow letters only")
        XCTAssertEqual("ג'ירפה", Words.fromWire(wire))
        // A nickname given online reads back with its apostrophe.
        let e = try AmuduEngine(members: [Member("a", "minik", "A"), Member("b", "mia", "B")], config: GameConfig(participants: 2), seed: 3)
        try XCTUnwrap(e.actor("b")).suffixes.append(wire)
        XCTAssertEqual(["ג'ירפה"], try XCTUnwrap(try AmuduCodec.create(AmuduCodec.checkpoint(e)).actor("b")).suffixes)
    }

    func testAutomaticCatchIsEachPlayersOwnChoiceAndTravelsWithThem() {
        let m = Member("me", "minik", "Me", autoCatch: true)
        XCTAssertTrue(AmuduCodec.readMember(AmuduCodec.member(m)).autoCatch)
        XCTAssertFalse(AmuduCodec.readMember(AmuduCodec.member(m.copy(autoCatch: false))).autoCatch)
        var older = AmuduCodec.member(m)
        older.removeValue(forKey: "autoCatch")
        XCTAssertFalse(AmuduCodec.readMember(older).autoCatch, "older apps send nothing")
    }

    private func callAndWait(_ auto: Bool) throws -> (AmuduEngine, [GameEvent]) {
        let members = [Member("a", "minik", "A"), Member("me", "mia", "Me", autoCatch: auto), Member("c", "flare", "C", bot: true)]
        let e = try AmuduEngine(members: members, config: GameConfig(participants: 3, actionSeconds: 0), seed: 11)
        e.command("a", "select", .select(target: "me"))
        e.command("a", "toss", .toss(power: 0.7, drift: 0.0))
        var seen: [GameEvent] = []
        var cursor = 0
        for i in 0..<900 {
            if e.phase == .air { e.actor("me")?.position = e.landing }
            // A thumb still on the joystick does not undo the automatic catch.
            if e.phase == .air && e.ball.vz < 0 { e.command("me", "m\(i)", .move(V(1.0, 0.0))) }
            e.tick(0.02)
            for event in e.events where event.id > cursor {
                cursor = event.id
                seen.append(event)
            }
            if i > 20 && e.phase != .air { break }
        }
        return (e, seen)
    }

    func testTheCalledPlayerWhoChoseItCatchesTheNameCallBallWithoutATap() throws {
        let (e, seen) = try callAndWait(true)
        XCTAssertTrue(seen.contains { $0.kind == "catch_attempt" && $0.actor == "me" }, "an automatic try")
        // Caught, or slipped by the player's catch skill; never too early or too late (the miss reason is in the
        // pickup message's code, Android reads the private missReason).
        XCTAssertTrue(seen.contains { $0.kind == "catch" && $0.actor == "me" } || e.infoCode == "pickup_slipped", e.infoCode)
        let (_, manual) = try callAndWait(false)
        XCTAssertFalse(manual.contains { $0.kind == "catch_attempt" && $0.actor == "me" }, "without the choice nothing is caught for you")
    }

    func testAChildsNicknameIsNotOutvotedByHousePlayers() {
        // Two children (one is being named) and two house players who each vote for their own word: the child's word wins.
        XCTAssertEqual("word_abc", AmuduEngine.huddleWinner(proposals: ["house0", "house1", "word_abc"],
                                                            votes: ["guest": "word_abc", "house0": "house0", "house1": "house1"], humans: ["host", "guest"]))
        // Two children disagree: the house players' votes break the tie.
        XCTAssertEqual("word_b", AmuduEngine.huddleWinner(proposals: ["word_a", "word_b", "house0"],
                                                          votes: ["c1": "word_a", "c2": "word_b", "house0": "word_b"], humans: ["c1", "c2"]))
        // Only house players voted: the most votes, then the key.
        XCTAssertEqual("house1", AmuduEngine.huddleWinner(proposals: ["house0", "house1"], votes: ["house0": "house1", "house1": "house1"], humans: ["host"]))
        // A vote for a word that is no longer eligible counts for nothing.
        XCTAssertEqual("house0", AmuduEngine.huddleWinner(proposals: ["house0"], votes: ["guest": "word_gone"], humans: ["guest"]))
        XCTAssertEqual("a", AmuduEngine.huddleWinner(proposals: ["b", "a"], votes: [:], humans: []))
    }

    func testThePickUpNoteEndsWhenTheBallIsPickedUp() throws {
        for (code, stays) in [("pickup", false), ("air_hit", false), ("pickup_far", true)] {
            let e = try AmuduEngine(members: [Member("a", "minik", "A"), Member("b", "mia", "B")], config: GameConfig(participants: 2), seed: 17)
            let b = try XCTUnwrap(e.actor("b"))
            e.phase = .retrieve
            e.called = "b"
            e.ball = Ball(b.position + V(0.3, 0.0), 0.23, V.zero, 0.0)
            e.infoCode = code
            e.infoActor = "b"
            e.infoEn = "Pick it up."
            e.infoUntil = e.time + 3.0
            XCTAssertTrue(e.command("b", "pick-\(code)", .catchBall))
            XCTAssertEqual(.shout, e.phase)
            XCTAssertEqual(stays, e.time < e.infoUntil, "\(code) after the pick-up")
        }
    }

    // Arena checks that need no synthetic touches (Android OwnerDec23DeviceTest drives them with real fingers).

    @MainActor func testTheCalledPlayerWhoChoseAutomaticCatchIsToldSo() throws {
        AppText.configure("en")
        let members = [Member("me", "mia", "Me", autoCatch: true), Member("b", "minik", "B"), Member("c", "flare", "C", bot: true)]
        let e = try AmuduEngine(members: members, config: GameConfig(participants: 3), seed: 5)
        let view = ArenaView(engine: e, ownId: "me", art: ArtStore(), hebrew: false)
        e.phase = .air
        e.called = "me"
        XCTAssertTrue(view.instruction().contains("It is caught for you when you are under it."), view.instruction())
        let other = ArenaView(engine: e, ownId: "b", art: ArtStore(), hebrew: false)
        e.called = "b"
        XCTAssertTrue(other.instruction().contains("To catch it, tap your player or Catch"), other.instruction())
    }

    @MainActor func testTheJoystickIsAControlAndNobodyIsLookingAroundAtTheStart() throws {
        let members = [Member("me", "mia", "Me"), Member("b", "minik", "B")]
        let e = try AmuduEngine(members: members, config: GameConfig(participants: 2), seed: 5)
        let view = ArenaView(engine: e, ownId: "me", art: ArtStore(), hebrew: false)
        // Spud 0.40: the ball's pad on the right ("pad": the ↑ pad or the Aim stick) and Throw.
        XCTAssertEqual(Set(["jump", "duck", "catch", "back", "rotate", "shout", "roster", "camera", "chat", "joystick", "pad", "throw"]),
                       Set(view.controlBounds().keys))
        XCTAssertFalse(view.lookingAround())
        XCTAssertNil(view.bubbleText("me"))
    }
}
