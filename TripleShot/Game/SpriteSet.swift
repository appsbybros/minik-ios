import Foundation

// Port of game/SpriteSet.kt (Android 6b21d6b; new in 7a66b3d, DRAWN_LEFT_PICTURES in 9936142). Kotlin
// `object SpriteSet` -> an enum with static members (`const val` -> `static let`).

/**
 * The two switches for the player pictures added on 2026-12-03 (owner: "let's try with the diagonal pictures ... If not,
 * just leave yourself a way back so we can delete them if not good").
 *
 * All the new pictures are in res/drawable-nodpi as `basket_<character>_diag_*` and `basket_<character>_form_*`, and
 * their frame tables are in view/BasketballDiagonalArt.kt; nothing else refers to them.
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
}
