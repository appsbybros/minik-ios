import Foundation

// Android cross/HouseTargets.kt (MinikCrossPong aefb7b4, v36 round).

/// Owner report v36 item 21.5: nobody at the table is left out for long. For every human seat this counts the hits in a row
/// whose ball did not go to that human's court: serves and returns by anybody (the human's own hits included, since they do not
/// go to the human's court either), carried across rallies. Once a count reaches `limit`, the next house hit aims at that
/// human's court: an opponent's shot, or, at a team table, a teammate's set. With several humans (online), each has a count and
/// the most overdue one comes first (ties: the lower seat). Only house players' choices are bound; a house player can still
/// make its own genuine mistake (net or long) on that shot, and a human hitter is never steered.
final class CrossHouseTargets {
    static let limit = 5
    private static let maxCount = 1000
    let humans: Set<Int>
    private var since: [Int]
    init(players: Int, humans: Set<Int>) {
        since = Array(repeating: 0, count: max(0, players))
        self.humans = humans
    }
    /// Per seat (0 for house seats): the current count.
    var counts: [Int] { since }
    /// A committed hit whose ball is forecast for `receiver`'s court; nil when it reaches no court (a fault).
    func hit(_ receiver: Int?) {
        for h in humans where h >= 0 && h < since.count { since[h] = receiver == h ? 0 : since[h] + 1 }
    }
    /// The human whose court the next house hit must reach, among the seats this hitter may aim at; nil if none is due.
    func due(_ allowed: [Int]) -> Int? {
        let counts = since
        let ready = humans.filter { $0 >= 0 && $0 < counts.count && allowed.contains($0) && counts[$0] >= CrossHouseTargets.limit }
        // Kotlin maxWithOrNull(compareBy { since[it] }.thenByDescending { it }): the highest count, then the lower seat.
        return ready.max { a, b in counts[a] != counts[b] ? counts[a] < counts[b] : a > b }
    }
    func reset() { for i in since.indices { since[i] = 0 } }
    /// Adopts checkpoint `values`; a list of another size (an older or foreign checkpoint) starts from 0.
    func restore(_ values: [Int]?) {
        reset()
        guard let values, values.count == since.count else { return }
        for (i, v) in values.enumerated() where humans.contains(i) { since[i] = min(CrossHouseTargets.maxCount, max(0, v)) }
    }
}
