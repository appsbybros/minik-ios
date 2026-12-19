import XCTest
@testable import MinikMultiPingPong

// Android multiplayer/FriendlyExitV36Test.kt (MinikCrossPong 0a88c47).
// Name map: Kotlin `PongRules` -> `MPRules`, `FriendlyExit` -> `MPFriendlyExit`, `MatchText` -> `MPMatchText`,
// `ScoreCardNames` -> `CrossScoreCardNames` (ported with the v36 court round).

/// Lead QA 1206: a guest's Cancel only takes that guest out; the host closes (after asking when others are there) and the others
/// are told; names keep their order inside sentences and fit the score cards.
final class FriendlyExitV36Tests: XCTestCase {
    /// Kotlin `bot(id, character)`: Participant(Identity(id, character), BotProfile(5, 5, 5, 5, 5, character)); the three skills
    /// default to the accuracy, 5.
    private func bot(_ id: String, _ character: String) -> MPParticipant {
        MPParticipant(identity: MPIdentity(id: id, name: character),
                      bot: MPBot(speed: 5, reaction: 5, accuracy: 5, power: 5, agility: 5, characterId: character,
                                 forehandSkill: 5, backhandSkill: 5, serveSkill: 5))
    }

    /// Kotlin `PongRules.create("ABC234", FRIENDLY, Identity("host", name), 4, 1, 3, 0, 1, 7, tableSize = 4)`; Kotlin's create
    /// leaves the creation and activity times at 0 (Swift stamps them).
    private func room(_ name: String) -> MPSession {
        var s = MPSession(code: "ABC234", kind: .friendly, host: MPIdentity(id: "host", name: name), capacity: 4, legs: 1, winPoints: 3,
                          difficulty: 1, target: 7, tableSize: 4)
        s.createdAt = 0
        s.lastActivityAt = 0
        return s
    }

    private func fourSeats() throws -> MPSession {
        var s = room("BraveFlare1619")
        s = try MPRules.join(s, MPIdentity(id: "guest", name: "Flare בנצנוץ"))
        s = try MPRules.addFriendlyHousePlayer(s, actor: "host", bot: bot("bot_flare", "flare"))
        return try MPRules.addFriendlyHousePlayer(s, actor: "host", bot: bot("bot_kyra", "kyra"))
    }

    // Kotlin: aGuestOnlyLeavesTheHostClosesForEveryone
    func testAGuestOnlyLeavesTheHostClosesForEveryone() throws {
        let waiting = try fourSeats()
        let started = try MPRules.start(waiting, actor: "host")
        for s in [waiting, started] {
            XCTAssertEqual(MPFriendlyExit.leave, MPRules.friendlyExit(s, actor: "guest"))
            XCTAssertEqual(MPFriendlyExit.close, MPRules.friendlyExit(s, actor: "host"))
            XCTAssertFalse(MPRules.canFinishFriendly(s, actor: "guest"))
            XCTAssertEqual(MPFriendlyExit.leave, MPRules.friendlyExit(s, actor: "outsider"))
        }
    }

    // Kotlin: theHostIsAskedOnlyWhenClosingAlsoEndsItForAnotherPerson
    func testTheHostIsAskedOnlyWhenClosingAlsoEndsItForAnotherPerson() throws {
        let full = try fourSeats()
        XCTAssertTrue(MPRules.confirmsFriendlyClose(full, actor: "host"))
        XCTAssertFalse(MPRules.confirmsFriendlyClose(full, actor: "guest"))
        let alone = room("H")
        XCTAssertFalse(MPRules.confirmsFriendlyClose(alone, actor: "host"))
        let withHousePlayers = try MPRules.addFriendlyHousePlayer(alone, actor: "host", bot: bot("bot_kyra", "kyra"))
        XCTAssertFalse(MPRules.confirmsFriendlyClose(withHousePlayers, actor: "host"))
    }

    // Kotlin: theOthersAreToldTheHostClosedTheGameButNotForAnExpiredRoom
    func testTheOthersAreToldTheHostClosedTheGameButNotForAnExpiredRoom() throws {
        let s = try fourSeats()
        XCTAssertTrue(MPRules.closedByHost(s, uid: "guest", expired: false))
        XCTAssertFalse(MPRules.closedByHost(s, uid: "guest", expired: true))
        XCTAssertFalse(MPRules.closedByHost(s, uid: "host", expired: false))
        XCTAssertFalse(MPRules.closedByHost(nil, uid: "guest", expired: false))
        var tournament = s
        tournament.kind = .tournament
        XCTAssertFalse(MPRules.closedByHost(tournament, uid: "guest", expired: false))
    }

    // Kotlin: aNameInsideASentenceIsIsolatedInTheReadersDirection
    func testANameInsideASentenceIsIsolatedInTheReadersDirection() {
        // U+2067 RIGHT-TO-LEFT ISOLATE / U+2066 LEFT-TO-RIGHT ISOLATE ... U+2069 POP DIRECTIONAL ISOLATE.
        XCTAssertEqual("\u{2067}Flare בנצנוץ\u{2069} \u{00B7} אתם", MPMatchText.inText("Flare בנצנוץ", rtl: true) + " \u{00B7} אתם")
        XCTAssertEqual("\u{2066}Flare בנצנוץ\u{2069} \u{00B7} you", MPMatchText.inText("Flare בנצנוץ", rtl: false) + " \u{00B7} you")
    }

    // Kotlin: aScoreCardNameShrinksBeforeItIsCut
    func testAScoreCardNameShrinksBeforeItIsCut() {
        // Fits at 11.5 pt: shown whole at that size, not cut at 13 pt.
        XCTAssertEqual(11.5, CrossScoreCardNames.size(13, 10) { $0 <= 11.5 }, accuracy: 0)
        XCTAssertEqual(13, CrossScoreCardNames.size(13, 10) { _ in true }, accuracy: 0)
        // Never smaller than the smallest size; the caller ends the name with "…" there.
        XCTAssertEqual(10, CrossScoreCardNames.size(13, 10) { _ in false }, accuracy: 0)
    }
}
