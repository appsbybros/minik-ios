import Foundation

// Port of game/InboundRules.kt (Android 01d5c69; new in ae68165, 97f5327: the inbounder stands OUTSIDE_M = 1 m behind
// the line and waits up to MAX_RECEIVER_WAIT_MS = 2.5 s for the receiver; c8af690: choosePair and walks with
// courtWasCovered; 4366215: the throw-in can be stolen, OPEN_RISK and chooseReceiver; 682bb08: the inbounder walks
// round the players in his way, IN_THE_WAY_M, PASS_BESIDE_M and wayRound), statement by statement (Kotlin lines
// 1-268; 1-199 at 26e145b).
// - Kotlin `object InboundRules` -> an enum with static members (`const val` -> `static let`, `Long` -> `Int64`);
//   `enum class Phase` -> a `String, KotlinEnum` enum; `data class Point` / `Spot` -> Hashable structs with the
//   Kotlin labels and their positional constructor forms.
// - Every function has the labelled form (the Kotlin parameter names) and the positional form. A Kotlin `IntArray`
//   result is `[Int]`, a `List<Float>` parameter `[Float]`.
// - Numbers: Float maths in the Kotlin operation order; `abs` on Float is Swift `abs`, kotlin.math.hypot on Float is
//   khypot, `coerceIn` is the AndroidKit one. `minByOrNull` is kMinBy (the first minimum).

/**
 * Putting the ball back in play in the team games (2x2, 3x3, league) after a basket or a whistle (owner's review
 * 2026-12-09, items 7.2 and 7.3).
 *
 * 7.3: "After the opponents score, the ball should restart from behind the basket, as in a proper inbound sequence,
 * rather than suddenly appearing in the hands of a player already inside the court... made basket -> ball retrieved
 * behind the end line -> visible inbound -> play resumes." 7.2: "A steal or other possession change must not make the
 * ball vanish without a readable transition."
 *
 * So the ball is never taken away: after a basket it falls through the net to the floor, after a whistle (24 seconds,
 * out of bounds, double dribble) the player who had it lets it drop. Then the team that gets the ball:
 * 1. [Phase.FETCH] the inbounder walks to the ball and picks it up;
 * 2. [Phase.STEP_OUT] he carries it out of bounds, to [Spot.inbounder]: behind the end line beside the basket after a
 *    basket ([afterBasket]), else the nearest point outside the lines ([afterWhistle]);
 * 3. [Phase.READY] he faces the court while the receiver comes to [Spot.receiver] (or a short moment passes);
 * 4. [Phase.PASS] he passes it in to the most open teammate ([chooseReceiver]); the catch starts the possession and the
 *    shot clock (24 s from the touch, as in basketball).
 *
 * The throw-in can be stolen, as in a real game (owner 2026-12-10): the pass goes through the same rule as every other
 * pass in the team game (TeamPassRules.interceptionChance: the defenders near the ball's path, their stealing, the
 * passer's passing and his aim). Meanwhile the defence guards as in a half-court possession after a whistle, and mostly
 * runs back after a basket (InboundDefense). A stolen or deflected throw-in is the defending team's ball at once, no
 * whistle; the clocks start at that touch too.
 *
 * Who: on the person's team a computer teammate inbounds and the person's own player is the usual receiver (the person
 * only has to be ready: [chooseInbounder]); on the computer's team the point guard. When the usual receiver is not open
 * the inbounder throws to the most open teammate instead ([chooseReceiver]).
 *
 * Positions are the team court's floor metres from the middle of the court (x sideways, z along the court, as
 * TripleShotWorldCoordinates.team); the court's lines are [TeamCourtFloor]. Pure rules for the iOS port.
 */
enum InboundRules {
    enum Phase: String, KotlinEnum {
        case FETCH
        case STEP_OUT
        case READY
        case PASS
    }

    /** The inbounder stands this far outside the line (floor metres). */
    static let OUTSIDE_M: Float = 1.0

