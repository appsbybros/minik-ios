import Foundation

// Port of game/TeamOffBallRules.kt (Android 35474fa, Kotlin lines 1-430; new in 90221c6; 4b59d71, bf28bdf, bfd07e6;
// d01feaf: the size rating instead of the old height rating; cf2dcd8: screenSpot, screenReachMs and the sprint from
// SCREEN_SPRINT_FROM_M; a864c05: screenTouches; a268ead: one screen at a time per team, MateScreen, screenSlotFree,
// mayScreen, keepsScreen, screenOverAt, SCREEN_HOLD_MS / SCREEN_CLEAR_MS, THREE_ON_THREE_SCREEN_EXTRA 0.10; f081296:
// keepsScreenTarget, a screen only for the ball handler; bb21382: askedScreenWaits, a long press waits during the
// pressed teammate's own set screen too), statement by statement.
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels (DESIGN 2.1), and
// every function also has its Kotlin positional call form. `enum class` = `String, KotlinEnum` enums (`Spot`'s
// constructor value is a computed property), `data class Guard` is a struct, `FloatArray` is `[Float]`, `Set<Move>`
// is `Set<Move>` (only ever tested for membership), `Long` is `Int64`, `Float.MAX_VALUE` is
// `Float.greatestFiniteMagnitude`.
// Numbers: Float maths in the Kotlin operation order (long expressions are split into sequential Float statements,
// never reassociated); `Int * Float`, `Int / Float`, `Int - Float` and `Long * Float` convert the integer first;
// kotlin.math.hypot on Float goes through khypot; `sin`/`cos(Math.toRadians(x.toDouble())).toFloat()` are computed in
// Double; `FloatArray.sum()` adds in index order in Float. A Kotlin `Pair<Float, Float>` result is a
// `(first: Float, second: Float)` tuple (as TeamSpacing); `data class MateScreen` is a struct; Kotlin's String `<`
// (compareTo, UTF-16 unit order) is `javaPrecedes`; `maxOf` on Long is `max` on Int64.

/**
 * What a player without the ball does while a teammate has it (owner, 2026-12-02): "when I have the ball I expect my
 * teammate either to come and set a screen (block my guard) or to try to get free from his own guard"; walking
 * sideways and waiting "makes our offense not progress".
 *
 * Every few seconds each player without the ball makes one decision ([Move]) and carries it out:
 * - [Move.SCREEN] for the ball handler: [SCREEN_SHARE]..[SCREEN_SHARE_PRESSURED] of the decisions (30-40 %);
 * - [Move.DRIFT] sideways and wait: only [DRIFT_SHARE] (10-15 %);
 * - the rest by the player's ratings and match-up, with clear differences between characters:
 *   [Move.V_CUT] (toward the basket, then sharply back out the other way, or the reverse),
 *   [Move.SPOT_UP] (a corner or a wing behind the 3-point line: good outside shooters),
 *   [Move.ELBOW] (the free-throw line / elbow: mid-range shooters),
 *   [Move.POST_UP] (cut inside and post up near the basket: inside scorers and players taller than their guard).
 *
 * The same rules move both teams' players. Positions are floor metres from the middle of the basket the player
 * attacks: lateral (world x; negative is the "left" side of [TeamCourtMetres.threePointLineM]) and toward the court
 * (positive toward mid-court).
 */
enum TeamOffBallRules {
    enum Move: String, KotlinEnum {
        case SCREEN
        case DRIFT
        case V_CUT
        case SPOT_UP
        case ELBOW
        case POST_UP
    }

    /** Share of the decisions that screen for the ball handler when his guard leaves him room. */
    static let SCREEN_SHARE: Float = 0.32
    /** ... and when his guard is close ([PRESSURED_M]). */
    static let SCREEN_SHARE_PRESSURED: Float = 0.38
    /**
     * In 3v3 about one decision in four cannot screen (the other teammate is on his way to a screen or still in one:
     * one screen at a time, [screenSlotFree]), so a possible screen is this much more likely there: the screens still
     * make 30-40 % of all the decisions.
     */
    static let THREE_ON_THREE_SCREEN_EXTRA: Float = 0.10
    /** Share of the decisions that only drift sideways and wait. */
    static let DRIFT_SHARE: Float = 0.13
    /** A ball handler whose guard is this close (floor metres) is pressured. */
    static let PRESSURED_M: Float = 1.85
    /** Every style move keeps at least this weight, so even a pure inside player sometimes pops out. */
    static let STYLE_BASE: Float = 0.15

