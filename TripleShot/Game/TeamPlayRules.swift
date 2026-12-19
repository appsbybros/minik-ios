import Foundation

// Port of game/TeamPlayRules.kt (Android b0a04a9, new in 7509fd9 / e62a875 / ebe77d5 / 8aa3529 / 0260a47; d01feaf: the
// human's steal chance is StealOdds; 780eaf2: it takes the Defender level, StealOdds.personReachChance),
// statement by statement: TeamStealRules, TeamPassRules, PassLookRules, TeamDunkRules and AlleyOopRules.
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels (DESIGN 2.1), and
// every function also has its Kotlin positional call form. `enum class` = `String, KotlinEnum` enums. A Kotlin
// `Pair<Float, Float>` result is a `(first: Float, second: Float)` tuple (as MoveTrail.velocity), `FloatArray` is
// `[Float]` and `Long` is `Int64`.
// Numbers: Float maths in the Kotlin operation order (long expressions are split into sequential Float statements,
// never reassociated); `Int * Float` converts the Int first; `Float / Long` converts the Long first;
// kotlin.math.hypot on Float goes through khypot (computed in Double like the JVM).

/*
 * Team game (2v2 / 3v3) rules from the owner's feedback of 2026-12-01: stealing, pass targeting and accuracy,
 * the passer's picture, dunks and alley-oops. Everything here is plain maths on numbers the court view passes in
 * (floor metres, screen dp, milliseconds, 0..100 ratings), so the iOS port can copy it statement by statement.
 */

/**
 * The human steals in team games (owner: "I try to tap the ball to steal but the player doesn't do anything").
 * Tapping the ball or the player holding it sends the controlled defender to the ball: a reach at once when it is
 * close enough, otherwise a run toward it and the reach as soon as it is in range.
 */
enum TeamStealRules {
    /** A reach for the ball is possible from this far (floor metres between the two players). */
    static let REACH_M: Float = 1.55
    /** The run toward the ball gives up after this long (the handler got away). */
    static let CHASE_MAX_MS: Int64 = 2600
    /** Bodies never come closer than this (the court view's collision gap). */
    static let BODY_GAP_M: Float = 0.88
    /** The reach carries the defender up to this far toward the ball... */
    static let LUNGE_M: Float = 0.35
    /** ...in this long. */
    static let LUNGE_MS: Int64 = 200
    /** No second reach before this (the existing human retry wait). */
    static let RETRY_MS: Int64 = 650

    enum ChaseStep: String, KotlinEnum {
        case RUN
        case REACH
        case GIVE_UP
    }

    /** What the defender does this frame of a run toward the ball. */
    static func chaseStep(distanceM: Float, elapsedMs: Int64) -> ChaseStep {
        if distanceM <= REACH_M { return ChaseStep.REACH }
        if elapsedMs >= CHASE_MAX_MS { return ChaseStep.GIVE_UP }
        return ChaseStep.RUN
    }

    /** Players closer than this to the straight line of the run are stepped around. */
    static let AVOID_M: Float = 1.7

    /**
     * Direction of the run to the ball in floor metres (unit vector x, z): straight at the handler, bent around
     * any other body in the way so a player standing between them does not stop the run.
     * [toTargetXM]/[toTargetZM]: from the runner to the handler. [obstaclesXZ]: other players, relative to the
     * runner, as x0, z0, x1, z1, ...
     */
    static func runDirection(toTargetXM: Float, toTargetZM: Float, obstaclesXZ: [Float]) -> (first: Float, second: Float) {
        let len = khypot(toTargetXM, toTargetZM)
        if len < 0.001 { return (first: 0, second: 0) }
        let ux = toTargetXM / len
        let uz = toTargetZM / len
        var dx = ux
        var dz = uz
        var i = 0
        while i + 1 < obstaclesXZ.count {
            let ox = obstaclesXZ[i]
            let oz = obstaclesXZ[i + 1]
            i += 2
            let ahead: Float = ox * ux + oz * uz
            if ahead <= 0 || ahead >= len { continue }
            // Signed sideways distance of the body from the straight line.
            let side: Float = ox * -uz + oz * ux
            if abs(side) >= AVOID_M { continue }
            let near: Float = (AVOID_M - abs(side)) / AVOID_M
            let along: Float = 1 - (ahead / (len + 0.001)) * 0.5
            let weight: Float = near * along * 1.4
            // Step to the other side of the body (a body exactly on the line: pass on its left).
            let away: Float = side > 0 ? -1 : 1
            dx += -uz * away * weight
            dz += ux * away * weight
        }
        let out = khypot(dx, dz)
        return out < 0.001 ? (first: ux, second: uz) : (first: dx / out, second: dz / out)
    }

