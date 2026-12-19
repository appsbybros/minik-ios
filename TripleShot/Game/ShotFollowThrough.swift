import Foundation

// Port of game/ShotFollowThrough.kt (Android 26e145b; new in ae68165, e8eb5be: aimDeg keeps the direction the shot
// began with), statement by statement (Kotlin lines 1-35).
// - Kotlin `object ShotFollowThrough` -> an enum with static members (`const val` -> `static let`, `Long` -> `Int64`).
// - Every function has the labelled form (the Kotlin parameter names) and the positional form.

/**
 * The shooter's follow-through (owner's review 2026-12-09, item 7.5: "Let him finish the shot and remain facing that
 * basket for roughly another half-second. Only then should he turn and run back. Avoid switching directly from the
 * shooting image into an image oriented toward the other basket").
 *
 * After a shot, a dunk or an alley-oop the shooter lands, then stays where he landed facing the basket he shot at for
 * [HOLD_AFTER_LANDING_MS]; only then may he turn (gently, view by view: SpriteFacingTurner) and run. If the ball comes
 * back to him first (his own rebound) he plays on at once. Every player on both teams, the person's player too.
 * Pure rules for the iOS port.
 */
enum ShotFollowThrough {
    /** After landing, the shooter keeps facing the basket this long (ms). */
    static let HOLD_AFTER_LANDING_MS: Int64 = 500

    /** Game time until which a shooter who lands at [landAt] keeps facing the basket. */
    static func holdUntil(landAt: Int64) -> Int64 { return landAt + HOLD_AFTER_LANDING_MS }

    /**
     * Does the shooter still face the basket he shot at (no turning, no running)? [holdUntil]: from [holdUntil] for his
     * last shot (0 = no shot); [hasBall]: he has the ball again (then the normal play decides).
     */
    static func keepsFacingBasket(now: Int64, holdUntil: Int64, hasBall: Bool) -> Bool { return !hasBall && now < holdUntil }

    /**
     * Where the shooter looks (SpriteFacing degrees; NaN = no basket direction): in his shot and its follow-through
     * ([inShotOrHold]) the direction he had toward the basket as the shot began ([startAimDeg]), not the one from where
     * he is now ([liveAimDeg]) - a layup or a dunk ends under or past the rim, where the direction to the basket points
     * back at the court and would turn him round in the air or as he lands. Otherwise (or with no start direction) the
     * live one.
     */
    static func aimDeg(startAimDeg: Float, liveAimDeg: Float, inShotOrHold: Bool) -> Float {
        return inShotOrHold && !startAimDeg.isNaN ? startAimDeg : liveAimDeg
    }

    /// Kotlin positional call forms.
    static func holdUntil(_ landAt: Int64) -> Int64 { return holdUntil(landAt: landAt) }
    static func keepsFacingBasket(_ now: Int64, _ holdUntil: Int64, _ hasBall: Bool) -> Bool {
        return keepsFacingBasket(now: now, holdUntil: holdUntil, hasBall: hasBall)
    }
    static func aimDeg(_ startAimDeg: Float, _ liveAimDeg: Float, _ inShotOrHold: Bool) -> Float {
        return aimDeg(startAimDeg: startAimDeg, liveAimDeg: liveAimDeg, inShotOrHold: inShotOrHold)
    }
}
