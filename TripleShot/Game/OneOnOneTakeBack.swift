import Foundation

// Port of game/OneOnOneTakeBack.kt (Android 26e145b; new in 0a6af6d), statement by statement (Kotlin lines 1-85).
// - Kotlin `object OneOnOneTakeBack` -> an enum with static members (`const val` -> `static let`, `Long` -> `Int64`).
// - Every function has the labelled form (the Kotlin parameter names) and the positional form. A Kotlin `FloatArray`
//   result is `[Float]`.
// - Numbers: Float maths in the Kotlin operation order; kotlin.math.hypot on Float is khypot and kotlin.math.max on
//   Float is kmax (java.lang.Math); `(Float).toLong()` truncates as the JVM does (AndroidKit toLong).

/**
 * Restarting 1-on-1 after a basket or an out-of-bounds ball (owner's review 2026-12-09, items 7.2 and 7.3: "A change of
 * possession must never make the ball vanish: the ball stays drawn and visibly goes to the new owner").
 *
 * The ball is never taken away. After a basket it drops through the net and rests or rolls under the basket; after an
 * out-of-bounds ball it rolls on beside the court. It stays there, drawn, while the question card is up. Then the
 * player who gets the ball "takes it back", as in street 1-on-1:
 * 1. he walks from where he stands to the ball ([pickUpFeet]) and picks it up once it is low enough ([waitsForBall]);
 * 2. he dribbles it out to his check spot at the top;
 * while the other player walks to his defending spot. Then play starts as before.
 *
 * The take-back costs only a little more time than the old straight walk to the check spot: when the ball is far
 * the player jogs faster ([speedMps]), so the detour adds at most about [MAX_EXTRA_S].
 *
 * Positions are 1-on-1 floor metres (TripleShotWorldCoordinates.solo: x sideways, z away from the basket, toward the
 * camera). Pure rules for the iOS port.
 */
enum OneOnOneTakeBack {
    /** The usual walk and dribble pace of 1-on-1 moves (m/s; TripleShotCourtView.walkingDuration). */
    static let JOG_MPS: Float = 4.3

    /** The fastest pace of a take-back, when the ball is far (m/s). */
    static let RUN_MPS: Float = 6.5

    /** The take-back adds at most about this long to the straight walk to the check spot (seconds). */
    static let MAX_EXTRA_S: Float = 1.5

    /** The feet stop this far short of the ball's middle, so the hands pick it up beside the body (floor metres). */
    static let PICK_UP_M: Float = 0.45

    /** A ball whose middle is at most this high can be picked up (metres). */
    static let PICK_UP_HEIGHT_M: Float = 1.0

    /** No walk shorter than this (ms), as the other 1-on-1 moves. */
    static let MIN_LEG_MS: Int64 = 120

    /**
     * Where the feet of a player standing at ([feetX], [feetZ]) stop to pick up a ball at ([ballX], [ballZ]): on the
     * straight line to the ball, [PICK_UP_M] short of it. Already that close: where he stands.
     */
    static func pickUpFeet(feetX: Float, feetZ: Float, ballX: Float, ballZ: Float) -> [Float] {
        let dx = ballX - feetX
        let dz = ballZ - feetZ
        let d = khypot(dx, dz)
        if d <= PICK_UP_M { return [feetX, feetZ] }
        let k = (d - PICK_UP_M) / d
        return [feetX + dx * k, feetZ + dz * k]
    }

    /**
     * The pace of the take-back (m/s): the usual [JOG_MPS], or faster (at most [RUN_MPS]) so that fetching the ball
     * ([fetchM]) and dribbling it to the check spot ([carryM]) takes at most [MAX_EXTRA_S] longer than the straight
     * walk to the check spot ([directM]) would have taken.
     */
    static func speedMps(fetchM: Float, carryM: Float, directM: Float) -> Float {
        let allowedS = directM / JOG_MPS + MAX_EXTRA_S
        let needed = (fetchM + carryM) / allowedS
        return kmax(JOG_MPS, needed).coerceAtMost(RUN_MPS)
    }

    /** How long a leg of [distanceM] floor metres takes at [speedMps] (ms). */
    static func legMs(distanceM: Float, speedMps: Float) -> Int64 {
        return (distanceM / speedMps * 1000).toLong().coerceAtLeast(MIN_LEG_MS)
    }

    /** Can a ball whose middle is at [ballHeightM] be picked up from the floor? */
    static func mayPickUp(ballHeightM: Float) -> Bool { return ballHeightM <= PICK_UP_HEIGHT_M }

    /** A player at the ball waits at most this long for it to come down from a bounce (ms). */
    static let MAX_PICK_UP_WAIT_MS: Int64 = 800

    /**
     * Does the player who has reached the ball still wait for it ([waitedMs] so far)? While it is higher than he picks
     * it up ([mayPickUp]), for at most [MAX_PICK_UP_WAIT_MS]; then he takes it anyway.
     */
    static func waitsForBall(ballHeightM: Float, waitedMs: Int64) -> Bool {
        return !mayPickUp(ballHeightM: ballHeightM) && waitedMs < MAX_PICK_UP_WAIT_MS
    }

    /** Floor distance between two points (metres). */
    static func distanceM(ax: Float, az: Float, bx: Float, bz: Float) -> Float { return khypot(ax - bx, az - bz) }

    /// Kotlin positional call forms.
    static func pickUpFeet(_ feetX: Float, _ feetZ: Float, _ ballX: Float, _ ballZ: Float) -> [Float] {
        return pickUpFeet(feetX: feetX, feetZ: feetZ, ballX: ballX, ballZ: ballZ)
    }
    static func speedMps(_ fetchM: Float, _ carryM: Float, _ directM: Float) -> Float {
        return speedMps(fetchM: fetchM, carryM: carryM, directM: directM)
    }
    static func legMs(_ distanceM: Float, _ speedMps: Float) -> Int64 { return legMs(distanceM: distanceM, speedMps: speedMps) }
    static func mayPickUp(_ ballHeightM: Float) -> Bool { return mayPickUp(ballHeightM: ballHeightM) }
    static func waitsForBall(_ ballHeightM: Float, _ waitedMs: Int64) -> Bool {
        return waitsForBall(ballHeightM: ballHeightM, waitedMs: waitedMs)
    }
    static func distanceM(_ ax: Float, _ az: Float, _ bx: Float, _ bz: Float) -> Float {
        return distanceM(ax: ax, az: az, bx: bx, bz: bz)
    }
}