    /** How far the reach carries the defender toward the ball: never into the ball handler's body. */
    static func lungeM(distanceM: Float) -> Float {
        return (distanceM - BODY_GAP_M - 0.02).coerceIn(0, LUNGE_M)
    }

    /**
     * Success chance of the human's reach: the person's character's Stealing against the handler's Ball handling
     * (StealOdds, owner 2026-12-03), with the share of reaches that get a hand on the ball set by the Defender level
     * (StealOdds.personReachShare: Normal as before, Tough harder, Easy easier).
     */
    static func humanStealChance(stealing: Int, handlerBallHandling: Int,
                                 level: DefenseLevel = DefenseLevel.NORMAL) -> Float {
        return StealOdds.personReachChance(stealing, handlerBallHandling, level)
    }

    /// Kotlin positional call forms.
    static func chaseStep(_ distanceM: Float, _ elapsedMs: Int64) -> ChaseStep {
        return chaseStep(distanceM: distanceM, elapsedMs: elapsedMs)
    }
    static func runDirection(_ toTargetXM: Float, _ toTargetZM: Float, _ obstaclesXZ: [Float]) -> (first: Float, second: Float) {
        return runDirection(toTargetXM: toTargetXM, toTargetZM: toTargetZM, obstaclesXZ: obstaclesXZ)
    }
    static func lungeM(_ distanceM: Float) -> Float { return lungeM(distanceM: distanceM) }
    static func humanStealChance(_ stealing: Int, _ handlerBallHandling: Int,
                                 _ level: DefenseLevel = DefenseLevel.NORMAL) -> Float {
        return humanStealChance(stealing: stealing, handlerBallHandling: handlerBallHandling, level: level)
    }
}

/**
 * Pass targeting and accuracy (owner, 2026-12-01): "if it's closer to the player than the basket it would try to
 * pass to said player ... the more my tap was closer to the player, the more chance it will get to its
 * destination, without going outside or being stolen. As for the bots ... their passing quality should determine
 * how close they 'tapped' to the player they wanted to pass".
 *
 * Distances of a press are measured on the screen in dp from the edge of a player's drawn body (0 on the body).
 */
enum TeamPassRules {
    /** A press further than this from every teammate's body keeps its old meaning (shot / finish). */
    static let MAX_TAP_OFFSET_DP: Float = 110
    /** A press on the body or this near it is a clean pass. */
    static let CLEAN_TAP_DP: Float = 12
    /** Every this many dp further from the body puts the ball one more metre off line. */
    static let DP_PER_METRE: Float = 45
    static let MAX_AIM_ERROR_M: Float = 3
    /** A defender this close to the ball's path can try to take it (floor metres). */
    static let INTERCEPT_REACH_M: Float = 1.25
    /** A ball this close to the receiver's hands is always held. */
    static let SURE_CATCH_M: Float = 0.30
    /** The receiver starts moving toward an off-line ball this long after it is thrown. */
    static let RECEIVER_REACT_MS: Int64 = 180

