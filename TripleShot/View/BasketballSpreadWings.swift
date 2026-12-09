import Foundation

// Port of view/BasketballSpreadWings.kt (Android 26e145b, new in c5ff414; ac2206a: the body tap box; 270341b: the body
// boxes of Gaya's block pictures with one hand higher and `wings` asks BasketballBlockArt.spreadWings for them; 521cb6c:
// `spreadOf`; 4add0ad: Comet's front set copy bigger), statement by statement. Kotlin `object BasketballSpreadWings` -> an enum with static members. Drawable ids are their Android
// resource names (R.drawable.x is a String); `FloatArray` is `[Float]` and `RectF` is ARectF, with the same Float
// literals in the same order. The two `by lazy` maps are static lets built once and are named `spreadTable` and
// `bodyTable` here (a stored property and a method may not share the name `spread` in Swift); the three private
// `wings` overloads keep their Kotlin parameter names as labels. The ConcurrentHashMap `finished` is a dictionary
// behind a lock (as in BasketballDiagonalArt). Every non-private function has the labelled form (the Kotlin parameter
// names) and the positional form.

/**
 * Gaya and Comet with their wings spread in the air (owner 2026-12-04, about the store pictures: "it would be cool to
 * see ... Gaya or Comet in the air, with wings spread"). Only these two characters have wings (Rooza is a kangaroo
 * without wings).
 *
 * Each airborne picture (block, rebound - also the alley-oop catch -, dunk, and the jump shot's set point and
 * follow-through, in the four views and the three-quarter views) has a copy `basket_<character>_wings_*` made with
 * Codex from that picture: the wings spread wide open, the body untouched. The copy was fitted back onto the original
 * picture's body (same pixels per dp), so the character keeps exactly its size and place; the feet anchor, the ball, the
 * palm and the hand in front of the ball are the original picture's points carried over. Comet's block, rebound and
 * dunk pictures already have his wings spread and stay as they are. His back follow-through (zephyr_back_after_throw)
 * is his own back follow-through (basket_zephyr_16) since 2026-12-04; the spread-wing copy is made from it.
 *
 * Way back: game/SpriteSet.SPREAD_WINGS_IN_AIR. To delete: this file, its calls in TripleShotCharacterVisualCatalog.find
 * and TripleShotPremiumRenderer.actorBounds, and res/drawable-nodpi/basket_*_wings_*.webp.
 */
enum BasketballSpreadWings {

    private static func f(_ res: ADrawableRes, _ w: Float, _ h: Float, _ heightDp: Float, _ anchorX01: Float,
                          _ anchorY01: Float, ball: [Float]? = nil, palm: [Float]? = nil,
                          foreground: ARectF? = nil) -> CharacterSpriteFrame {
        return CharacterSpriteFrame(res, anchorX01, anchorY01, ball.map { $0[0] * w }, ball.map { $0[1] * h }, heightDp,
                                    foreground, palm.map { $0[0] * w }, palm.map { $0[1] * h })
    }

