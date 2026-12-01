import Foundation

// Port of game/TeamShotMechanics.kt (Android 69f01a4), statement by statement: TeamCourtMetres, TeamShotPlanner and
// TeamMovementRules. 0260a47: the dunk is decided by TeamDunkRules (dunk ability from dunking and jumping, the rim
// contest, no 2 m/s gate); `jumping` defaults to `dunking` like Kotlin's `jumping: Int = dunking` (Swift: `Int?`).
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels
// (DESIGN 2.1), and every function also has its Kotlin positional call form. `data class Plan` is a struct with the
// Kotlin defaults.
// Numbers: Float maths in the Kotlin operation order; `Long / Float` converts the Long first; kotlin.math.hypot/sqrt
// on Float go through khypot/ksqrt (computed in Double like the JVM); `Math.toDegrees(atan2(...))` is in Double.

/**
 * The team court (2v2 / 3v3 / league) measured in the 3D world's real metres.
 *
 * Team actors live in a 1672 x 941 "source" image space whose two axes are NOT the same size on the floor:
 * one source unit is 0.014 m sideways but 0.034 m in depth (TripleShotWorldCoordinates.team). Every
 * distance rule (shot zones, the 3-point line, layups, dunks, drift) is therefore converted to metres
 * first; source distances are never compared with each other for basketball rules.
 */
enum TeamCourtMetres {
    static let METRES_PER_SOURCE_X: Float = 0.014
    static let METRES_PER_SOURCE_Y: Float = 0.034

    static func metresX(sourceDx: Float) -> Float { return sourceDx * METRES_PER_SOURCE_X }
    static func metresZ(sourceDy: Float) -> Float { return sourceDy * METRES_PER_SOURCE_Y }
    static func sourceX(metresDx: Float) -> Float { return metresDx / METRES_PER_SOURCE_X }
    static func sourceY(metresDz: Float) -> Float { return metresDz / METRES_PER_SOURCE_Y }
    static func distance(sourceDx: Float, sourceDy: Float) -> Float {
        return khypot(metresX(sourceDx: sourceDx), metresZ(sourceDy: sourceDy))
    }

    /// Kotlin positional call forms.
    static func metresX(_ sourceDx: Float) -> Float { return metresX(sourceDx: sourceDx) }
    static func metresZ(_ sourceDy: Float) -> Float { return metresZ(sourceDy: sourceDy) }
    static func sourceX(_ metresDx: Float) -> Float { return sourceX(metresDx: metresDx) }
    static func sourceY(_ metresDz: Float) -> Float { return sourceY(metresDz: metresDz) }
    static func distance(_ sourceDx: Float, _ sourceDy: Float) -> Float {
        return distance(sourceDx: sourceDx, sourceDy: sourceDy)
    }

    /**
     * The painted 3-point line, as the player sees it on the floor, in metres from the middle of the basket,
     * sampled every 10 degrees from straight on (0 = toward mid-court) to along the baseline (90) and behind it.
     * Measured from the court photographs after the renderer's floor reprojection (TripleShotPremiumRenderer
     * mode 2), around the basket the 3D world draws. The painted arc is not a circle on these floors (about 4 m
     * straight on, 6.5-7.3 m in the corners) and the photographs are not quite symmetric, so each side
     * (world x below / above the basket) has its own table.
     */
    private static let SUNSET_PULSE_LEFT: [Float] = [4.03, 4.08, 4.15, 4.29, 4.45, 4.70, 5.01, 5.39, 5.90, 6.47, 6.89, 7.20]
    private static let SUNSET_PULSE_RIGHT: [Float] = [4.03, 4.10, 4.25, 4.43, 4.72, 5.05, 5.46, 6.02, 6.64, 7.31, 7.50, 7.60]
    private static let SUNSET_COVE_LEFT: [Float] = [5.20, 5.25, 5.35, 5.49, 5.61, 5.76, 5.93, 6.17, 6.34, 6.60, 6.85, 7.00]
    private static let SUNSET_COVE_RIGHT: [Float] = [5.20, 5.26, 5.37, 5.51, 5.67, 5.85, 6.05, 6.29, 6.49, 6.75, 7.00, 7.20]