    /**
     * Which teammate a press passes to, or -1 when the press is not a pass. [toTeammatesDp]: from the press to each
     * teammate's body; [toOwnPlayerDp]: to the controlled player's own body; [toBasketDp]: to the rim. A press on a
     * teammate always passes; otherwise the nearest teammate wins when he is nearer than the basket and nearer than
     * the passer's own body (a press on or around your own player is still a shot) and within [MAX_TAP_OFFSET_DP].
     */
    static func passTarget(toTeammatesDp: [Float], toOwnPlayerDp: Float, toBasketDp: Float) -> Int {
        var best = -1
        for i in toTeammatesDp.indices where best < 0 || toTeammatesDp[i] < toTeammatesDp[best] { best = i }
        if best < 0 { return -1 }
        let d = toTeammatesDp[best]
        if d <= 0 { return best }
        if d > MAX_TAP_OFFSET_DP || d >= toBasketDp || d >= toOwnPlayerDp { return -1 }
        return best
    }

    /** How far off line (floor metres) the ball goes for a press [tapOffsetDp] from the receiver's body. */
    static func aimErrorM(tapOffsetDp: Float) -> Float {
        return ((tapOffsetDp - CLEAN_TAP_DP).coerceAtLeast(0) / DP_PER_METRE).coerceAtMost(MAX_AIM_ERROR_M)
    }

    /**
     * Where a computer passer "pressed": its passing quality (0..1) sets how far from the receiver's body.
     * [random01] is a uniform random number in 0..1; most passes land near the low end.
     */
    static func botTapOffsetDp(passing01: Float, random01: Float) -> Float {
        let r = random01.coerceIn(0, 1)
        return r * r * (1.12 - passing01.coerceIn(0, 1)) * 170
    }

    /** How far the receiver can reach for a ball (arms and a lean), by its catching skill 0..1. */
    static func catchReachM(catching01: Float) -> Float { return 0.55 + 0.35 * catching01.coerceIn(0, 1) }

    /** Chance the receiver holds a ball arriving [missM] from its hands; 0 beyond its reach. */
    static func catchChance(missM: Float, catching01: Float) -> Float {
        let reach = catchReachM(catching01: catching01)
        if missM > reach { return 0 }
        if missM <= SURE_CATCH_M { return 0.99 }
        let t: Float = (missM - SURE_CATCH_M) / (reach - SURE_CATCH_M)
        let spread: Float = 0.45 - 0.15 * catching01.coerceIn(0, 1)
        return (0.99 - t * spread).coerceIn(0.4, 0.99)
    }

    /**
     * Chance one defender takes the pass: its interception skill (0..1), how close it is to the ball's path
     * ([laneM], floor metres), how far off line the ball is ([aimErrorM]) and how good the passer is (0..1).
     * [levelScale] is the computer defense level's interception scale (1 for TOUGH).
     */
    static func interceptionChance(defenderSkill01: Float, laneM: Float, aimErrorM: Float, passing01: Float,
                                   levelScale: Float) -> Float {
        if laneM >= INTERCEPT_REACH_M { return 0 }
        let lane: Float = 1 - laneM.coerceAtLeast(0) / INTERCEPT_REACH_M
        let passRisk: Float = 0.22 * (1 - passing01.coerceIn(0, 1))
        let aimRisk: Float = 0.22 * aimErrorM.coerceIn(0, 2)
        let risk: Float = 0.10 + passRisk + aimRisk
        return (defenderSkill01.coerceIn(0, 1) * lane * risk * levelScale).coerceIn(0, 0.85)
    }

    /** Floor distance (metres) from a point to the ball's path from (0,0) to (endX,endZ), ignoring the first tenth. */
    static func laneDistanceM(pointXM: Float, pointZM: Float, endXM: Float, endZM: Float) -> Float {
        let len2: Float = endXM * endXM + endZM * endZM
        if len2 < 0.0001 { return khypot(pointXM, pointZM) }
        let t = ((pointXM * endXM + pointZM * endZM) / len2).coerceIn(0.1, 1)
        return khypot(pointXM - endXM * t, pointZM - endZM * t)
    }

