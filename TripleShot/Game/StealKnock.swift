import Foundation

// Port of game/StealKnock.kt (Android fea74ed; new in 524804f), statement by statement.
// Kotlin `object StealKnock` -> an enum with static members (`const val` -> `static let`); `data class Knock` is a
// Hashable struct with the Kotlin positional initialiser too. Every function has the labelled form (the Kotlin
// parameter names) and the positional form. Float maths in the Kotlin operation order; kotlin.math sqrt on Float is
// `ksqrt` (computed in Double like the JVM).

/**
 * The 1-on-1 ball right after a defender's reaching hand met the live dribble.
 *
 * Report of 2026-12-02: "in 1-on-1 the log repeats humanPossession rebound every 2.3 s while my player stands still
 * and the bot stays in its steal pose". The old knock was screen maths from the flat court: its downward screen
 * speed, meant as the ball dropping, became depth in the 3D court. So the ball always shot toward the camera, that
 * is away from the defender (who stands between the dribbler and the basket) and behind the dribbler. About half the
 * time the dribbler, who had not moved, took it back 0.28 s later ("Your rebound!") before the defender had even
 * started to run, and the defender reached again a moment later; otherwise the ball rolled 2-4 m behind the dribbler
 * and the defender had to run round them to fetch it. The same happened the other way round when the person stole.
 *
 * Basketball: a reach that misses changes nothing (the view calls this only after the hand met the ball). A reach
 * that meets the ball knocks it away from the dribbler toward the defender's side. Usually the defender comes up
 * with it; sometimes it squirts sideways and both players have to chase it. The player who just lost the dribble
 * needs a moment to react, so a player who stands still cannot simply take the ball back.
 *
 * World metres: x sideways, y up, z depth (toward the camera). Pure maths, no Android, for the iOS port as well.
 */
enum StealKnock {
    /** The knocked ball leaves the hand going down into the floor, m/s (as before). */
    static let DOWN_SPEED: Float = -1.4

    /** The defender whose hand knocked the ball may take it this soon, s (as before). */
    static let STEALER_CLAIM_DELAY_S: Float = 0.28

    /** The player who just lost the dribble may take the ball back only after this, s. */
    static let STRIPPED_CLAIM_DELAY_S: Float = 0.6

    /** A player standing on the floor takes a low ball this close to their feet, m (the 1-on-1 court's value). */
    static let GRAB_RADIUS_M: Float = 0.85

    /** Share of knocks that go mostly to the defender, at a speed the defender can scoop (as before). */
    static let TOWARD_SHARE: Float = 0.68

    /** Up to this share, the rest pop wider; above it they squirt mostly sideways (as before). */
    static let WIDE_SHARE: Float = 0.83

    struct Knock: Hashable {
        var vx: Float
        var vy: Float
        var vz: Float

        init(vx: Float, vy: Float, vz: Float) {
            self.vx = vx
            self.vy = vy
            self.vz = vz
        }

        /// Kotlin positional constructor `Knock(vx, vy, vz)`.
        init(_ vx: Float, _ vy: Float, _ vz: Float) {
            self.init(vx: vx, vy: vy, vz: vz)
        }
    }

    /**
     * The knocked ball's velocity. The ball is at ([ballX], [ballZ]), the dribbler's feet at ([handlerX],
     * [handlerZ]) and the defender's feet at ([stealerX], [stealerZ]). [bucket] and [speedRoll] are in 0..1 and
     * [side] is +1 or -1, from the view's seeded random. The ball always moves partly toward the defender, and a
     * sideways part never points back into the dribbler (then it goes to the other side).
     */
    static func knock(
        ballX: Float,
        ballZ: Float,
        handlerX: Float,
        handlerZ: Float,
        stealerX: Float,
        stealerZ: Float,
        bucket: Float,
        speedRoll: Float,
        side: Float
    ) -> Knock {
        var dx = stealerX - ballX
        var dz = stealerZ - ballZ
        var length = ksqrt(dx * dx + dz * dz)
        if length < 1e-3 {
            // The hand is right on the ball: knock it toward the basket side.
            dx = 0
            dz = -1
            length = 1
        }
        let towardX = dx / length
        let towardZ = dz / length

        let roll = speedRoll.coerceIn(0, 1)
        let towardWeight: Float
        let speed: Float
        if bucket < TOWARD_SHARE {
            towardWeight = 0.86
            speed = 1.6 + 0.7 * roll
        } else if bucket < WIDE_SHARE {
            towardWeight = 0.58
            speed = 2.4 + 0.8 * roll
        } else {
            towardWeight = 0.32
            speed = 2.0 + 0.9 * roll
        }
        let sidewaysWeight = 1 - towardWeight

        var sideSign: Float = side < 0 ? -1 : 1
        let awayX = ballX - handlerX
        let awayZ = ballZ - handlerZ
        if ((-towardZ * sideSign) * awayX + (towardX * sideSign) * awayZ) < 0 { sideSign = -sideSign }
        let sidewaysX = -towardZ * sideSign
        let sidewaysZ = towardX * sideSign

        let mixX = towardX * towardWeight + sidewaysX * sidewaysWeight
        let mixZ = towardZ * towardWeight + sidewaysZ * sidewaysWeight
        let mixLength = ksqrt(mixX * mixX + mixZ * mixZ)
        return Knock(mixX / mixLength * speed, DOWN_SPEED, mixZ / mixLength * speed)
    }

    /// Kotlin positional call form `StealKnock.knock(ballX, ballZ, handlerX, handlerZ, stealerX, stealerZ, bucket,
    /// speedRoll, side)`.
    static func knock(_ ballX: Float, _ ballZ: Float, _ handlerX: Float, _ handlerZ: Float, _ stealerX: Float,
                      _ stealerZ: Float, _ bucket: Float, _ speedRoll: Float, _ side: Float) -> Knock {
        return knock(ballX: ballX, ballZ: ballZ, handlerX: handlerX, handlerZ: handlerZ, stealerX: stealerX,
                     stealerZ: stealerZ, bucket: bucket, speedRoll: speedRoll, side: side)
    }

    /** How old a knocked ball must be before this player may take it. */
    static func claimDelayS(lostTheBall: Bool) -> Float {
        return lostTheBall ? STRIPPED_CLAIM_DELAY_S : STEALER_CLAIM_DELAY_S
    }

    /** Whether a player may take a knocked ball [ageS] seconds old; [lostTheBall]: they were dribbling it. */
    static func mayClaim(ageS: Float, lostTheBall: Bool) -> Bool { return ageS >= claimDelayS(lostTheBall: lostTheBall) }

    // Kotlin positional call forms.
    static func claimDelayS(_ lostTheBall: Bool) -> Float { return claimDelayS(lostTheBall: lostTheBall) }
    static func mayClaim(_ ageS: Float, _ lostTheBall: Bool) -> Bool { return mayClaim(ageS: ageS, lostTheBall: lostTheBall) }
}