    private static func table(courtId: String, left: Bool) -> [Float] {
        switch courtId {
        case "sunset_cove": return left ? SUNSET_COVE_LEFT : SUNSET_COVE_RIGHT
        // neon_tide is painted like sunset_pulse. neon_falls has no matching floor around its baskets,
        // so it uses the same line as the default court.
        default: return left ? SUNSET_PULSE_LEFT : SUNSET_PULSE_RIGHT
        }
    }

    /**
     * Distance of the painted 3-point line in the direction of the shooter.
     * [lateralM]: sideways offset from the basket (world x; negative = left); [towardCourtM]: offset from the
     * basket toward mid-court (positive in front of the basket, negative behind the backboard line).
     */
    static func threePointLineM(courtId: String, lateralM: Float, towardCourtM: Float) -> Float {
        let angle = mathToDegrees(atan2(abs(lateralM).toDouble(), towardCourtM.toDouble())).toFloat()
        let t = table(courtId: courtId, left: lateralM < 0)
        let position = (angle / 10).coerceIn(0, (t.count - 1).toFloat())
        let index = position.toInt().coerceAtMost(t.count - 2)
        let fraction = position - index.toFloat()
        return t[index] + (t[index + 1] - t[index]) * fraction
    }

    static func isThree(courtId: String, lateralM: Float, towardCourtM: Float) -> Bool {
        return AiShotPolicy.isThree(
            distanceM: khypot(lateralM, towardCourtM),
            threeLineM: threePointLineM(courtId: courtId, lateralM: lateralM, towardCourtM: towardCourtM)
        )
    }

    /// Kotlin positional call forms.
    static func threePointLineM(_ courtId: String, _ lateralM: Float, _ towardCourtM: Float) -> Float {
        return threePointLineM(courtId: courtId, lateralM: lateralM, towardCourtM: towardCourtM)
    }

    static func isThree(_ courtId: String, _ lateralM: Float, _ towardCourtM: Float) -> Bool {
        return isThree(courtId: courtId, lateralM: lateralM, towardCourtM: towardCourtM)
    }

    /** Inside this, a shot uses the inside (close-range) rating. */
    static let INSIDE_RANGE_M: Float = 2.2
}

/**
 * How a team-mode shot is taken, from the shooter's movement when the shot starts (owner, 2026-11-30):
 * standing jumps in place; running at the basket and close enough is a layup (two steps, "צעד וחצי");
 * close, free and a good dunker is a dunk; moving away is a fadeaway; any other direction drifts that way.
 */
enum TeamShotPlanner {
    enum Finish: String, KotlinEnum {
        case JUMP_SHOT
        case LAYUP
        case DUNK
        case FADEAWAY
        case DRIFT
    }

    /** Below this speed the shooter counts as standing. A walk is about 1.4 m/s, a run 4-5 m/s. */
    static let MOVING_MIN_MPS: Float = 1.2
    private static let RUN_MPS: Float = 4.5
    /** Cosine of the angle between the movement and the basket for "toward" / "away". */
    private static let TOWARD_COS: Float = 0.55
    static let LAYUP_RANGE_M: Float = 3.6
    /** This close, any approach that is not clearly away from the basket counts as going to the rim. */
    static let CLOSE_ANY_ANGLE_M: Float = 2.4
    static let DUNK_RANGE_M: Float = 3.4
    /** A dunk needs room: rim contest (0 = free, 1 = smothered) below this (TeamDunkRules.rimContest01). */
    static let DUNK_MAX_CONTEST: Float = TeamDunkRules.FREE_MAX_CONTEST
    /** Each layup/dunk step, about 0.7-0.9 m by speed, lasts this long. */
    static let STEP_MS: Int64 = 170
    /** Where a layup leaves the hand: this far from the middle of the rim. */
    static let LAYUP_RELEASE_FROM_RIM_M: Float = 0.75