    /// Kotlin positional call forms.
    static func passTarget(_ toTeammatesDp: [Float], _ toOwnPlayerDp: Float, _ toBasketDp: Float) -> Int {
        return passTarget(toTeammatesDp: toTeammatesDp, toOwnPlayerDp: toOwnPlayerDp, toBasketDp: toBasketDp)
    }
    static func aimErrorM(_ tapOffsetDp: Float) -> Float { return aimErrorM(tapOffsetDp: tapOffsetDp) }
    static func botTapOffsetDp(_ passing01: Float, _ random01: Float) -> Float {
        return botTapOffsetDp(passing01: passing01, random01: random01)
    }
    static func catchReachM(_ catching01: Float) -> Float { return catchReachM(catching01: catching01) }
    static func catchChance(_ missM: Float, _ catching01: Float) -> Float {
        return catchChance(missM: missM, catching01: catching01)
    }
    static func interceptionChance(_ defenderSkill01: Float, _ laneM: Float, _ aimErrorM: Float, _ passing01: Float,
                                   _ levelScale: Float) -> Float {
        return interceptionChance(defenderSkill01: defenderSkill01, laneM: laneM, aimErrorM: aimErrorM,
                                  passing01: passing01, levelScale: levelScale)
    }
    static func laneDistanceM(_ pointXM: Float, _ pointZM: Float, _ endXM: Float, _ endZM: Float) -> Float {
        return laneDistanceM(pointXM: pointXM, pointZM: pointZM, endXM: endXM, endZM: endZM)
    }
}

/**
 * Which way the passer's picture faces (owner, 2026-12-01): "in my half of the court usually a player won't pass
 * without looking" - in the passing team's own back half the passer always faces the pass. In the front court a
 * pass in the running direction faces it, and a pass against a sideways run keeps facing the run (a no-look fake).
 * The side pictures face right; LEFT means the mirrored side picture.
 */
enum PassLookRules {
    enum Look: String, KotlinEnum {
        case LEFT
        case RIGHT
        case AWAY_FROM_CAMERA
        case TOWARD_CAMERA
    }

    /** A sideways run at least this fast (floor metres per second) can carry a no-look pass. */
    static let RUN_MPS: Float = 1.2

    /** Facing the pass itself. [passDx]/[passDy]: from the passer to the receiver on the screen-shaped court. */
    static func toward(passDx: Float, passDy: Float) -> Look {
        if abs(passDx) > abs(passDy) * 0.92 { return passDx < 0 ? Look.LEFT : Look.RIGHT }
        if passDy < 0 { return Look.AWAY_FROM_CAMERA }
        return Look.TOWARD_CAMERA
    }

    /**
     * [runVxMps]/[runVzMps]: the passer's recent run in floor metres per second (x = sideways on the screen).
     * [inOwnBackHalf]: the passer stands in the half its team defends.
     */
    static func look(passDx: Float, passDy: Float, runVxMps: Float, runVzMps: Float, inOwnBackHalf: Bool) -> Look {
        let natural = toward(passDx: passDx, passDy: passDy)
        if inOwnBackHalf { return natural }
        let sidewaysRun = abs(runVxMps) >= RUN_MPS && abs(runVxMps) >= abs(runVzMps) * 0.75
        if !sidewaysRun { return natural }
        let sidewaysPass = abs(passDx) > abs(passDy) * 0.5
        let againstTheRun = (passDx < 0) != (runVxMps < 0)
        if sidewaysPass && againstTheRun { return runVxMps < 0 ? Look.LEFT : Look.RIGHT }
        return natural
    }

    /// Kotlin positional call forms.
    static func toward(_ passDx: Float, _ passDy: Float) -> Look { return toward(passDx: passDx, passDy: passDy) }
    static func look(_ passDx: Float, _ passDy: Float, _ runVxMps: Float, _ runVzMps: Float,
                     _ inOwnBackHalf: Bool) -> Look {
        return look(passDx: passDx, passDy: passDy, runVxMps: runVxMps, runVzMps: runVzMps,
                    inOwnBackHalf: inOwnBackHalf)
    }
}