    /**
     * Behind the end line he stands this far to the side of the basket's middle: clear of the basket's pole and its
     * base (ReboundPhysics.BASE_HALF_WIDTH 0.475 m, about 1 m behind the end line).
     */
    static let END_LINE_SIDE_M: Float = 1.7

    /** The receiver comes to this far inside the line ... */
    static let RECEIVE_IN_M: Float = 3.2

    /** ... and, after a basket, this much further to the side than the inbounder (a short pass, away from the pole). */
    static let RECEIVE_SIDE_M: Float = 1.1

    /** A thrown-in spot on a sideline stays this far from the end lines (no throw-in from the corner). */
    static let CORNER_KEEP_M: Float = 1.2

    /** A dead ball this close to an end line (floor metres) is thrown in from that end line, otherwise from a sideline. */
    static let END_LINE_ZONE_M: Float = 1.8

    /** The inbounder takes the ball when his feet are this close to it ... */
    static let PICK_UP_M: Float = 0.75

    /** ... and it is no higher than this (the ball's centre, metres): he waits for a bouncing ball to come down. */
    static let PICK_UP_HEIGHT_M: Float = 1.1

    /**
     * The inbounder walks to the ball and then to the throw-in spot when the two walks together are at most this long
     * (floor metres). Longer (the knowledge question gave the ball back to the team that scored, whose throw-in is at
     * the other end), the restart begins with him already at the spot holding the ball: the court was covered by the
     * question meanwhile.
     */
    static let MAX_WALK_M: Float = 11

    /** A dead ball rolling away stops this far outside the lines (against the crowd), so it can be fetched. */
    static let BALL_STOP_OUTSIDE_M: Float = 1.3

    /** He has reached the throw-in spot this close to it. */
    static let AT_SPOT_M: Float = 0.3

    /** A short beat at the spot (facing the court) before the pass, so the throw-in reads. */
    static let READY_BEAT_MS: Int64 = 350

    /** The receiver is ready this close to his spot ... */
    static let RECEIVER_READY_M: Float = 1.0

    /** ... but the pass waits for him at most this long; then it goes to where he is. */
    static let MAX_RECEIVER_WAIT_MS: Int64 = 2500

    /** A walk (to the ball or to the spot) that takes longer than this, blocked by other bodies, is finished at once. */
    static let GIVE_UP_MS: Int64 = 4500

    /** A floor point (metres from the middle of the court). */
    struct Point: Hashable {
        var x: Float
        var z: Float

        init(x: Float, z: Float) {
            self.x = x
            self.z = z
        }

        /// Kotlin positional constructor form `Point(x, z)`.
        init(_ x: Float, _ z: Float) {
            self.init(x: x, z: z)
        }
    }

    /** Where the inbounder throws from and where the receiver catches. */
    struct Spot: Hashable {
        var inbounder: Point
        var receiver: Point

        init(inbounder: Point, receiver: Point) {
            self.inbounder = inbounder
            self.receiver = receiver
        }

        /// Kotlin positional constructor form `Spot(inbounder, receiver)`.
        init(_ inbounder: Point, _ receiver: Point) {
            self.init(inbounder: inbounder, receiver: receiver)
        }
    }

    /**
     * After a basket: behind the end line of the basket at [ringZ] (the scored-on team's own basket, signed: about
     * -7.7 for the far basket, +7.7 for the near one), on the side [side] (negative = left, else right).
     */
    static func afterBasket(ringZ: Float, side: Float) -> Spot {
        let dir: Float = ringZ < 0 ? -1 : 1
        let s: Float = side < 0 ? -1 : 1
        let lineZ = dir * TeamCourtFloor.END_LINE_M
        return Spot(
            inbounder: Point(s * END_LINE_SIDE_M, lineZ + dir * OUTSIDE_M),
            receiver: Point(s * (END_LINE_SIDE_M + RECEIVE_SIDE_M), lineZ - dir * RECEIVE_IN_M)
        )
    }

