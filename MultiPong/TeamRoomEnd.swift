import Foundation

// Android cross/TeamRoomEnd.kt (MinikCrossPong 21237ac, v36 round).

/// The end of an online team room (final QA of the v36 round: the match never ended on screen; the ball stopped in mid-air and
/// Back still said the match waits). Pure rules, followed line by line from Android. The room format and its database rules are
/// unchanged: the host still writes phase "finished" together with the result {left: the team of seat 0, right: the team of seat
/// 1}, and the rules allow no other write after that, so a rematch is a new room.
enum CrossTeamRoomEnd {
    /// Android `TAIL_MS`: the deciding point's message stays on screen, and the last ball finishes its flight, this long before
    /// the result card: the same tail as the local team match (the journey's team match).
    static let tailMs: Int64 = 1650

    /// The room's result: `left` is the team of seat 0 (team id 0), `right` the team of seat 1 (team id 1).
    struct Score: Equatable {
        let left: Int
        let right: Int
        var winningTeam: Int { left > right ? 0 : 1 }
        func of(_ team: Int) -> Int { team == 0 ? left : right }
    }
    /// What the host writes when the referee has a winner.
    static func score(_ referee: CrossReferee) -> Score { Score(left: referee.score(0), right: referee.score(1)) }
    /// The database rules accept exactly one side at `target` and the other below it.
    static func accepted(_ s: Score, target: Int = 7) -> Bool {
        (s.left == target && (0..<target).contains(s.right)) || (s.right == target && (0..<target).contains(s.left))
    }
    /// The result node read back from the room; nil while it is absent or malformed (Android `(m["left"] as? Number)?.toInt()`).
    static func read(_ value: Any?) -> Score? {
        guard let m = value as? [String: Any] else { return nil }
        guard let left = number(m["left"]), let right = number(m["right"]) else { return nil }
        return Score(left: left, right: right)
    }
    private static func number(_ value: Any?) -> Int? {
        guard let n = value as? NSNumber else { return nil }
        // A JSON true/false is not a number (Android `Boolean as? Number` is null).
        if CFGetTypeID(n) == CFBooleanGetTypeID() { return nil }
        let d = n.doubleValue
        guard d.isFinite else { return nil }
        // Kotlin `Number.toInt()` of a Double truncates toward zero and saturates.
        if d >= Double(Int32.max) { return Int(Int32.max) }
        if d <= Double(Int32.min) { return Int(Int32.min) }
        return Int(d.rounded(.towardZero))
    }
    /// The shared engine runs while the match is played and, after the end, only to finish the last ball's flight (nothing is
    /// published then). It was frozen at the end before.
    static func runs(_ phase: String) -> Bool { phase == "playing" || phase == "finished" }
    /// Time for the result card: the room is finished, its result is known, and the tail has passed since this phone first saw
    /// both (`seenAt` 0 = not yet).
    static func resultDue(_ phase: String, score: Score?, seenAt: Int64, now: Int64) -> Bool {
        phase == "finished" && score != nil && seenAt > 0 && now - seenAt >= tailMs
    }
    /// Back after the end leaves at once; during the match it still asks first (the table waits for the player).
    static func leavesAtOnce(_ phase: String) -> Bool { phase == "finished" }

    /// One row of the result card: the winning team first.
    struct Row: Equatable {
        let team: Int
        let score: Int
        let won: Bool
        let mine: Bool
    }
    /// Android `listOf(0, 1).sortedByDescending { s.of(it) }` (stable: team 0 first on equal scores).
    static func rows(_ s: Score, localTeam: Int) -> [Row] {
        let order = s.of(1) > s.of(0) ? [1, 0] : [0, 1]
        return order.map { Row(team: $0, score: s.of($0), won: $0 == s.winningTeam, mine: $0 == localTeam) }
    }
    /// Play again: the host opens a new room of the same size at once (its code to share with the friends); a guest goes to the
    /// team-room page to enter the new code. The finished room itself cannot be restarted.
    static func rematchOpensRoom(host: Bool) -> Bool { host }
}
