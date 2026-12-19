import XCTest
@testable import MinikAmudu

/// Port of Android `ReadyGateTest.kt` (5925fa6): the Ready step before a game starts.
final class ReadyGateTests: XCTestCase {
    private func person(_ slot: Int, _ joined: Int64?, ready: Bool = false, connected: Bool = true, step: Bool = true,
                        left: Bool = false) -> Node {
        var n: Node = ["slot": String(slot), "bot": false, "connected": connected, "playReady": ready, "left": left]
        if let joined { n["joinedAt"] = joined }
        if step { n["readyStep"] = ReadyGate.STEP }
        return n
    }

    private func house(_ slot: Int) -> Node {
        return ["slot": String(slot), "bot": true, "ready": true, "connected": true]
    }

    private func meta(_ gate: Node = ReadyGate.opened(1_000, "host"), host: String = "host") -> Node {
        return ["phase": "playing", "host": host, "readyGate": gate]
    }

    private func with(_ n: Node, _ key: String, _ value: Any) -> Node {
        var copy = n
        copy[key] = value
        return copy
    }

    /// The creator joined first, then Dana, then Ben; a house player and an iPhone friend without the Ready step.
    private var room: Node {
        return ["ben": person(4, 3_000), "dana": person(3, 2_000), "host": person(0, 1_000), "house0": house(1),
                "iphone": person(2, 1_500, step: false)]
    }

    func testJoinOrderIsWhoCameFirstThenThePlace() {
        XCTAssertEqual(["host", "iphone", "dana", "ben", "house0"], ReadyGate.order(room))
    }

    func testTheGameWaitsOnlyForPlayersWithTheReadyStep() {
        XCTAssertEqual(["host", "dana", "ben"], ReadyGate.waiting(room, meta()))
        let tapped = with(room, "dana", person(3, 2_000, ready: true))
        XCTAssertEqual(["host", "ben"], ReadyGate.waiting(tapped, meta()))
        // A player who left, and one the host started without, are not waited for.
        let gone = with(room, "ben", person(4, 3_000, left: true))
        XCTAssertEqual(["host", "dana"], ReadyGate.waiting(gone, meta()))
        let out = meta(with(ReadyGate.opened(1_000, "host"), "excluded", ["dana": true]))
        XCTAssertEqual(["host", "ben"], ReadyGate.waiting(room, out))
    }

    func testTheHostIsAskedAfterAMinuteOnlyWhileSomeoneElseIsMissing() {
        let m = meta()
        XCTAssertFalse(ReadyGate.asking(m, room, "host", 60_999))
        XCTAssertTrue(ReadyGate.asking(m, room, "host", 61_000))
        XCTAssertFalse(ReadyGate.asking(m, room, "dana", 61_000), "only the host is asked")
        // Everyone else tapped: the host only has to tap Ready, nothing to decide.
        let others = with(with(room, "dana", person(3, 2_000, ready: true)), "ben", person(4, 3_000, ready: true))
        XCTAssertFalse(ReadyGate.asking(m, others, "host", 61_000))
        XCTAssertFalse(ReadyGate.asking(meta(with(ReadyGate.opened(1_000, "host"), "done", true)), room, "host", 61_000))
    }

    func testAHostWhoDoesNotAnswerForAnotherMinuteHandsOver() {
        let m = meta()
        XCTAssertFalse(ReadyGate.handOverDue(m, 120_999))
        XCTAssertTrue(ReadyGate.handOverDue(m, 121_000))
        // "Keep waiting" asks again a minute later.
        let kept = meta(with(ReadyGate.opened(1_000, "host"), "promptAt", Int64(125_000)))
        XCTAssertFalse(ReadyGate.handOverDue(kept, 170_000))
        XCTAssertTrue(ReadyGate.handOverDue(kept, 185_000))
    }

    func testTheNextHostIsTheNextPlayerWhoJoinedPreferringOneWhoTappedReady() {
        // Nobody tapped: the first player who joined after the host (the iPhone friend has no Ready step).
        XCTAssertEqual("dana", ReadyGate.nextHost(room, meta(), "host"))
        // Ben tapped Ready and Dana did not: Ben is there to answer.
        let benReady = with(room, "ben", person(4, 3_000, ready: true))
        XCTAssertEqual("ben", ReadyGate.nextHost(benReady, meta(), "host"))
        // From Dana it goes on to Ben, then round to the first host.
        XCTAssertEqual("ben", ReadyGate.nextHost(room, meta(host: "dana"), "dana"))
        XCTAssertEqual("host", ReadyGate.nextHost(room, meta(host: "ben"), "ben"))
        // Not to someone who is not connected, left, or was left out.
        let away = with(room, "dana", person(3, 2_000, connected: false))
        XCTAssertEqual("ben", ReadyGate.nextHost(away, meta(), "host"))
        let alone: Node = ["host": person(0, 1_000), "house0": house(1), "dana": person(2, 2_000, left: true)]
        XCTAssertNil(ReadyGate.nextHost(alone, meta(), "host"))
    }