    /// Kotlin `data class Plan` (value semantics; never mutated after it is made).
    struct Plan: Hashable {
        var finish: Finish
        /** Drift of the jump on the floor, in metres (x sideways, z depth), from take-off to landing. */
        var driftXM: Float
        var driftZM: Float
        /** Layup / dunk approach steps before the jump. */
        var steps: Int
        var stepLengthM: Float

        init(finish: Finish, driftXM: Float = 0, driftZM: Float = 0, steps: Int = 0, stepLengthM: Float = 0) {
            self.finish = finish
            self.driftXM = driftXM
            self.driftZM = driftZM
            self.steps = steps
            self.stepLengthM = stepLengthM
        }

        /// Kotlin positional constructor form `Plan(finish)`.
        init(_ finish: Finish) {
            self.init(finish: finish)
        }

        var autoRelease: Bool { return finish == Finish.LAYUP || finish == Finish.DUNK }
    }

    private static func speed01(speed: Float) -> Float {
        return ((speed - MOVING_MIN_MPS) / (RUN_MPS - MOVING_MIN_MPS)).coerceIn(0, 1)
    }

    /**
     * [toHoopXM]/[toHoopZM]: vector from the shooter to the basket in metres. [velXM]/[velZM]: the shooter's
     * recent movement in metres per second. [contest01]: 0 = free, 1 = smothered, at the rim (a trailing defender
     * counts little). [jumping]: the jump rating, which helps the dunk ability (TeamDunkRules.ability).
     */
    static func choose(
        toHoopXM: Float,
        toHoopZM: Float,
        velXM: Float,
        velZM: Float,
        dunking: Int,
        contest01: Float,
        allowDunk: Bool = true,
        jumping: Int? = nil
    ) -> Plan {
        let jump = jumping ?? dunking
        let distance = khypot(toHoopXM, toHoopZM)
        let speed = khypot(velXM, velZM)
        if speed < MOVING_MIN_MPS || distance < 0.01 { return Plan(finish: Finish.JUMP_SHOT) }
        let cos: Float = (velXM * toHoopXM + velZM * toHoopZM) / (speed * distance)
        let ux = velXM / speed
        let uz = velZM / speed
        let s01 = speed01(speed: speed)
        // Close to the rim, running past it at an angle still finishes at the rim (a side layup).
        let towardRim = cos >= TOWARD_COS || (distance <= CLOSE_ANY_ANGLE_M && cos >= -0.2)
        if towardRim {
            // Owner (2026-12-01): free and running to the rim, close: dunk. Any real run counts (no 2 m/s gate).
            if allowDunk && distance <= DUNK_RANGE_M &&
                TeamDunkRules.ability(dunking: dunking, jumping: jump) >= TeamDunkRules.MIN_ABILITY &&
                contest01 < DUNK_MAX_CONTEST {
                return Plan(finish: Finish.DUNK, steps: approachSteps(distance: distance),
                            stepLengthM: stepLength(distance: distance, speed01: s01, takeOffFromRimM: DUNK_REACH_M))
            }
            if distance <= LAYUP_RANGE_M {
                return Plan(finish: Finish.LAYUP, steps: approachSteps(distance: distance),
                            stepLengthM: stepLength(distance: distance, speed01: s01,
                                                    takeOffFromRimM: LAYUP_RELEASE_FROM_RIM_M + LAYUP_GLIDE_M))
            }
            // A running jumper toward the basket: it floats on a little.
            let drift: Float = 0.4 + 0.3 * s01
            return Plan(finish: Finish.DRIFT, driftXM: ux * drift, driftZM: uz * drift)
        }
        if cos <= -TOWARD_COS {
            let drift: Float = 0.5 + 0.4 * s01
            return Plan(finish: Finish.FADEAWAY, driftXM: ux * drift, driftZM: uz * drift)
        }
        let drift: Float = 0.4 + 0.3 * s01
        return Plan(finish: Finish.DRIFT, driftXM: ux * drift, driftZM: uz * drift)
    }

