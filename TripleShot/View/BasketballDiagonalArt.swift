import Foundation

// Port of view/BasketballDiagonalArt.kt (Android 26e145b; new in 7a66b3d, every character's pictures in d7e3888 ..
// 92455a7, sizes in 70b7a4d, 07a6bdd, 1c80e73, the left shorts in 90c18b7, round-4 heights in b9f70d8 / 3276ae1, the
// dribble hand points re-measured in 90c1a97, Kyra's and Comet's front set pictures bigger in 4add0ad), statement by
// statement.
// Kotlin `object BasketballDiagonalArt` -> an enum with static members. Drawable ids are their Android resource names
// (R.drawable.x is a String); `FloatArray` is `[Float]` and `RectF` is ARectF, with the same Float literals in the same
// order. The `by lazy` tables are static lets built once; the Kotlin `private val hands` table is `handTable` here (a
// stored property and a method may not share the name `hands` in Swift); the public functions keep the Kotlin names.
// The two ConcurrentHashMaps (`finished`, `lastLogged`) are dictionaries behind one lock. `BuildConfig.DEBUG` is the
// Swift DEBUG build flag; `android.os.SystemClock.uptimeMillis()` is ASystemClock.uptimeMillis(). Every function has
// the labelled form (the Kotlin parameter names) and the positional form.

/**
 * The player pictures added on 2026-12-03 (owner: "let's try with the diagonal pictures, it will probably make the game
 * much prettier. If not, just leave yourself a way back so we can delete them"), generated with Codex from each
 * character's own pictures, cut out on a transparent background and sized to the character's standing pictures.
 *
 * - Three-quarter views (`basket_<character>_diag_<front|back>[_left]_<pose>`): standing, two running steps and the
 *   jump shot (gather, set, follow-through), facing right; mirrored for the left, except characters with writing on
 *   the shirt, whose left pictures are their own files (the writing reads the right way round).
 * - Shooting set pictures with a real shooting form (`basket_<character>_form_<front|side|back>_set`): the shooting
 *   hand under and behind the ball with part of the palm visible, the guide hand on the side, the elbow under the ball.
 *
 * Each shooting frame names the ball's middle (ballSourceX/Y), the middle of the shooting palm (palmSourceX/Y) and the
 * hand in front of the ball (ballForegroundRect01), in source pixels / fractions like the other frame tables.
 * The heights (the fourth number) of the pictures more than 7% off the standing picture of their view were set to the
 * standing scale on 2026-12-04 (round 4, see TripleShotCharacterVisualCatalog).
 *
 * Way back: game/SpriteSet (DIAGONAL_VIEWS, NEW_SHOT_FORM). To delete the pictures: this file, its two calls
 * (TripleShotCharacterVisualCatalog.find and TripleShotHandSockets.hands), the State.diagonal field and the files
 * res/drawable-nodpi/basket_*_diag_*.webp and basket_*_form_*.webp.
 */
enum BasketballDiagonalArt {

    private static func f(_ res: ADrawableRes, _ w: Float, _ h: Float, _ heightDp: Float, _ anchorX01: Float = 0.5,
                          ball: [Float]? = nil, palm: [Float]? = nil, foreground: ARectF? = nil) -> CharacterSpriteFrame {
        return CharacterSpriteFrame(res, anchorX01, 1, ball.map { $0[0] * w }, ball.map { $0[1] * h }, heightDp, foreground,
                                    palm.map { $0[0] * w }, palm.map { $0[1] * h })
    }