    /** The guard of the player who decides: his size (BasketballRatings.sizeRating) and quickness change the match-up. */
    struct Guard: Hashable {
        var height: Int
        var agility: Int

        init(height: Int, agility: Int) {
            self.height = height
            self.agility = agility
        }

        /// Kotlin positional constructor form `Guard(height, agility)`.
        init(_ height: Int, _ agility: Int) {
            self.init(height: height, agility: agility)
        }
    }

    static func skill01(rating: Float) -> Float { return ((rating - 50) / 40).coerceIn(0, 1.25) }

    /**
     * How much this player likes each style move, in the order V_CUT, SPOT_UP, ELBOW, POST_UP (not normalised).
     * A shot the player is better at than his own average counts extra, so all-round characters still differ.
     */
    static func styleWeights(r: BasketballRatings, guard g: Guard?) -> [Float] {
        let mean: Float = (r.inside + r.midRange + r.threePoint).toFloat() / 3
        let three: Float = skill01(rating: r.threePoint.toFloat()) + (r.threePoint.toFloat() - mean) / 25
        let mid: Float = skill01(rating: r.midRange.toFloat()) + (r.midRange.toFloat() - mean) / 25
        let insidePart: Float = r.inside.toFloat() * 0.6
        let heightPart: Float = r.sizeRating.toFloat() * 0.2
        let strengthPart: Float = r.strength.toFloat() * 0.2
        let insidePower: Float = insidePart + heightPart + strengthPart
        var inside: Float = skill01(rating: insidePower) + (r.inside.toFloat() - mean) / 25
        let agilityPart: Float = r.agility.toFloat() * 0.5
        let speedPart: Float = r.speed.toFloat() * 0.3
        let offensePart: Float = r.offense.toFloat() * 0.2
        let quickness: Float = agilityPart + speedPart + offensePart
        var vCut: Float = skill01(rating: quickness) * 0.8
        if let g = g {
            // Taller than the guard: post him up. Quicker than the guard: fake him out.
            inside += ((r.sizeRating - g.height).toFloat() / 15).coerceIn(-0.6, 1) * 0.35
            vCut += ((r.agility - g.agility).toFloat() / 20).coerceIn(-0.5, 0.5) * 0.3
        }
        return [vCut, three, mid, inside].map { STYLE_BASE + $0.coerceAtLeast(0) * $0.coerceAtLeast(0) }
    }

    /**
     * The chance of each [Move] (indexed by ordinal, summing to 1) for one decision. [canScreen]: a screen for the
     * ball handler is possible now ([mayScreen]: no teammate is on his way to a screen or still in one, the handler is
     * in the front court).
     * [excluded]: moves a teammate is already making that must not be doubled (two drifting, two in the post).
     * The screen and drift shares stay fixed; what they cannot use goes to the style moves. [threeOnThree]: see
     * [THREE_ON_THREE_SCREEN_EXTRA].
     */
    static func shares(
        r: BasketballRatings,
        guard g: Guard?,
        canScreen: Bool,
        handlerPressured: Bool,
        excluded: Set<Move> = [],
        threeOnThree: Bool = false
    ) -> [Float] {
        var out = [Float](repeating: 0, count: Move.allCases.count)
        let screen: Float
        if canScreen && !excluded.contains(Move.SCREEN) {
            let base: Float = handlerPressured ? SCREEN_SHARE_PRESSURED : SCREEN_SHARE
            screen = base + (threeOnThree ? THREE_ON_THREE_SCREEN_EXTRA : 0)
        } else {
            screen = 0
        }
        let drift: Float = excluded.contains(Move.DRIFT) ? 0 : DRIFT_SHARE
        out[Move.SCREEN.ordinal] = screen
        out[Move.DRIFT.ordinal] = drift
        let styles: [Move] = [Move.V_CUT, Move.SPOT_UP, Move.ELBOW, Move.POST_UP]
        let weights = styleWeights(r: r, guard: g)
        var total: Float = 0
        for (i, m) in styles.enumerated() where !excluded.contains(m) { total += weights[i] }
        let rest: Float = 1 - screen - drift
        for (i, m) in styles.enumerated() {
            out[m.ordinal] = excluded.contains(m) || total <= 0 ? 0 : rest * weights[i] / total
        }
        return out
    }