    /** An airborne picture -> the same picture with the wings spread. Kotlin `spread` (the map). */
    private static let spreadTable: [ADrawableRes: CharacterSpriteFrame] = {
        var d: [ADrawableRes: CharacterSpriteFrame] = [:]
        // Gaya
        d[R.drawable.basket_kyra_extra_03] = f(R.drawable.basket_kyra_wings_block_front, 646, 417, 269.7, 0.5007, 0.9928, ball: [0.5169, 0.0719])
        d[R.drawable.basket_kyra_extra_04] = f(R.drawable.basket_kyra_wings_block_back, 640, 427, 211.4, 0.5002, 0.993, ball: [0.5167, 0.0937])
        d[R.drawable.basket_kyra_extra_05] = f(R.drawable.basket_kyra_wings_block_side, 459, 522, 309.3, 0.7826, 0.9943, ball: [0.8037, 0.2586])
        d[R.drawable.basket_kyra_extra_06] = f(R.drawable.basket_kyra_wings_rebound_front, 750, 430, 265.8, 0.4999, 0.993, ball: [0.5137, 0.1])
        d[R.drawable.basket_kyra_extra_07] = f(R.drawable.basket_kyra_wings_rebound_back, 605, 406, 240.6, 0.4999, 0.9926, ball: [0.5172, 0.0468])
        d[R.drawable.basket_kyra_extra_08] = f(R.drawable.basket_kyra_wings_rebound_side, 441, 546, 290.7, 0.7848, 0.9927, ball: [0.8054, 0.2894])
        d[R.drawable.basket_kyra_21] = f(R.drawable.basket_kyra_wings_dunk_front, 597, 407, 218.8, 0.4897, 0.9902, ball: [0.4032, 0.0418])
        d[R.drawable.basket_kyra_22] = f(R.drawable.basket_kyra_wings_dunk_back, 657, 451, 242.4, 0.4986, 0.9867, ball: [0.5581, 0.1308])
        d[R.drawable.basket_kyra_23] = f(R.drawable.basket_kyra_wings_dunk_side, 482, 516, 243.8, 0.6999, 0.9942, ball: [0.8048, 0.2461])
        d[R.drawable.basket_kyra_15] = f(R.drawable.basket_kyra_wings_release_front, 598, 431, 242.4, 0.5001, 0.9907, ball: [0.4258, 0.0951])
        d[R.drawable.basket_kyra_16] = f(R.drawable.basket_kyra_wings_release_back, 690, 442, 248.6, 0.4999, 0.9932, ball: [0.5509, 0.1199])
        d[R.drawable.basket_kyra_17] = f(R.drawable.basket_kyra_wings_release_side, 445, 475, 267.2, 0.8196, 0.9958, ball: [0.8825, 0.1832])
        d[R.drawable.basket_kyra_form_front_set] = f(R.drawable.basket_kyra_wings_set_front, 711, 471, 259.6, 0.5074, 0.9936, ball: [0.4723, 0.1936], palm: [0.4617, 0.2607], foreground: ARectF(0.4624, 0.1715, 0.5134, 0.2667))
        d[R.drawable.basket_kyra_form_side_set] = f(R.drawable.basket_kyra_wings_set_side, 456, 512, 261.9, 0.8229, 0.9961, ball: [0.9268, 0.2494], palm: [0.9173, 0.3104], foreground: ARectF(0.8834, 0.2777, 0.949, 0.3159))
        d[R.drawable.basket_kyra_form_back_set] = f(R.drawable.basket_kyra_wings_set_back, 759, 477, 247.6, 0.4952, 0.9895, ball: [0.5253, 0.1916], palm: [0.5379, 0.2553], foreground: ARectF(0.4952, 0.1842, 0.5624, 0.2626))
        d[R.drawable.basket_kyra_diag_front_set] = f(R.drawable.basket_kyra_wings_dset_front, 711, 469, 267.9, 0.4998, 0.9936, ball: [0.5422, 0.1887], palm: [0.5378, 0.2548], foreground: ARectF(0.5085, 0.1911, 0.5823, 0.2591))
        d[R.drawable.basket_kyra_diag_back_set] = f(R.drawable.basket_kyra_wings_dset_back, 773, 484, 245, 0.482, 0.9938, ball: [0.5524, 0.1998], palm: [0.5545, 0.264], foreground: ARectF(0.5226, 0.2154, 0.5812, 0.2683))
        d[R.drawable.basket_kyra_diag_front_release] = f(R.drawable.basket_kyra_wings_drel_front, 731, 509, 303.5, 0.5162, 0.9941, ball: [0.491, 0.2318])
        d[R.drawable.basket_kyra_diag_back_release] = f(R.drawable.basket_kyra_wings_drel_back, 704, 487, 270.9, 0.4669, 0.9938, ball: [0.5641, 0.1971])
        // Comet
        d[R.drawable.basket_zephyr_15] = f(R.drawable.basket_zephyr_wings_release_front, 625, 410, 230.6, 0.4997, 0.9951, ball: [0.415, 0.0537])
        d[R.drawable.basket_zephyr_17] = f(R.drawable.basket_zephyr_wings_release_side, 389, 428, 240.8, 0.7419, 0.993, ball: [0.8321, 0.0911])
        d[R.drawable.zephyr_back_after_throw] = f(R.drawable.basket_zephyr_wings_release_back, 569, 405, 227.8, 0.5015, 0.9926, ball: [0.5803, 0.0395])
        // 238.1 -> 269.7 dp with Comet's front set picture (BasketballDiagonalArt.shotForm, review 7.7, 2026-12-09).
        d[R.drawable.basket_zephyr_form_front_set] = f(R.drawable.basket_zephyr_wings_set_front, 670, 442, 269.7, 0.4994, 0.9932, ball: [0.4752, 0.1299], palm: [0.4704, 0.1989], foreground: ARectF(0.4668, 0.1229, 0.5141, 0.2044))
        d[R.drawable.basket_zephyr_form_side_set] = f(R.drawable.basket_zephyr_wings_set_side, 410, 501, 288.2, 0.8196, 0.994, ball: [0.9207, 0.2301], palm: [0.9071, 0.2908], foreground: ARectF(0.8569, 0.248, 0.9342, 0.296))
        d[R.drawable.basket_zephyr_form_back_set] = f(R.drawable.basket_zephyr_wings_set_back, 607, 407, 223.2, 0.4977, 0.9951, ball: [0.5176, 0.0865], palm: [0.5341, 0.1676], foreground: ARectF(0.4642, 0.0623, 0.5684, 0.173))
        d[R.drawable.basket_zephyr_diag_front_set] = f(R.drawable.basket_zephyr_wings_dset_front, 761, 484, 277.5, 0.4877, 0.9938, ball: [0.5191, 0.2134], palm: [0.5129, 0.2752], foreground: ARectF(0.4863, 0.2055, 0.555, 0.2797))
        d[R.drawable.basket_zephyr_diag_back_set] = f(R.drawable.basket_zephyr_wings_dset_back, 695, 454, 260.8, 0.4689, 0.9912, ball: [0.5522, 0.1645], palm: [0.5481, 0.2311], foreground: ARectF(0.5131, 0.1485, 0.5793, 0.2363))
        d[R.drawable.basket_zephyr_diag_front_release] = f(R.drawable.basket_zephyr_wings_drel_front, 631, 489, 297.8, 0.5436, 0.9939, ball: [0.4672, 0.2004])
        d[R.drawable.basket_zephyr_diag_back_release] = f(R.drawable.basket_zephyr_wings_drel_back, 527, 405, 222.2, 0.4826, 0.9926, ball: [0.6101, 0.0346])
        return d
    }()