    /// Kotlin positional call form `choose(toX, toZ, vx, vz, dunking, contest)`.
    static func choose(_ toHoopXM: Float, _ toHoopZM: Float, _ velXM: Float, _ velZM: Float, _ dunking: Int,
                       _ contest01: Float, _ allowDunk: Bool = true, _ jumping: Int? = nil) -> Plan {
        return choose(toHoopXM: toHoopXM, toHoopZM: toHoopZM, velXM: velXM, velZM: velZM, dunking: dunking,
                      contest01: contest01, allowDunk: allowDunk, jumping: jumping)
    }

    /**
     * A computer player finishing at the rim, whatever its speed: a dunk when it is close, free and a good
     * dunker, otherwise a layup. Steps are shortened (or dropped) when it is already near the rim.
     */
    static func closeFinish(toHoopXM: Float, toHoopZM: Float, dunking: Int, contest01: Float,
                            jumping: Int? = nil) -> Plan {
        let jump = jumping ?? dunking
        let distance = khypot(toHoopXM, toHoopZM)
        if distance <= DUNK_RANGE_M && TeamDunkRules.ability(dunking: dunking, jumping: jump) >= TeamDunkRules.MIN_ABILITY &&
            contest01 < DUNK_MAX_CONTEST {
            return Plan(finish: Finish.DUNK, steps: approachSteps(distance: distance),
                        stepLengthM: stepLength(distance: distance, speed01: 0.5, takeOffFromRimM: DUNK_REACH_M))
        }
        return Plan(finish: Finish.LAYUP, steps: approachSteps(distance: distance),
                    stepLengthM: stepLength(distance: distance, speed01: 0.5,
                                            takeOffFromRimM: LAYUP_RELEASE_FROM_RIM_M + LAYUP_GLIDE_M))
    }

    /// Kotlin positional call form `closeFinish(toX, toZ, dunking, contest[, jumping])`.
    static func closeFinish(_ toHoopXM: Float, _ toHoopZM: Float, _ dunking: Int, _ contest01: Float,
                            _ jumping: Int? = nil) -> Plan {
        return closeFinish(toHoopXM: toHoopXM, toHoopZM: toHoopZM, dunking: dunking, contest01: contest01,
                           jumping: jumping)
    }

    /** The jump of a layup carries the shooter this far toward the rim. */
    static let LAYUP_GLIDE_M: Float = 0.45
    /** A dunk ends with the hand over the rim; the take-off is about this far from it. */
    static let DUNK_REACH_M: Float = 1.1

    private static func approachSteps(distance: Float) -> Int {
        if distance > 2.4 { return 2 }
        if distance > 1.5 { return 1 }
        return 0
    }

    /** 0.7-0.9 m by speed, shortened so the steps never run past the take-off spot. */
    private static func stepLength(distance: Float, speed01: Float, takeOffFromRimM: Float) -> Float {
        let steps = approachSteps(distance: distance)
        if steps == 0 { return 0 }
        let wanted: Float = 0.7 + 0.2 * speed01
        let room = ((distance - takeOffFromRimM) / steps.toFloat()).coerceAtLeast(0)
        return wanted.coerceAtMost(room)
    }

    // ---- Jump and flight physics: one gravity for bodies and the ball ----

    static let GRAVITY: Float = 9.8

    /** Highest point of a jump (or of a ball's arc above the straight line) that lasts [airMs]: g·T²/8. */
    static func apexHeightM(airMs: Int64) -> Float {
        let t = airMs.toFloat() / 1000
        return GRAVITY * t * t / 8
    }

