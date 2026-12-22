import XCTest
@testable import MinikMultiPingPong

// Android multiplayer/HouseLookalikeTest.kt (MinikCrossPong 0a88c47).
// Name map: Kotlin `ProfileAvatar.DEFAULT` -> `MPProfileAvatar.defaultCharacter`, `PongRules` -> `MPRules`, `BotRoster` ->
// `MPRoster`. Kotlin compares BotCharacter lists by value; Swift `MPHousePlayer` is not Equatable, so the lists are compared by
// id and profile.

/// v36 follow-up: a house player never looks like a player at the same friendly table ("Flare vs Flare"), also when the player
/// never chose a character and is pictured as the app's default one.
final class HouseLookalikeTests: XCTestCase {
    /// Kotlin `PongRules.create("FRN234", FRIENDLY, host, 4, 1, 3, 0, 0, 5, tableSize = 4)`; Kotlin's create leaves the creation
    /// and activity times at 0 (Swift stamps them).
    private func room(_ host: MPIdentity) -> MPSession {
        var s = MPSession(code: "FRN234", kind: .friendly, host: host, capacity: 4, legs: 1, winPoints: 3, difficulty: 0, target: 5,
                          tableSize: 4)
        s.createdAt = 0
        s.lastActivityAt = 0
        return s
    }

    private func house(_ id: String) throws -> MPParticipant {
        let character = try XCTUnwrap(MPRoster.find(id))
        return MPParticipant(identity: MPIdentity(id: "bot_\(id)", name: character.english), bot: character.profile)
    }

    private func roster(_ ids: [String]) throws -> [MPHousePlayer] {
        try ids.map { try XCTUnwrap(MPRoster.find($0)) }
    }

    // Kotlin: aPlayerWithoutACharacterIsPicturedAsTheDefault
    func testAPlayerWithoutACharacterIsPicturedAsTheDefault() throws {
        XCTAssertEqual(MPProfileAvatar.defaultCharacter, MPRules.pictured(MPParticipant(identity: MPIdentity(id: "host", name: "Host"))))
        XCTAssertEqual("kyra", MPRules.pictured(MPParticipant(identity: MPIdentity(id: "host", name: "Host", characterId: "kyra"))))
        let mia = try house("mia")
        XCTAssertEqual("mia", MPRules.pictured(mia))
        let s = try MPRules.addFriendlyHousePlayer(room(MPIdentity(id: "host", name: "Host")), actor: "host", bot: mia)
        XCTAssertEqual(Set([MPProfileAvatar.defaultCharacter, "mia"]), MPRules.picturedCharacters(s))
    }

    // Kotlin: aSavedRosterSwapsALookalikeForAFreeCharacterInItsPlace
    func testASavedRosterSwapsALookalikeForAFreeCharacterInItsPlace() throws {
        let saved = try roster(["kyra", MPProfileAvatar.defaultCharacter, "mia"])
        let fresh = MPRules.friendlyHouseRoster(room(MPIdentity(id: "host", name: "Host")), saved: saved).map { $0.id }
        XCTAssertEqual(3, fresh.count)
        guard fresh.count == 3 else { return }
        XCTAssertEqual("kyra", fresh[0])
        XCTAssertEqual("mia", fresh[2])
        XCTAssertNotEqual(MPProfileAvatar.defaultCharacter, fresh[1])
        XCTAssertEqual(3, Set(fresh).count)
        // A player who chose Kyra: the saved house Kyra is swapped, the house default character may play.
        let kyra = MPRules.friendlyHouseRoster(room(MPIdentity(id: "host", name: "Host", characterId: "kyra")), saved: saved).map { $0.id }
        XCTAssertFalse(kyra.contains("kyra"))
        guard kyra.count == 3 else { return XCTFail("\(kyra)") }
        XCTAssertEqual(MPProfileAvatar.defaultCharacter, kyra[1])
        XCTAssertEqual("mia", kyra[2])
        // Nothing to swap: the saved roster is kept as it is.
        let other = try roster(["kyra", "mia", "june"])
        let kept = MPRules.friendlyHouseRoster(room(MPIdentity(id: "host", name: "Host")), saved: other)
        XCTAssertEqual(other.map { $0.id }, kept.map { $0.id })
        XCTAssertEqual(other.map { $0.profile }, kept.map { $0.profile })
    }
}