    /**
     * The body of every picture with the wings spread (Comet's own block, rebound, dunk, follow-through and celebration
     * pictures, and the spread-wing pictures above): centred on the legs, as wide as the legs or 0.22 of the figure height
     * on each side, from the top of the figure to the feet, as fractions (left, top, right, bottom). Tapping a player hits
     * the body, not the wings (owner 2026-12-04; TripleShotPremiumRenderer.actorBounds). Kotlin `body`.
     */
    private static let bodyTable: [ADrawableRes: ARectF] = {
        var d: [ADrawableRes: ARectF] = [:]
        d[R.drawable.zephyr_back_after_throw] = ARectF(0.1173, 0, 0.8248, 1)
        d[R.drawable.zephyr_block_back] = ARectF(0.1402, 0.0227, 0.7697, 0.9773)
        d[R.drawable.zephyr_block_front] = ARectF(0.2122, 0.0023, 0.6975, 1)
        d[R.drawable.zephyr_block_side] = ARectF(0.2746, 0.0237, 0.8918, 0.981)
        d[R.drawable.zephyr_dunk_back_one_hand] = ARectF(0.2045, 0.0364, 0.5889, 0.9955)
        d[R.drawable.zephyr_dunk_back_two_hand_hang] = ARectF(0.1549, 0.0227, 0.6012, 0.9977)
        d[R.drawable.zephyr_dunk_back_two_hand_power] = ARectF(0.2723, 0.0333, 0.7558, 0.9939)
        d[R.drawable.zephyr_dunk_front_statue] = ARectF(0.2743, 0.0133, 0.7346, 0.9787)
        d[R.drawable.zephyr_dunk_front_two_hand_hang] = ARectF(0.2416, 0.0256, 0.8338, 0.9688)
        d[R.drawable.zephyr_dunk_front_two_hand_power] = ARectF(0.3453, 0.0136, 0.6288, 0.9977)
        d[R.drawable.zephyr_dunk_side_reverse_gather] = ARectF(0.1536, 0.0127, 0.8621, 0.9722)
        d[R.drawable.zephyr_dunk_side_statue] = ARectF(0.1255, 0.0023, 0.9102, 0.9977)
        d[R.drawable.zephyr_dunk_side_two_hand_gather] = ARectF(0.1302, 0.0263, 0.7083, 0.9678)
        d[R.drawable.zephyr_dunk_side_two_hand_hang] = ARectF(0.1832, 0.0269, 0.8058, 0.9731)
        d[R.drawable.zephyr_front_celebrate] = ARectF(0.2057, 0.0045, 0.6712, 1)
        d[R.drawable.zephyr_rebound_back] = ARectF(0.2532, 0.0052, 0.7609, 0.9792)
        d[R.drawable.zephyr_rebound_front] = ARectF(0.3081, 0.0235, 0.8215, 0.9739)
        d[R.drawable.zephyr_rebound_side] = ARectF(0.3284, 0, 0.8007, 0.9977)
        d[R.drawable.basket_zephyr_15] = ARectF(0.0945, 0, 0.8261, 1)
        d[R.drawable.basket_zephyr_17] = ARectF(0.1272, 0, 1, 1)
        d[R.drawable.basket_kyra_wings_block_back] = ARectF(0.3472, 0.007, 0.6441, 0.9953)
        d[R.drawable.basket_kyra_wings_block_front] = ARectF(0.3706, 0.0072, 0.6512, 0.9952)
        d[R.drawable.basket_kyra_wings_block_side] = ARectF(0.5393, 0.0057, 1, 0.9943)
        d[R.drawable.basket_kyra_wings_highblock_front] = ARectF(0.3498, 0.006, 0.6681, 0.996)
        d[R.drawable.basket_kyra_wings_highblock_back] = ARectF(0.3385, 0.0062, 0.6546, 0.9938)
        d[R.drawable.basket_kyra_wings_highblock_side] = ARectF(0.5056, 0.0057, 0.9735, 0.9943)
        d[R.drawable.basket_kyra_wings_drel_back] = ARectF(0.3038, 0.0062, 0.6051, 0.9959)
        d[R.drawable.basket_kyra_wings_drel_front] = ARectF(0.3551, 0.0059, 0.6579, 0.9941)
        d[R.drawable.basket_kyra_wings_dset_back] = ARectF(0.359, 0.0062, 0.6316, 0.9959)
        d[R.drawable.basket_kyra_wings_dset_front] = ARectF(0.372, 0.0064, 0.6591, 0.9957)
        d[R.drawable.basket_kyra_wings_dunk_back] = ARectF(0.3211, 0.0089, 0.6177, 0.9911)
        d[R.drawable.basket_kyra_wings_dunk_front] = ARectF(0.3233, 0.0074, 0.6188, 0.9926)
        d[R.drawable.basket_kyra_wings_dunk_side] = ARectF(0.3826, 0.0058, 0.8481, 0.9942)
        d[R.drawable.basket_kyra_wings_rebound_back] = ARectF(0.3529, 0.0074, 0.6603, 0.9951)
        d[R.drawable.basket_kyra_wings_rebound_front] = ARectF(0.3598, 0.007, 0.6371, 0.993)
        d[R.drawable.basket_kyra_wings_rebound_side] = ARectF(0.5483, 0.0037, 1, 0.9963)
        d[R.drawable.basket_kyra_wings_release_back] = ARectF(0.3552, 0.0068, 0.6339, 0.9955)
        d[R.drawable.basket_kyra_wings_release_front] = ARectF(0.3419, 0.007, 0.6546, 0.993)
        d[R.drawable.basket_kyra_wings_release_side] = ARectF(0.5974, 0.0084, 1, 0.9958)
        d[R.drawable.basket_kyra_wings_set_back] = ARectF(0.3656, 0.0084, 0.6369, 0.9895)
        d[R.drawable.basket_kyra_wings_set_front] = ARectF(0.3166, 0.0064, 0.6865, 0.9936)
        d[R.drawable.basket_kyra_wings_set_side] = ARectF(0.5467, 0.0078, 1, 0.9961)
        d[R.drawable.basket_zephyr_wings_drel_back] = ARectF(0.3073, 0.0049, 0.6413, 0.9926)
        d[R.drawable.basket_zephyr_wings_drel_front] = ARectF(0.3564, 0.0061, 0.6939, 0.9959)
        d[R.drawable.basket_zephyr_wings_dset_back] = ARectF(0.3425, 0.0088, 0.6255, 0.9934)
        d[R.drawable.basket_zephyr_wings_dset_front] = ARectF(0.3571, 0.0062, 0.634, 0.9959)
        d[R.drawable.basket_zephyr_wings_release_back] = ARectF(0.3357, 0.0074, 0.6442, 0.9926)
        d[R.drawable.basket_zephyr_wings_release_front] = ARectF(0.343, 0.0098, 0.6274, 0.9951)
        d[R.drawable.basket_zephyr_wings_release_side] = ARectF(0.5485, 0.0047, 1, 0.993)
        d[R.drawable.basket_zephyr_wings_set_back] = ARectF(0.3555, 0.0319, 0.6389, 0.9926)
        d[R.drawable.basket_zephyr_wings_set_front] = ARectF(0.3566, 0.0068, 0.643, 0.9932)
        d[R.drawable.basket_zephyr_wings_set_side] = ARectF(0.5672, 0.006, 1, 0.996)
        return d
    }()