    /** Picks a move from [shares] with a uniform random number in 0..1. */
    static func choose(shares: [Float], random01: Float) -> Move {
        var total: Float = 0
        for s in shares { total += s }
        var left: Float = random01.coerceIn(0, 0.99999) * total
        for m in Move.allCases {
            left -= shares[m.ordinal]
            if left < 0 { return m }
        }
        // Kotlin `last { ... }`: throws when no share is positive.
        return Array(Move.allCases).last(where: { shares[$0.ordinal] > 0 })!
    }

    // ---- Where the moves go ----

    /** Spots on the half court, by their angle from straight in front of the basket (negative = left). */
    enum Spot: String, KotlinEnum {
        case CORNER_LEFT
        case CORNER_RIGHT
        case WING_LEFT
        case WING_RIGHT
        case TOP
        case ELBOW_LEFT
        case ELBOW_RIGHT
        case POST_LEFT
        case POST_RIGHT

        var angleDeg: Float {
            switch self {
            case .CORNER_LEFT: return -76
            case .CORNER_RIGHT: return 76
            case .WING_LEFT: return -45
            case .WING_RIGHT: return 45
            case .TOP: return 0
            case .ELBOW_LEFT: return -30
            case .ELBOW_RIGHT: return 30
            case .POST_LEFT: return -65
            case .POST_RIGHT: return 65
            }
        }
    }

    /** A catch-and-shoot spot is this far behind the painted 3-point line. */
    static let BEHIND_LINE_M: Float = 0.45
    /** The post: this far from the middle of the basket. */
    static let POST_M: Float = 1.7
    /** The elbow is this much inside the line, kept a real mid-range shot. */
    static let ELBOW_INSIDE_LINE_M: Float = 1.15
    static let ELBOW_MIN_M: Float = 2.7
    static let ELBOW_MAX_M: Float = 3.6

    /** The spot as (lateral, toward court) floor metres from the basket, on the court [courtId]. */
    static func spotM(spot: Spot, courtId: String) -> [Float] {
        let a = mathToRadians(spot.angleDeg.toDouble())
        let dirX = Float(sin(a))
        let dirZ = Float(cos(a))
        let line = TeamCourtMetres.threePointLineM(courtId: courtId, lateralM: dirX, towardCourtM: dirZ)
        let dist: Float
        switch spot {
        case .POST_LEFT, .POST_RIGHT: dist = POST_M
        case .ELBOW_LEFT, .ELBOW_RIGHT: dist = (line - ELBOW_INSIDE_LINE_M).coerceIn(ELBOW_MIN_M, ELBOW_MAX_M)
        default: dist = line + BEHIND_LINE_M
        }
        return [dirX * dist, dirZ * dist]
    }

    /** The spots a move can go to. A V-cut pops out to a wing or the top. */
    static func spotsFor(move: Move) -> [Spot] {
        switch move {
        case .SPOT_UP: return [Spot.CORNER_LEFT, Spot.CORNER_RIGHT, Spot.WING_LEFT, Spot.WING_RIGHT]
        case .ELBOW: return [Spot.ELBOW_LEFT, Spot.ELBOW_RIGHT]
        case .POST_UP: return [Spot.POST_LEFT, Spot.POST_RIGHT]
        case .V_CUT: return [Spot.WING_LEFT, Spot.WING_RIGHT, Spot.TOP]
        case .SCREEN, .DRIFT: return []
        }
    }

    /** Players (the ball, teammates and where they are going) closer than this to a spot crowd it. */
    static let CROWDED_M: Float = 2.6

    /**
     * The best spot from [candidates] for a player at ([fromLat], [fromToward]): the one furthest from [avoid]
     * (other players and the spots teammates are going to, as lateral/toward pairs), up to [CROWDED_M], then the
     * shortest run. [awayFromLat]/[awayFromToward], when given, is the point a V-cut pops away from.
     */
    static func pickSpot(
        candidates: [Spot],
        courtId: String,
        fromLat: Float,
        fromToward: Float,
        avoid: [[Float]],
        awayFromLat: Float? = nil,
        awayFromToward: Float? = nil
    ) -> Spot? {
        var best: Spot? = nil
        var bestScore: Float = -Float.greatestFiniteMagnitude
        for spot in candidates {
            let p = spotM(spot: spot, courtId: courtId)
            let room: Float
            if avoid.isEmpty {
                room = CROWDED_M
            } else {
                let nearest: Float = avoid.kMinOf { (a: [Float]) -> Float in khypot(p[0] - a[0], p[1] - a[1]) }
                room = nearest.coerceAtMost(CROWDED_M)
            }
            let run = khypot(p[0] - fromLat, p[1] - fromToward)
            var score: Float = room * 2 - run * 0.15
            if let awayFromLat = awayFromLat, let awayFromToward = awayFromToward {
                // "Back out the other way": a pop spot on the far side of where the V-cut started.
                score += khypot(p[0] - awayFromLat, p[1] - awayFromToward) * 0.35
            }
            if score > bestScore { bestScore = score; best = spot }
        }
        return best
    }

