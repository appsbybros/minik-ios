import Foundation

// Port of game/OneOnOneShotPlan.kt (Android f5bc7f9), statement by statement.
// Kotlin `object OneOnOneShotPlan` -> an enum with static members; the data class `Plan` -> a struct whose memberwise
// initialiser keeps the Kotlin parameter names, plus the positional form (Kotlin positional constructor calls).
// Kotlin `Long` is Int64. Every function has the labelled form (the Kotlin parameter names) and the positional form.
// Float maths keeps Kotlin's operation order; kotlin.math `hypot` on Float is computed in Double (`khypot`),
// `maxOf` on Floats is `kmax`.

/**
 * What a 1-on-1 shot looks like, chosen from the shooter's movement at the moment the shot starts
 * (owner, 2026-11-30, items 6 and 7):
 * - standing: a jump shot in place;
 * - running at the basket and close enough: a layup (two quick steps, then a jump toward the rim);
 * - running at the basket, close, free and able to dunk: a dunk;
 * - moving away from the basket: a fadeaway (the jump drifts away while facing the basket);
 * - moving any other way: the jump drifts in that direction.
 *
 * Pure floor-metre logic (same axes as the presentation world: x to the right, z toward the camera,
 * measured from the middle of the basket). The court view turns the plan into smooth movement.
 */
enum OneOnOneShotPlan {
    enum Kind: String, KotlinEnum {
        case STILL_JUMPER
        case DRIFT_JUMPER
        case FADEAWAY
        case LAYUP
        case DUNK
    }

    struct Plan: Hashable {
        let kind: Kind
        /** Quick steps before the jump (layup: 2; dunk: 0-2; jump shots: 0). */
        let steps: Int
        /** Total floor travel of those steps, metres. */
        let approachX: Float
        let approachZ: Float
        /** Floor travel while in the air, metres (the dunk's air path is fitted to the rim by the view). */
        let driftX: Float
        let driftZ: Float

        init(kind: Kind, steps: Int, approachX: Float, approachZ: Float, driftX: Float, driftZ: Float) {
            self.kind = kind
            self.steps = steps
            self.approachX = approachX
            self.approachZ = approachZ
            self.driftX = driftX
            self.driftZ = driftZ
        }

        /// Kotlin positional constructor `Plan(kind, steps, approachX, approachZ, driftX, driftZ)`.
        init(_ kind: Kind, _ steps: Int, _ approachX: Float, _ approachZ: Float, _ driftX: Float, _ driftZ: Float) {
            self.init(kind: kind, steps: steps, approachX: approachX, approachZ: approachZ, driftX: driftX, driftZ: driftZ)
        }

        var isJumpShot: Bool { return kind == .STILL_JUMPER || kind == .DRIFT_JUMPER || kind == .FADEAWAY }
    }

    /** Below this speed (m/s, or 20% of the player's top speed) the shooter counts as standing. */
    static let STANDING_MPS: Float = 0.9
    /** Direction within about 57 degrees of the basket counts as "toward"; of the other way, "away". */
    static let TOWARD_DOT: Float = 0.55

    static let LAYUP_MAX_START_M: Float = 4.2
    static let LAYUP_MIN_START_M: Float = 0.8
    static let LAYUP_MIN_SPEED01: Float = 0.30
    static let LAYUP_TAKEOFF_M: Float = 1.9
    static let LAYUP_MAX_STEP_M: Float = 0.9
    static let LAYUP_AIR_DRIFT_M: Float = 0.45

    static let DUNK_MAX_START_M: Float = 3.6
    static let DUNK_MIN_START_M: Float = 0.9
    static let DUNK_MIN_SPEED01: Float = 0.50
    static let DUNK_MIN_ABILITY = 68
    /** With the lane itself open, a defender this far off the shooter still allows a dunk. */
    static let DUNK_MAX_CONTEST: Float = 0.45
    /** Take-off 1.5-2.2 m from the rim; the body then travels to the rim in the air. */
    static let DUNK_TAKEOFF_M: Float = 1.9

    static let FADE_MIN_M: Float = 0.5
    static let FADE_EXTRA_M: Float = 0.4
    static let DRIFT_MIN_M: Float = 0.4
    static let DRIFT_EXTRA_M: Float = 0.3
    /** A forward drift never carries the shooter closer than this to the middle of the basket. */
    static let MIN_RIM_GAP_M: Float = 1.0

    /** Step and air timings (ms). Jump shots use [ShotRelease]. */
    static let LAYUP_STEP_MS: Int64 = 170
    static let LAYUP_AIR_MS: Int64 = 560
    static let DUNK_STEP_MS: Int64 = 160
    static let DUNK_AIR_MS: Int64 = 720
    /** Fraction of the dunk's air time at which the hand is over the rim and pushes the ball through. */
    static let DUNK_CONTACT_T: Float = 0.56