    /** The body box of a picture with spread wings ([body]), or null for any other picture (its whole picture counts). */
    static func bodyBox01(resId: ADrawableRes) -> ARectF? {
        return bodyTable[resId]
    }

    /// Kotlin `ConcurrentHashMap<String, CharacterSpriteSet>` `finished`, behind a lock.
    private static let lock = NSLock()
    nonisolated(unsafe) private static var finished: [String: CharacterSpriteSet] = [:]

    /** [set] ([characterId]'s pictures) with the spread-wing pictures in the air, as game/SpriteSet allows. */
    static func apply(characterId: String, set: CharacterSpriteSet?) -> CharacterSpriteSet? {
        guard SpriteSet.SPREAD_WINGS_IN_AIR, let set = set else { return set }
        // Kotlin `finished.getOrPut(characterId) { spread(set) }`.
        lock.lock()
        let known = finished[characterId]
        lock.unlock()
        if let known = known { return known }
        let done = spread(set: set)
        lock.lock()
        if let raced = finished[characterId] {
            lock.unlock()
            return raced
        }
        finished[characterId] = done
        lock.unlock()
        return done
    }

    // Gaya's block pictures with one hand higher (view/BasketballBlockArt) have their own spread-wing copies.
    private static func wings(frame: CharacterSpriteFrame) -> CharacterSpriteFrame {
        return spreadTable[frame.resId] ?? BasketballBlockArt.spreadWings(resId: frame.resId) ?? frame
    }