    /** A V-cut dips this far toward the basket (or steps this far out for the reverse) before changing direction. */
    static let DIP_M: Float = 1.8
    /** ... but not closer to the basket than this. */
    static let DIP_MIN_FROM_RIM_M: Float = 1.9

    /**
     * Where a V-cut changes direction, from a player at ([fromLat], [fromToward]): toward the basket
     * ([reverse] false), or out away from it first ([reverse] true, then the cut goes to the basket).
     */
    static func vCutTurn(fromLat: Float, fromToward: Float, reverse: Bool) -> [Float] {
        let dist = khypot(fromLat, fromToward).coerceAtLeast(0.01)
        let ux = fromLat / dist
        let uz = fromToward / dist
        let newDist: Float = reverse ? dist + DIP_M * 0.65 : (dist - DIP_M).coerceAtLeast(DIP_MIN_FROM_RIM_M)
        return [ux * newDist, uz * newDist]
    }

    /** A V-cut is a reverse (out, then to the basket) more often for players who score inside. */
    static func reverseVCutChance(r: BasketballRatings) -> Float {
        let outside: Float = (r.threePoint + r.midRange).toFloat() / 2
        return (0.2 + (r.inside.toFloat() - outside) / 60).coerceIn(0.1, 0.6)
    }

    /**
     * A computer attacker's V-cut against the person's team (the person's computer teammates guard him; the person's
     * own player is never slowed): the guard is late only half as long and at most [PERSONS_TEAM_MAX_LAG_MS], so the
     * computer team's cutters stay guardable at every defender level.
     */
    static let PERSONS_TEAM_LAG_SCALE: Float = 0.5
    static let PERSONS_TEAM_MAX_LAG_MS: Int64 = 350

    /**
     * How long the guard is a step late after the V-cut's sharp change of direction (ms): the cutter's quickness and
     * fake against the guard's quickness and defence. [random01] is uniform in 0..1. [guardOnPersonsTeam]: see
     * [PERSONS_TEAM_LAG_SCALE].
     */
    static func vCutLagMs(agility: Int, offense: Int, guardAgility: Int, guardDefense: Int, random01: Float,
                          guardOnPersonsTeam: Bool = false, backdoor: Bool = false) -> Int64 {
        let agilityPart: Float = agility.toFloat() * 0.6
        let offensePart: Float = offense.toFloat() * 0.4
        let guardAgilityPart: Float = guardAgility.toFloat() * 0.5
        let guardDefensePart: Float = guardDefense.toFloat() * 0.5
        let edge: Float = (agilityPart + offensePart - guardAgilityPart - guardDefensePart) / 100
        let raw: Float = 260 + edge * 900 + random01.coerceIn(0, 1) * 200
        var lag: Int64 = raw.toLong().coerceIn(150, 750)
        // A backdoor cut runs at the basket the guard protects: he recovers sooner.
        if backdoor { lag = (lag.toFloat() * BACKDOOR_LAG_SCALE).toLong() }
        return guardOnPersonsTeam
            ? (lag.toFloat() * PERSONS_TEAM_LAG_SCALE).toLong().coerceAtMost(PERSONS_TEAM_MAX_LAG_MS)
            : lag
    }

    /** The guard of a backdoor (reverse V-cut) is late only this share of a V-cut's time. */
    static let BACKDOOR_LAG_SCALE: Float = 0.6

    /** A post-up guard this close (floor metres) and between the player and the rim denies the cut to the basket. */
    static let POST_DENIED_GAP_M: Float = 1.2
    static let POST_DENIED_AHEAD_M: Float = 0.3

