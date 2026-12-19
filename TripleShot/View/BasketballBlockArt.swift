import Foundation

// Port of view/BasketballBlockArt.kt (Android 890dd28; new in 270341b), statement by statement. 890dd28 removed the
// old-picture decision (decidedBy, oldSizes, oldRegion and the `replaced` map, added in 521cb6c): a 1-on-1 block is now
// decided by game/BlockHand.
// Kotlin `object BasketballBlockArt` -> an enum with static members. Drawable ids are their Android resource names
// (R.drawable.x is a String); a Kotlin `Pair<Int, Float>` is a `(first:, second:)` tuple. The `by lazy` maps are static
// lets built once (`blocks` and `wings` statement by statement in a closure); the `ConcurrentHashMap` `finished` is a
// dictionary behind a lock, and `apply` keeps Kotlin's `getOrPut` (the set is made outside the lock; a racing first
// result wins, as ConcurrentMap.getOrPut). `set.copy(block = block)` is a mutated copy. Every function has the labelled
// form (the Kotlin parameter names) and the positional form, with the Kotlin defaults.

/**
 * Block pictures with one hand reaching higher (owner 2026-12-05, about the website picture where Dunkicorn jumps to
 * block Maya's three: "It would be better if [he] would not look like he's trying to catch the ball, but like with one
 * hand higher to try and block the shot (and if it's not like this in the app maybe it should)").
 *
 * Dunkicorn, Ace 23, Buddy 23, BOB and Rooza blocked with their `basket_<id>_extra_03/04/05` pictures (front, back, side;
 * BasketballSupplement), Gaya with `basket_kyra_extra_03/04/05` (and their spread-wing copies `basket_kyra_wings_block_*`)
 * and Kyra with `basket_kyra_original_27/28/29` (BasketballFeedbackArt): both arms straight up side by side, like catching
 * or cheering. Maya, Mia, Coach 67, Comet and Flare already block with one arm higher and keep their pictures; the middle
 * of their high hand is those pictures' ball point (TripleShotCharacterVisuals, measured 2026-12-06).
 *
 * Each new picture was made with Codex from the old block picture: one arm stretched up as high as it reaches with the
 * open hand toward the ball (in the front and back views the arm on the picture's right, in the side view the arm toward
 * the shooter), the other arm lower and out for balance; face, clothes, number, legs and body as before. It was fitted
 * back onto the old picture's body (SIFT features, similarity transform), so the body keeps exactly its drawn size and
 * place: the feet anchor is the old picture's anchor and the px per dp is the old picture's ([madeFrom]). The ball point
 * is the middle of the high hand, for drawing only: the drawn ball meets it at a 1-on-1 block (game/BlockBallDrawing).
 * Whether, when and where a 1-on-1 block happens comes from the blocker's height, Jumping and Blocking (game/BlockHand,
 * owner 2026-12-06), no longer from any picture (until then from the old picture's ball point). Blocks are drawn in the
 * four views only (the three-quarter views have no block pictures). The side pictures with a number or a word have drawn
 * left-side copies (BasketballLeftArt); Gaya's have spread-wing copies (BasketballSpreadWings).
 *
 * Way back: game/SpriteSet.ONE_HAND_HIGHER_BLOCKS. To delete: this file, its calls in TripleShotCharacterVisualCatalog.find
 * and BasketballSpreadWings.wings, its entries in BasketballLeftArt.left and BasketballSpreadWings.body, and
 * res/drawable-nodpi/basket_*_highblock_*.webp.
 */
enum BasketballBlockArt {

    /** [res] is [w] x [h] px drawn [heightDp] tall; the feet anchor and the high hand (ball point) as fractions. */
    private static func f(_ res: ADrawableRes, _ w: Float, _ h: Float, _ heightDp: Float, _ anchorX01: Float,
                          _ anchorY01: Float, _ handX01: Float, _ handY01: Float) -> CharacterSpriteFrame {
        return CharacterSpriteFrame(res, anchorX01, anchorY01, handX01 * w, handY01 * h, heightDp)
    }

