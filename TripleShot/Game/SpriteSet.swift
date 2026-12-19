import Foundation

// Port of game/SpriteSet.kt (Android 35474fa; new in 7a66b3d, DRAWN_LEFT_PICTURES in 9936142, SPREAD_WINGS_IN_AIR in
// c5ff414, ONE_HAND_HIGHER_BLOCKS in 270341b), Kotlin lines 1-54. Kotlin `object SpriteSet` -> an enum with static
// members (`const val` -> `static let`).

/**
 * The switches for the player pictures added on 2026-12-03, 2026-12-04 and 2026-12-05 (owner: "let's try with the diagonal
 * pictures ... If not, just leave yourself a way back so we can delete them if not good").
 *
 * All the new pictures are in res/drawable-nodpi as `basket_<character>_diag_*` and `basket_<character>_form_*`, and
 * their frame tables are in view/BasketballDiagonalArt.kt; nothing else refers to them. The spread-wing pictures
 * (`basket_<character>_wings_*`) are in view/BasketballSpreadWings.kt, the block pictures with one hand higher
 * (`basket_<character>_highblock_*`) in view/BasketballBlockArt.kt.
 */
enum SpriteSet {
    /**
     * Three-quarter views between the front, the side and the back (standing, running, dribbling and shooting), so a turn
     * passes through the diagonal and a shot faces the basket at the nearest of eight directions. false: every character
     * has the four views of before (front, back, side and the mirrored side) and turns exactly as before.
     */
    static let DIAGONAL_VIEWS: Bool = true

    /**
     * The shooting set pictures with a real shooting form (the shooting hand under and behind the ball, the palm partly
     * visible, the guide hand on the side, the elbow under the ball). false: the old set pictures (both hands side by
     * side behind the ball) come back, and shots are drawn in the four views only.
     */
    static let NEW_SHOT_FORM: Bool = true

    /**
     * Left-side pictures for the characters with writing on their clothes (Rooza, Coach 67, Ace 23, Buddy 23, Dunkicorn):
     * a picture the game draws mirrored (side pictures, steal, block, rebound, side dunks) is drawn from its own left-side
     * file with the writing the right way round, and their front and back pictures are never mirrored
     * (view/BasketballLeftArt, files `*_left.webp`). false: those pictures are mirrored as before ("23" reads "ES").
     */
    static let DRAWN_LEFT_PICTURES: Bool = true

    /**
     * Gaya and Comet with their wings spread wide while they are in the air (owner 2026-12-04: "it would be cool to see
     * ... Gaya or Comet in the air, with wings spread"): their block, rebound (also the alley-oop catch), dunk and
     * jump-shot set and follow-through pictures, in every view they have, come from view/BasketballSpreadWings
     * (files `basket_<character>_wings_*.webp`: the same pictures with the wings spread, the body the same size and in the
     * same place). false: the pictures of before (Gaya's wings half closed, Comet's set and follow-through without wings).
     */
    static let SPREAD_WINGS_IN_AIR: Bool = true

    /**
     * Blocks with one hand reaching higher (owner 2026-12-05, about Dunkicorn's block: "not look like he's trying to
     * catch the ball, but like with one hand higher to try and block the shot"). Dunkicorn, Ace 23, Buddy 23, BOB, Rooza,
     * Kyra and Gaya blocked with both arms up side by side; their block pictures in the front, back and side views (and
     * the drawn left-side copies of the side pictures with a number or a word) now reach up with one open hand while the
     * other arm is lower (view/BasketballBlockArt, files `basket_<character>_highblock_*`; Gaya's with spread wings
     * `basket_kyra_wings_highblock_*`). The body keeps the size and place of the old block picture; the ball point (the
     * hand a 1-on-1 block meets the ball with) is the high hand. false: the pictures of before (both arms up).
     */
    static let ONE_HAND_HIGHER_BLOCKS: Bool = true
}
