import Foundation

// Port of game/PlayerSize.kt (Android 26e145b; new in 58296b9, characters at their real height since d01feaf, Ace 23's
// picture fit [PICTURE_FIT] in 54cc52f), statement by statement. Kotlin `object PlayerSize` -> an enum with static
// members (`const val` -> `static let`). Every function has the labelled form (the Kotlin parameter names) and the
// positional form. Float maths in the Kotlin operation order.

/**
 * How big the players are drawn in the 3D court (1-on-1, 2×2, 3×3, HORSE and the shooting challenge all use it).
 *
 * Owner (2026-12-02, video bb3): "The players are a bit, a bit too small. The ball is the right size, so adjust them to
 * the ball." Each picture's authored height (targetHeightDp, 0.012 m per dp) is multiplied by [WORLD_SCALE]; the ball
 * (0.26 m radius), the basket and the court keep their size. Ball sockets, hand sockets, dunk reach, the arrow over the
 * controlled player and the touch areas are all measured on the drawn picture, so they follow it.
 *
 * Owner (2026-12-03): every character at its real height ("Flare about 1.90 m ... Buddy 1.28"). Each character is
 * drawn [PICTURE_M_PER_REAL_M] world metres per real metre of its height (BasketballRatings.heightM): one factor for
 * the whole roster, chosen so the roster's average size stays the size the owner approved on 2026-12-02 (next to the
 * ball). All the frames of one character keep their sizes against each other (the per-frame heights in
 * TripleShotCharacterVisuals); only the character's overall scale ([characterScale]) changes.
 */
enum PlayerSize {
    /** Metres per authored dp of a player picture (the old 2D renderer's dp). */
    static let METRES_PER_DP: Float = 0.012

    /** Players are drawn 10% bigger than their authored heights (the owner asked for a small step, 8-12%). */
    static let WORLD_SCALE: Float = 1.10

    /**
     * World metres a character is drawn per real metre of its height. On 2026-12-02 the roster's standing pictures
     * averaged 2.50 world metres to the top of the head; the roster's real heights average 1.685 m.
     */
    static let PICTURE_M_PER_REAL_M: Float = 1.485

    /**
     * Height of each character's standing front picture from the feet to the top of the head, in authored dp, measured
     * on 2026-12-03 on the idle front frame as the game draws it (ears, the horn, hats and the propeller are not
     * height). Measure a character again here when its standing picture or that frame's targetHeightDp changes.
     */
    static let STANDING_HEAD_DP: [String: Float] = [
        TripleShotCharacterRoster.ID_WOMAN_DARK: 179.6,
        TripleShotCharacterRoster.ID_NOVA: 198.9,
        TripleShotCharacterRoster.ID_COACH_67: 182.2,
        TripleShotCharacterRoster.ID_ZEPHYR: 198.7,
        TripleShotCharacterRoster.ID_FLARE: 188.3,
        TripleShotCharacterRoster.ID_KYRA: 199.2,
        TripleShotCharacterRoster.ID_KYRA_ORIGINAL: 199.1,
        TripleShotCharacterRoster.ID_BOB: 176.0,
        TripleShotCharacterRoster.ID_ROOZA: 175.1,
        TripleShotCharacterRoster.ID_UNICORN_32: 177.5,
        TripleShotCharacterRoster.ID_ACE_23: 198.5,
        TripleShotCharacterRoster.ID_BUDDY_23: 187.8
    ]

    /**
     * Owner 2026-12-09 (review 7.6, S7A): "ACE appears slightly too large. The issue is not necessarily his intended
     * height; the character image itself looks larger than those of the other players. Adjust the overall image scale
     * so it fits the rest of the cast." A character drawn bulkier than the cast gets a smaller overall picture scale;
     * its real height (shown under the name, used for reach and the ratings) does not change.
     *
     * Measured 2026-12-09 on the standing front pictures as the game draws them: how much of the screen a figure
     * covers for its height (square root of the drawn area over the drawn height) is 0.516 for the median human
     * player and 0.561 for Ace 23, so his pictures are drawn 0.516 / 0.561 = 0.92 of his real-height scale.
     */
    static let PICTURE_FIT: [String: Float] = [
        TripleShotCharacterRoster.ID_ACE_23: 0.92
    ]

    /** Height in metres of a picture authored [heightDp] tall, for a character at scale 1. */
    static func pictureHeightM(heightDp: Float) -> Float { return heightDp * METRES_PER_DP * WORLD_SCALE }

    /** A length measured on an authored (unscaled) player, e.g. a fixed label height above the feet, as drawn now. */
    static func scaledM(authoredM: Float) -> Float { return authoredM * WORLD_SCALE }

    /** [scaledM] for a character drawn at [characterScale]. */
    static func scaledM(authoredM: Float, characterScale: Float) -> Float {
        return scaledM(authoredM: authoredM) * characterScale
    }

    /** The scale that draws a standing picture [standingHeadDp] tall (feet to head) at [realHeightM]. */
    static func scaleFor(realHeightM: Float, standingHeadDp: Float) -> Float {
        return standingHeadDp <= 0 ? 1 : realHeightM * PICTURE_M_PER_REAL_M / pictureHeightM(heightDp: standingHeadDp)
    }

    /**
     * How much larger (above 1) or smaller than its authored pictures a character is drawn: its real height, times its
     * [PICTURE_FIT]; 1 for an unknown id.
     */
    static func characterScale(characterId: String?) -> Float {
        guard let profile = TripleShotCharacterRoster.find(id: characterId) else { return 1 }
        guard let head = STANDING_HEAD_DP[profile.id] else { return 1 }
        return scaleFor(realHeightM: profile.ratings.heightM, standingHeadDp: head) * (PICTURE_FIT[profile.id] ?? 1)
    }

    // Kotlin positional call forms.
    static func pictureHeightM(_ heightDp: Float) -> Float { return pictureHeightM(heightDp: heightDp) }
    static func scaledM(_ authoredM: Float) -> Float { return scaledM(authoredM: authoredM) }
    static func scaledM(_ authoredM: Float, _ characterScale: Float) -> Float {
        return scaledM(authoredM: authoredM, characterScale: characterScale)
    }
    static func scaleFor(_ realHeightM: Float, _ standingHeadDp: Float) -> Float {
        return scaleFor(realHeightM: realHeightM, standingHeadDp: standingHeadDp)
    }
    static func characterScale(_ characterId: String?) -> Float { return characterScale(characterId: characterId) }
}
