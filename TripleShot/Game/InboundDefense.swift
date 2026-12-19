import Foundation

// Port of game/InboundDefense.kt (Android 01d5c69; new in 4366215, ca17c01: denyApproach, IN_FRONT_M, AROUND_M),
// statement by statement (Kotlin lines 1-126).
// - Kotlin `object InboundDefense` -> an enum with static members (`const val` -> `static let`); `enum class Job` -> a
//   `String, KotlinEnum` enum. Points are InboundRules.Point.
// - Every function has the labelled form (the Kotlin parameter names) and the positional form. A `List<Float>`
//   parameter is `[Float]`.
// - Numbers: Float maths in the Kotlin operation order; kotlin.math.hypot on Float is khypot, kotlin.math.min on Float
//   is kmin, `abs` on Float is Swift `abs`, `coerceIn` is the AndroidKit one.

/**
 * The defence during a throw-in in the team games (owner 2026-12-10: "I think in real game a throw-in can be stolen").
 * The throw-in pass goes through the normal pass rule (TeamPassRules.interceptionChance), so where the defenders stand
 * decides how often it is stolen. Until 2026-12-09 every defender simply ran back to his half.
 *
 * After a whistle (out of bounds, 24 seconds, double dribble) they guard as in a half-court possession, each his own man:
 * - [Job.DENY]: the receiver's defender stays with the receiver, in front of him, between him and the ball (a denial;
 *   coming from behind he goes round him, [denyApproach]);
 * - [Job.GUARD_INBOUNDER]: the inbounder's defender stands just inside the line, between him and the basket it protects
 *   (where an on-ball defender stands);
 * - [Job.MARK]: the others guard their men off the ball (TeamSpacing.offBallDefenderSpot, with the ball at the throw-in).
 * After a basket real teams mostly run back: only a defender already near the receiver's catch spot ([presser],
 * [PRESS_REACH_M]) picks him up and denies; the rest [Job.RETREAT] to their half as before.
 *
 * Points are the team court's floor metres from the middle of the court (InboundRules.Point). Pure rules for the iOS port.
 */
enum InboundDefense {
    enum Job: String, KotlinEnum {
        case DENY
        case GUARD_INBOUNDER
        case MARK
        case RETREAT
    }

    /** The denying defender stands this far from the receiver toward the ball (floor metres). */
    static let DENY_M: Float = 1.0

    /** The inbounder's defender stands this far from the inbounder toward the basket it protects (then inside the line). */
    static let GUARD_GAP_M: Float = 1.4

    /** A defender never steps out: he stays this far inside the lines. */
    static let STAY_IN_M: Float = 0.3

    /** After a basket, a defender this close to the receiver's catch spot when the inbound starts picks him up. */
    static let PRESS_REACH_M: Float = 3.5

    /**
     * What one defender does. [guardsReceiver] / [guardsInbounder]: his man is the receiver / the inbounder;
     * [presses]: he is the [presser] after a basket.
     */
    static func job(afterBasket: Bool, guardsReceiver: Bool, guardsInbounder: Bool, presses: Bool) -> Job {
        if afterBasket {
            return presses ? Job.DENY : Job.RETREAT
        }
        if guardsReceiver { return Job.DENY }
        if guardsInbounder { return Job.GUARD_INBOUNDER }
        return Job.MARK
    }

    /**
     * After a basket: which defender picks up the receiver, as an index into [distancesToCatchSpotM] (each defender's
     * floor metres to the receiver's catch spot): the nearest one within [PRESS_REACH_M], or -1 when nobody is that near.
     */
    static func presser(distancesToCatchSpotM: [Float]) -> Int {
        var best = -1
        for i in distancesToCatchSpotM.indices {
            if distancesToCatchSpotM[i] > PRESS_REACH_M { continue }
            if best < 0 || distancesToCatchSpotM[i] < distancesToCatchSpotM[best] { best = i }
        }
        return best
    }

    /**
     * The denial: [DENY_M] from the receiver toward the ball (at most halfway to it), kept inside the lines. [receiver]:
     * the receiver's feet now; [ball]: where the inbounder throws from.
     */
    static func denySpot(receiver: InboundRules.Point, ball: InboundRules.Point) -> InboundRules.Point {
        let dx: Float = ball.x - receiver.x
        let dz: Float = ball.z - receiver.z
        let d = khypot(dx, dz)
        if d < 0.001 { return keepInside(p: receiver) }
        let step = kmin(DENY_M, d * 0.5)
        let x: Float = receiver.x + dx / d * step
        let z: Float = receiver.z + dz / d * step
        return keepInside(p: InboundRules.Point(x, z))
    }

    /** The denying defender counts as in front of the receiver once he is this far toward the ball (floor metres) ... */
    static let IN_FRONT_M: Float = 0.5