    private static let blocks: [String: CharacterDirectionalActionSprites] = {
        var d: [String: CharacterDirectionalActionSprites] = [:]
        d["unicorn_32"] = CharacterDirectionalActionSprites(
            back: f(R.drawable.basket_unicorn_32_highblock_back, 341, 544, 313.3, 0.551, 0.9926, 0.8774, 0.05),
            side: f(R.drawable.basket_unicorn_32_highblock_side, 282, 447, 240.8, 0.4899, 0.9955, 0.8674, 0.051),
            front: f(R.drawable.basket_unicorn_32_highblock_front, 372, 499, 275.6, 0.5968, 0.992, 0.8866, 0.0503))
        d["ace_23"] = CharacterDirectionalActionSprites(
            back: f(R.drawable.basket_ace_23_highblock_back, 313, 496, 265.6, 0.5995, 0.994, 0.8732, 0.0504),
            side: f(R.drawable.basket_ace_23_highblock_side, 274, 450, 242.4, 0.4113, 0.9933, 0.8927, 0.0531),
            front: f(R.drawable.basket_ace_23_highblock_front, 306, 464, 249.9, 0.6044, 0.9935, 0.8477, 0.053))
        d["buddy_23"] = CharacterDirectionalActionSprites(
            back: f(R.drawable.basket_buddy_23_highblock_back, 333, 514, 276.9, 0.5583, 0.9942, 0.879, 0.0502),
            side: f(R.drawable.basket_buddy_23_highblock_side, 260, 485, 277.1, 0.4562, 0.9918, 0.8731, 0.0505),
            front: f(R.drawable.basket_buddy_23_highblock_front, 367, 517, 297.5, 0.6094, 0.9923, 0.8452, 0.052))
        d["rooza"] = CharacterDirectionalActionSprites(
            back: f(R.drawable.basket_rooza_highblock_back, 355, 546, 238.9, 0.5722, 0.9945, 0.8893, 0.05),
            side: f(R.drawable.basket_rooza_highblock_side, 303, 446, 213.3, 0.4938, 0.9978, 0.8881, 0.0511),
            front: f(R.drawable.basket_rooza_highblock_front, 347, 559, 262.7, 0.56, 0.9964, 0.8746, 0.0515))
        d["bob"] = CharacterDirectionalActionSprites(
            back: f(R.drawable.basket_bob_highblock_back, 297, 512, 211.4, 0.6105, 0.9941, 0.8815, 0.0521),
            side: f(R.drawable.basket_bob_highblock_side, 260, 484, 216.5, 0.4987, 0.9938, 0.8338, 0.0506),
            front: f(R.drawable.basket_bob_highblock_front, 313, 486, 199.5, 0.6452, 0.9938, 0.8805, 0.0506))
        d["kyra_original"] = CharacterDirectionalActionSprites(
            back: f(R.drawable.basket_kyra_original_highblock_back, 245, 416, 235.1, 0.7143, 0.9808, 0.8837, 0.0514),
            side: f(R.drawable.basket_kyra_original_highblock_side, 191, 400, 249.2, 0.733, 0.9825, 0.8843, 0.0517),
            front: f(R.drawable.basket_kyra_original_highblock_front, 263, 379, 214.1, 0.5894, 0.9894, 0.8981, 0.052))
        d["kyra"] = CharacterDirectionalActionSprites(
            back: f(R.drawable.basket_kyra_highblock_back, 318, 529, 238, 0.6092, 0.9811, 0.8031, 0.0554),
            side: f(R.drawable.basket_kyra_highblock_side, 235, 449, 241.8, 0.4764, 0.9889, 0.8894, 0.051),
            front: f(R.drawable.basket_kyra_highblock_front, 275, 490, 288.1, 0.5923, 0.9755, 0.8495, 0.0504))
        return d
    }()

    /** Gaya's new block pictures -> the same pictures with her wings spread (game/SpriteSet.SPREAD_WINGS_IN_AIR). */
    private static let wings: [ADrawableRes: CharacterSpriteFrame] = {
        var d: [ADrawableRes: CharacterSpriteFrame] = [:]
        d[R.drawable.basket_kyra_highblock_front] = f(R.drawable.basket_kyra_wings_highblock_front, 687, 502, 307.7, 0.4997, 0.9897, 0.5983, 0.0504)
        d[R.drawable.basket_kyra_highblock_back] = f(R.drawable.basket_kyra_wings_highblock_back, 664, 483, 232.1, 0.4998, 0.9895, 0.5798, 0.0526)
        d[R.drawable.basket_kyra_highblock_side] = f(R.drawable.basket_kyra_wings_highblock_side, 489, 526, 311.7, 0.7366, 0.9924, 0.9403, 0.242)
        return d
    }()