    /**
     * A post-up is a real cut to the basket (one the passer looks for) only when the player's guard does not deny it:
     * he is a step away ([guardGapM]) or not between the player and the rim. Otherwise the player walks to the post and
     * seals there. [guardToRimM]/[playerToRimM]: floor metres to the rim.
     */
    static func postCutOpen(guardGapM: Float, guardToRimM: Float, playerToRimM: Float) -> Bool {
        return guardGapM > POST_DENIED_GAP_M || guardToRimM >= playerToRimM - POST_DENIED_AHEAD_M
    }

    // ---- How long a decision lasts ("re-decided every few seconds") ----

    static let DRIFT_MIN_MS: Int64 = 1800
    static let DRIFT_MAX_MS: Int64 = 2600
    /** A drift steps this far sideways. */
    static let DRIFT_M: Float = 1.2
    /** After reaching a spot, the player waits there this long for the ball before deciding again. */
    static let HOLD_AT_SPOT_MS: Int64 = 1300
    /** Not there by then: decide again anyway. */
    static let MAX_TRAVEL_MS: Int64 = 3200
    /** A screen that has not been set by then is given up. */
    static let SCREEN_REACH_MS: Int64 = 3800
    /**
     * With real spacing the screener starts 4.6 m or more from the ball (lead 2026-12-04: planted screens fell from
     * about half the screen decisions to a quarter in 2x2): the run gets this long to set up plus the time to run
     * there at [SCREEN_RUN_MPS] (a screener hurries), and never less than [SCREEN_REACH_MS].
     */
    static let SCREEN_SETUP_MS: Int64 = 1600
    static let SCREEN_RUN_MPS: Float = 3.6
    /** A screener this far away runs flat out; closer in he walks into the screen. */
    static let SCREEN_SPRINT_FROM_M: Float = 2.5

    static func screenReachMs(distanceM: Float) -> Int64 {
        let runMs: Float = distanceM.coerceAtLeast(0) / SCREEN_RUN_MPS * 1000
        return max(SCREEN_REACH_MS, SCREEN_SETUP_MS + runMs.toLong())
    }

    /** The screener stands this far from the guard's middle (the two bodies touching, floor metres). */
    static let SCREEN_CONTACT_M: Float = 0.85
    /** The screen is set once the screener's feet are this close to the guard's (contact, with a little give). */
    static let SCREEN_SET_M: Float = 1.25

    static func screenTouches(screenerToGuardM: Float) -> Bool { return screenerToGuardM <= SCREEN_SET_M }
    /** ...and this much forward along the guard's line to the handler, so the guard runs into him. */
    static let SCREEN_FORWARD_M: Float = 0.15

    /**
     * Where a screener plants: shoulder to shoulder beside the handler's guard at ([guardX], [guardZ]), on the
     * screener's own side of the line from the guard to the handler ([handlerX], [handlerZ]). The old spot was the
     * middle between the guard and the handler, inside both bodies, so a screener coming from far away was held 2 m
     * off and never touched the guard (2026-12-04: 3 of 14 screen runs in a 2x2 stopped there). Floor metres, (x, z).
     */
    static func screenSpot(
        guardX: Float, guardZ: Float, handlerX: Float, handlerZ: Float, screenerX: Float, screenerZ: Float
    ) -> (first: Float, second: Float) {
        var ux: Float = handlerX - guardX
        var uz: Float = handlerZ - guardZ
        let l = khypot(ux, uz)
        if l < 0.001 { ux = 0; uz = 1 } else { ux /= l; uz /= l }
        let px: Float = -uz
        let pz: Float = ux
        let sideX: Float = (screenerX - guardX) * px
        let sideZ: Float = (screenerZ - guardZ) * pz
        let side: Float = sideX + sideZ >= 0 ? 1 : -1
        let x: Float = guardX + px * side * SCREEN_CONTACT_M + ux * SCREEN_FORWARD_M
        let z: Float = guardZ + pz * side * SCREEN_CONTACT_M + uz * SCREEN_FORWARD_M
        return (first: x, second: z)
    }

    // ---- One screen at a time (owner 2026-12-04 evening: screens on the ball handler's guard, "and not the 2 other
    // players at the same time") ----

    /** A set screen holds the guard this long; the screener stands still. */
    static let SCREEN_HOLD_MS: Int64 = 650
    /**
     * ...and then needs this long to step out of the way (a pop or a roll), so a teammate's next screen comes only
     * after this one is over. Without it the second player started the moment the first one set his screen
     * (2026-12-04 logs: 0.1-1.7 s later) and both stood at the same guard.
     */
    static let SCREEN_CLEAR_MS: Int64 = 1000