    /** Air time of a jump that rises [heightM]: T = sqrt(8h/g). */
    static func airMsForHeight(heightM: Float) -> Int64 {
        return (ksqrt(8 * heightM.coerceAtLeast(0) / GRAVITY) * 1000).toLong()
    }

    /** Height above the take-off at [elapsedMs] of a jump lasting [airMs] (a gravity parabola). */
    static func jumpHeightM(elapsedMs: Int64, airMs: Int64) -> Float {
        if airMs <= 0 || elapsedMs <= 0 || elapsedMs >= airMs { return 0 }
        let t = elapsedMs.toFloat() / airMs.toFloat()
        return 4 * apexHeightM(airMs: airMs) * t * (1 - t)
    }

    /**
     * Ball flight time, like real basketball: a jump shot takes about 1.0 s close in and 1.35 s from three,
     * a layup about 0.6-0.8 s. The arc height follows from the same gravity (g·T²/8 above the straight line).
     */
    static func flightMs(finish: Finish, distanceM: Float) -> Int64 {
        switch finish {
        case .LAYUP: return (550 + distanceM * 120).toLong().coerceIn(600, 800)
        case .DUNK: return 170
        default: return (950 + distanceM * 60).toLong().coerceIn(1000, 1350)
        }
    }

    /** Extra height of the ball above the straight hand-to-rim line at progress [t01] of a [flightMs] flight. */
    static func arcLiftM(t01: Float, flightMs: Int64) -> Float {
        let t = t01.coerceIn(0, 1)
        let seconds = flightMs.toFloat() / 1000
        return GRAVITY * seconds * seconds / 2 * t * (1 - t)
    }

    /// Kotlin positional call forms.
    static func apexHeightM(_ airMs: Int64) -> Float { return apexHeightM(airMs: airMs) }
    static func airMsForHeight(_ heightM: Float) -> Int64 { return airMsForHeight(heightM: heightM) }
    static func jumpHeightM(_ elapsedMs: Int64, _ airMs: Int64) -> Float {
        return jumpHeightM(elapsedMs: elapsedMs, airMs: airMs)
    }
    static func flightMs(_ finish: Finish, _ distanceM: Float) -> Int64 {
        return flightMs(finish: finish, distanceM: distanceM)
    }
    static func arcLiftM(_ t01: Float, _ flightMs: Int64) -> Float { return arcLiftM(t01: t01, flightMs: flightMs) }
}

/** Speed rule for team mode: a computer player never runs faster than a person with the same ratings. */
enum TeamMovementRules {
    /** The speed scale the controlled player gets from a quiz boost. */
    static func humanScale(boost01: Float) -> Float { return 1 + boost01.coerceIn(0, 1) * 0.25 }

    /**
     * A computer player's speed scale: its wanted urgency ([travelScale], 0 = stand, 1 = full run),
     * never above full speed, with the same boost rule as the person.
     */
    static func aiScale(travelScale: Float, boost01: Float) -> Float {
        return travelScale.coerceIn(0, 1) * humanScale(boost01: boost01)
    }

    /** Top speed in metres per second, the same formula BasketballMovement.step uses. */
    static func topSpeedMps(speed: Int, agility: Int, scale: Float) -> Float {
        let speedPace: Float = speed.coerceIn(0, 100).toFloat() * 0.024
        let agilityPace: Float = agility.coerceIn(0, 100).toFloat() * 0.009
        return (2.2 + speedPace + agilityPace) * scale.coerceIn(0, 2)
    }

    /// Kotlin positional call forms.
    static func humanScale(_ boost01: Float) -> Float { return humanScale(boost01: boost01) }
    static func aiScale(_ travelScale: Float, _ boost01: Float) -> Float {
        return aiScale(travelScale: travelScale, boost01: boost01)
    }
    static func topSpeedMps(_ speed: Int, _ agility: Int, _ scale: Float) -> Float {
        return topSpeedMps(speed: speed, agility: agility, scale: scale)
    }
}
