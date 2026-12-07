import Foundation

// Android multiplayer/ResultCard.kt (MinikCrossPong df0d02f, online elimination; final state 1600b08). Name map: Kotlin `Session`
// -> `MPSession`, `MatchRecord` -> `MPFixture`, `PongRules` -> `MPRules`.

/// What a finished fixture's result card shows, the same on every phone (v36 round, online elimination: the player who went out
/// first kept a card with the table's points, "Final duel: A ↔ B" and the table's leader as winner, while the duel's players saw
/// the duel's points).
///
/// A table with a final duel, seen from the table or from the duel: the final ranking (`MPRules.ranking`: the duel's winner and
/// loser, then the others in the order they went out) with the duel's points for its two players and the table's points for the
/// others. While the duel is still being played (`duelOpen`) there is no winner yet, and the card keeps the table's order and
/// points until the duel ends. Any other fixture: its own placement and points.
enum MPResultCard {
    struct Line: Equatable {
        let id: String, score: Int
    }
    /// `winner`: the fixture's final winner, nil while its final duel is open (or after a cancelled one). `duel`: the table's final
    /// duel, if it has one.
    struct Card: Equatable {
        let lines: [Line], winner: String?, duel: MPFixture?
        var duelOpen: Bool { duel.map { !$0.terminal } ?? false }
    }

    static func of(_ s: MPSession, _ m: MPFixture) -> Card {
        let table = MPRules.tableOf(s, m) ?? m
        let duel = MPRules.isDuel(m) ? m : MPRules.duelOf(s, table)
        let order = MPRules.ranking(s, table) ?? (table.placement.isEmpty ? byScore(table) : table.placement)
        func score(_ id: String) -> Int {
            if let duel, duel.terminal && duel.contains(id) { return duel.scoreOf(id) }
            return table.scoreOf(id)
        }
        let winner: String?
        if let duel {
            winner = duel.phase == .finished && !duel.winner.isEmpty ? duel.winner : nil
        } else {
            winner = m.winner.isEmpty ? nil : m.winner
        }
        return Card(lines: order.map { Line(id: $0, score: score($0)) }, winner: winner, duel: duel)
    }

    /// Kotlin `players.sortedByDescending(table::scoreOf)`: higher score first, seat order on ties (a stable sort).
    private static func byScore(_ m: MPFixture) -> [String] {
        let order = m.players.indices.sorted { a, b in
            let left = m.scoreOf(m.players[a]), right = m.scoreOf(m.players[b])
            if left != right { return left > right }
            return a < b
        }
        return order.map { m.players[$0] }
    }
}
