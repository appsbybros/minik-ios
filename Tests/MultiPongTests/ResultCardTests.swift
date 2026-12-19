import XCTest
@testable import MinikMultiPingPong

// Android multiplayer/ResultCardTest.kt (MinikCrossPong df0d02f, online elimination). Name map: Kotlin `ResultCard` ->
// `MPResultCard`, `Session` -> `MPSession`, `MatchRecord` -> `MPFixture`, `PongRules` -> `MPRules`.

/// v36 round, online elimination: every phone's result card shows the same rows and points (MPResultCard).
final class ResultCardTests: XCTestCase {
    private let flare = "u_flare", superFlare = "u_super", minik = "bot_minik_0"

    private func session(_ table: MPFixture, _ duel: MPFixture?, _ mode: MPGameMode = .elimination) -> MPSession {
        var s = MPSession(code: "ABC123", kind: .friendly, host: MPIdentity(id: superFlare, name: "SuperFlare"), capacity: 3, target: 3,
                          tableSize: 3, gameMode: mode)
        s.participants = [superFlare: MPParticipant(identity: MPIdentity(id: superFlare, name: "SuperFlare")),
                          flare: MPParticipant(identity: MPIdentity(id: flare, name: "Flare")),
                          minik: MPParticipant(identity: MPIdentity(id: minik, name: "Minik"),
                                               bot: MPBot(speed: 5, reaction: 5, accuracy: 5, power: 5, agility: 5, characterId: "minik",
                                                          forehandSkill: 5, backhandSkill: 5, serveSkill: 5))]
        var matches: [String: MPFixture] = [table.id: table]
        if let duel { matches[duel.id] = duel }
        s.matches = matches
        s.state = "ACTIVE"
        return s
    }
    /// The owner's table: Flare (this phone) went out first; SuperFlare led the table 1-0-0.
    private var table: MPFixture {
        var t = MPFixture(id: "ABC123_0", players: [superFlare, minik, flare], seed: 1)
        t.phase = .finished
        t.scores = [1, 0, 0]
        t.winner = superFlare
        t.placement = [superFlare, minik, flare]
        return t
    }
    private func duel(_ phase: MPMatchPhase, a: Int = 0, b: Int = 0, winner: String = "") -> MPFixture {
        var d = MPFixture(id: MPRules.duelId(table.id), players: [minik, superFlare], seed: 2)
        d.phase = phase
        d.scores = [a, b]
        d.winner = winner
        return d
    }
    private func rows(_ card: MPResultCard.Card) -> [String] { card.lines.map { "\($0.id)=\($0.score)" } }

    // Kotlin: whileTheFinalDuelIsPlayedThereIsNoWinnerYet
    func testWhileTheFinalDuelIsPlayedThereIsNoWinnerYet() {
        let s = session(table, duel(.playing))
        let card = MPResultCard.of(s, table)
        XCTAssertTrue(card.duelOpen)
        XCTAssertNil(card.winner)
        XCTAssertEqual(["\(superFlare)=1", "\(minik)=0", "\(flare)=0"], rows(card))
    }

    // Kotlin: afterTheFinalDuelThePlayerWhoWentOutSeesTheSameCardAsTheDuelsPlayers
    func testAfterTheFinalDuelThePlayerWhoWentOutSeesTheSameCardAsTheDuelsPlayers() {
        let d = duel(.finished, a: 1, b: 3, winner: superFlare)
        let s = session(table, d)
        let out = MPResultCard.of(s, table), inDuel = MPResultCard.of(s, d)
        XCTAssertEqual(inDuel, out)
        XCTAssertFalse(out.duelOpen)
        XCTAssertEqual(superFlare, out.winner)
        // The duel's points for its two players, the table's for the one who went out; the duel's winner first.
        XCTAssertEqual(["\(superFlare)=3", "\(minik)=1", "\(flare)=0"], rows(out))
    }

    // Kotlin: theDuelsWinnerLeadsTheCardEvenWhenAnotherPlayerLedTheTable
    func testTheDuelsWinnerLeadsTheCardEvenWhenAnotherPlayerLedTheTable() {
        let d = duel(.finished, a: 3, b: 2, winner: minik)
        let card = MPResultCard.of(session(table, d), table)
        XCTAssertEqual(minik, card.winner)
        XCTAssertEqual(["\(minik)=3", "\(superFlare)=2", "\(flare)=0"], rows(card))
    }

    // Kotlin: aCancelledDuelNamesNoWinner
    func testACancelledDuelNamesNoWinner() {
        let d = duel(.cancelled)
        let card = MPResultCard.of(session(table, d), table)
        XCTAssertFalse(card.duelOpen)
        XCTAssertNil(card.winner)
        XCTAssertEqual(Set([superFlare, minik, flare]), Set(card.lines.map { $0.id }))
    }

    // Kotlin: otherFixturesKeepTheirOwnPlacementPointsAndWinner
    func testOtherFixturesKeepTheirOwnPlacementPointsAndWinner() {
        var wta = table
        wta.scores = [3, 1, 0]
        let card = MPResultCard.of(session(wta, nil, .winnerTakesAll), wta)
        XCTAssertNil(card.duel)
        XCTAssertFalse(card.duelOpen)
        XCTAssertEqual(superFlare, card.winner)
        XCTAssertEqual(["\(superFlare)=3", "\(minik)=1", "\(flare)=0"], rows(card))
        var pair = MPFixture(id: "P1", a: flare, b: superFlare, seed: 3)
        pair.phase = .finished
        pair.scores = [2, 3]
        pair.winner = superFlare
        var s = session(table, nil)
        s.matches = [pair.id: pair]
        let pairCard = MPResultCard.of(s, pair)
        XCTAssertEqual(["\(superFlare)=3", "\(flare)=2"], rows(pairCard))
        XCTAssertEqual(superFlare, pairCard.winner)
    }
}