    /**
     * After a whistle with the dead ball at ([ballX], [ballZ]): the nearest point outside the lines. Near an end line
     * (within [END_LINE_ZONE_M]) that end line, beside the basket rather than behind it; elsewhere the nearer sideline,
     * kept out of the corners.
     */
    static func afterWhistle(ballX: Float, ballZ: Float) -> Spot {
        let endLine = TeamCourtFloor.END_LINE_M
        let sideline = TeamCourtFloor.SIDELINE_M
        let toEnd = endLine - abs(ballZ)
        let sideOf: Float = ballX < 0 ? -1 : 1
        if toEnd <= END_LINE_ZONE_M {
            let dir: Float = ballZ < 0 ? -1 : 1
            let x = sideOf * abs(ballX).coerceIn(END_LINE_SIDE_M, sideline - CORNER_KEEP_M)
            return Spot(
                inbounder: Point(x, dir * (endLine + OUTSIDE_M)),
                receiver: Point(x - sideOf * RECEIVE_SIDE_M, dir * (endLine - RECEIVE_IN_M))
            )
        }
        let z = ballZ.coerceIn(-(endLine - CORNER_KEEP_M), endLine - CORNER_KEEP_M)
        return Spot(
            inbounder: Point(sideOf * (sideline + OUTSIDE_M), z),
            receiver: Point(sideOf * (sideline - RECEIVE_IN_M), z)
        )
    }

    /**
     * The inbounder: of the team's players ([distancesToBallM], floor metres to the ball), the nearest one that is not
     * [receiverIndex] (the receiver). Returns the index, or [receiverIndex] when the team has nobody else.
     */
    static func chooseInbounder(distancesToBallM: [Float], receiverIndex: Int) -> Int {
        var best = -1
        for i in distancesToBallM.indices {
            if i == receiverIndex { continue }
            if best < 0 || distancesToBallM[i] < distancesToBallM[best] { best = i }
        }
        return best < 0 ? receiverIndex : best
    }

    /**
     * Who throws in and who catches, as indexes into [distancesToBallM] (each player's floor metres to the ball): the
     * nearest player throws and [preferredReceiver] catches. When the receiver is not fixed ([receiverFixed] false: the
     * computer's team, whose point guard usually brings the ball up) and the preferred receiver is himself the nearest,
     * he throws and the next nearest catches, so nobody has to cross the court to the ball. The person's player
     * ([receiverFixed] true) always catches. Returns [inbounder, receiver].
     */
    static func choosePair(distancesToBallM: [Float], preferredReceiver: Int, receiverFixed: Bool) -> [Int] {
        if receiverFixed || distancesToBallM.count < 2 {
            return [chooseInbounder(distancesToBallM: distancesToBallM, receiverIndex: preferredReceiver), preferredReceiver]
        }
        let nearest = Array(distancesToBallM.indices).kMinBy { distancesToBallM[$0] } ?? preferredReceiver
        if nearest != preferredReceiver { return [nearest, preferredReceiver] }
        return [nearest, chooseInbounder(distancesToBallM: distancesToBallM, receiverIndex: nearest)]
    }

    /**
     * A teammate is open for the throw-in when the pass to him would be stolen at most this often (the most likely
     * defender's chance by the normal pass rule, TeamPassRules.interceptionChance, for a clean pass): about a defender
     * 1 m off the ball's path. A defender in the path (a denial) gives about 0.05 to 0.15.
     */
    static let OPEN_RISK: Float = 0.03

    /**
     * Who catches the throw-in, as an index into [risks]: for each player of the inbounding team, the chance the pass to
     * him would be stolen (the normal pass rule; the [inbounder]'s own entry is ignored). The usual receiver
     * [preferred] (the person's own player on the person's team, the point guard on the computer's) when he is open
     * ([OPEN_RISK]); otherwise the most open teammate (a computer inbounder looks for an open player), the usual
     * receiver on a tie. Returns [preferred] when there is nobody else.
     */
    static func chooseReceiver(risks: [Float], preferred: Int, inbounder: Int) -> Int {
        // Kotlin `preferred in risks.indices && preferred != inbounder`.
        let preferredOk = preferred >= 0 && preferred < risks.count && preferred != inbounder
        if preferredOk && risks[preferred] <= OPEN_RISK { return preferred }
        var best = preferredOk ? preferred : -1
        for i in risks.indices {
            if i == inbounder { continue }
            if best < 0 || risks[i] < risks[best] { best = i }
        }
        return best < 0 ? preferred : best
    }