    /** ... and until then goes round him this far to the side (more than two bodies' gap, 0.88 m, so he does not bump him). */
    static let AROUND_M: Float = 1.1

    /**
     * Where the denying [defender] heads now: the [denySpot] once he is in front of the [receiver] ([IN_FRONT_M] toward
     * the [ball]); before that a point beside the receiver on the defender's own side ([AROUND_M] off the line from the
     * receiver to the ball, [IN_FRONT_M] toward the ball), so a defender coming from behind goes round him instead of
     * walking into his back and staying there.
     */
    static func denyApproach(defender: InboundRules.Point, receiver: InboundRules.Point,
                             ball: InboundRules.Point) -> InboundRules.Point {
        let spot = denySpot(receiver: receiver, ball: ball)
        let bx: Float = ball.x - receiver.x
        let bz: Float = ball.z - receiver.z
        let bl = khypot(bx, bz)
        if bl < 0.001 { return spot }
        let ux: Float = bx / bl
        let uz: Float = bz / bl
        let dx: Float = defender.x - receiver.x
        let dz: Float = defender.z - receiver.z
        let along: Float = dx * ux + dz * uz
        if along >= IN_FRONT_M || bl < 2 * AROUND_M { return spot }
        // The side he is on: (-uz, ux) is the left of the line from the receiver to the ball.
        let leftness: Float = dx * -uz + dz * ux
        let side: Float = leftness < 0 ? -1 : 1
        let x: Float = receiver.x - uz * side * AROUND_M + ux * IN_FRONT_M
        let z: Float = receiver.z + ux * side * AROUND_M + uz * IN_FRONT_M
        return keepInside(p: InboundRules.Point(x, z))
    }

    /** The inbounder's defender: [GUARD_GAP_M] from the [inbounder] toward the basket it protects ([hoop]), inside the lines. */
    static func guardInbounderSpot(inbounder: InboundRules.Point, hoop: InboundRules.Point) -> InboundRules.Point {
        let dx: Float = hoop.x - inbounder.x
        let dz: Float = hoop.z - inbounder.z
        let d = khypot(dx, dz)
        if d < 0.001 { return keepInside(p: inbounder) }
        let x: Float = inbounder.x + dx / d * GUARD_GAP_M
        let z: Float = inbounder.z + dz / d * GUARD_GAP_M
        return keepInside(p: InboundRules.Point(x, z))
    }

    /** The point moved inside the court, [STAY_IN_M] from the lines (a point already that far inside is kept). */
    static func keepInside(p: InboundRules.Point) -> InboundRules.Point {
        let maxX: Float = TeamCourtFloor.SIDELINE_M - STAY_IN_M
        let maxZ: Float = TeamCourtFloor.END_LINE_M - STAY_IN_M
        return InboundRules.Point(p.x.coerceIn(-maxX, maxX), p.z.coerceIn(-maxZ, maxZ))
    }

    /** Is the point at least [STAY_IN_M] inside the lines (allowing a millimetre)? */
    static func inside(p: InboundRules.Point) -> Bool {
        let maxX: Float = TeamCourtFloor.SIDELINE_M - STAY_IN_M + 0.001
        let maxZ: Float = TeamCourtFloor.END_LINE_M - STAY_IN_M + 0.001
        return abs(p.x) <= maxX && abs(p.z) <= maxZ
    }

    /// Kotlin positional call forms.
    static func job(_ afterBasket: Bool, _ guardsReceiver: Bool, _ guardsInbounder: Bool, _ presses: Bool) -> Job {
        return job(afterBasket: afterBasket, guardsReceiver: guardsReceiver, guardsInbounder: guardsInbounder, presses: presses)
    }
    static func presser(_ distancesToCatchSpotM: [Float]) -> Int { return presser(distancesToCatchSpotM: distancesToCatchSpotM) }
    static func denySpot(_ receiver: InboundRules.Point, _ ball: InboundRules.Point) -> InboundRules.Point {
        return denySpot(receiver: receiver, ball: ball)
    }
    static func denyApproach(_ defender: InboundRules.Point, _ receiver: InboundRules.Point,
                             _ ball: InboundRules.Point) -> InboundRules.Point {
        return denyApproach(defender: defender, receiver: receiver, ball: ball)
    }
    static func guardInbounderSpot(_ inbounder: InboundRules.Point, _ hoop: InboundRules.Point) -> InboundRules.Point {
        return guardInbounderSpot(inbounder: inbounder, hoop: hoop)
    }
    static func keepInside(_ p: InboundRules.Point) -> InboundRules.Point { return keepInside(p: p) }
    static func inside(_ p: InboundRules.Point) -> Bool { return inside(p: p) }
}
