import Foundation

// Port of game/AiShotPolicy.kt (Android f5bc7f9), statement by statement.
// Kotlin `object AiShotPolicy` -> an enum with static members. Every function has the labelled form (the Kotlin
// parameter names) and the positional form; a Kotlin call that mixes positional and named arguments is written with
// all labels.

/**
 * When a computer player (the 1-on-1 bot or a team-mode opponent) may settle for a jump shot instead of driving
 * closer (owner, 2026-11-30): "Unless there's a timer that is about to be over, they should try to get as close to
 * the basket as they can. A free shot from up to 1 or 1.5 metres outside the 3-point line is OK, for someone with a
 * reasonable percentage from there, but not more than this."
 *
 * Distances are real metres on the floor from the middle of the basket, measured to the painted 3-point line.
 */
enum AiShotPolicy {
    /** Furthest a free, good 3-point shooter may shoot from, beyond the painted line. */
    static let MAX_BEYOND_LINE_M: Float = 1.25
    /** A 3-point rating at least this high counts as "a reasonable percentage from there". */
    static let MIN_THREE_RATING = 70
    /** Inside the line, a jumper further out than this is a mid-range shot. */
    static let CLOSE_RANGE_M: Float = 3.0
    static let MIN_MID_RATING = 60
    /** Defender at least this open (0 = smothered, 1 = nobody near) counts as a free shot. */
    static let OPEN_ENOUGH: Float = 0.6
    /** With this little time left on a clock, any shot is better than none. */
    static let LAST_SECONDS: Float = 3

    /**
     * [distanceM]: floor distance to the basket. [threeLineM]: the painted 3-point line's distance on this spot.
     * [open01]: how free the shooter is. [clockSecondsLeft]: the shot clock or game clock left, whichever is lower,
     * or null when the mode has no clock.
     */
    static func maySettleForJumper(
        distanceM: Float,
        threeLineM: Float,
        threePointRating: Int,
        midRangeRating: Int,
        open01: Float,
        clockSecondsLeft: Float?
    ) -> Bool {
        if let clockSecondsLeft = clockSecondsLeft, clockSecondsLeft <= LAST_SECONDS { return true }
        if distanceM <= CLOSE_RANGE_M { return true }
        if distanceM > threeLineM + MAX_BEYOND_LINE_M { return false }
        if distanceM > threeLineM { return open01 >= OPEN_ENOUGH && threePointRating >= MIN_THREE_RATING }
        return open01 >= OPEN_ENOUGH && midRangeRating >= MIN_MID_RATING
    }

    /// Kotlin positional call form
    /// `AiShotPolicy.maySettleForJumper(distanceM, threeLineM, threePointRating, midRangeRating, open01, clockSecondsLeft)`.
    static func maySettleForJumper(
        _ distanceM: Float,
        _ threeLineM: Float,
        _ threePointRating: Int,
        _ midRangeRating: Int,
        _ open01: Float,
        _ clockSecondsLeft: Float?
    ) -> Bool {
        return maySettleForJumper(
            distanceM: distanceM,
            threeLineM: threeLineM,
            threePointRating: threePointRating,
            midRangeRating: midRangeRating,
            open01: open01,
            clockSecondsLeft: clockSecondsLeft
        )
    }

    /** True when a shot from here is worth three points: beyond the painted line. */
    static func isThree(distanceM: Float, threeLineM: Float) -> Bool {
        return distanceM > threeLineM
    }

    /// Kotlin positional call form `AiShotPolicy.isThree(distanceM, threeLineM)`.
    static func isThree(_ distanceM: Float, _ threeLineM: Float) -> Bool {
        return isThree(distanceM: distanceM, threeLineM: threeLineM)
    }
}
