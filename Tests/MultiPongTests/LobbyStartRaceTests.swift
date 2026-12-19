import XCTest
@testable import MinikMultiPingPong

// Android multiplayer/LobbyStartRaceTest.kt (MinikCrossPong 86b9e6b, merged in f1ec8ee).
// Name map: Kotlin `PongRules` -> `MPRules`, `MatchPhase` -> `MPMatchPhase`.

/// v36 QA re-check: when both phones run the Ready/Start transaction and one of them starts the match first, the other phone's
/// transaction is still being retried as its game screen opens; the game screen's presence write overrides it. That failure must
/// not be reported when the room already plays the player's match, but every other failure still is.
final class LobbyStartRaceTests: XCTestCase {
    /// Kotlin `PongRules.create("ABC234", FRIENDLY, Identity("host", "SuperFlare"), 2, 1, 3, 0, 1, 3, tableSize = 2)`, joined by
    /// the guest and started by the host; Kotlin's create leaves the creation and activity times at 0 (Swift stamps them).
    private func twoPlayers() throws -> MPSession {
        var s = MPSession(code: "ABC234", kind: .friendly, host: MPIdentity(id: "host", name: "SuperFlare"), capacity: 2, legs: 1, winPoints: 3,
                          difficulty: 1, target: 3, tableSize: 2)
        s.createdAt = 0
        s.lastActivityAt = 0
        return try MPRules.start(MPRules.join(s, MPIdentity(id: "guest", name: "Flare בקיץ")), actor: "host")
    }
    /// Kotlin `playing(s)` and the finished copy: the room's (only) match in `phase`.
    private func with(_ s: MPSession, _ phase: MPMatchPhase) throws -> MPSession {
        var m = try XCTUnwrap(s.matches.values.first)
        m.phase = phase
        var n = s
        n.matches[m.id] = m
        return n
    }

    // Kotlin: aFailedStartIsSupersededOnlyWhenThePlayersMatchIsPlaying
    func testAFailedStartIsSupersededOnlyWhenThePlayersMatchIsPlaying() throws {
        let ready = try twoPlayers()
        XCTAssertFalse(MPRules.startSuperseded(ready, uid: "host"))
        XCTAssertFalse(MPRules.startSuperseded(ready, uid: "guest"))
        let started = try with(ready, .playing)
        XCTAssertTrue(MPRules.startSuperseded(started, uid: "host"))
        XCTAssertTrue(MPRules.startSuperseded(started, uid: "guest"))
        // Someone who is not in the playing match, or a room that could not be read, still sees the error.
        XCTAssertFalse(MPRules.startSuperseded(started, uid: "outsider"))
        XCTAssertFalse(MPRules.startSuperseded(nil, uid: "guest"))
        let finished = try with(started, .finished)
        XCTAssertFalse(MPRules.startSuperseded(finished, uid: "guest"))
    }
}