    /** Three-quarter views per character id: front three-quarter and back three-quarter (and Dunkicorn's drawn left ones). */
    private static let diagonals: [String: CharacterDiagonalSprites] = {
        var d: [String: CharacterDiagonalSprites] = [:]
        d["nova"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_nova_diag_front_idle, 124, 339, 199.1, 0.5, ball: [0.954, 0.529]),
            run: [
                f(R.drawable.basket_nova_diag_front_run1, 224, 320, 175, 0.5, ball: [0.791, 0.376]),
                f(R.drawable.basket_nova_diag_front_run2, 154, 326, 178.6, 0.5, ball: [0.671, 0.506])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_nova_diag_front_low, 166, 330, 179.6, 0.5, ball: [0.7584, 0.4652], foreground: ARectF(0.5964, 0.4152, 0.9277, 0.5364)),
                mid: f(R.drawable.basket_nova_diag_front_low, 166, 330, 179.6, 0.5, ball: [0.7584, 0.4652], foreground: ARectF(0.5964, 0.4152, 0.9277, 0.5364)),
                set: f(R.drawable.basket_nova_diag_front_set, 112, 350, 205.9, 0.5, ball: [0.2289, 0.0594], palm: [0.2487, 0.1425], foreground: ARectF(0.125, 0.0629, 0.4732, 0.1486)),
                release: f(R.drawable.basket_nova_diag_front_release, 138, 349, 205.2, 0.5, ball: [0.7853, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_nova_diag_back_idle, 120, 333, 195.9, 0.5, ball: [0.945, 0.549]),
            run: [
                f(R.drawable.basket_nova_diag_back_run1, 218, 316, 186.1, 0.5, ball: [0.727, 0.587]),
                f(R.drawable.basket_nova_diag_back_run2, 170, 336, 197.5, 0.5, ball: [0.835, 0.606])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_nova_diag_back_low, 208, 317, 186.3, 0.5, ball: [0.8725, 0.4158], foreground: ARectF(0.7452, 0.4101, 0.9904, 0.5047)),
                mid: f(R.drawable.basket_nova_diag_back_low, 208, 317, 186.3, 0.5, ball: [0.8725, 0.4158], foreground: ARectF(0.7452, 0.4101, 0.9904, 0.5047)),
                set: f(R.drawable.basket_nova_diag_back_set, 156, 332, 195.1, 0.5, ball: [0.8389, 0.0544], palm: [0.8459, 0.1396], foreground: ARectF(0.6859, 0.0542, 0.9551, 0.1446)),
                release: f(R.drawable.basket_nova_diag_back_release, 188, 342, 201.1, 0.5, ball: [0.8902, 0.03]))))
        d["unicorn_32"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_unicorn_32_diag_front_idle, 238, 345, 203, 0.5, ball: [0.822, 0.67]),
            run: [
                f(R.drawable.basket_unicorn_32_diag_front_run1, 224, 337, 198, 0.5, ball: [0.84, 0.54]),
                f(R.drawable.basket_unicorn_32_diag_front_run2, 236, 342, 201, 0.5, ball: [0.835, 0.58])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_unicorn_32_diag_front_low, 222, 314, 199.8, 0.5, ball: [0.5988, 0.6475], foreground: ARectF(0.455, 0.5669, 0.7477, 0.7516)),
                mid: f(R.drawable.basket_unicorn_32_diag_front_low, 222, 314, 199.8, 0.5, ball: [0.5988, 0.6475], foreground: ARectF(0.455, 0.5669, 0.7477, 0.7516)),
                set: f(R.drawable.basket_unicorn_32_diag_front_set, 246, 401, 236, 0.5, ball: [0.3951, 0.1084], palm: [0.3725, 0.1907]),
                release: f(R.drawable.basket_unicorn_32_diag_front_release, 228, 360, 212, 0.5, ball: [0.5456, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_unicorn_32_diag_back_idle, 226, 357, 210, 0.5, ball: [0.881, 0.62]),
            run: [
                f(R.drawable.basket_unicorn_32_diag_back_run1, 256, 320, 188.5, 0.5, ball: [0.9, 0.36]),
                f(R.drawable.basket_unicorn_32_diag_back_run2, 294, 320, 188.5, 0.5, ball: [0.67, 0.56])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_unicorn_32_diag_back_low, 212, 301, 198.2, 0.5, ball: [0.8262, 0.5529], foreground: ARectF(0.6745, 0.4485, 0.9811, 0.6645)),
                mid: f(R.drawable.basket_unicorn_32_diag_back_low, 212, 301, 198.2, 0.5, ball: [0.8262, 0.5529], foreground: ARectF(0.6745, 0.4485, 0.9811, 0.6645)),
                set: f(R.drawable.basket_unicorn_32_diag_back_set, 184, 366, 215, 0.5, ball: [0.8088, 0.0999], palm: [0.8243, 0.1912], foreground: ARectF(0.6196, 0.0601, 0.9565, 0.1967)),
                release: f(R.drawable.basket_unicorn_32_diag_back_release, 252, 360, 212, 0.5, ball: [0.6034, 0.03]))),
        frontLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_unicorn_32_diag_front_left_idle, 238, 345, 203, 0.5, ball: [0.793, 0.7]),
            run: [
                f(R.drawable.basket_unicorn_32_diag_front_left_run1, 222, 337, 198, 0.5, ball: [0.864, 0.58]),
                f(R.drawable.basket_unicorn_32_diag_front_left_run2, 236, 342, 201, 0.5, ball: [0.591, 0.45])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_unicorn_32_diag_front_left_low, 222, 314, 199.8, 0.5, ball: [0.4011, 0.6475], foreground: ARectF(0.2568, 0.5478, 0.5495, 0.7325)),
                mid: f(R.drawable.basket_unicorn_32_diag_front_left_low, 222, 314, 199.8, 0.5, ball: [0.4011, 0.6475], foreground: ARectF(0.2568, 0.5478, 0.5495, 0.7325)),
                set: f(R.drawable.basket_unicorn_32_diag_front_left_set, 246, 401, 236, 0.5, ball: [0.6079, 0.1084], palm: [0.6316, 0.1905]),
                release: f(R.drawable.basket_unicorn_32_diag_front_left_release, 226, 360, 212, 0.5, ball: [0.4496, 0.03]))),
        backLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_unicorn_32_diag_back_left_idle, 226, 357, 210, 0.5, ball: [0.902, 0.66]),
            run: [
                f(R.drawable.basket_unicorn_32_diag_back_left_run1, 256, 320, 188.5, 0.5, ball: [0.82, 0.46]),
                f(R.drawable.basket_unicorn_32_diag_back_left_run2, 294, 320, 188.5, 0.5, ball: [0.84, 0.3])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_unicorn_32_diag_back_left_low, 212, 301, 198.2, 0.5, ball: [0.1726, 0.5529], foreground: ARectF(0.0189, 0.4452, 0.3302, 0.6645)),
                mid: f(R.drawable.basket_unicorn_32_diag_back_left_low, 212, 301, 198.2, 0.5, ball: [0.1726, 0.5529], foreground: ARectF(0.0189, 0.4452, 0.3302, 0.6645)),
                set: f(R.drawable.basket_unicorn_32_diag_back_left_set, 184, 366, 215, 0.5, ball: [0.1894, 0.0999], palm: [0.1701, 0.191], foreground: ARectF(0.0435, 0.0574, 0.3859, 0.1967)),
                release: f(R.drawable.basket_unicorn_32_diag_back_left_release, 252, 360, 212, 0.5, ball: [0.3926, 0.03]))))
        d["woman_dark"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_woman_dark_diag_front_idle, 134, 327, 192.2, 0.5, ball: [0.858, 0.541]),
            run: [
                f(R.drawable.basket_woman_dark_diag_front_run1, 286, 314, 161.6, 0.5, ball: [0.816, 0.435]),
                f(R.drawable.basket_woman_dark_diag_front_run2, 298, 312, 159.7, 0.5, ball: [0.728, 0.383])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_woman_dark_diag_front_low, 124, 306, 180, 0.5, ball: [0.7837, 0.4864], foreground: ARectF(0.6048, 0.4346, 0.9758, 0.5523)),
                mid: f(R.drawable.basket_woman_dark_diag_front_low, 124, 306, 180, 0.5, ball: [0.7837, 0.4864], foreground: ARectF(0.6048, 0.4346, 0.9758, 0.5523)),
                set: f(R.drawable.basket_woman_dark_diag_front_set, 138, 332, 195.5, 0.5, ball: [0.7292, 0.0591], palm: [0.7024, 0.1452], foreground: ARectF(0.5725, 0.0633, 0.913, 0.1506)),
                release: f(R.drawable.basket_woman_dark_diag_front_release, 142, 339, 199.6, 0.5, ball: [0.3705, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_woman_dark_diag_back_idle, 136, 339, 199.6, 0.5, ball: [0.963, 0.526]),
            run: [
                f(R.drawable.basket_woman_dark_diag_back_run1, 294, 321, 168.7, 0.5, ball: [0.735, 0.754]),
                f(R.drawable.basket_woman_dark_diag_back_run2, 266, 334, 177, 0.5, ball: [0.714, 0.753])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_woman_dark_diag_back_low, 190, 312, 171.2, 0.5, ball: [0.8714, 0.4244], foreground: ARectF(0.7474, 0.3494, 1, 0.5032)),
                mid: f(R.drawable.basket_woman_dark_diag_back_low, 190, 312, 171.2, 0.5, ball: [0.8714, 0.4244], foreground: ARectF(0.7474, 0.3494, 1, 0.5032)),
                set: f(R.drawable.basket_woman_dark_diag_back_set, 170, 336, 197.5, 0.5, ball: [0.8337, 0.07], palm: [0.8385, 0.1594], foreground: ARectF(0.6706, 0.0387, 0.9471, 0.1637)),
                release: f(R.drawable.basket_woman_dark_diag_back_release, 162, 339, 199.2, 0.5, ball: [0.8765, 0.03]))))
        d["rooza"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_rooza_diag_front_idle, 224, 289, 170, 0.5, ball: [0.77, 0.64]),
            run: [
                f(R.drawable.basket_rooza_diag_front_run1, 252, 285, 167.5, 0.5, ball: [0.82, 0.48]),
                f(R.drawable.basket_rooza_diag_front_run2, 256, 286, 168.3, 0.5, ball: [0.77, 0.6])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_rooza_diag_front_low, 226, 287, 168.9, 0.5, ball: [0.6217, 0.7076], foreground: ARectF(0.4912, 0.6237, 0.7566, 0.8084)),
                mid: f(R.drawable.basket_rooza_diag_front_low, 226, 287, 168.9, 0.5, ball: [0.6217, 0.7076], foreground: ARectF(0.4912, 0.6237, 0.7566, 0.8084)),
                set: f(R.drawable.basket_rooza_diag_front_set, 180, 286, 168.2, 0.5, ball: [0.7375, 0.1603], palm: [0.7169, 0.2668], foreground: ARectF(0.5944, 0.1573, 0.9, 0.2727)),
                release: f(R.drawable.basket_rooza_diag_front_release, 224, 285, 167.6, 0.5, ball: [0.5661, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_rooza_diag_back_idle, 192, 340, 200, 0.5, ball: [0.7, 0.56]),
            run: [
                f(R.drawable.basket_rooza_diag_back_run1, 220, 337, 198, 0.5, ball: [0.82, 0.38]),
                f(R.drawable.basket_rooza_diag_back_run2, 216, 344, 202.2, 0.5, ball: [0.79, 0.48])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_rooza_diag_back_low, 214, 333, 195.6, 0.5, ball: [0.7329, 0.5257], foreground: ARectF(0.6028, 0.4474, 0.8692, 0.6126)),
                mid: f(R.drawable.basket_rooza_diag_back_low, 214, 333, 195.6, 0.5, ball: [0.7329, 0.5257], foreground: ARectF(0.6028, 0.4474, 0.8692, 0.6126)),
                set: f(R.drawable.basket_rooza_diag_back_set, 202, 340, 200.2, 0.5, ball: [0.8456, 0.1099], palm: [0.8365, 0.2028], foreground: ARectF(0.6931, 0.0971, 0.9653, 0.2088)),
                release: f(R.drawable.basket_rooza_diag_back_release, 200, 343, 201.7, 0.5, ball: [0.6597, 0.03]))),
        frontLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_rooza_diag_front_left_idle, 224, 289, 170, 0.5, ball: [0.71, 0.66]),
            run: [
                f(R.drawable.basket_rooza_diag_front_left_run1, 256, 288, 169.5, 0.5, ball: [0.72, 0.51]),
                f(R.drawable.basket_rooza_diag_front_left_run2, 258, 290, 170.7, 0.5, ball: [0.62, 0.48])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_rooza_diag_front_left_low, 226, 287, 169.1, 0.5, ball: [0.3768, 0.7079], foreground: ARectF(0.2434, 0.6237, 0.5133, 0.784)),
                mid: f(R.drawable.basket_rooza_diag_front_left_low, 226, 287, 169.1, 0.5, ball: [0.3768, 0.7079], foreground: ARectF(0.2434, 0.6237, 0.5133, 0.784)),
                set: f(R.drawable.basket_rooza_diag_front_left_set, 194, 287, 168.8, 0.5, ball: [0.3079, 0.1606], palm: [0.326, 0.267], foreground: ARectF(0.1598, 0.1568, 0.4433, 0.2718)),
                release: f(R.drawable.basket_rooza_diag_front_left_release, 218, 287, 168.9, 0.5, ball: [0.4298, 0.03]))),
        backLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_rooza_diag_back_left_idle, 192, 340, 200, 0.5, ball: [0.67, 0.58]),
            run: [
                f(R.drawable.basket_rooza_diag_back_left_run1, 220, 337, 198, 0.5, ball: [0.85, 0.44]),
                f(R.drawable.basket_rooza_diag_back_left_run2, 216, 344, 202.2, 0.5, ball: [0.72, 0.38])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_rooza_diag_back_left_low, 214, 333, 195.6, 0.5, ball: [0.2678, 0.5257], foreground: ARectF(0.1402, 0.4474, 0.4019, 0.6126)),
                mid: f(R.drawable.basket_rooza_diag_back_left_low, 214, 333, 195.6, 0.5, ball: [0.2678, 0.5257], foreground: ARectF(0.1402, 0.4474, 0.4019, 0.6126)),
                set: f(R.drawable.basket_rooza_diag_back_left_set, 202, 340, 200.2, 0.5, ball: [0.1535, 0.1099], palm: [0.1615, 0.2028], foreground: ARectF(0.0446, 0.0971, 0.3119, 0.2088)),
                release: f(R.drawable.basket_rooza_diag_back_left_release, 200, 343, 201.7, 0.5, ball: [0.3353, 0.03]))))
        d["coach_67"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_coach_67_diag_front_idle, 156, 337, 198.2, 0.5, ball: [0.964, 0.648]),
            run: [
                f(R.drawable.basket_coach_67_diag_front_run1, 254, 292, 171.9, 0.5, ball: [0.887, 0.422]),
                f(R.drawable.basket_coach_67_diag_front_run2, 260, 294, 173.1, 0.5, ball: [0.732, 0.45])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_coach_67_diag_front_low, 182, 312, 183.8, 0.5, ball: [0.6835, 0.6228], foreground: ARectF(0.5055, 0.5417, 0.8626, 0.7276)),
                mid: f(R.drawable.basket_coach_67_diag_front_low, 182, 312, 183.8, 0.5, ball: [0.6835, 0.6228], foreground: ARectF(0.5055, 0.5417, 0.8626, 0.7276)),
                set: f(R.drawable.basket_coach_67_diag_front_set, 162, 335, 196.8, 0.5, ball: [0.7444, 0.072], palm: [0.7212, 0.1619], foreground: ARectF(0.5926, 0.0955, 0.9136, 0.1672)),
                release: f(R.drawable.basket_coach_67_diag_front_release, 182, 338, 198.9, 0.5, ball: [0.5995, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_coach_67_diag_back_idle, 184, 335, 197.3, 0.5, ball: [0.965, 0.623]),
            run: [
                f(R.drawable.basket_coach_67_diag_back_run1, 252, 284, 167.1, 0.5, ball: [0.918, 0.4]),
                f(R.drawable.basket_coach_67_diag_back_run2, 154, 284, 167.3, 0.5, ball: [0.847, 0.418])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_coach_67_diag_back_low, 220, 319, 187.6, 0.5, ball: [0.8876, 0.4937], foreground: ARectF(0.7773, 0.442, 1, 0.5737)),
                mid: f(R.drawable.basket_coach_67_diag_back_low, 220, 319, 187.6, 0.5, ball: [0.8876, 0.4937], foreground: ARectF(0.7773, 0.442, 1, 0.5737)),
                set: f(R.drawable.basket_coach_67_diag_back_set, 212, 333, 195.8, 0.5, ball: [0.8683, 0.0744], palm: [0.8734, 0.1662], foreground: ARectF(0.7358, 0.0691, 0.9717, 0.1712)),
                release: f(R.drawable.basket_coach_67_diag_back_release, 208, 332, 195, 0.5, ball: [0.7478, 0.03]))),
        frontLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_coach_67_diag_front_left_idle, 152, 338, 198.7, 0.5, ball: [0.95, 0.667]),
            run: [
                f(R.drawable.basket_coach_67_diag_front_left_run1, 252, 293, 172.6, 0.5, ball: [0.887, 0.533]),
                f(R.drawable.basket_coach_67_diag_front_left_run2, 252, 295, 173.4, 0.5, ball: [0.91, 0.753])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_coach_67_diag_front_left_low, 192, 313, 183.9, 0.5, ball: [0.3017, 0.6222], foreground: ARectF(0.1354, 0.5399, 0.474, 0.722)),
                mid: f(R.drawable.basket_coach_67_diag_front_left_low, 192, 313, 183.9, 0.5, ball: [0.3017, 0.6222], foreground: ARectF(0.1354, 0.5399, 0.474, 0.722)),
                set: f(R.drawable.basket_coach_67_diag_front_left_set, 178, 335, 197, 0.5, ball: [0.2305, 0.073], palm: [0.252, 0.1631], foreground: ARectF(0.0843, 0.0985, 0.3764, 0.1701)),
                release: f(R.drawable.basket_coach_67_diag_front_left_release, 190, 339, 199.2, 0.5, ball: [0.4192, 0.03]))),
        backLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_coach_67_diag_back_left_idle, 180, 336, 197.7, 0.5, ball: [0.837, 0.612]),
            run: [
                f(R.drawable.basket_coach_67_diag_back_left_run1, 238, 285, 167.6, 0.5, ball: [0.886, 0.528]),
                f(R.drawable.basket_coach_67_diag_back_left_run2, 154, 285, 167.4, 0.5, ball: [0.853, 0.413])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_coach_67_diag_back_left_low, 216, 320, 188.5, 0.5, ball: [0.1147, 0.4924], foreground: ARectF(0.0046, 0.4281, 0.2315, 0.5688)),
                mid: f(R.drawable.basket_coach_67_diag_back_left_low, 216, 320, 188.5, 0.5, ball: [0.1147, 0.4924], foreground: ARectF(0.0046, 0.4281, 0.2315, 0.5688)),
                set: f(R.drawable.basket_coach_67_diag_back_left_set, 218, 334, 196.2, 0.5, ball: [0.1333, 0.0751], palm: [0.1289, 0.167], foreground: ARectF(0.0321, 0.0569, 0.2706, 0.1707)),
                release: f(R.drawable.basket_coach_67_diag_back_left_release, 204, 332, 195.4, 0.5, ball: [0.2437, 0.03]))))
        d["zephyr"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_zephyr_diag_front_idle, 156, 343, 201.6, 0.5, ball: [0.957, 0.598]),
            run: [
                f(R.drawable.basket_zephyr_diag_front_run1, 168, 325, 191, 0.5, ball: [0.964, 0.406]),
                f(R.drawable.basket_zephyr_diag_front_run2, 186, 321, 189, 0.5, ball: [0.803, 0.415])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_zephyr_diag_front_low, 176, 329, 175.2, 0.5, ball: [0.6947, 0.5404], foreground: ARectF(0.5284, 0.462, 0.8693, 0.617)),
                mid: f(R.drawable.basket_zephyr_diag_front_low, 176, 329, 175.2, 0.5, ball: [0.6947, 0.5404], foreground: ARectF(0.5284, 0.462, 0.8693, 0.617)),
                set: f(R.drawable.basket_zephyr_diag_front_set, 164, 390, 229.3, 0.5, ball: [0.6438, 0.0558], palm: [0.6144, 0.1304], foreground: ARectF(0.4939, 0.0462, 0.8049, 0.1359)),
                release: f(R.drawable.basket_zephyr_diag_front_release, 144, 379, 243.6, 0.5, ball: [0.1831, 0.03])),
            dribble: f(R.drawable.basket_zephyr_diag_front_dribble, 186, 334, 196.6, 0.5, ball: [0.965, 0.553])),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_zephyr_diag_back_idle, 130, 342, 201, 0.5, ball: [0.955, 0.586]),
            run: [
                f(R.drawable.basket_zephyr_diag_back_run1, 190, 332, 195.5, 0.5, ball: [0.854, 0.376]),
                f(R.drawable.basket_zephyr_diag_back_run2, 160, 340, 200.2, 0.5, ball: [0.958, 0.486])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_zephyr_diag_back_low, 196, 306, 179.8, 0.5, ball: [0.8657, 0.4767], foreground: ARectF(0.7347, 0.3987, 1, 0.5621)),
                mid: f(R.drawable.basket_zephyr_diag_back_low, 196, 306, 179.8, 0.5, ball: [0.8657, 0.4767], foreground: ARectF(0.7347, 0.3987, 1, 0.5621)),
                set: f(R.drawable.basket_zephyr_diag_back_set, 166, 391, 229.8, 0.5, ball: [0.8418, 0.0617], palm: [0.8237, 0.1373], foreground: ARectF(0.6807, 0.0435, 0.9518, 0.1432)),
                release: f(R.drawable.basket_zephyr_diag_back_release, 162, 351, 219.4, 0.5, ball: [0.8641, 0.03])),
            dribble: f(R.drawable.basket_zephyr_diag_back_dribble, 204, 298, 191.8, 0.5, ball: [0.96, 0.5])))
        d["kyra"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_kyra_diag_front_idle, 156, 341, 200.8, 0.5, ball: [0.951, 0.544]),
            run: [
                f(R.drawable.basket_kyra_diag_front_run1, 178, 331, 195, 0.5, ball: [0.858, 0.504]),
                f(R.drawable.basket_kyra_diag_front_run2, 178, 332, 195.1, 0.5, ball: [0.959, 0.421])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_kyra_diag_front_low, 184, 328, 193.1, 0.5, ball: [0.6577, 0.4857], foreground: ARectF(0.5054, 0.4543, 0.8152, 0.5671)),
                mid: f(R.drawable.basket_kyra_diag_front_low, 184, 328, 193.1, 0.5, ball: [0.6577, 0.4857], foreground: ARectF(0.5054, 0.4543, 0.8152, 0.5671)),
                set: f(R.drawable.basket_kyra_diag_front_set, 168, 389, 228.5, 0.5, ball: [0.6773, 0.0577], palm: [0.6566, 0.1337], foreground: ARectF(0.5357, 0.0591, 0.8393, 0.1388)),
                release: f(R.drawable.basket_kyra_diag_front_release, 150, 383, 238.5, 0.5, ball: [0.3822, 0.03])),
            dribble: f(R.drawable.basket_kyra_diag_front_dribble, 256, 297, 158.3, 0.5, ball: [0.962, 0.512])),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_kyra_diag_back_idle, 150, 341, 200.4, 0.5, ball: [0.957, 0.532]),
            run: [
                f(R.drawable.basket_kyra_diag_back_run1, 184, 330, 193.9, 0.5, ball: [0.763, 0.754]),
                f(R.drawable.basket_kyra_diag_back_run2, 188, 333, 195.7, 0.5, ball: [0.965, 0.651])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_kyra_diag_back_low, 182, 317, 186.7, 0.5, ball: [0.8888, 0.4255], foreground: ARectF(0.7912, 0.3785, 0.989, 0.4858)),
                mid: f(R.drawable.basket_kyra_diag_back_low, 182, 317, 186.7, 0.5, ball: [0.8888, 0.4255], foreground: ARectF(0.7912, 0.3785, 0.989, 0.4858)),
                set: f(R.drawable.basket_kyra_diag_back_set, 142, 344, 202.5, 0.5, ball: [0.8372, 0.0392], palm: [0.8394, 0.1169], foreground: ARectF(0.6901, 0.0581, 0.9648, 0.1221)),
                release: f(R.drawable.basket_kyra_diag_back_release, 160, 349, 222.5, 0.5, ball: [0.873, 0.03])),
            dribble: f(R.drawable.basket_kyra_diag_back_dribble, 214, 278, 177.3, 0.5, ball: [0.961, 0.597])))
        d["kyra_original"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_kyra_original_diag_front_idle, 142, 342, 201.4, 0.5, ball: [0.893, 0.53]),
            run: [
                f(R.drawable.basket_kyra_original_diag_front_run1, 178, 329, 193.7, 0.5, ball: [0.74, 0.753]),
                f(R.drawable.basket_kyra_original_diag_front_run2, 170, 331, 194.4, 0.5, ball: [0.958, 0.465])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_kyra_original_diag_front_low, 160, 289, 170, 0.5, ball: [0.6266, 0.5332], foreground: ARectF(0.4625, 0.4775, 0.8, 0.6194)),
                mid: f(R.drawable.basket_kyra_original_diag_front_low, 160, 289, 170, 0.5, ball: [0.6266, 0.5332], foreground: ARectF(0.4625, 0.4775, 0.8, 0.6194)),
                set: f(R.drawable.basket_kyra_original_diag_front_set, 152, 405, 238.3, 0.5, ball: [0.4953, 0.0677], palm: [0.4547, 0.1435], foreground: ARectF(0.3158, 0.0494, 0.6974, 0.1481)),
                release: f(R.drawable.basket_kyra_original_diag_front_release, 150, 390, 229.2, 0.5, ball: [0.3069, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_kyra_original_diag_back_idle, 142, 341, 200.5, 0.5, ball: [0.956, 0.529]),
            run: [
                f(R.drawable.basket_kyra_original_diag_back_run1, 182, 333, 196.1, 0.5, ball: [0.789, 0.753]),
                f(R.drawable.basket_kyra_original_diag_back_run2, 156, 334, 196.7, 0.5, ball: [0.893, 0.463])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_kyra_original_diag_back_low, 180, 306, 166.7, 0.5, ball: [0.8434, 0.4507], foreground: ARectF(0.7056, 0.3693, 0.9833, 0.5359)),
                mid: f(R.drawable.basket_kyra_original_diag_back_low, 180, 306, 166.7, 0.5, ball: [0.8434, 0.4507], foreground: ARectF(0.7056, 0.3693, 0.9833, 0.5359)),
                set: f(R.drawable.basket_kyra_original_diag_back_set, 154, 347, 203.9, 0.5, ball: [0.7914, 0.056], palm: [0.8316, 0.1368], foreground: ARectF(0.6364, 0.0605, 0.9286, 0.1441)),
                release: f(R.drawable.basket_kyra_original_diag_back_release, 146, 345, 202.7, 0.5, ball: [0.8486, 0.03]))))
        d["flare"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_flare_diag_front_idle, 120, 328, 193, 0.5, ball: [0.92, 0.57]),
            run: [
                f(R.drawable.basket_flare_diag_front_run1, 298, 279, 155.9, 0.5, ball: [0.759, 0.412]),
                f(R.drawable.basket_flare_diag_front_run2, 284, 273, 152.8, 0.5, ball: [0.671, 0.392])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_flare_diag_front_low, 222, 293, 160.8, 0.5, ball: [0.585, 0.5081], foreground: ARectF(0.4685, 0.4334, 0.7072, 0.5904)),
                mid: f(R.drawable.basket_flare_diag_front_low, 222, 293, 160.8, 0.5, ball: [0.585, 0.5081], foreground: ARectF(0.4685, 0.4334, 0.7072, 0.5904)),
                set: f(R.drawable.basket_flare_diag_front_set, 172, 393, 212.8, 0.5, ball: [0.6827, 0.0615], palm: [0.6712, 0.1386], foreground: ARectF(0.5291, 0.0483, 0.8488, 0.1425)),
                release: f(R.drawable.basket_flare_diag_front_release, 152, 385, 226.4, 0.5, ball: [0.1689, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_flare_diag_back_idle, 174, 339, 199.4, 0.5, ball: [0.959, 0.571]),
            run: [
                f(R.drawable.basket_flare_diag_back_run1, 198, 317, 186.7, 0.5, ball: [0.899, 0.373]),
                f(R.drawable.basket_flare_diag_back_run2, 182, 320, 188.4, 0.5, ball: [0.943, 0.451])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_flare_diag_back_low, 224, 333, 177.3, 0.5, ball: [0.82, 0.4834], foreground: ARectF(0.6875, 0.3964, 0.9509, 0.5736)),
                mid: f(R.drawable.basket_flare_diag_back_low, 224, 333, 177.3, 0.5, ball: [0.82, 0.4834], foreground: ARectF(0.6875, 0.3964, 0.9509, 0.5736)),
                set: f(R.drawable.basket_flare_diag_back_set, 192, 344, 202.5, 0.5, ball: [0.8714, 0.0547], palm: [0.861, 0.1373], foreground: ARectF(0.8021, 0.1017, 0.9583, 0.1424)),
                release: f(R.drawable.basket_flare_diag_back_release, 212, 374, 219.9, 0.5, ball: [0.8745, 0.03]))))
        d["ace_23"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_ace_23_diag_front_idle, 170, 353, 207.5, 0.5, ball: [0.946, 0.663]),
            run: [
                f(R.drawable.basket_ace_23_diag_front_run1, 224, 322, 189.5, 0.5, ball: [0.916, 0.426]),
                f(R.drawable.basket_ace_23_diag_front_run2, 244, 317, 186.4, 0.5, ball: [0.835, 0.411])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_ace_23_diag_front_low, 202, 354, 208.3, 0.5, ball: [0.5924, 0.5978], foreground: ARectF(0.4208, 0.5282, 0.7723, 0.6977)),
                mid: f(R.drawable.basket_ace_23_diag_front_low, 202, 354, 208.3, 0.5, ball: [0.5924, 0.5978], foreground: ARectF(0.4208, 0.5282, 0.7723, 0.6977)),
                set: f(R.drawable.basket_ace_23_diag_front_set, 188, 391, 229.8, 0.5, ball: [0.6989, 0.0888], palm: [0.6727, 0.1736]),
                release: f(R.drawable.basket_ace_23_diag_front_release, 174, 385, 226.4, 0.5, ball: [0.2006, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_ace_23_diag_back_idle, 184, 353, 207.5, 0.5, ball: [0.943, 0.657]),
            run: [
                f(R.drawable.basket_ace_23_diag_back_run1, 206, 331, 194.6, 0.5, ball: [0.955, 0.425]),
                f(R.drawable.basket_ace_23_diag_back_run2, 178, 331, 194.9, 0.5, ball: [0.936, 0.552])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_ace_23_diag_back_low, 232, 327, 192.1, 0.5, ball: [0.8648, 0.5069], foreground: ARectF(0.7328, 0.4159, 0.9957, 0.6024)),
                mid: f(R.drawable.basket_ace_23_diag_back_low, 232, 327, 192.1, 0.5, ball: [0.8648, 0.5069], foreground: ARectF(0.7328, 0.4159, 0.9957, 0.6024)),
                set: f(R.drawable.basket_ace_23_diag_back_set, 226, 385, 226.4, 0.5, ball: [0.8337, 0.1016], palm: [0.8247, 0.1884], foreground: ARectF(0.6726, 0.0519, 0.9602, 0.1922)),
                release: f(R.drawable.basket_ace_23_diag_back_release, 208, 372, 219, 0.5, ball: [0.8614, 0.03]))),
        frontLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_ace_23_diag_front_left_idle, 166, 354, 208.3, 0.5, ball: [0.964, 0.663]),
            run: [
                f(R.drawable.basket_ace_23_diag_front_left_run1, 224, 322, 189.5, 0.5, ball: [0.934, 0.544]),
                f(R.drawable.basket_ace_23_diag_front_left_run2, 242, 318, 187.3, 0.5, ball: [0.9, 0.752])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_ace_23_diag_front_left_low, 194, 356, 209.3, 0.5, ball: [0.4282, 0.5966], foreground: ARectF(0.2474, 0.5225, 0.6134, 0.6966)),
                mid: f(R.drawable.basket_ace_23_diag_front_left_low, 194, 356, 209.3, 0.5, ball: [0.4282, 0.5966], foreground: ARectF(0.2474, 0.5225, 0.6134, 0.6966)),
                set: f(R.drawable.basket_ace_23_diag_front_left_set, 174, 394, 231.8, 0.5, ball: [0.319, 0.0894], palm: [0.3467, 0.1735]),
                release: f(R.drawable.basket_ace_23_diag_front_left_release, 170, 386, 227, 0.5, ball: [0.7896, 0.03]))),
        backLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_ace_23_diag_back_left_idle, 176, 353, 207.8, 0.5, ball: [0.902, 0.648]),
            run: [
                f(R.drawable.basket_ace_23_diag_back_left_run1, 196, 330, 194.4, 0.5, ball: [0.904, 0.505]),
                f(R.drawable.basket_ace_23_diag_back_left_run2, 194, 332, 195.2, 0.5, ball: [0.857, 0.4])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_ace_23_diag_back_left_low, 226, 327, 192.3, 0.5, ball: [0.1388, 0.5067], foreground: ARectF(0.0088, 0.4128, 0.2788, 0.6055)),
                mid: f(R.drawable.basket_ace_23_diag_back_left_low, 226, 327, 192.3, 0.5, ball: [0.1388, 0.5067], foreground: ARectF(0.0088, 0.4128, 0.2788, 0.6055)),
                set: f(R.drawable.basket_ace_23_diag_back_left_set, 208, 385, 226.3, 0.5, ball: [0.1807, 0.1015], palm: [0.1906, 0.1884], foreground: ARectF(0.0481, 0.0494, 0.3606, 0.1922)),
                release: f(R.drawable.basket_ace_23_diag_back_left_release, 204, 373, 219.2, 0.5, ball: [0.1326, 0.03]))))
        d["buddy_23"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_buddy_23_diag_front_idle, 218, 340, 200, 0.5, ball: [0.79, 0.56]),
            run: [
                f(R.drawable.basket_buddy_23_diag_front_run1, 230, 318, 187, 0.5, ball: [0.82, 0.43]),
                f(R.drawable.basket_buddy_23_diag_front_run2, 262, 317, 186.2, 0.5, ball: [0.79, 0.51])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_buddy_23_diag_front_low, 234, 340, 200, 0.5, ball: [0.6164, 0.6453], foreground: ARectF(0.4744, 0.5676, 0.765, 0.7441)),
                mid: f(R.drawable.basket_buddy_23_diag_front_low, 234, 340, 200, 0.5, ball: [0.6164, 0.6453], foreground: ARectF(0.4744, 0.5676, 0.765, 0.7441)),
                set: f(R.drawable.basket_buddy_23_diag_front_set, 200, 336, 215.3, 0.5, ball: [0.7722, 0.0945], palm: [0.7617, 0.1921], foreground: ARectF(0.67, 0.0744, 0.94, 0.1964)),
                release: f(R.drawable.basket_buddy_23_diag_front_release, 214, 339, 216.9, 0.5, ball: [0.4283, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_buddy_23_diag_back_idle, 210, 340, 200, 0.5, ball: [0.82, 0.54]),
            run: [
                f(R.drawable.basket_buddy_23_diag_back_run1, 260, 325, 191.2, 0.5, ball: [0.85, 0.41]),
                f(R.drawable.basket_buddy_23_diag_back_run2, 274, 320, 188.4, 0.5, ball: [0.82, 0.54])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_buddy_23_diag_back_low, 210, 308, 180.9, 0.5, ball: [0.832, 0.5415], foreground: ARectF(0.6952, 0.4513, 0.9714, 0.6364)),
                mid: f(R.drawable.basket_buddy_23_diag_back_low, 210, 308, 180.9, 0.5, ball: [0.832, 0.5415], foreground: ARectF(0.6952, 0.4513, 0.9714, 0.6364)),
                set: f(R.drawable.basket_buddy_23_diag_back_set, 218, 348, 204.5, 0.5, ball: [0.8254, 0.1133], palm: [0.8197, 0.2096], foreground: ARectF(0.656, 0.0747, 0.945, 0.2126)),
                release: f(R.drawable.basket_buddy_23_diag_back_release, 244, 341, 200.7, 0.5, ball: [0.5907, 0.03]))),
        frontLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_buddy_23_diag_front_left_idle, 222, 341, 200.7, 0.5, ball: [0.75, 0.58]),
            run: [
                f(R.drawable.basket_buddy_23_diag_front_left_run1, 238, 319, 187.8, 0.5, ball: [0.79, 0.43]),
                f(R.drawable.basket_buddy_23_diag_front_left_run2, 262, 317, 186.6, 0.5, ball: [0.42, 0.43])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_buddy_23_diag_front_left_low, 230, 340, 200.3, 0.5, ball: [0.3717, 0.6466], foreground: ARectF(0.2261, 0.5647, 0.5217, 0.7471)),
                mid: f(R.drawable.basket_buddy_23_diag_front_left_low, 230, 340, 200.3, 0.5, ball: [0.3717, 0.6466], foreground: ARectF(0.2261, 0.5647, 0.5217, 0.7471)),
                set: f(R.drawable.basket_buddy_23_diag_front_left_set, 198, 336, 216.8, 0.5, ball: [0.2203, 0.0955], palm: [0.2333, 0.1931], foreground: ARectF(0.0556, 0.0982, 0.3384, 0.1994)),
                release: f(R.drawable.basket_buddy_23_diag_front_left_release, 210, 339, 216.3, 0.5, ball: [0.5555, 0.03]))),
        backLeft: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_buddy_23_diag_back_left_idle, 194, 341, 200.7, 0.5, ball: [0.79, 0.58]),
            run: [
                f(R.drawable.basket_buddy_23_diag_back_left_run1, 280, 327, 192.1, 0.5, ball: [0.85, 0.36]),
                f(R.drawable.basket_buddy_23_diag_back_left_run2, 278, 321, 188.8, 0.5, ball: [0.77, 0.34])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_buddy_23_diag_back_left_low, 222, 308, 181.2, 0.5, ball: [0.2132, 0.5406], foreground: ARectF(0.0856, 0.4513, 0.3423, 0.6364)),
                mid: f(R.drawable.basket_buddy_23_diag_back_left_low, 222, 308, 181.2, 0.5, ball: [0.2132, 0.5406], foreground: ARectF(0.0856, 0.4513, 0.3423, 0.6364)),
                set: f(R.drawable.basket_buddy_23_diag_back_left_set, 216, 349, 205.4, 0.5, ball: [0.1716, 0.1158], palm: [0.1784, 0.2116], foreground: ARectF(0.0556, 0.0745, 0.3472, 0.2149)),
                release: f(R.drawable.basket_buddy_23_diag_back_left_release, 240, 342, 201.2, 0.5, ball: [0.3963, 0.03]))))
        d["bob"] = CharacterDiagonalSprites(
        front: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_bob_diag_front_idle, 120, 299, 176, 0.5, ball: [0.953, 0.642]),
            run: [
                f(R.drawable.basket_bob_diag_front_run1, 232, 268, 157.9, 0.5, ball: [0.849, 0.393]),
                f(R.drawable.basket_bob_diag_front_run2, 224, 257, 151, 0.5, ball: [0.8, 0.365])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_bob_diag_front_low, 144, 270, 159, 0.5, ball: [0.6724, 0.5466], foreground: ARectF(0.4861, 0.4815, 0.8681, 0.6444)),
                mid: f(R.drawable.basket_bob_diag_front_low, 144, 270, 159, 0.5, ball: [0.6724, 0.5466], foreground: ARectF(0.4861, 0.4815, 0.8681, 0.6444)),
                set: f(R.drawable.basket_bob_diag_front_set, 152, 301, 176.8, 0.5, ball: [0.7364, 0.0724], palm: [0.7192, 0.1703], foreground: ARectF(0.5855, 0.0664, 0.9145, 0.1761)),
                release: f(R.drawable.basket_bob_diag_front_release, 146, 333, 196.2, 0.5, ball: [0.2089, 0.03]))),
        back: CharacterDiagonalPoses(
            idle: f(R.drawable.basket_bob_diag_back_idle, 134, 299, 176, 0.5, ball: [0.955, 0.652]),
            run: [
                f(R.drawable.basket_bob_diag_back_run1, 214, 261, 153.7, 0.5, ball: [0.858, 0.412]),
                f(R.drawable.basket_bob_diag_back_run2, 178, 261, 153.7, 0.5, ball: [0.953, 0.699])],
            shot: CharacterShotSprites(
                low: f(R.drawable.basket_bob_diag_back_low, 156, 238, 140.1, 0.5, ball: [0.8391, 0.524], foreground: ARectF(0.6987, 0.437, 0.9872, 0.6176)),
                mid: f(R.drawable.basket_bob_diag_back_low, 156, 238, 140.1, 0.5, ball: [0.8391, 0.524], foreground: ARectF(0.6987, 0.437, 0.9872, 0.6176)),
                set: f(R.drawable.basket_bob_diag_back_set, 178, 341, 200.6, 0.5, ball: [0.8321, 0.078], palm: [0.8287, 0.1691], foreground: ARectF(0.6685, 0.0674, 0.9719, 0.173)),
                release: f(R.drawable.basket_bob_diag_back_release, 174, 334, 196.7, 0.5, ball: [0.6801, 0.03]))))
        return d
    }()

    /**
     * The new shooting set pictures per character id: front, side, back.
     *
     * 2026-12-09 (review 7.7, "Kyra looks smaller in some shooting pictures"): measured as the game draws them, the front
     * set pictures of Kyra and Comet have heads about 17% smaller than the standing picture's (face matched on the drawn
     * pixels, and the eye spacing and face width by hand) while their feet are about as big (shoe widths), so the head
     * shrank at the top of every shot. Each is drawn bigger by the middle of the two: Kyra 216.1 -> 232.6 dp, Comet
     * 215.5 -> 244.1 (and his spread-wing copy). Coach 67's and Dunkicorn's front set pictures were measured too and stay:
     * at their drawn size their heads are within about 9% of standing, and a bigger picture made their bodies too big.
     */
    private static let shotForm: [String: [CharacterSpriteFrame]] = {
        var d: [String: [CharacterSpriteFrame]] = [:]
        d["nova"] = [
            f(R.drawable.basket_nova_form_front_set, 126, 345, 260.3, 0.5, ball: [0.3404, 0.0517], palm: [0.3357, 0.1336]),
            f(R.drawable.basket_nova_form_side_set, 178, 361, 238.3, 0.5, ball: [0.8574, 0.0589], palm: [0.8332, 0.1393], foreground: ARectF(0.7472, 0.1053, 0.9213, 0.144)),
            f(R.drawable.basket_nova_form_back_set, 88, 334, 196.6, 0.5, ball: [0.7339, 0.047], palm: [0.7361, 0.1293], foreground: ARectF(0.4773, 0.0599, 0.9545, 0.1347))]
        d["unicorn_32"] = [
            f(R.drawable.basket_unicorn_32_form_front_set, 272, 391, 230, 0.5, ball: [0.355, 0.1084], palm: [0.3241, 0.1913], foreground: ARectF(0.2757, 0.0614, 0.5037, 0.1969)),
            f(R.drawable.basket_unicorn_32_form_side_set, 200, 374, 220, 0.5, ball: [0.7744, 0.0955], palm: [0.7369, 0.1827], foreground: ARectF(0.65, 0.1364, 0.885, 0.1898)),
            f(R.drawable.basket_unicorn_32_form_back_set, 218, 374, 235, 0.5, ball: [0.6309, 0.1027], palm: [0.6559, 0.191], foreground: ARectF(0.4633, 0.0882, 0.7661, 0.1952))]
        d["woman_dark"] = [
            f(R.drawable.basket_woman_dark_form_front_set, 152, 384, 225.7, 0.5, ball: [0.3615, 0.0511], palm: [0.3357, 0.1253], foreground: ARectF(0.3092, 0.0312, 0.5263, 0.1302)),
            f(R.drawable.basket_woman_dark_form_side_set, 182, 383, 225, 0.5, ball: [0.755, 0.0542], palm: [0.7464, 0.1302], foreground: ARectF(0.6319, 0.0496, 0.9011, 0.1358)),
            f(R.drawable.basket_woman_dark_form_back_set, 142, 348, 204.8, 0.5, ball: [0.6113, 0.0375], palm: [0.6516, 0.1121], foreground: ARectF(0.6197, 0.0747, 0.7606, 0.1178))]
        d["rooza"] = [
            f(R.drawable.basket_rooza_form_front_set, 194, 362, 213, 0.5, ball: [0.3441, 0.0862], palm: [0.3226, 0.1756]),
            f(R.drawable.basket_rooza_form_side_set, 214, 353, 207.6, 0.5, ball: [0.6787, 0.0626], palm: [0.674, 0.1463], foreground: ARectF(0.5561, 0.0425, 0.785, 0.1501)),
            f(R.drawable.basket_rooza_form_back_set, 176, 360, 211.9, 0.5, ball: [0.6066, 0.0645], palm: [0.6577, 0.1437], foreground: ARectF(0.4602, 0.0472, 0.75, 0.1306))]
        d["coach_67"] = [
            f(R.drawable.basket_coach_67_form_front_set, 186, 379, 252.9, 0.5, ball: [0.3772, 0.0633], palm: [0.3414, 0.141], foreground: ARectF(0.3763, 0.0396, 0.5269, 0.1478)),
            f(R.drawable.basket_coach_67_form_side_set, 206, 350, 205.9, 0.5, ball: [0.833, 0.0741], palm: [0.8202, 0.1583], foreground: ARectF(0.7136, 0.06, 0.966, 0.1629)),
            f(R.drawable.basket_coach_67_form_back_set, 196, 374, 219.8, 0.5, ball: [0.6052, 0.0555], palm: [0.6496, 0.13], foreground: ARectF(0.4796, 0.0401, 0.6071, 0.1364))]
        d["zephyr"] = [
            f(R.drawable.basket_zephyr_form_front_set, 142, 366, 244.1, 0.5, ball: [0.396, 0.0465], palm: [0.3748, 0.1223], foreground: ARectF(0.3592, 0.0383, 0.5634, 0.1284)),
            f(R.drawable.basket_zephyr_form_side_set, 130, 366, 230.1, 0.5, ball: [0.7915, 0.0449], palm: [0.7523, 0.1192], foreground: ARectF(0.6077, 0.0656, 0.8308, 0.1257)),
            f(R.drawable.basket_zephyr_form_back_set, 114, 373, 219.4, 0.5, ball: [0.5964, 0.0767], palm: [0.6806, 0.1579], foreground: ARectF(0.3333, 0.0509, 0.8509, 0.1635))]
        d["kyra"] = [
            f(R.drawable.basket_kyra_form_front_set, 202, 375, 220.5, 0.5, ball: [0.3874, 0.0601], palm: [0.3495, 0.1369], foreground: ARectF(0.3515, 0.032, 0.5198, 0.144)),
            f(R.drawable.basket_kyra_form_side_set, 124, 348, 204.6, 0.5, ball: [0.834, 0.0443], palm: [0.8019, 0.1222], foreground: ARectF(0.6935, 0.0805, 0.9032, 0.1293)),
            f(R.drawable.basket_kyra_form_back_set, 178, 353, 207.6, 0.5, ball: [0.6173, 0.0485], palm: [0.6609, 0.1244], foreground: ARectF(0.5, 0.0397, 0.7528, 0.1331))]
        d["kyra_original"] = [
            f(R.drawable.basket_kyra_original_form_front_set, 190, 367, 232.6, 0.5, ball: [0.3463, 0.0727], palm: [0.319, 0.1562], foreground: ARectF(0.3579, 0.0409, 0.5053, 0.1608)),
            f(R.drawable.basket_kyra_original_form_side_set, 126, 349, 205.6, 0.5, ball: [0.7807, 0.0476], palm: [0.7464, 0.1261], foreground: ARectF(0.5952, 0.063, 0.8571, 0.1318)),
            f(R.drawable.basket_kyra_original_form_back_set, 176, 356, 209.5, 0.5, ball: [0.6212, 0.0465], palm: [0.6518, 0.1229], foreground: ARectF(0.5, 0.0478, 0.7386, 0.1292))]
        d["flare"] = [
            f(R.drawable.basket_flare_form_front_set, 220, 361, 223.2, 0.5, ball: [0.3979, 0.0503], palm: [0.3592, 0.1249], foreground: ARectF(0.35, 0.0388, 0.5045, 0.133)),
            f(R.drawable.basket_flare_form_side_set, 212, 367, 215.8, 0.5, ball: [0.8825, 0.0563], palm: [0.8849, 0.1357], foreground: ARectF(0.7642, 0.0463, 0.9858, 0.1417)),
            f(R.drawable.basket_flare_form_back_set, 182, 329, 242, 0.5, ball: [0.5959, 0.0506], palm: [0.6281, 0.1332], foreground: ARectF(0.478, 0.0395, 0.7198, 0.1398))]
        d["ace_23"] = [
            f(R.drawable.basket_ace_23_form_front_set, 202, 350, 231.6, 0.5, ball: [0.3648, 0.0921], palm: [0.3583, 0.1863]),
            f(R.drawable.basket_ace_23_form_side_set, 168, 408, 240, 0.5, ball: [0.6959, 0.0812], palm: [0.6505, 0.1608], foreground: ARectF(0.5536, 0.1201, 0.7679, 0.1667)),
            f(R.drawable.basket_ace_23_form_back_set, 186, 346, 225.7, 0.5, ball: [0.6618, 0.0864], palm: [0.7042, 0.1762], foreground: ARectF(0.4946, 0.0607, 0.8172, 0.1821))]
        d["buddy_23"] = [
            f(R.drawable.basket_buddy_23_form_front_set, 218, 416, 267.7, 0.5, ball: [0.3277, 0.0948], palm: [0.3132, 0.1749]),
            f(R.drawable.basket_buddy_23_form_side_set, 258, 369, 216.9, 0.5, ball: [0.7998, 0.0823], palm: [0.7903, 0.17], foreground: ARectF(0.6744, 0.0786, 0.8837, 0.1734)),
            f(R.drawable.basket_buddy_23_form_back_set, 200, 361, 241.2, 0.5, ball: [0.6902, 0.0714], palm: [0.7379, 0.1526], foreground: ARectF(0.55, 0.0554, 0.83, 0.1607))]
        d["bob"] = [
            f(R.drawable.basket_bob_form_front_set, 122, 312, 215.2, 0.5, ball: [0.3591, 0.066], palm: [0.3256, 0.1584], foreground: ARectF(0.2459, 0.0417, 0.5738, 0.1635)),
            f(R.drawable.basket_bob_form_side_set, 138, 349, 205.5, 0.5, ball: [0.6932, 0.0608], palm: [0.662, 0.144], foreground: ARectF(0.5, 0.0516, 0.8116, 0.149)),
            f(R.drawable.basket_bob_form_back_set, 128, 306, 180.3, 0.5, ball: [0.6319, 0.0715], palm: [0.6604, 0.1659], foreground: ARectF(0.4375, 0.049, 0.8125, 0.1732))]
        return d
    }()

    /**
     * Dribbling hands of the new standing/running pictures, like TripleShotHandSockets: left x, y, right x, y.
     * Re-measured 2026-12-09 (owner's video: Maya's ball never came up to her hand): in 17 running pictures one hand had
     * been put on a shoe, and the dog's and the kangaroo's paws (and a few hands of nova, kyra, zephyr, flare, unicorn_32)
     * were beside the paw in the air; each is now the bottom of the drawn hand (a raised fist: where it meets the wrist).
     */
    private static let handTable: [ADrawableRes: [Float]] = [
        R.drawable.basket_ace_23_diag_back_idle: [0.109, 0.686, 0.973, 0.697],
        R.drawable.basket_ace_23_diag_back_left_idle: [0.023, 0.697, 0.932, 0.688],
        R.drawable.basket_ace_23_diag_back_left_run1: [0.01, 0.461, 0.934, 0.545],
        R.drawable.basket_ace_23_diag_back_left_run2: [0.103, 0.59, 0.887, 0.44],
        R.drawable.basket_ace_23_diag_back_run1: [0.102, 0.544, 0.985, 0.465],
        R.drawable.basket_ace_23_diag_back_run2: [0.118, 0.438, 0.966, 0.592],
        R.drawable.basket_ace_23_diag_front_idle: [0.059, 0.703, 0.976, 0.703],
        R.drawable.basket_ace_23_diag_front_left_idle: [0.054, 0.698, 0.994, 0.703],
        R.drawable.basket_ace_23_diag_front_left_run1: [0.045, 0.463, 0.964, 0.584],
        R.drawable.basket_ace_23_diag_front_left_run2: [0.132, 0.447, 0.82, 0.56],
        R.drawable.basket_ace_23_diag_front_run1: [0.027, 0.581, 0.946, 0.466],
        R.drawable.basket_ace_23_diag_front_run2: [0.16, 0.555, 0.865, 0.451],
        R.drawable.basket_bob_diag_back_idle: [0.09, 0.669, 0.985, 0.692],
        R.drawable.basket_bob_diag_back_run1: [0.084, 0.544, 0.888, 0.452],
        R.drawable.basket_bob_diag_back_run2: [0.118, 0.605, 0.86, 0.4],
        R.drawable.basket_bob_diag_front_idle: [0.025, 0.682, 0.983, 0.682],
        R.drawable.basket_bob_diag_front_run1: [0.091, 0.522, 0.879, 0.433],
        R.drawable.basket_bob_diag_front_run2: [0.22, 0.515, 0.83, 0.405],
        R.drawable.basket_buddy_23_diag_back_idle: [0.27, 0.67, 0.86, 0.685],
        R.drawable.basket_buddy_23_diag_back_left_idle: [0.12, 0.67, 0.76, 0.67],
        R.drawable.basket_buddy_23_diag_back_left_run1: [0.12, 0.45, 0.7, 0.51],
        R.drawable.basket_buddy_23_diag_back_left_run2: [0.2, 0.655, 0.8, 0.38],
        R.drawable.basket_buddy_23_diag_back_run1: [0.21, 0.54, 0.88, 0.45],
        R.drawable.basket_buddy_23_diag_back_run2: [0.2, 0.38, 0.78, 0.665],
        R.drawable.basket_buddy_23_diag_front_idle: [0.48, 0.63, 0.82, 0.625],
        R.drawable.basket_buddy_23_diag_front_left_idle: [0.19, 0.63, 0.52, 0.64],
        R.drawable.basket_buddy_23_diag_front_left_run1: [0.12, 0.49, 0.85, 0.57],
        R.drawable.basket_buddy_23_diag_front_left_run2: [0.27, 0.585, 0.51, 0.53],
        R.drawable.basket_buddy_23_diag_front_run1: [0.15, 0.57, 0.91, 0.51],
        R.drawable.basket_buddy_23_diag_front_run2: [0.45, 0.54, 0.75, 0.585],
        R.drawable.basket_coach_67_diag_back_idle: [0.152, 0.651, 0.995, 0.663],
        R.drawable.basket_coach_67_diag_back_left_idle: [0.006, 0.664, 0.867, 0.652],
        R.drawable.basket_coach_67_diag_back_left_run1: [0.063, 0.432, 0.916, 0.568],
        R.drawable.basket_coach_67_diag_back_left_run2: [0.123, 0.449, 0.883, 0.453],
        R.drawable.basket_coach_67_diag_back_run1: [0.143, 0.567, 0.948, 0.44],
        R.drawable.basket_coach_67_diag_back_run2: [0.123, 0.447, 0.877, 0.458],
        R.drawable.basket_coach_67_diag_front_idle: [0.045, 0.703, 0.994, 0.688],
        R.drawable.basket_coach_67_diag_front_left_idle: [0.007, 0.689, 0.98, 0.707],
        R.drawable.basket_coach_67_diag_front_left_run1: [0.071, 0.457, 0.917, 0.573],
        R.drawable.basket_coach_67_diag_front_left_run2: [0.206, 0.488, 0.765, 0.54],
        R.drawable.basket_coach_67_diag_front_run1: [0.079, 0.572, 0.917, 0.462],
        R.drawable.basket_coach_67_diag_front_run2: [0.215, 0.54, 0.762, 0.49],
        R.drawable.basket_flare_diag_back_idle: [0.109, 0.602, 0.989, 0.611],
        R.drawable.basket_flare_diag_back_run1: [0.071, 0.442, 0.929, 0.413],
        R.drawable.basket_flare_diag_back_run2: [0.104, 0.519, 0.973, 0.491],
        R.drawable.basket_flare_diag_front_idle: [0.07, 0.505, 0.95, 0.61],
        R.drawable.basket_flare_diag_front_run1: [0.101, 0.423, 0.789, 0.452],
        R.drawable.basket_flare_diag_front_run2: [0.245, 0.47, 0.701, 0.432],
        R.drawable.basket_kyra_diag_back_dribble: [0.107, 0.475, 0.991, 0.637],
        R.drawable.basket_kyra_diag_back_idle: [0.08, 0.557, 0.987, 0.572],
        R.drawable.basket_kyra_diag_back_run1: [0.1, 0.47, 0.93, 0.28],
        R.drawable.basket_kyra_diag_back_run2: [0.4, 0.5, 0.76, 0.28],
        R.drawable.basket_kyra_diag_front_dribble: [0.164, 0.529, 0.992, 0.552],
        R.drawable.basket_kyra_diag_front_idle: [0.14, 0.565, 0.981, 0.584],
        R.drawable.basket_kyra_diag_front_run1: [0.079, 0.471, 0.888, 0.544],
        R.drawable.basket_kyra_diag_front_run2: [0.034, 0.542, 0.989, 0.461],
        R.drawable.basket_kyra_original_diag_back_idle: [0.12, 0.557, 0.986, 0.569],
        R.drawable.basket_kyra_original_diag_back_run1: [0.176, 0.474, 0.94, 0.345],
        R.drawable.basket_kyra_original_diag_back_run2: [0.17, 0.31, 0.923, 0.503],
        R.drawable.basket_kyra_original_diag_front_idle: [0.085, 0.57, 0.923, 0.57],
        R.drawable.basket_kyra_original_diag_front_run1: [0.112, 0.581, 0.55, 0.53],
        R.drawable.basket_kyra_original_diag_front_run2: [0.076, 0.568, 0.988, 0.505],
        R.drawable.basket_nova_diag_back_idle: [0.075, 0.577, 0.975, 0.589],
        R.drawable.basket_nova_diag_back_run1: [0.188, 0.484, 0.86, 0.32],
        R.drawable.basket_nova_diag_back_run2: [0.112, 0.446, 0.95, 0.27],
        R.drawable.basket_nova_diag_front_idle: [0, 0.578, 0.984, 0.569],
        R.drawable.basket_nova_diag_front_run1: [0.156, 0.519, 0.821, 0.416],
        R.drawable.basket_nova_diag_front_run2: [0.019, 0.417, 0.9, 0.335],
        R.drawable.basket_rooza_diag_back_idle: [0.29, 0.645, 0.82, 0.7],
        R.drawable.basket_rooza_diag_back_left_idle: [0.19, 0.68, 0.71, 0.64],
        R.drawable.basket_rooza_diag_back_left_run1: [0.18, 0.49, 0.8, 0.555],
        R.drawable.basket_rooza_diag_back_left_run2: [0.21, 0.61, 0.74, 0.43],
        R.drawable.basket_rooza_diag_back_run1: [0.21, 0.55, 0.8, 0.47],
        R.drawable.basket_rooza_diag_back_run2: [0.27, 0.44, 0.79, 0.6],
        R.drawable.basket_rooza_diag_front_idle: [0.3, 0.72, 0.72, 0.69],
        R.drawable.basket_rooza_diag_front_left_idle: [0.26, 0.71, 0.69, 0.72],
        R.drawable.basket_rooza_diag_front_left_run1: [0.26, 0.55, 0.79, 0.62],
        R.drawable.basket_rooza_diag_front_left_run2: [0.53, 0.55, 0.78, 0.585],
        R.drawable.basket_rooza_diag_front_run1: [0.2, 0.625, 0.75, 0.55],
        R.drawable.basket_rooza_diag_front_run2: [0.22, 0.58, 0.43, 0.55],
        R.drawable.basket_unicorn_32_diag_back_idle: [0.072, 0.7, 0.92, 0.73],
        R.drawable.basket_unicorn_32_diag_back_left_idle: [0.08, 0.73, 0.932, 0.7],
        R.drawable.basket_unicorn_32_diag_back_left_run1: [0.07, 0.45, 0.83, 0.555],
        R.drawable.basket_unicorn_32_diag_back_left_run2: [0.26, 0.67, 0.87, 0.38],
        R.drawable.basket_unicorn_32_diag_back_run1: [0.16, 0.55, 0.93, 0.46],
        R.drawable.basket_unicorn_32_diag_back_run2: [0.12, 0.38, 0.73, 0.67],
        R.drawable.basket_unicorn_32_diag_front_idle: [0.177, 0.74, 0.852, 0.71],
        R.drawable.basket_unicorn_32_diag_front_left_idle: [0.148, 0.71, 0.823, 0.74],
        R.drawable.basket_unicorn_32_diag_front_left_run1: [0.127, 0.58, 0.894, 0.62],
        R.drawable.basket_unicorn_32_diag_front_left_run2: [0.135, 0.62, 0.621, 0.49],
        R.drawable.basket_unicorn_32_diag_front_run1: [0.109, 0.62, 0.87, 0.58],
        R.drawable.basket_unicorn_32_diag_front_run2: [0.379, 0.49, 0.865, 0.62],
        R.drawable.basket_woman_dark_diag_back_idle: [0.11, 0.563, 0.993, 0.566],
        R.drawable.basket_woman_dark_diag_back_run1: [0.177, 0.542, 0.785, 0.36],
        R.drawable.basket_woman_dark_diag_back_run2: [0.229, 0.569, 0.725, 0.355],
        R.drawable.basket_woman_dark_diag_front_idle: [0.112, 0.596, 0.888, 0.581],
        R.drawable.basket_woman_dark_diag_front_run1: [0.252, 0.567, 0.846, 0.475],
        R.drawable.basket_woman_dark_diag_front_run2: [0.31, 0.485, 0.758, 0.423],
        R.drawable.basket_zephyr_diag_back_dribble: [0.167, 0.534, 0.99, 0.54],
        R.drawable.basket_zephyr_diag_back_idle: [0.108, 0.611, 0.985, 0.626],
        R.drawable.basket_zephyr_diag_back_run1: [0.153, 0.488, 0.884, 0.416],
        R.drawable.basket_zephyr_diag_back_run2: [0.24, 0.28, 0.988, 0.526],
        R.drawable.basket_zephyr_diag_front_dribble: [0.188, 0.551, 0.995, 0.593],
        R.drawable.basket_zephyr_diag_front_idle: [0.17, 0.64, 0.987, 0.638],
        R.drawable.basket_zephyr_diag_front_run1: [0.083, 0.575, 0.994, 0.446],
        R.drawable.basket_zephyr_diag_front_run2: [0.16, 0.52, 0.833, 0.455]
    ]

    /// Kotlin `ConcurrentHashMap`s `finished` and `lastLogged`, behind one lock.
    private static let lock = NSLock()
    nonisolated(unsafe) private static var finished: [String: CharacterSpriteSet] = [:]

    /** The character's pictures with the new ones added, as game/SpriteSet allows. */
    static func apply(characterId: String, base: () -> CharacterSpriteSet?) -> CharacterSpriteSet? {
        if !SpriteSet.DIAGONAL_VIEWS && !SpriteSet.NEW_SHOT_FORM { return base() }
        lock.lock()
        let known = finished[characterId]
        lock.unlock()
        if let known = known { return known }
        guard let set = base() else { return nil }
        var done = set
        if SpriteSet.NEW_SHOT_FORM, let form = shotForm[characterId] {
            // Kotlin `let { (front, side, back) -> ... }`: the list's first three frames.
            let front = form[0], side = form[1], back = form[2]
            done.shotFront.set = front
            done.shotSide.set = side
            done.shotBack.set = back
        }
        if SpriteSet.DIAGONAL_VIEWS, let d = diagonals[characterId] { done.diagonals = d }
        lock.lock()
        finished[characterId] = done
        lock.unlock()
        return done
    }

    static func hasDiagonals(characterId: String?) -> Bool {
        return SpriteSet.DIAGONAL_VIEWS && TripleShotCharacterVisualCatalog.find(characterId: characterId)?.diagonals != nil
    }

    static func hands(resId: ADrawableRes) -> [Float]? {
        return handTable[resId]
    }

    static func hasDrawnLeft(set: CharacterSpriteSet, front: Bool) -> Bool {
        return (front ? set.diagonals?.frontLeft : set.diagonals?.backLeft) != nil
    }

    /** The three-quarter picture for [state] (its diagonal, motion and running step), or null when there is none. */
    static func frame(set: CharacterSpriteSet, state: TripleShotPlayerRenderer.State) -> CharacterSpriteFrame? {
        guard let d = set.diagonals else { return nil }
        let chosen: CharacterDiagonalPoses?
        switch state.diagonal {
        case .FRONT: chosen = d.front
        case .BACK: chosen = d.back
        case .FRONT_LEFT: chosen = d.frontLeft
        case .BACK_LEFT: chosen = d.backLeft
        case .NONE: chosen = nil
        }
        guard let poses = chosen else { return nil }
        // Shots in three-quarter view only with the new shooting form (its own switch brings the old pictures back).
        let shot: CharacterShotSprites? = SpriteSet.NEW_SHOT_FORM ? poses.shot : nil
        switch state.motion {
        case .IDLE, .WAITING, .WALK, .DRIBBLE:
            if state.moving && !poses.run.isEmpty {
                let i: Int = state.locomotionFrameIndex >= 0 ? state.locomotionFrameIndex % poses.run.count
                    : ((ASystemClock.uptimeMillis() / (state.movingFast ? 205 : 250)) % Int64(poses.run.count)).toInt()
                return poses.run[i]
            } else if state.motion == TripleShotPlayerRenderer.Motion.DRIBBLE, let dribble = poses.dribble {
                return dribble
            } else {
                return poses.idle
            }
        case .SHOT_LOW: return shot?.low
        case .SHOT_MID: return shot?.mid
        case .SHOT_SET: return shot?.set
        case .RELEASE: return shot?.release
        default: return nil
        }
    }

    /**
     * [state] showing the eight-view direction [view8]: a three-quarter picture when the character has one for this
     * action, else [state] unchanged (its four-view facing and mirror).
     */
    static func withView(state: TripleShotPlayerRenderer.State, view8: SpriteFacing.View8) -> TripleShotPlayerRenderer.State {
        let result = resolve(state, view8)
        if debugBuild && SpriteSet.DIAGONAL_VIEWS { logChange(state, view8, result) }
        return result
    }

    private static func resolve(_ state: TripleShotPlayerRenderer.State, _ view8: SpriteFacing.View8) -> TripleShotPlayerRenderer.State {
        if !SpriteSet.DIAGONAL_VIEWS || !SpriteFacing.isDiagonal(view: view8) || state.pose != TripleShotPlayerRenderer.Pose.NORMAL ||
            state.shotStyle != TripleShotPlayerRenderer.ShotStyle.PRO || state.playfulHold { return state }
        guard let set = TripleShotCharacterVisualCatalog.find(characterId: state.characterId) else { return state }
        if set.diagonals == nil { return state }
        let left = SpriteFacing.isLeft(view: view8)
        let front = SpriteFacing.isFrontDiagonal(view: view8)
        let drawnLeft = left && hasDrawnLeft(set: set, front: front)
        let diagonal: TripleShotPlayerRenderer.Diagonal
        if front && drawnLeft {
            diagonal = .FRONT_LEFT
        } else if front {
            diagonal = .FRONT
        } else if drawnLeft {
            diagonal = .BACK_LEFT
        } else {
            diagonal = .BACK
        }
        // facing: the four-view picture nearest the front or back, which decides whether the ball is drawn in front of
        // the body or behind it.
        var shown = state
        shown.diagonal = diagonal
        shown.mirrorX = left && !drawnLeft
        shown.facing = front ? TripleShotPlayerRenderer.Facing.FRONT : TripleShotPlayerRenderer.Facing.BACK
        return frame(set: set, state: shown) != nil ? shown : state
    }

    nonisolated(unsafe) private static var lastLogged: [String: String] = [:]

    /** Debug builds: one line whenever a player's eight-view direction or picture family changes (tag ART_VIEW). */
    private static func logChange(_ state: TripleShotPlayerRenderer.State, _ view8: SpriteFacing.View8,
                                  _ result: TripleShotPlayerRenderer.State) {
        if !hasDiagonals(characterId: state.characterId) { return }
        let shot = state.motion.name.hasPrefix("SHOT") || state.motion == TripleShotPlayerRenderer.Motion.RELEASE
        let line = "\(view8) \(result.diagonal.name) \(result.facing.name) mirror=\(result.mirrorX) " +
            (shot ? "shot" : state.moving ? "run" : "stand")
        let key = "\(state.characterId ?? "null")/\(state.style.name)"
        lock.lock()
        let previous = lastLogged.updateValue(line, forKey: key)
        lock.unlock()
        if previous != line {
            ALog.i("ART_VIEW", "\(key) \(line) \(state.motion.name)")
        }
    }

    /// `BuildConfig.DEBUG`: the Swift DEBUG build flag.
    private static var debugBuild: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    // Kotlin positional call forms.
    static func apply(_ characterId: String, _ base: () -> CharacterSpriteSet?) -> CharacterSpriteSet? {
        return apply(characterId: characterId, base: base)
    }
    static func hasDiagonals(_ characterId: String?) -> Bool { return hasDiagonals(characterId: characterId) }
    static func hands(_ resId: ADrawableRes) -> [Float]? { return hands(resId: resId) }
    static func hasDrawnLeft(_ set: CharacterSpriteSet, _ front: Bool) -> Bool { return hasDrawnLeft(set: set, front: front) }
    static func frame(_ set: CharacterSpriteSet, _ state: TripleShotPlayerRenderer.State) -> CharacterSpriteFrame? {
        return frame(set: set, state: state)
    }
    static func withView(_ state: TripleShotPlayerRenderer.State, _ view8: SpriteFacing.View8) -> TripleShotPlayerRenderer.State {
        return withView(state: state, view8: view8)
    }
}
