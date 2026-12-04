import Foundation

// Port of game/PlayerBody.kt (Android b0a04a9; new in d01feaf; c7c30ae: the 1-on-1 contact radius in court metres),
// statement by statement (Kotlin lines 1-88). Kotlin `object PlayerBody` -> an enum with static members
// (`const val` -> `static let`). Every function has the labelled form (the Kotlin parameter names) and the positional
// form. Float maths in the Kotlin operation order; `Int / Float` and `Int * Float` convert the Int first.

/**
 * Height and jump in metres (owner, 2026-12-03): "Rooza should be shorter but can go up with his jump"; height and
 * jumping "should make a difference, and be noticeable, when jumping for the rebound, when trying to block".
 *
 * Real metres: a player's standing reach (fingertips, arms up, feet on the floor) is [STANDING_REACH_PER_HEIGHT]
 * times the height (the usual human ratio, e.g. 1.80 m -> 2.39 m), and a jump adds [verticalJumpM]. The jump grows
 * faster near the top of the scale, so the winged and springy characters (95) really fly: 65 -> 0.44 m, 75 -> 0.58 m,
 * 85 -> 0.77 m, 90 -> 0.88 m, 95 -> 1.00 m.
 *
 * The court is drawn larger than real ([WORLD_RIM_HEIGHT_M] for a 3.05 m rim), so lengths for the court's world
 * metres are multiplied by [WORLD_PER_REAL]. Pure maths for the iOS port as well.
 */
enum PlayerBody {
    /** A real basket's rim, metres. */
    static let RIM_HEIGHT_REAL_M: Float = 3.05

    /** The rim in the game's world (TripleShotWorldCoordinates.RIM_HEIGHT). */
    static let WORLD_RIM_HEIGHT_M: Float = 3.35

    /** World metres per real metre for heights and jumps on the court. */
    static let WORLD_PER_REAL: Float = WORLD_RIM_HEIGHT_M / RIM_HEIGHT_REAL_M

    /** Standing reach / height. */
    static let STANDING_REACH_PER_HEIGHT: Float = 1.33

    /** Every player had this height before real heights; the court's fixed reach numbers were made for it. */
    static let REFERENCE_HEIGHT_M: Float = BasketballRatings.REFERENCE_HEIGHT_M

    /** The jumping rating whose jump is the "normal" jump of the court's animations ([jumpScale] = 1). */
    static let REFERENCE_JUMPING: Int = 75

    /** Jump of a rating of 40 or less, metres... */
    static let MIN_VERTICAL_M: Float = 0.30

    /** ...plus up to this much more at 100. */
    static let EXTRA_VERTICAL_M: Float = 0.83

    /** Real standing reach (fingertips) of a player [heightM] tall. */
    static func standingReachM(heightM: Float) -> Float { return heightM * STANDING_REACH_PER_HEIGHT }

    /** Real vertical jump (how far the feet leave the floor) for a jumping rating. */
    static func verticalJumpM(jumping: Int) -> Float {
        let q = (Float(jumping.coerceIn(0, 100) - 40) / 60).coerceIn(0, 1)
        return MIN_VERTICAL_M + EXTRA_VERTICAL_M * q * q
    }

    /**
     * How high the fingertips get at the top of a full jump, real metres. Compare with [RIM_HEIGHT_REAL_M] (a dunk
     * needs the hand well above the rim). Flare (1.90 m, 90) 3.40, Comet (1.84 m, 95) 3.44, Mia (1.78 m, 80) 3.04,
     * Rooza (1.34 m, 95) 2.78, Dunkicorn (1.66 m, 65) 2.65, Buddy (1.28 m, 70) 2.21.
     */
    static func rimReachM(heightM: Float, jumping: Int) -> Float {
        return standingReachM(heightM: heightM) + verticalJumpM(jumping: jumping)
    }

    /** Real metres above ([rimReachM] minus the rim) the hand gets at the top of a full jump; negative below it. */
    static func aboveRimM(heightM: Float, jumping: Int) -> Float {
        return rimReachM(heightM: heightM, jumping: jumping) - RIM_HEIGHT_REAL_M
    }

    /**
     * A body length the court used for every player ([referenceM], made for a [REFERENCE_HEIGHT_M] player), for a
     * player [heightM] tall: hands, shoulders and reach grow with the body.
     */
    static func forHeight(referenceM: Float, heightM: Float) -> Float { return referenceM * heightM / REFERENCE_HEIGHT_M }

    /**
     * The radius of a player's body on the floor for contact in 1-on-1, in the court's world metres (lead 2026-12-04:
     * a short player's hand must be able to reach the ball while the bodies still never overlap). The old contact was
     * measured on the screen from rating numbers and held every pair about 1.2-1.4 m apart, so Buddy's hand (1.15 m)
     * never got to a dribble. Now it follows the real height like the drawn picture, a little wider for a heavier,
     * stronger build: [CONTACT_RADIUS_REFERENCE_M] for a [REFERENCE_HEIGHT_M] player of average build, the same
     * 0.88 m between two such players as the team court's bodies (TeamStealRules.BODY_GAP_M). Buddy 0.32 m,
     * Maya 0.45 m, Flare 0.52 m.
     */
    static let CONTACT_RADIUS_REFERENCE_M: Float = 0.44

    static func contactRadiusM(heightM: Float, strength: Int, weight: Int) -> Float {
        let strengthPart: Float = Float(strength.coerceIn(0, 100)) * 0.4
        let weightPart: Float = Float(weight.coerceIn(0, 100)) * 0.6
        let build01: Float = (strengthPart + weightPart) / 100
        return CONTACT_RADIUS_REFERENCE_M * (heightM / REFERENCE_HEIGHT_M) * (0.9 + 0.2 * build01)
    }

    /** How far the feet leave the floor in a full jump, in the court's world metres. */
    static func jumpLiftWorldM(jumping: Int) -> Float { return verticalJumpM(jumping: jumping) * WORLD_PER_REAL }

    /** This player's jump compared with the court's normal jump ([REFERENCE_JUMPING]): 65 -> 0.76, 95 -> 1.71. */
    static func jumpScale(jumping: Int) -> Float {
        return verticalJumpM(jumping: jumping) / verticalJumpM(jumping: REFERENCE_JUMPING)
    }

    // Kotlin positional call forms.
    static func standingReachM(_ heightM: Float) -> Float { return standingReachM(heightM: heightM) }
    static func verticalJumpM(_ jumping: Int) -> Float { return verticalJumpM(jumping: jumping) }
    static func rimReachM(_ heightM: Float, _ jumping: Int) -> Float { return rimReachM(heightM: heightM, jumping: jumping) }
    static func aboveRimM(_ heightM: Float, _ jumping: Int) -> Float { return aboveRimM(heightM: heightM, jumping: jumping) }
    static func forHeight(_ referenceM: Float, _ heightM: Float) -> Float {
        return forHeight(referenceM: referenceM, heightM: heightM)
    }
    static func contactRadiusM(_ heightM: Float, _ strength: Int, _ weight: Int) -> Float {
        return contactRadiusM(heightM: heightM, strength: strength, weight: weight)
    }
    static func jumpLiftWorldM(_ jumping: Int) -> Float { return jumpLiftWorldM(jumping: jumping) }
    static func jumpScale(_ jumping: Int) -> Float { return jumpScale(jumping: jumping) }
}