/**
 * Dunks (owner, 2026-12-01): "if someone is free and running to the basket, either me or the other team, and he's
 * very close he should try and dunk." Before this, a dunk needed a 2 m/s run measured in the last half second (a
 * person lifting the finger to tap had usually stopped by then) and no defender within reach anywhere around - even
 * one trailing behind the dunker - so dunks were rare. Layups stay for players who are less free or further out.
 */
enum TeamDunkRules {
    /** Dunk ability: mostly the dunking rating, helped by the jump. */
    static func ability(dunking: Int, jumping: Int) -> Float {
        return dunking.coerceIn(0, 100).toFloat() * 0.7 + jumping.coerceIn(0, 100).toFloat() * 0.3
    }

    /** Players below this ability lay it up instead (e.g. BOB: dunking 45, jumping 62). */
    static let MIN_ABILITY: Float = 60
    /** A rim contest (0 = free, 1 = smothered) below this counts as free for a dunk. */
    static let FREE_MAX_CONTEST: Float = 0.6
    /** A computer player this close (floor metres) and free attacks the rim for a dunk at once. */
    static let VERY_CLOSE_M: Float = 2.8
    /** This close a free player dunks even from a standstill. */
    static let STANDING_DUNK_M: Float = 1.6
    /** A person's run toward the basket still counts this long after the finger stopped (to tap for the finish). */
    static let HUMAN_RUN_MEMORY_MS: Int64 = 900
    /** Cosine of the angle between the run and the basket for "running to the basket". */
    static let TOWARD_COS: Float = 0.55
    static let MOVING_MPS: Float = 1.2

    /**
     * How much one defender bothers a dunk: by its distance ([gapM]), its defence rating, and whether it is still
     * between the dunker and the rim. A defender already beaten (further from the rim than the dunker by more than
     * 0.4 m, i.e. trailing) counts only a third.
     */
    static func rimContest01(gapM: Float, defenderToRimM: Float, attackerToRimM: Float, defense: Int) -> Float {
        let raw = (1 - (gapM - 0.8) / 2.6).coerceIn(0, 1)
        let rating: Float = 0.55 + 0.45 * defense.coerceIn(0, 100).toFloat() / 100
        let trailing = defenderToRimM > attackerToRimM + 0.4
        let trailingScale: Float = trailing ? 0.35 : 1
        return (raw * rating * trailingScale).coerceIn(0, 1)
    }

    static func isFree(rimContest01: Float) -> Bool { return rimContest01 < FREE_MAX_CONTEST }

    /**
     * A computer player with the ball goes up for a dunk now: very close, free, able, and running to the rim (or
     * already right under it).
     */
    static func goesUpForDunk(distanceM: Float, towardCos: Float, speedMps: Float, ability: Float,
                              rimContest01: Float) -> Bool {
        if distanceM > VERY_CLOSE_M || ability < MIN_ABILITY || !isFree(rimContest01: rimContest01) { return false }
        if distanceM <= STANDING_DUNK_M { return true }
        return speedMps >= MOVING_MPS && towardCos >= TOWARD_COS
    }

    /** A player who pressed to shoot this close and free (and able) dunks even without a run. */
    static func standingDunk(distanceM: Float, ability: Float, rimContest01: Float) -> Bool {
        return distanceM <= STANDING_DUNK_M && ability >= MIN_ABILITY && isFree(rimContest01: rimContest01)
    }

    /// Kotlin positional call forms.
    static func ability(_ dunking: Int, _ jumping: Int) -> Float { return ability(dunking: dunking, jumping: jumping) }
    static func rimContest01(_ gapM: Float, _ defenderToRimM: Float, _ attackerToRimM: Float, _ defense: Int) -> Float {
        return rimContest01(gapM: gapM, defenderToRimM: defenderToRimM, attackerToRimM: attackerToRimM,
                            defense: defense)
    }
    static func isFree(_ rimContest01: Float) -> Bool { return isFree(rimContest01: rimContest01) }
    static func goesUpForDunk(_ distanceM: Float, _ towardCos: Float, _ speedMps: Float, _ ability: Float,
                              _ rimContest01: Float) -> Bool {
        return goesUpForDunk(distanceM: distanceM, towardCos: towardCos, speedMps: speedMps, ability: ability,
                             rimContest01: rimContest01)
    }
    static func standingDunk(_ distanceM: Float, _ ability: Float, _ rimContest01: Float) -> Bool {
        return standingDunk(distanceM: distanceM, ability: ability, rimContest01: rimContest01)
    }
}

