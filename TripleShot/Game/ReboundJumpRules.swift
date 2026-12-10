import Foundation

// Port of game/ReboundJumpRules.kt (Android 26e145b; new in ae68165, 97f5327: the waiting defenders take the outlet,
// a leak-out or the other outlet, never the same spot), statement by statement (Kotlin lines 1-110).
// - Kotlin `object ReboundJumpRules` -> an enum with static members (`const val` -> `static let`).
// - Every function has the labelled form (the Kotlin parameter names) and the positional form. A Kotlin `FloatArray`
//   is `[Float]`, a `List<FloatArray>` `[[Float]]`.
// - Numbers: Float maths in the Kotlin operation order; kotlin.math.hypot on Float is khypot.

/**
 * Who goes up for a rebound and where the others go while a shot is on its way to the basket (owner's review
 * 2026-12-09, item 7.4: "players close to midcourt jump as if attempting a rebound despite being too far away. This
 * happens on almost every attack. Only players who can realistically block the shot or collect a rebound should jump.
 * Other players should reposition: on defense, move to receive an outlet pass for a fast break; on offense, get open
 * for a three-point or mid-range shot if a teammate collects the rebound").
 *
 * The old rule let a crasher jump when the ball neared the rim from up to 150 "source" units away, measured with the
 * court's depth squeezed (0.72): about 2 m sideways but 7 m along the court, so a player near midcourt went up.
 * Now every distance is floor metres (the court's world metres, TeamCourtMetres), and the player's own reach counts.
 *
 * Positions are floor metres from the middle of the basket that is shot at: lateral (sideways) and toward the court
 * (positive toward midcourt), as in [TeamOffBallRules]. Heights are the court's world metres ([PlayerBody]).
 * Pure maths for the iOS port.
 */
enum ReboundJumpRules {
    /** The ring's height in the court's world. */
    static let RIM_M: Float = PlayerBody.WORLD_RIM_HEIGHT_M

    /**
     * While the shot comes down to the basket, a player may go up only with his feet this close (floor metres) to the
     * floor point under the middle of the ring: a ball touching the ring (radius 0.55 m) and coming off it is in his
     * hands' reach only there. Anyone further out waits for the ball to come down (the loose-ball chase, with the real
     * path of the ball, decides that jump: ReboundPhysics.shouldJump).
     */
    static let AT_RIM_RADIUS_M: Float = 1.6

    /** ...and only when the hands at the top of his jump get within this of the ring's height. */
    static let BELOW_RIM_SLACK_M: Float = 0.55

    /**
     * A crasher (one of the players a team sends to the boards) runs in only from this close to the basket (floor
     * metres): from further out he cannot get there before the ball comes off the ring.
     */
    static let CRASH_RADIUS_M: Float = 5.5

    /** The defending team's outlet: on the player's side, this far sideways from the basket ... */
    static let OUTLET_LATERAL_M: Float = 4.6

    /** ... and this far toward midcourt (about the free-throw line extended, near the sideline). */
    static let OUTLET_TOWARD_M: Float = 4.8

    /** A second defender who does not crash leaks out on the other side, past the half-court line. */
    static let LEAK_LATERAL_M: Float = 2.6
    static let LEAK_TOWARD_M: Float = 8.6

    /**
     * Should a player jump now, while the shot is about to reach the basket? [feetToRingM]: floor metres from his
     * feet to the point under the middle of the ring. [standingReachM]: his standing grab height
     * (ReboundPhysics.reachFor); [jumpLiftM]: how high his feet leave the floor (PlayerBody.jumpLiftWorldM).
     */
    static func mayJumpAtRim(feetToRingM: Float, standingReachM: Float, jumpLiftM: Float) -> Bool {
        return feetToRingM <= AT_RIM_RADIUS_M && standingReachM + jumpLiftM >= RIM_M - BELOW_RIM_SLACK_M
    }

    /**
     * Does a player crash the boards? [rank]: his place among his team's candidates (0 = best placed), [crashCount]: how
     * many the team sends, [feetToRingM]: floor metres from the basket.
     */
    static func crashes(rank: Int, crashCount: Int, feetToRingM: Float) -> Bool {
        return rank < crashCount && feetToRingM <= CRASH_RADIUS_M
    }