    /** [frame] with its wings spread (the frame itself when it has no such copy). */
    static func spreadOf(frame: CharacterSpriteFrame) -> CharacterSpriteFrame { return wings(frame: frame) }

    private static func wings(shot: CharacterShotSprites) -> CharacterShotSprites {
        // Kotlin `shot.copy(set = wings(shot.set), release = shot.release?.let { wings(it) })`.
        var copy = shot
        copy.set = wings(frame: shot.set)
        copy.release = shot.release.map { wings(frame: $0) }
        return copy
    }

    private static func wings(action: CharacterDirectionalActionSprites?) -> CharacterDirectionalActionSprites? {
        return action.map { CharacterDirectionalActionSprites(wings(frame: $0.back), wings(frame: $0.side), wings(frame: $0.front)) }
    }

    private static func wingsInShot(poses: CharacterDiagonalPoses) -> CharacterDiagonalPoses {
        // Kotlin `poses.copy(shot = poses.shot?.let { wings(it) })`.
        var copy = poses
        copy.shot = poses.shot.map { wings(shot: $0) }
        return copy
    }

    /** Only the airborne pictures change; standing, running, the gather, steals and the bench keep their pictures. */
    private static func spread(set: CharacterSpriteSet) -> CharacterSpriteSet {
        var copy = set
        copy.block = wings(action: set.block)
        copy.rebound = wings(action: set.rebound)
        copy.dunks = set.dunks.map { dunk -> CharacterDunkSprite in
            var d = dunk
            d.frame = wings(frame: dunk.frame)
            return d
        }
        copy.shotFront = wings(shot: set.shotFront)
        copy.shotSide = wings(shot: set.shotSide)
        copy.shotBack = wings(shot: set.shotBack)
        copy.diagonals = set.diagonals.map { d -> CharacterDiagonalSprites in
            var c = d
            c.front = wingsInShot(poses: d.front)
            c.back = wingsInShot(poses: d.back)
            c.frontLeft = d.frontLeft.map { wingsInShot(poses: $0) }
            c.backLeft = d.backLeft.map { wingsInShot(poses: $0) }
            return c
        }
        return copy
    }

    // Kotlin positional call forms.
    static func bodyBox01(_ resId: ADrawableRes) -> ARectF? { return bodyBox01(resId: resId) }
    static func spreadOf(_ frame: CharacterSpriteFrame) -> CharacterSpriteFrame { return spreadOf(frame: frame) }
    static func apply(_ characterId: String, _ set: CharacterSpriteSet?) -> CharacterSpriteSet? {
        return apply(characterId: characterId, set: set)
    }
}
