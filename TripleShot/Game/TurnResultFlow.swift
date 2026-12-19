import Foundation

// Port of game/TurnResultFlow.kt (Android 35474fa; new in d1b80ca), statement by statement.
// Kotlin `object TurnResultFlow` -> an enum with static members; the nested `enum class Next` is a `String, KotlinEnum`
// enum whose raw value is the Kotlin name. `afterPersonResult` has the labelled form (the Kotlin parameter name) and
// the positional form the game fragment calls.

/**
 * What follows the person's own result panel in a Shooting Challenge question (2026-12-05).
 *
 * In a game against the computer the person's result ("\u{2705} Correct \u{2026} +6") used to vanish after 260 ms, when
 * the computer player's turn hid it, although the panel ends with "Tap anywhere to continue". Now every result panel
 * stays until the person taps, in every mode, as practice, live games and HORSE already did: each reader takes the
 * time they need, and the panel keeps its promise. Against the computer that tap starts the computer player's turn;
 * the computer's own result then waits for a tap too, before the next question. So the person's result always comes
 * first and each result is read on its own.
 */
enum TurnResultFlow {
    enum Next: String, KotlinEnum {
        /** The computer player walks to its answer's spot and shoots; its result panel follows. */
        case COMPUTER_TURN
        /** The next question, or the end of the game when its time or balls are used up. */
        case NEXT_QUESTION
    }

    /** What the tap on the person's own result panel starts. The panel always waits for that tap. */
    static func afterPersonResult(againstComputer: Bool) -> Next {
        return againstComputer ? Next.COMPUTER_TURN : Next.NEXT_QUESTION
    }

    /// Kotlin positional call form `TurnResultFlow.afterPersonResult(againstComputer)`.
    static func afterPersonResult(_ againstComputer: Bool) -> Next {
        return afterPersonResult(againstComputer: againstComputer)
    }
}