    /**
     * Where a player who does not go for the rebound waits, as (lateral, toward) floor metres from the basket shot at.
     *
     * - [shootingTeam] false (the defence, who will get the ball if they take the rebound): the outlet on his own side,
     *   else (a teammate is there or going there: [avoid]) a leak out on the other side for the fast break, else the
     *   outlet on the other side, else a leak on his own side.
     * - [shootingTeam] true: gets open for the kick-out, behind the 3-point line ([TeamOffBallRules.Move.SPOT_UP]) when he
     *   shoots threes about as well as mid-range shots, otherwise at an elbow ([TeamOffBallRules.Move.ELBOW]), away from
     *   [avoid] (teammates and where they go, the same pairs).
     *
     * [fromLateralM]/[fromTowardM]: where he is now. [courtId]: the court, for its painted 3-point line.
     */
    static func waitSpotM(
        shootingTeam: Bool,
        fromLateralM: Float,
        fromTowardM: Float,
        threePoint: Int,
        midRange: Int,
        courtId: String,
        avoid: [[Float]]
    ) -> [Float] {
        let side: Float = fromLateralM < 0 ? -1 : 1
        if !shootingTeam {
            let spots: [[Float]] = [
                [side * OUTLET_LATERAL_M, OUTLET_TOWARD_M],
                [-side * LEAK_LATERAL_M, LEAK_TOWARD_M],
                [-side * OUTLET_LATERAL_M, OUTLET_TOWARD_M],
                [side * LEAK_LATERAL_M, LEAK_TOWARD_M]
            ]
            return spots.first(where: { spot in
                !avoid.contains(where: { distanceM(a: spot, b: $0) < TeamOffBallRules.CROWDED_M })
            }) ?? spots[0]
        }
        let move = prefersThree(threePoint: threePoint, midRange: midRange) ? TeamOffBallRules.Move.SPOT_UP
            : TeamOffBallRules.Move.ELBOW
        guard let spot = TeamOffBallRules.pickSpot(candidates: TeamOffBallRules.spotsFor(move: move), courtId: courtId,
                                                   fromLat: fromLateralM, fromToward: fromTowardM, avoid: avoid) else {
            return [fromLateralM, fromTowardM]
        }
        return TeamOffBallRules.spotM(spot: spot, courtId: courtId)
    }

    /** A shooter who is within this many rating points of his mid-range rating still spots up for three. */
    static let THREE_PREFERENCE_MARGIN = 4

    static func prefersThree(threePoint: Int, midRange: Int) -> Bool {
        return threePoint >= midRange - THREE_PREFERENCE_MARGIN
    }

    /** Floor metres between two (lateral, toward) points. */
    static func distanceM(a: [Float], b: [Float]) -> Float { return khypot(a[0] - b[0], a[1] - b[1]) }

    /// Kotlin positional call forms.
    static func mayJumpAtRim(_ feetToRingM: Float, _ standingReachM: Float, _ jumpLiftM: Float) -> Bool {
        return mayJumpAtRim(feetToRingM: feetToRingM, standingReachM: standingReachM, jumpLiftM: jumpLiftM)
    }
    static func crashes(_ rank: Int, _ crashCount: Int, _ feetToRingM: Float) -> Bool {
        return crashes(rank: rank, crashCount: crashCount, feetToRingM: feetToRingM)
    }
    static func waitSpotM(_ shootingTeam: Bool, _ fromLateralM: Float, _ fromTowardM: Float, _ threePoint: Int,
                          _ midRange: Int, _ courtId: String, _ avoid: [[Float]]) -> [Float] {
        return waitSpotM(shootingTeam: shootingTeam, fromLateralM: fromLateralM, fromTowardM: fromTowardM,
                         threePoint: threePoint, midRange: midRange, courtId: courtId, avoid: avoid)
    }
    static func prefersThree(_ threePoint: Int, _ midRange: Int) -> Bool {
        return prefersThree(threePoint: threePoint, midRange: midRange)
    }
    static func distanceM(_ a: [Float], _ b: [Float]) -> Float { return distanceM(a: a, b: b) }
}