    /** When a screen set at [setAt] is over: the hold, then the step out of the way. */
    static func screenOverAt(setAt: Int64) -> Int64 { return setAt + SCREEN_HOLD_MS + SCREEN_CLEAR_MS }

    /**
     * One teammate's screen. [onTheWaySince]: when he started for a screen he has not set yet (0 = not on the way);
     * [overAt]: when the screen he set is over ([screenOverAt]; 0 = none). The ball handler is never anybody's mate
     * here: he screens nobody.
     */
    struct MateScreen: Hashable {
        let id: String
        let onTheWaySince: Int64
        let overAt: Int64

        init(id: String, onTheWaySince: Int64, overAt: Int64) {
            self.id = id
            self.onTheWaySince = onTheWaySince
            self.overAt = overAt
        }

        /// Kotlin positional constructor form `MateScreen(id, onTheWaySince, overAt)`.
        init(_ id: String, _ onTheWaySince: Int64, _ overAt: Int64) {
            self.init(id: id, onTheWaySince: onTheWaySince, overAt: overAt)
        }

        func busy(now: Int64) -> Bool { return onTheWaySince > 0 || now < overAt }

        /// Kotlin positional call form `busy(now)`.
        func busy(_ now: Int64) -> Bool { return busy(now: now) }
    }

    /** No teammate is on the way to a screen or still in one: a new screen may start. Both teams. */
    static func screenSlotFree(mates: [MateScreen], now: Int64) -> Bool { return !mates.contains(where: { $0.busy(now: now) }) }

    /** A player may choose a screen when his own last screen is behind him ([ownCooldownUntil]) and the slot is free. */
    static func mayScreen(now: Int64, ownCooldownUntil: Int64, mates: [MateScreen]) -> Bool {
        return now >= ownCooldownUntil && screenSlotFree(mates: mates, now: now)
    }

    /**
     * Two teammates on the way at once (after a pass, a restored game): who keeps the screen. A teammate's screen that
     * is set and not over wins; otherwise the one who started first, then the smaller id, so exactly one keeps it.
     */
    static func keepsScreen(me: MateScreen, mates: [MateScreen], now: Int64) -> Bool {
        return !mates.contains(where: { m in
            now < m.overAt ||
                (m.onTheWaySince > 0 &&
                    (m.onTheWaySince < me.onTheWaySince ||
                        (m.onTheWaySince == me.onTheWaySince && m.id.javaPrecedes(me.id))))
        })
    }

    /**
     * A screen is for the guard of the player WITH the ball (owner): a screener on his way keeps going only while the
     * player he screens for ([targetId]) is still the ball handler ([ballHandlerId]; null = nobody holds it). Once that
     * player has passed, the screener drops the screen at once and decides another move, which may be a screen for
     * the new ball handler (one at a time, [mayScreen]). Before, he followed the passer on his cut into the paint
     * (2026-12-05, 3x3: 7 of 60 screens set within 3 m of the basket, most of them on a cutter).
     */
    static func keepsScreenTarget(targetId: String, ballHandlerId: String?) -> Bool {
        return ballHandlerId != nil && targetId == ballHandlerId
    }

    /**
     * The player asks a teammate for a screen (a long press): it waits - "A screen is already on" - while a screen on
     * his team is set and not over, a teammate's ([mates]) or the pressed teammate's own ([own], until its
     * [MateScreen.overAt]). Before, in 2x2 a press during his own set screen started it again (2026-12-05). A press
     * while he is still on his way to a screen does not wait: he goes on.
     */
    static func askedScreenWaits(own: MateScreen, mates: [MateScreen], now: Int64) -> Bool {
        return now < own.overAt || mates.contains(where: { now < $0.overAt })
    }

    /**
     * After the screen (a roll to the basket or a pop to a spot) the next decision comes this much later - after the
     * screener may screen again (the view's 2.2 s screen cooldown), so screens keep their share of the decisions.
     */
    static let AFTER_SCREEN_MS: Int64 = 2300
    /** The V-cut's first leg lasts at most this long. */
    static let DIP_MAX_MS: Int64 = 1000
    /** The player is on a spot when this close to it (floor metres). */
    static let ARRIVED_M: Float = 0.45