    func testAGameNeedsTwoPlayersHousePlayersIncluded() {
        let two: Node = ["host": person(0, 1_000), "dana": person(1, 2_000)]
        XCTAssertFalse(ReadyGate.canStartWithout(two, meta(), ["dana"]))
        XCTAssertTrue(ReadyGate.canStartWithout(with(two, "house0", house(2)), meta(), ["dana"]))
    }

    func testARoomFromAnOlderHostHasNoReadyStep() {
        XCTAssertFalse(ReadyGate.open(["phase": "playing", "host": "host"]))
        XCTAssertFalse(ReadyGate.open(["phase": "lobby", "readyGate": ReadyGate.opened(0, "host")]))
        XCTAssertTrue(ReadyGate.open(meta()))
    }

    func testNamesReadAsASentenceInEveryLanguage() {
        let three = ["Noa", "Dan", "Maya"]
        XCTAssertEqual("Noa, Dan and Maya", ReadyNames.list(three, "en"))
        XCTAssertEqual("Noa, Dan y Maya", ReadyNames.list(three, "es"))
        XCTAssertEqual("Noa, Dan en Maya", ReadyNames.list(three, "nl"))
        XCTAssertEqual("Noa, Dan और Maya", ReadyNames.list(three, "hi"))
        XCTAssertEqual("Noa، Dan و Maya", ReadyNames.list(three, "ar"))
        XCTAssertEqual("نور وسامي", ReadyNames.list(["نور", "سامي"], "ar"))
        XCTAssertEqual("Noa", ReadyNames.list(["Noa"], "en"))
        // Hebrew: "waiting for" puts ל before each name, ו joins the last; other letters get a hyphen.
        XCTAssertEqual("לנועה, לדן ולמאיה", ReadyNames.list(["נועה", "דן", "מאיה"], "he", hebrewPrefix: "ל"))
        XCTAssertEqual("ל-Mia ול-Dan", ReadyNames.list(["Mia", "Dan"], "he", hebrewPrefix: "ל"))
        XCTAssertEqual("נועה ו-Dan", ReadyNames.list(["נועה", "Dan"], "he"))
    }

    func testEveryReadyTextIsInSixLanguagesWithItsNames() {
        for (key, values) in SpudReadyText.copy {
            XCTAssertEqual(values.count, 6, key)
            for value in values { XCTAssertFalse(Kotlin.isBlank(value), key) }
            if key.contains("{0}") {
                for value in values { XCTAssertTrue(value.contains("{0}"), key + ": " + value) }
            }
        }
        let before = AppText.language
        defer { AppText.configure(before) }
        AppText.configure("en")
        XCTAssertEqual("Ready!", GameText.t("Ready button", "מוכנים!", hebrew: false))
        XCTAssertEqual("מוכנים!", GameText.t("Ready button", "מוכנים!", hebrew: true))
    }

    private func players() -> [Member] {
        return (0...3).map { Member("p\($0)", AmuduCharacters.all[$0].id, "P\($0)", bot: $0 > 0) }
    }

    func testAHeldGameDoesNotMoveOrTakeCommandsUntilReady() throws {
        let e = try AmuduEngine(members: players(), config: GameConfig(participants: 4), seed: 7)
        e.readyHold = true
        let before = e.actors.map { $0.position }
        for _ in 0..<120 { e.tick(1 / 60.0) }
        XCTAssertEqual(0.0, e.time, accuracy: 0.0)
        XCTAssertEqual(before, e.actors.map { $0.position })
        XCTAssertFalse(e.command("p0", "move-1", .move(V(1.0, 0.0))))
        e.readyHold = false
        for _ in 0..<60 { e.tick(1 / 60.0) }
        XCTAssertTrue(e.time > 0.9)
        // The refused command was not used up: once the game runs it is treated like in a game that was never held.
        let never = try AmuduEngine(members: players(), config: GameConfig(participants: 4), seed: 7)
        for _ in 0..<60 { never.tick(1 / 60.0) }
        XCTAssertEqual(never.command("p0", "move-1", .move(V(1.0, 0.0))), e.command("p0", "move-1", .move(V(1.0, 0.0))))
    }
}
