import Foundation

// Port of game/InboundRules.kt (Android 26e145b; new in ae68165, 97f5327: the inbounder stands OUTSIDE_M = 1 m behind
// the line and waits up to MAX_RECEIVER_WAIT_MS = 2.5 s for the receiver; c8af690: choosePair and walks with
// courtWasCovered), statement by statement (Kotlin lines 1-199).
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
 * 4. [Phase.PASS] he passes it in; the catch starts the possession and the shot clock (24 s from the touch, as in
 *    basketball). Nobody may steal the inbound pass: the defence runs back to its half meanwhile.
 *
 * Who: on the person's team a computer teammate inbounds and the person's own player receives (the person only has to
 * be ready: [chooseInbounder]); on the computer's team the point guard receives.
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
    static func outside(_ x: Float, _ z: Float) -> Bool { return outside(x: x, z: z) }
    static func distanceM(_ ax: Float, _ az: Float, _ bx: Float, _ bz: Float) -> Float {
        return distanceM(ax: ax, az: az, bx: bx, bz: bz)
    }
}