    static func driftMs(random01: Float) -> Int64 {
        let span: Float = (DRIFT_MAX_MS - DRIFT_MIN_MS).toFloat() * random01.coerceIn(0, 1)
        return DRIFT_MIN_MS + span.toLong()
    }

    /** A screener who does not roll to the basket pops out to one of these spots. */
    static func popSpots() -> [Spot] { return [Spot.WING_LEFT, Spot.WING_RIGHT, Spot.TOP] }

    // ---- The catch: a shot that fits where the player went ----

    enum CatchShot: String, KotlinEnum {
        case NONE
        case THREE
        case JUMPER
        case FADEAWAY
        case RIM
    }

    /** A catch this close to the basket after a cut or a post-up is finished at the rim (layup or dunk). */
    static let RIM_FINISH_M: Float = 2.6
    /** A contested catch at the elbow is a fadeaway for a mid-range shooter at least this good. */
    static let FADEAWAY_MIN_MID = 75
    /** ... unless the guard smothers it (open below this). */
    static let FADEAWAY_MIN_OPEN: Float = 0.25

    /**
     * The shot that fits the [move] the catcher made, or NONE (play on): a free three from the corner or wing, a
     * jumper or a fadeaway from the elbow, a layup or dunk after a cut or a post-up. [distM]: floor metres to the
     * basket; [lineM]: the painted 3-point line there; [open01]: how free the catcher is (1 = nobody near).
     * Uses the same rules as every computer jump shot ([AiShotPolicy.maySettleForJumper]). A finish at the rim needs
     * [rimFree] (nobody between the catcher and the rim close enough to bother it, TeamDunkRules.isFree).
     */
    static func catchShot(
        move: Move,
        distM: Float,
        lineM: Float,
        open01: Float,
        r: BasketballRatings,
        clockSecondsLeft: Float?,
        rimFree: Bool = true
    ) -> CatchShot {
        let settle = AiShotPolicy.maySettleForJumper(distanceM: distM, threeLineM: lineM, threePointRating: r.threePoint,
                                                     midRangeRating: r.midRange, open01: open01,
                                                     clockSecondsLeft: clockSecondsLeft)
        let three = AiShotPolicy.isThree(distanceM: distM, threeLineM: lineM)
        let rim = distM <= RIM_FINISH_M && rimFree
        switch move {
        case .POST_UP: return rim ? CatchShot.RIM : CatchShot.NONE
        case .SPOT_UP, .V_CUT:
            if distM <= RIM_FINISH_M { return rim ? CatchShot.RIM : CatchShot.NONE }
            if three && settle { return CatchShot.THREE }
            if !three && settle && distM > AiShotPolicy.CLOSE_RANGE_M { return CatchShot.JUMPER }
            return CatchShot.NONE
        case .ELBOW:
            if three || distM <= TeamCourtMetres.INSIDE_RANGE_M { return CatchShot.NONE }
            if settle { return CatchShot.JUMPER }
            if r.midRange >= FADEAWAY_MIN_MID && open01 >= FADEAWAY_MIN_OPEN { return CatchShot.FADEAWAY }
            return CatchShot.NONE
        case .SCREEN, .DRIFT: return CatchShot.NONE
        }
    }

    /** A fadeaway from a standstill: the jump drifts straight back from the basket by [driftM]. */
    static func fadeawayPlan(toHoopXM: Float, toHoopZM: Float, driftM: Float = 0.6) -> TeamShotPlanner.Plan {
        let d = khypot(toHoopXM, toHoopZM).coerceAtLeast(0.01)
        return TeamShotPlanner.Plan(finish: TeamShotPlanner.Finish.FADEAWAY, driftXM: -toHoopXM / d * driftM,
                                    driftZM: -toHoopZM / d * driftM)
    }