    /**
     * Does the inbounder walk to the ball and then to the spot, or start at the spot with the ball? He always walks
     * while the court is in view (nobody jumps across the court); only when a question covered the court
     * ([courtWasCovered]) and the walk would be longer than [MAX_WALK_M] does he start at the spot.
     */
    static func walks(inbounderToBallM: Float, ballToSpotM: Float, courtWasCovered: Bool) -> Bool {
        return !courtWasCovered || inbounderToBallM + ballToSpotM <= MAX_WALK_M
    }

    /** May the inbounder pick the ball up: his feet [feetToBallM] from it, its centre [ballHeightM] above the floor. */
    static func mayPickUp(feetToBallM: Float, ballHeightM: Float) -> Bool {
        return feetToBallM <= PICK_UP_M && ballHeightM <= PICK_UP_HEIGHT_M
    }

    /** Where a dead ball at ([x], [z]) is drawn and fetched: at most [BALL_STOP_OUTSIDE_M] outside the lines. */
    static func keepNearCourt(x: Float, z: Float) -> Point {
        let maxX = TeamCourtFloor.SIDELINE_M + BALL_STOP_OUTSIDE_M
        let maxZ = TeamCourtFloor.END_LINE_M + BALL_STOP_OUTSIDE_M
        return Point(x.coerceIn(-maxX, maxX), z.coerceIn(-maxZ, maxZ))
    }

    /**
     * The next phase. [msInPhase]: how long the current phase has run; [inbounderToBallM], [inbounderToSpotM] and
     * [receiverToSpotM]: floor metres now; [ballHeightM]: the dead ball's centre above the floor.
     */
    static func next(phase: Phase, msInPhase: Int64, inbounderToBallM: Float, ballHeightM: Float, inbounderToSpotM: Float,
                     receiverToSpotM: Float) -> Phase {
        switch phase {
        case .FETCH:
            return mayPickUp(feetToBallM: inbounderToBallM, ballHeightM: ballHeightM) || msInPhase >= GIVE_UP_MS
                ? Phase.STEP_OUT : Phase.FETCH
        case .STEP_OUT:
            return inbounderToSpotM <= AT_SPOT_M || msInPhase >= GIVE_UP_MS ? Phase.READY : Phase.STEP_OUT
        case .READY:
            return msInPhase >= READY_BEAT_MS && (receiverToSpotM <= RECEIVER_READY_M || msInPhase >= MAX_RECEIVER_WAIT_MS)
                ? Phase.PASS : Phase.READY
        case .PASS:
            return Phase.PASS
        }
    }

    /** A body nearer than this to the inbounder's straight way (floor metres; two bodies' gap is 0.88 m) is in the way ... */
    static let IN_THE_WAY_M: Float = 0.95

    /** ... and he passes it this far to its side. */
    static let PASS_BESIDE_M: Float = 1.1