    /**
     * Each new picture -> the old block picture it was made from and its pixels per old pixel (the new pictures are stored
     * up to twice as sharp). The body is drawn exactly as big as in the old picture (BasketballBlockArtTest).
     */
    static let madeFrom: [ADrawableRes: (first: ADrawableRes, second: Float)] = [
        R.drawable.basket_unicorn_32_highblock_front: (first: R.drawable.basket_unicorn_32_extra_03, second: 1.3095),
        R.drawable.basket_unicorn_32_highblock_back: (first: R.drawable.basket_unicorn_32_extra_04, second: 1.3415),
        R.drawable.basket_unicorn_32_highblock_side: (first: R.drawable.basket_unicorn_32_extra_05, second: 1.2791),
        R.drawable.basket_ace_23_highblock_front: (first: R.drawable.basket_ace_23_extra_03, second: 1.2941),
        R.drawable.basket_ace_23_highblock_back: (first: R.drawable.basket_ace_23_extra_04, second: 1.2717),
        R.drawable.basket_ace_23_highblock_side: (first: R.drawable.basket_ace_23_extra_05, second: 1.2536),
        R.drawable.basket_buddy_23_highblock_front: (first: R.drawable.basket_buddy_23_extra_03, second: 1.3333),
        R.drawable.basket_buddy_23_highblock_back: (first: R.drawable.basket_buddy_23_extra_04, second: 1.3253),
        R.drawable.basket_buddy_23_highblock_side: (first: R.drawable.basket_buddy_23_extra_05, second: 1.3134),
        R.drawable.basket_rooza_highblock_front: (first: R.drawable.basket_rooza_extra_03, second: 1.2571),
        R.drawable.basket_rooza_highblock_back: (first: R.drawable.basket_rooza_extra_04, second: 1.3707),
        R.drawable.basket_rooza_highblock_side: (first: R.drawable.basket_rooza_extra_05, second: 1.3707),
        R.drawable.basket_bob_highblock_front: (first: R.drawable.basket_bob_extra_03, second: 1.3134),
        R.drawable.basket_bob_highblock_back: (first: R.drawable.basket_bob_extra_04, second: 1.3253),
        R.drawable.basket_bob_highblock_side: (first: R.drawable.basket_bob_extra_05, second: 1.3333),
        R.drawable.basket_kyra_original_highblock_front: (first: R.drawable.basket_kyra_original_27, second: 2),
        R.drawable.basket_kyra_original_highblock_back: (first: R.drawable.basket_kyra_original_28, second: 2),
        R.drawable.basket_kyra_original_highblock_side: (first: R.drawable.basket_kyra_original_29, second: 2),
        R.drawable.basket_kyra_highblock_front: (first: R.drawable.basket_kyra_extra_03, second: 1.2222),
        R.drawable.basket_kyra_wings_highblock_front: (first: R.drawable.basket_kyra_wings_block_front, second: 1.0552),
        R.drawable.basket_kyra_highblock_back: (first: R.drawable.basket_kyra_extra_04, second: 1.2222),
        R.drawable.basket_kyra_wings_highblock_back: (first: R.drawable.basket_kyra_wings_block_back, second: 1.0304),
        R.drawable.basket_kyra_highblock_side: (first: R.drawable.basket_kyra_extra_05, second: 1.2222),
        R.drawable.basket_kyra_wings_highblock_side: (first: R.drawable.basket_kyra_wings_block_side, second: 1)
    ]

    /** [characterId]'s block pictures with one hand higher, or null when the character keeps its own. */
    static func block(characterId: String?) -> CharacterDirectionalActionSprites? {
        guard let characterId = characterId else { return nil }
        return blocks[characterId]
    }

    /** The spread-wing copy of one of Gaya's new block pictures, or null. */
    static func spreadWings(resId: ADrawableRes) -> CharacterSpriteFrame? {
        return wings[resId]
    }

    /// Kotlin `ConcurrentHashMap` `finished`, behind a lock.
    private static let lock = NSLock()
    nonisolated(unsafe) private static var finished: [String: CharacterSpriteSet] = [:]

    /** [set] ([characterId]'s pictures) with the block pictures that reach up with one hand, as [enabled] allows. */
    static func apply(characterId: String, set: CharacterSpriteSet?,
                      enabled: Bool = SpriteSet.ONE_HAND_HIGHER_BLOCKS) -> CharacterSpriteSet? {
        guard enabled, let set = set else { return set }
        guard let block = blocks[characterId] else { return set }
        // Kotlin `finished.getOrPut(characterId) { ... }`.
        lock.lock()
        let known = finished[characterId]
        lock.unlock()
        if let known = known { return known }
        var done = set
        done.block = block
        lock.lock()
        if let raced = finished[characterId] {
            lock.unlock()
            return raced
        }
        finished[characterId] = done
        lock.unlock()
        return done
    }

    // Kotlin positional call forms.
    static func block(_ characterId: String?) -> CharacterDirectionalActionSprites? { return block(characterId: characterId) }
    static func spreadWings(_ resId: ADrawableRes) -> CharacterSpriteFrame? { return spreadWings(resId: resId) }
    static func apply(_ characterId: String, _ set: CharacterSpriteSet?,
                      _ enabled: Bool = SpriteSet.ONE_HAND_HIGHER_BLOCKS) -> CharacterSpriteSet? {
        return apply(characterId: characterId, set: set, enabled: enabled)
    }
}