/**
 * Alley-oops (owner, 2026-12-01): a cutter who got a screen sometimes (about 1 in 3 for the person's teammates,
 * less often for the computer team) goes up for an alley-oop; a lob that reaches the hands near the top of the jump
 * is caught in the air and slammed. Late, early or off-line, the ball misses and goes on into the
 * rebound physics (off the rim or glass, and out of bounds if it ends there). The person can also be
 * the finisher: run to the basket without the ball and press to jump; a teammate may lob it; a throw while still in
 * the air close to the rim is the alley-oop dunk.
 */
enum AlleyOopRules {
    /** About 1 in 3 of the person's teammates' cuts after a screen become an alley-oop try. */
    static let TEAMMATE_ATTEMPT_CHANCE: Float = 0.34
    /** The computer team runs them less often. */
    static let OPPONENT_ATTEMPT_CHANCE: Float = 0.16
    /** The ball reaching the hands this close to the top of the jump is a sure timing. */
    static let GOOD_WINDOW_MS: Int64 = 260
    /** Further from the top of the jump than this, the hands are not there: the ball misses. */
    static let LATE_LIMIT_MS: Int64 = 480
    /** A lob further off line than this (floor metres) cannot be reached. */
    static let MAX_AIM_ERROR_M: Float = 1.2
    static let MIN_FLIGHT_MS: Int64 = 550
    static let MAX_FLIGHT_MS: Int64 = 1300
    /** A person needs this long between seeing the call and passing (the call opens early enough for it). */
    static let REACTION_MS: Int64 = 450
    /** A person pressing to jump without the ball this close to the rim (floor metres) jumps at the rim. */
    static let LOB_JUMP_RANGE_M: Float = 2.6
    /** A ball caught in the air and thrown this close to the rim (floor metres) is an alley-oop dunk. */
    static let AIR_FINISH_RANGE_M: Float = 1.7

    static func attemptChance(personsTeam: Bool, practiceFocus: Bool) -> Float {
        if personsTeam && practiceFocus { return 1 }
        if personsTeam { return TEAMMATE_ATTEMPT_CHANCE }
        return OPPONENT_ATTEMPT_CHANCE
    }

    /** A lob goes up and drops into the hands above the rim, so it is slower than a pass. */
    static func lobFlightMs(distanceM: Float) -> Int64 {
        return (480 + distanceM.coerceAtLeast(0) * 75).toLong().coerceIn(MIN_FLIGHT_MS, MAX_FLIGHT_MS)
    }

    /** Thrown now, the lob arrives this many ms after the catcher's highest point (negative = early). */
    static func timingErrorMs(now: Int64, flightMs: Int64, apexAt: Int64) -> Int64 { return now + flightMs - apexAt }

    /** The pass would arrive while the hands are up there. */
    static func windowOpen(timingErrorMs: Int64) -> Bool { return abs(timingErrorMs) <= LATE_LIMIT_MS }

    /** Catching a lob in the air: hands, jump and finishing touch (0..1). */
    static func catcherSkill01(ballHandling: Int, jumping: Int, dunking: Int) -> Float {
        let sum: Float = ballHandling.toFloat() * 0.4 + jumping.toFloat() * 0.4 + dunking.toFloat() * 0.2
        return (sum / 100).coerceIn(0, 1)
    }