    /**
     * Where the inbounder walks now on his way from [walker] to [target] (the ball, then the throw-in spot), past the
     * other players' feet [bodies] (owner 2026-12-10: on a sideline throw-in the receiver's catch spot, and now his
     * denying defender, stand right on the straight way out, and the inbounder stayed stuck against them until
     * [GIVE_UP_MS]): the target itself, or, when a body ahead is in the way ([IN_THE_WAY_M]), a point beside the
     * nearest such body ([PASS_BESIDE_M]) on the side of the way it is not on. A body on the target itself is ignored.
     */
    static func wayRound(walker: Point, target: Point, bodies: [Point]) -> Point {
        let dx: Float = target.x - walker.x
        let dz: Float = target.z - walker.z
        let len = khypot(dx, dz)
        if len < 0.001 { return target }
        let ux: Float = dx / len
        let uz: Float = dz / len
        var nearest = -1
        var nearestAlong: Float = 0
        var nearestSide: Float = 0
        for i in bodies.indices {
            let bx: Float = bodies[i].x - walker.x
            let bz: Float = bodies[i].z - walker.z
            let along: Float = bx * ux + bz * uz
            // The left of the way is (-uz, ux).
            let side: Float = bx * -uz + bz * ux
            if along <= 0 || along >= len - AT_SPOT_M || abs(side) >= IN_THE_WAY_M { continue }
            if nearest < 0 || along < nearestAlong {
                nearest = i
                nearestAlong = along
                nearestSide = side
            }
        }
        if nearest < 0 { return target }
        let pass: Float = nearestSide >= 0 ? -PASS_BESIDE_M : PASS_BESIDE_M
        let x: Float = bodies[nearest].x - uz * pass
        let z: Float = bodies[nearest].z + ux * pass
        return Point(x, z)
    }

    /** Is the point ([x], [z]) outside the court's lines? */
    static func outside(x: Float, z: Float) -> Bool {
        return abs(x) > TeamCourtFloor.SIDELINE_M || abs(z) > TeamCourtFloor.END_LINE_M
    }

    /** Floor metres between two points. */
    static func distanceM(ax: Float, az: Float, bx: Float, bz: Float) -> Float { return khypot(ax - bx, az - bz) }

    /// Kotlin positional call forms.
    static func afterBasket(_ ringZ: Float, _ side: Float) -> Spot { return afterBasket(ringZ: ringZ, side: side) }
    static func afterWhistle(_ ballX: Float, _ ballZ: Float) -> Spot { return afterWhistle(ballX: ballX, ballZ: ballZ) }
    static func chooseInbounder(_ distancesToBallM: [Float], _ receiverIndex: Int) -> Int {
        return chooseInbounder(distancesToBallM: distancesToBallM, receiverIndex: receiverIndex)
    }
    static func choosePair(_ distancesToBallM: [Float], _ preferredReceiver: Int, _ receiverFixed: Bool) -> [Int] {
        return choosePair(distancesToBallM: distancesToBallM, preferredReceiver: preferredReceiver, receiverFixed: receiverFixed)
    }
    static func chooseReceiver(_ risks: [Float], _ preferred: Int, _ inbounder: Int) -> Int {
        return chooseReceiver(risks: risks, preferred: preferred, inbounder: inbounder)
    }
    static func walks(_ inbounderToBallM: Float, _ ballToSpotM: Float, _ courtWasCovered: Bool) -> Bool {
        return walks(inbounderToBallM: inbounderToBallM, ballToSpotM: ballToSpotM, courtWasCovered: courtWasCovered)
    }
    static func mayPickUp(_ feetToBallM: Float, _ ballHeightM: Float) -> Bool {
        return mayPickUp(feetToBallM: feetToBallM, ballHeightM: ballHeightM)
    }
    static func keepNearCourt(_ x: Float, _ z: Float) -> Point { return keepNearCourt(x: x, z: z) }
    static func next(_ phase: Phase, _ msInPhase: Int64, _ inbounderToBallM: Float, _ ballHeightM: Float,
                     _ inbounderToSpotM: Float, _ receiverToSpotM: Float) -> Phase {
        return next(phase: phase, msInPhase: msInPhase, inbounderToBallM: inbounderToBallM, ballHeightM: ballHeightM,
                    inbounderToSpotM: inbounderToSpotM, receiverToSpotM: receiverToSpotM)
    }
    static func wayRound(_ walker: Point, _ target: Point, _ bodies: [Point]) -> Point {
        return wayRound(walker: walker, target: target, bodies: bodies)
    }
    static func outside(_ x: Float, _ z: Float) -> Bool { return outside(x: x, z: z) }
    static func distanceM(_ ax: Float, _ az: Float, _ bx: Float, _ bz: Float) -> Float {
        return distanceM(ax: ax, az: az, bx: bx, bz: bz)
    }
}