    static func plan(
        dx: Float,
        dz: Float,
        vx: Float,
        vz: Float,
        speedCapMps: Float,
        dunkAbility: Int,
        laneOpen: Bool,
        contest01: Float
    ) -> Plan {
        let distance = khypot(dx, dz)
        let speed = khypot(vx, vz)
        let cap = speedCapMps.coerceAtLeast(0.1)
        let speed01 = (speed / cap).coerceIn(0, 1)
        if speed < kmax(STANDING_MPS, cap * 0.2) || distance < 0.05 {
            return Plan(Kind.STILL_JUMPER, 0, 0, 0, 0, 0)
        }
        let ux = -dx / distance
        let uz = -dz / distance
        let mx = vx / speed
        let mz = vz / speed
        let toward = mx * ux + mz * uz

        if toward >= TOWARD_DOT {
            let canDunk =
                distance >= DUNK_MIN_START_M && distance <= DUNK_MAX_START_M &&
                    speed01 >= DUNK_MIN_SPEED01 &&
                    laneOpen &&
                    contest01 <= DUNK_MAX_CONTEST &&
                    dunkAbility >= DUNK_MIN_ABILITY
            if canDunk {
                let approach = (distance - DUNK_TAKEOFF_M).coerceIn(0, 2 * LAYUP_MAX_STEP_M)
                let steps = approach <= 0.05 ? 0 : (approach > LAYUP_MAX_STEP_M ? 2 : 1)
                return Plan(Kind.DUNK, steps, ux * approach, uz * approach, 0, 0)
            }
            if distance >= LAYUP_MIN_START_M && distance <= LAYUP_MAX_START_M && speed01 >= LAYUP_MIN_SPEED01 {
                let approach = (distance - LAYUP_TAKEOFF_M).coerceIn(0, 2 * LAYUP_MAX_STEP_M)
                let takeoff = distance - approach
                let drift = LAYUP_AIR_DRIFT_M.coerceAtMost((takeoff - MIN_RIM_GAP_M).coerceAtLeast(0))
                return Plan(Kind.LAYUP, 2, ux * approach, uz * approach, ux * drift, uz * drift)
            }
            let drift = (DRIFT_MIN_M + DRIFT_EXTRA_M * speed01)
                .coerceAtMost((distance - MIN_RIM_GAP_M).coerceAtLeast(0))
            return Plan(Kind.DRIFT_JUMPER, 0, 0, 0, mx * drift, mz * drift)
        }

        if toward <= -TOWARD_DOT {
            // Away from the basket: half the run direction, half straight away, so the fade reads clearly.
            var ax = mx - ux
            var az = mz - uz
            let length = khypot(ax, az).coerceAtLeast(0.0001)
            ax /= length
            az /= length
            let drift = FADE_MIN_M + FADE_EXTRA_M * speed01
            return Plan(Kind.FADEAWAY, 0, 0, 0, ax * drift, az * drift)
        }

        let drift = DRIFT_MIN_M + DRIFT_EXTRA_M * speed01
        return Plan(Kind.DRIFT_JUMPER, 0, 0, 0, mx * drift, mz * drift)
    }

    /// Kotlin positional call form `OneOnOneShotPlan.plan(dx, dz, vx, vz, speedCapMps, dunkAbility, laneOpen, contest01)`.
    static func plan(
        _ dx: Float,
        _ dz: Float,
        _ vx: Float,
        _ vz: Float,
        _ speedCapMps: Float,
        _ dunkAbility: Int,
        _ laneOpen: Bool,
        _ contest01: Float
    ) -> Plan {
        return plan(
            dx: dx,
            dz: dz,
            vx: vx,
            vz: vz,
            speedCapMps: speedCapMps,
            dunkAbility: dunkAbility,
            laneOpen: laneOpen,
            contest01: contest01
        )
    }

    /**
     * How long the ball flies (owner: "too fast"; real basketball): a jump shot about 1.0 s from close
     * in to 1.35 s from three, a little more from very deep; a layup 0.6-0.8 s.
     */
    static func jumperFlightSeconds(horizontalDistanceM: Float) -> Float {
        let d = horizontalDistanceM.coerceAtLeast(0)
        if d <= 7 {
            return lerp(1.0, 1.35, ((d - 2) / 5).coerceIn(0, 1))
        } else {
            return lerp(1.35, 1.45, ((d - 7) / 3).coerceIn(0, 1))
        }
    }

    /// Kotlin positional call form `OneOnOneShotPlan.jumperFlightSeconds(distance)`.
    static func jumperFlightSeconds(_ horizontalDistanceM: Float) -> Float {
        return jumperFlightSeconds(horizontalDistanceM: horizontalDistanceM)
    }

    static func layupFlightSeconds(horizontalDistanceM: Float) -> Float {
        return lerp(0.6, 0.8, ((horizontalDistanceM - 0.6) / 1.8).coerceIn(0, 1))
    }

    /// Kotlin positional call form `OneOnOneShotPlan.layupFlightSeconds(distance)`.
    static func layupFlightSeconds(_ horizontalDistanceM: Float) -> Float {
        return layupFlightSeconds(horizontalDistanceM: horizontalDistanceM)
    }

    /**
     * The same top speed for a human-controlled and a computer player with the same Speed rating
     * (owner: "some of the bots' moves are too fast for a human"). Metres per second.
     */
    static func runSpeedCapMps(speedRating: Int) -> Float {
        return 3.5 + Float(speedRating.coerceIn(0, 100)) * 0.018
    }

    /// Kotlin positional call form `OneOnOneShotPlan.runSpeedCapMps(speedRating)`.
    static func runSpeedCapMps(_ speedRating: Int) -> Float {
        return runSpeedCapMps(speedRating: speedRating)
    }

    private static func lerp(_ a: Float, _ b: Float, _ t: Float) -> Float {
        return a + (b - a) * t
    }
}
