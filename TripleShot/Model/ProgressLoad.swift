import Foundation

// Port of model/ProgressLoad.kt (Android 2ba5512), statement by statement.
// Kotlin `object ProgressLoad` -> an enum with static members (`const val TIMEOUT_MS: Long` -> `static let ... Int64`);
// the nested `enum class Problem` -> a KotlinEnum. `problem` has the labelled form (the Kotlin parameter names, which
// the Kotlin callers use) and the positional form.

/**
 * What My progress tells the player when it cannot show the saved answers (owner, 2026-12-02: offline, the spinner
 * turned forever). The spinner only stays while the answers are really loading; then a message gives the real
 * cause, with a button to try again.
 */
enum ProgressLoad {
    /** How long the answers may take before the screen stops waiting and says so. */
    static let TIMEOUT_MS: Int64 = 12_000

    enum Problem: String, KotlinEnum {
        /** The phone has no internet connection: My progress needs one. */
        case OFFLINE

        /** Connected, but no answer from the server in [TIMEOUT_MS]. */
        case NO_ANSWER

        /** The server answered with an error. */
        case FAILED
    }

    static func problem(online: Bool, timedOut: Bool) -> Problem {
        if !online {
            return .OFFLINE
        } else if timedOut {
            return .NO_ANSWER
        } else {
            return .FAILED
        }
    }

    static func problem(_ online: Bool, _ timedOut: Bool) -> Problem {
        return problem(online: online, timedOut: timedOut)
    }
}
