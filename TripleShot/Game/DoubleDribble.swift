import Foundation

// Port of game/DoubleDribble.kt (Android 2ba5512, new in feed623), statement by statement.
// Kotlin `class DribbleHold` (properties with `private set`) -> a final class with `private(set)` vars; Kotlin
// `object DoubleDribbleRules` -> an enum with static members, its `enum class Choice` a `String, KotlinEnum` enum.
// Every function has the labelled form (the Kotlin parameter names) and the positional form. Kotlin `Long` is Int64.

/**
 * Basketball's double dribble (owner 2026-12-02: "Mia dribbling, then catching the ball, then dribble again. That is
 * not allowed and it should be our ball then"). Once a player has ended a dribble and holds the ball, they may pass,
 * shoot or pivot, but not dribble again. Catching a pass, a rebound, a steal or the start of a possession gives the
 * new holder a fresh dribble.
 *
 * What ends a dribble: a pump fake (the computer's shot fake). A shot gather that is called off before the feet
 * leave the floor does not: for the person that window is a fraction of a second (ShotRelease.GATHER_MS) and cannot
 * be seen or avoided. Standing still never ends a dribble (the player keeps a stationary dribble).
 */
final class DribbleHold {
    /** The player who ended their dribble and still holds the ball; null = whoever holds the ball may dribble. */
    private(set) var pickedUpBy: String? = nil
    /** When [pickedUpBy] ended the dribble (game time, ms). */
    private(set) var pickedUpAt: Int64 = 0

    init() {}

    /** The ball reached a holder (catch, rebound, steal, start of a possession): a fresh dribble. */
    func ballCaught() {
        pickedUpBy = nil
    }

    /** [holderId] ended their dribble at [now] (pump fake). */
    func pickUp(holderId: String, now: Int64) {
        pickedUpBy = holderId
        pickedUpAt = now
    }

    func mayDribble(holderId: String) -> Bool {
        return pickedUpBy != holderId
    }

    /** Restores a saved state (screen rotation). */
    func restore(holderId: String?, at: Int64) {
        pickedUpBy = holderId
        pickedUpAt = at
    }

    /// Kotlin positional call forms.
    func pickUp(_ holderId: String, _ now: Int64) { pickUp(holderId: holderId, now: now) }
    func mayDribble(_ holderId: String) -> Bool { return mayDribble(holderId: holderId) }
    func restore(_ holderId: String?, _ at: Int64) { restore(holderId: holderId, at: at) }
}

enum DoubleDribbleRules {
    enum Choice: String, KotlinEnum {
        case HOLD
        case PASS
        case SHOOT
    }

    /** A computer player who picked up the dribble looks around (pivots) at least this long before the next move. */
    static let PIVOT_MS: Int64 = 300
    /** ...and passes or shoots by this time at the latest: it never stands holding the ball for long. */
    static let MAX_HOLD_MS: Int64 = 1100
    /** A pass lane at least this safe (0..1, see passLaneSafety) is taken; a worse one only at the end of the hold. */
    static let SAFE_LANE: Float = 0.38
    static let LAST_RESORT_LANE: Float = 0.20

    /**
     * What a computer player who has ended the dribble does now. It never dribbles again: it passes when a lane is
     * open and the pass is about as good as its own shot, otherwise it shoots; at [MAX_HOLD_MS] it must do one.
     * [laneSafety] is null when there is no teammate to pass to.
     */
    static func choice(heldMs: Int64, laneSafety: Float?, passScore: Float, shotQuality: Float) -> Choice {
        if heldMs < PIVOT_MS { return Choice.HOLD }
        let lane = laneSafety ?? -1
        if lane >= SAFE_LANE && passScore >= shotQuality - 0.10 { return Choice.PASS }
        if shotQuality >= 0.55 { return Choice.SHOOT }
        if heldMs < MAX_HOLD_MS { return Choice.HOLD }
        return lane >= LAST_RESORT_LANE ? Choice.PASS : Choice.SHOOT
    }

    /** The holder tries to dribble (move with the ball, cross over, spin) after ending the dribble. */
    static func isViolation(holderId: String, hold: DribbleHold) -> Bool {
        return !hold.mayDribble(holderId: holderId)
    }

    /// Kotlin positional call forms.
    static func choice(_ heldMs: Int64, _ laneSafety: Float?, _ passScore: Float, _ shotQuality: Float) -> Choice {
        return choice(heldMs: heldMs, laneSafety: laneSafety, passScore: passScore, shotQuality: shotQuality)
    }
    static func isViolation(_ holderId: String, _ hold: DribbleHold) -> Bool {
        return isViolation(holderId: holderId, hold: hold)
    }
}