    /// Kotlin positional call forms.
    static func styleWeights(_ r: BasketballRatings, _ g: Guard?) -> [Float] { return styleWeights(r: r, guard: g) }
    static func shares(_ r: BasketballRatings, _ g: Guard?, _ canScreen: Bool, _ handlerPressured: Bool,
                       _ excluded: Set<Move> = [], _ threeOnThree: Bool = false) -> [Float] {
        return shares(r: r, guard: g, canScreen: canScreen, handlerPressured: handlerPressured, excluded: excluded,
                      threeOnThree: threeOnThree)
    }
    static func choose(_ shares: [Float], _ random01: Float) -> Move { return choose(shares: shares, random01: random01) }
    static func spotM(_ spot: Spot, _ courtId: String) -> [Float] { return spotM(spot: spot, courtId: courtId) }
    static func spotsFor(_ move: Move) -> [Spot] { return spotsFor(move: move) }
    static func pickSpot(_ candidates: [Spot], _ courtId: String, _ fromLat: Float, _ fromToward: Float,
                         _ avoid: [[Float]], _ awayFromLat: Float? = nil, _ awayFromToward: Float? = nil) -> Spot? {
        return pickSpot(candidates: candidates, courtId: courtId, fromLat: fromLat, fromToward: fromToward, avoid: avoid,
                        awayFromLat: awayFromLat, awayFromToward: awayFromToward)
    }
    static func vCutTurn(_ fromLat: Float, _ fromToward: Float, _ reverse: Bool) -> [Float] {
        return vCutTurn(fromLat: fromLat, fromToward: fromToward, reverse: reverse)
    }
    static func reverseVCutChance(_ r: BasketballRatings) -> Float { return reverseVCutChance(r: r) }
    static func vCutLagMs(_ agility: Int, _ offense: Int, _ guardAgility: Int, _ guardDefense: Int, _ random01: Float,
                          _ guardOnPersonsTeam: Bool = false, _ backdoor: Bool = false) -> Int64 {
        return vCutLagMs(agility: agility, offense: offense, guardAgility: guardAgility, guardDefense: guardDefense,
                         random01: random01, guardOnPersonsTeam: guardOnPersonsTeam, backdoor: backdoor)
    }
    static func postCutOpen(_ guardGapM: Float, _ guardToRimM: Float, _ playerToRimM: Float) -> Bool {
        return postCutOpen(guardGapM: guardGapM, guardToRimM: guardToRimM, playerToRimM: playerToRimM)
    }
    static func driftMs(_ random01: Float) -> Int64 { return driftMs(random01: random01) }
    static func screenReachMs(_ distanceM: Float) -> Int64 { return screenReachMs(distanceM: distanceM) }
    static func screenTouches(_ screenerToGuardM: Float) -> Bool { return screenTouches(screenerToGuardM: screenerToGuardM) }
    static func screenSpot(_ guardX: Float, _ guardZ: Float, _ handlerX: Float, _ handlerZ: Float, _ screenerX: Float,
                           _ screenerZ: Float) -> (first: Float, second: Float) {
        return screenSpot(guardX: guardX, guardZ: guardZ, handlerX: handlerX, handlerZ: handlerZ, screenerX: screenerX,
                          screenerZ: screenerZ)
    }
    static func screenOverAt(_ setAt: Int64) -> Int64 { return screenOverAt(setAt: setAt) }
    static func screenSlotFree(_ mates: [MateScreen], _ now: Int64) -> Bool { return screenSlotFree(mates: mates, now: now) }
    static func mayScreen(_ now: Int64, _ ownCooldownUntil: Int64, _ mates: [MateScreen]) -> Bool {
        return mayScreen(now: now, ownCooldownUntil: ownCooldownUntil, mates: mates)
    }
    static func keepsScreen(_ me: MateScreen, _ mates: [MateScreen], _ now: Int64) -> Bool {
        return keepsScreen(me: me, mates: mates, now: now)
    }
    static func keepsScreenTarget(_ targetId: String, _ ballHandlerId: String?) -> Bool {
        return keepsScreenTarget(targetId: targetId, ballHandlerId: ballHandlerId)
    }
    static func askedScreenWaits(_ own: MateScreen, _ mates: [MateScreen], _ now: Int64) -> Bool {
        return askedScreenWaits(own: own, mates: mates, now: now)
    }
    static func catchShot(_ move: Move, _ distM: Float, _ lineM: Float, _ open01: Float, _ r: BasketballRatings,
                          _ clockSecondsLeft: Float?, _ rimFree: Bool = true) -> CatchShot {
        return catchShot(move: move, distM: distM, lineM: lineM, open01: open01, r: r,
                         clockSecondsLeft: clockSecondsLeft, rimFree: rimFree)
    }
    static func fadeawayPlan(_ toHoopXM: Float, _ toHoopZM: Float, _ driftM: Float = 0.6) -> TeamShotPlanner.Plan {
        return fadeawayPlan(toHoopXM: toHoopXM, toHoopZM: toHoopZM, driftM: driftM)
    }
}