    /**
     * Chance the catcher holds the lob: 0 when it arrives outside the window or too far off line; otherwise the
     * passer's passing (0..1) and the catcher's skill (0..1), less for a timing near the window's edge or an
     * off-line ball.
     */
    static func catchChance(timingErrorMs: Int64, aimErrorM: Float, passing01: Float, catcher01: Float) -> Float {
        let t = abs(timingErrorMs)
        if t > LATE_LIMIT_MS || aimErrorM > MAX_AIM_ERROR_M { return 0 }
        let timing01: Float = t <= GOOD_WINDOW_MS ? 1
            : 1 - (t - GOOD_WINDOW_MS).toFloat() / (LATE_LIMIT_MS - GOOD_WINDOW_MS).toFloat()
        let aim01: Float = 1 - aimErrorM.coerceAtLeast(0) / MAX_AIM_ERROR_M
        let base: Float = 0.55 + 0.20 * passing01.coerceIn(0, 1) + 0.22 * catcher01.coerceIn(0, 1)
        let timingScale: Float = 0.35 + 0.65 * timing01
        let aimScale: Float = 0.4 + 0.6 * aim01
        return (base * timingScale * aimScale).coerceIn(0, 0.97)
    }

    /** Make chance of the slam after the catch, in percent: dunking, jump, and the defence at the rim. */
    static func finishPercent(dunking: Int, jumping: Int, rimContest01: Float) -> Int {
        let withDunk: Float = 60 + dunking.coerceIn(0, 100).toFloat() * 0.30
        let withJump: Float = withDunk + jumping.coerceIn(0, 100).toFloat() * 0.08
        let total: Float = withJump - rimContest01.coerceIn(0, 1) * 25
        return total.toInt().coerceIn(35, 97)
    }

    /** A computer passer's timing error: its passing quality sets the spread. [randomSigned] is in -1..1. */
    static func botTimingErrorMs(passing01: Float, randomSigned: Float) -> Int64 {
        return (randomSigned.coerceIn(-1, 1) * (1.05 - passing01.coerceIn(0, 1)) * 520).toLong()
    }

    /** How often a computer passer throws the lob when a teammate goes up for it ("sometimes"). */
    static func botLobChance(passing01: Float) -> Float {
        return (0.30 + 0.45 * passing01.coerceIn(0, 1)).coerceIn(0.2, 0.8)
    }

    static func airThrowIsAlleyOop(distanceToRimM: Float) -> Bool { return distanceToRimM <= AIR_FINISH_RANGE_M }

    /// Kotlin positional call forms.
    static func attemptChance(_ personsTeam: Bool, _ practiceFocus: Bool) -> Float {
        return attemptChance(personsTeam: personsTeam, practiceFocus: practiceFocus)
    }
    static func lobFlightMs(_ distanceM: Float) -> Int64 { return lobFlightMs(distanceM: distanceM) }
    static func timingErrorMs(_ now: Int64, _ flightMs: Int64, _ apexAt: Int64) -> Int64 {
        return timingErrorMs(now: now, flightMs: flightMs, apexAt: apexAt)
    }
    static func windowOpen(_ timingErrorMs: Int64) -> Bool { return windowOpen(timingErrorMs: timingErrorMs) }
    static func catcherSkill01(_ ballHandling: Int, _ jumping: Int, _ dunking: Int) -> Float {
        return catcherSkill01(ballHandling: ballHandling, jumping: jumping, dunking: dunking)
    }
    static func catchChance(_ timingErrorMs: Int64, _ aimErrorM: Float, _ passing01: Float, _ catcher01: Float) -> Float {
        return catchChance(timingErrorMs: timingErrorMs, aimErrorM: aimErrorM, passing01: passing01,
                           catcher01: catcher01)
    }
    static func finishPercent(_ dunking: Int, _ jumping: Int, _ rimContest01: Float) -> Int {
        return finishPercent(dunking: dunking, jumping: jumping, rimContest01: rimContest01)
    }
    static func botTimingErrorMs(_ passing01: Float, _ randomSigned: Float) -> Int64 {
        return botTimingErrorMs(passing01: passing01, randomSigned: randomSigned)
    }
    static func botLobChance(_ passing01: Float) -> Float { return botLobChance(passing01: passing01) }
    static func airThrowIsAlleyOop(_ distanceToRimM: Float) -> Bool {
        return airThrowIsAlleyOop(distanceToRimM: distanceToRimM)
    }
}
