import Foundation

// Port of view/BasketballLeftArt.kt (Android 26e145b, new in 9936142; 270341b: the left-side copies of Rooza's, Ace 23's,
// Buddy 23's and Dunkicorn's side block pictures with one hand higher; 90c1a97: `shotPalms`), statement by statement.
// Kotlin `object BasketballLeftArt` -> an enum with static members. Drawable ids are their Android resource names
// (R.drawable.x is a String); a Kotlin `Pair<Int, Float>` is a `(first:, second:)` tuple and `FloatArray` is `[Float]`.
// The `by lazy` tables are static lets built once; the `ConcurrentHashMap` of mirrored frames is a dictionary behind a
// lock. Every function has the labelled form (the Kotlin parameter names) and the positional form.

/**
 * Left-side pictures for the characters with writing on their clothes (lead 2026-12-03: "Ace's steal lunge facing left
 * mirrors basket_ace_23_20 so '23' reads 'ES'"). Rooza (ROOZA), Coach 67 (COACH 67), Ace 23, Buddy 23 and Dunkicorn (32).
 *
 * - Pictures the game draws mirrored (every side picture: standing, running, the jump shot, steal, block, rebound, the
 *   side dunks, and the front and back steal pictures) have their own left-side file `<picture>_left`: the mirrored
 *   picture with the writing redrawn the right way round by Codex, the same size and place, so it is drawn instead of
 *   the flipped picture with the anchor, ball point, palm and hands mirrored.
 * - Their front and back pictures (and Rooza's front ones) have no left file: a spin move used to flip them for a moment,
 *   so the writing read backwards. They are now drawn unflipped ([keepUnflipped]).
 *
 * Way back: game/SpriteSet.DRAWN_LEFT_PICTURES. To delete: this file, its calls in TripleShotPremiumRenderer.sprite,
 * TripleShotGpuWorldView.prepareActor and TripleShotHandSockets (hands, shotBall), and res/drawable-nodpi/ *_left.webp.
 */
enum BasketballLeftArt {

    /** Picture -> its left-side picture and the pictures' width in pixels (the same for both). */
    private static let left: [ADrawableRes: (first: ADrawableRes, second: Float)] = [
        R.drawable.basket_rooza_02: (first: R.drawable.basket_rooza_02_left, second: 134),
        R.drawable.basket_rooza_11: (first: R.drawable.basket_rooza_11_left, second: 161),
        R.drawable.basket_rooza_extra_02: (first: R.drawable.basket_rooza_extra_02_left, second: 227),
        R.drawable.basket_rooza_17: (first: R.drawable.basket_rooza_17_left, second: 147),
        R.drawable.basket_rooza_20: (first: R.drawable.basket_rooza_20_left, second: 189),
        R.drawable.basket_rooza_18: (first: R.drawable.basket_rooza_18_left, second: 195),
        R.drawable.basket_rooza_extra_05: (first: R.drawable.basket_rooza_extra_05_left, second: 211),
        R.drawable.basket_rooza_highblock_side: (first: R.drawable.basket_rooza_highblock_side_left, second: 303),
        R.drawable.basket_rooza_extra_08: (first: R.drawable.basket_rooza_extra_08_left, second: 195),
        R.drawable.basket_rooza_23: (first: R.drawable.basket_rooza_23_left, second: 139),
        R.drawable.basket_rooza_07: (first: R.drawable.basket_rooza_07_left, second: 184),
        R.drawable.basket_rooza_08: (first: R.drawable.basket_rooza_08_left, second: 193),
        R.drawable.basket_coach_67_02: (first: R.drawable.basket_coach_67_02_left, second: 92),
        R.drawable.coach_67_shot_side_low: (first: R.drawable.coach_67_shot_side_low_left, second: 240),
        R.drawable.coach_67_shot_side_mid: (first: R.drawable.coach_67_shot_side_mid_left, second: 274),
        R.drawable.basket_coach_67_17: (first: R.drawable.basket_coach_67_17_left, second: 137),
        R.drawable.coach_67_steal_back: (first: R.drawable.coach_67_steal_back_left, second: 365),
        R.drawable.coach_67_steal_side: (first: R.drawable.coach_67_steal_side_left, second: 413),
        R.drawable.coach_67_steal_front: (first: R.drawable.coach_67_steal_front_left, second: 324),
        R.drawable.coach_67_block_side: (first: R.drawable.coach_67_block_side_left, second: 289),
        R.drawable.coach_67_rebound_side: (first: R.drawable.coach_67_rebound_side_left, second: 226),
        R.drawable.coach_67_dunk_side_two_hand_gather: (first: R.drawable.coach_67_dunk_side_two_hand_gather_left, second: 291),
        R.drawable.coach_67_dunk_side_reverse_gather: (first: R.drawable.coach_67_dunk_side_reverse_gather_left, second: 287),
        R.drawable.coach_67_dunk_side_two_hand_hang: (first: R.drawable.coach_67_dunk_side_two_hand_hang_left, second: 303),
        R.drawable.coach_67_dunk_side_statue: (first: R.drawable.coach_67_dunk_side_statue_left, second: 333),
        R.drawable.basket_coach_67_07: (first: R.drawable.basket_coach_67_07_left, second: 208),
        R.drawable.basket_coach_67_08: (first: R.drawable.basket_coach_67_08_left, second: 205),
        R.drawable.basket_ace_23_02: (first: R.drawable.basket_ace_23_02_left, second: 77),
        R.drawable.basket_ace_23_11: (first: R.drawable.basket_ace_23_11_left, second: 132),
        R.drawable.basket_ace_23_extra_02: (first: R.drawable.basket_ace_23_extra_02_left, second: 188),
        R.drawable.basket_ace_23_17: (first: R.drawable.basket_ace_23_17_left, second: 122),
        R.drawable.basket_ace_23_19: (first: R.drawable.basket_ace_23_19_left, second: 220),
        R.drawable.basket_ace_23_20: (first: R.drawable.basket_ace_23_20_left, second: 215),
        R.drawable.basket_ace_23_18: (first: R.drawable.basket_ace_23_18_left, second: 198),
        R.drawable.basket_ace_23_extra_05: (first: R.drawable.basket_ace_23_extra_05_left, second: 175),
        R.drawable.basket_ace_23_highblock_side: (first: R.drawable.basket_ace_23_highblock_side_left, second: 274),
        R.drawable.basket_ace_23_extra_08: (first: R.drawable.basket_ace_23_extra_08_left, second: 191),
        R.drawable.basket_ace_23_23: (first: R.drawable.basket_ace_23_23_left, second: 153),
        R.drawable.basket_ace_23_07: (first: R.drawable.basket_ace_23_07_left, second: 170),
        R.drawable.basket_ace_23_08: (first: R.drawable.basket_ace_23_08_left, second: 182),
        R.drawable.basket_buddy_23_02: (first: R.drawable.basket_buddy_23_02_left, second: 180),
        R.drawable.basket_buddy_23_11: (first: R.drawable.basket_buddy_23_11_left, second: 146),
        R.drawable.basket_buddy_23_17: (first: R.drawable.basket_buddy_23_17_left, second: 159),
        R.drawable.basket_buddy_23_19: (first: R.drawable.basket_buddy_23_19_left, second: 233),
        R.drawable.basket_buddy_23_20: (first: R.drawable.basket_buddy_23_20_left, second: 244),
        R.drawable.basket_buddy_23_18: (first: R.drawable.basket_buddy_23_18_left, second: 213),
        R.drawable.basket_buddy_23_extra_05: (first: R.drawable.basket_buddy_23_extra_05_left, second: 173),
        R.drawable.basket_buddy_23_highblock_side: (first: R.drawable.basket_buddy_23_highblock_side_left, second: 260),
        R.drawable.basket_buddy_23_extra_08: (first: R.drawable.basket_buddy_23_extra_08_left, second: 184),
        R.drawable.basket_buddy_23_23: (first: R.drawable.basket_buddy_23_23_left, second: 171),
        R.drawable.basket_buddy_23_07: (first: R.drawable.basket_buddy_23_07_left, second: 199),
        R.drawable.basket_buddy_23_08: (first: R.drawable.basket_buddy_23_08_left, second: 197),
        R.drawable.basket_unicorn_32_02: (first: R.drawable.basket_unicorn_32_02_left, second: 140),
        R.drawable.basket_unicorn_32_11: (first: R.drawable.basket_unicorn_32_11_left, second: 185),
        R.drawable.basket_unicorn_32_extra_02: (first: R.drawable.basket_unicorn_32_extra_02_left, second: 241),
        R.drawable.basket_unicorn_32_17: (first: R.drawable.basket_unicorn_32_17_left, second: 152),
        R.drawable.basket_unicorn_32_19: (first: R.drawable.basket_unicorn_32_19_left, second: 232),
        R.drawable.basket_unicorn_32_20: (first: R.drawable.basket_unicorn_32_20_left, second: 227),
        R.drawable.basket_unicorn_32_extra_05: (first: R.drawable.basket_unicorn_32_extra_05_left, second: 191),
        R.drawable.basket_unicorn_32_highblock_side: (first: R.drawable.basket_unicorn_32_highblock_side_left, second: 282),
        R.drawable.basket_unicorn_32_extra_08: (first: R.drawable.basket_unicorn_32_extra_08_left, second: 220),
        R.drawable.basket_unicorn_32_23: (first: R.drawable.basket_unicorn_32_23_left, second: 153),
        R.drawable.basket_unicorn_32_07: (first: R.drawable.basket_unicorn_32_07_left, second: 210),
        R.drawable.basket_unicorn_32_08: (first: R.drawable.basket_unicorn_32_08_left, second: 198),
        R.drawable.basket_rooza_form_side_set: (first: R.drawable.basket_rooza_form_side_set_left, second: 214),
        R.drawable.basket_coach_67_form_side_set: (first: R.drawable.basket_coach_67_form_side_set_left, second: 206),
        R.drawable.basket_ace_23_form_side_set: (first: R.drawable.basket_ace_23_form_side_set_left, second: 168),
        R.drawable.basket_buddy_23_form_side_set: (first: R.drawable.basket_buddy_23_form_side_set_left, second: 258),
        R.drawable.basket_unicorn_32_form_side_set: (first: R.drawable.basket_unicorn_32_form_side_set_left, second: 200)

    ]

    /// Kotlin `left.entries.associate { (res, l) -> l.first to res }`.
    private static let original: [ADrawableRes: ADrawableRes] = {
        var original: [ADrawableRes: ADrawableRes] = [:]
        for (res, l) in left { original[l.first] = res }
        return original
    }()

    /** Characters whose front / back pictures carry writing (Dunkicorn's front has only a picture of a unicorn). */
    private static let writing: [String: Set<TripleShotPlayerRenderer.Facing>] = [
        "rooza": [TripleShotPlayerRenderer.Facing.FRONT],
        "coach_67": [TripleShotPlayerRenderer.Facing.FRONT, TripleShotPlayerRenderer.Facing.BACK],
        "ace_23": [TripleShotPlayerRenderer.Facing.FRONT, TripleShotPlayerRenderer.Facing.BACK],
        "buddy_23": [TripleShotPlayerRenderer.Facing.FRONT, TripleShotPlayerRenderer.Facing.BACK],
        "unicorn_32": [TripleShotPlayerRenderer.Facing.BACK]
    ]

    private static let lock = NSLock()
    nonisolated(unsafe) private static var mirrored: [CharacterSpriteFrame: CharacterSpriteFrame] = [:]

    private static func mirror(_ frame: CharacterSpriteFrame) -> CharacterSpriteFrame? {
        guard let entry = left[frame.resId] else { return nil }
        let res = entry.first, w = entry.second
        lock.lock()
        defer { lock.unlock() }
        if let known = mirrored[frame] { return known }
        var made = frame
        made.resId = res
        made.anchorX01 = 1 - frame.anchorX01
        made.ballSourceX = frame.ballSourceX.map { w - $0 }
        made.palmSourceX = frame.palmSourceX.map { w - $0 }
        made.ballForegroundRect01 = frame.ballForegroundRect01.map { ARectF(1 - $0.right, $0.top, 1 - $0.left, $0.bottom) }
        mirrored[frame] = made
        return made
    }

    /** The left-side pictures of [frames] that have one (for the character's texture atlas). */
    static func frames(frames: [CharacterSpriteFrame]) -> [CharacterSpriteFrame] {
        if !SpriteSet.DRAWN_LEFT_PICTURES { return [] }
        return frames.compactMap { mirror($0) }
    }

    /**
     * The left-side picture to draw unflipped instead of [frame] drawn flipped ([flipped]: the renderer would flip it),
     * or null to draw [frame] as before.
     */
    static func instead(frame: CharacterSpriteFrame, flipped: Bool) -> CharacterSpriteFrame? {
        return SpriteSet.DRAWN_LEFT_PICTURES && flipped ? mirror(frame) : nil
    }

    /** A four-view front or back picture with writing (and no left-side picture) is never drawn flipped. */
    static func keepUnflipped(state: TripleShotPlayerRenderer.State) -> Bool {
        return SpriteSet.DRAWN_LEFT_PICTURES && state.diagonal == TripleShotPlayerRenderer.Diagonal.NONE &&
            state.facing != TripleShotPlayerRenderer.Facing.SIDE &&
            state.characterId.flatMap { writing[$0] }?.contains(state.facing) == true
    }

    /** Hands of a left-side picture: its picture's hands mirrored (image-left hand first). */
    static func hands(resId: ADrawableRes) -> [Float]? {
        guard let res = original[resId] else { return nil }
        guard let h = TripleShotHandSockets.hands(resId: res) else { return nil }
        return [1 - h[2], h[3], 1 - h[0], h[1]]
    }

    /** Palms of a left-side shot picture before the release: its picture's palms mirrored (image-left palm first). */
    static func shotPalms(resId: ADrawableRes) -> [Float]? {
        guard let res = original[resId] else { return nil }
        guard let p = TripleShotHandSockets.shotPalms(resId: res) else { return nil }
        return [1 - p[2], p[3], 1 - p[0], p[1], p[4]]
    }

    /** Ball point of a left-side shot picture whose picture has a measured one, mirrored. */
    static func shotBall(resId: ADrawableRes) -> [Float]? {
        guard let res = original[resId] else { return nil }
        guard let b = TripleShotHandSockets.shotBall(resId: res) else { return nil }
        return [1 - b[0], b[1]]
    }

    // Kotlin positional call forms.
    static func frames(_ frames: [CharacterSpriteFrame]) -> [CharacterSpriteFrame] { return self.frames(frames: frames) }
    static func instead(_ frame: CharacterSpriteFrame, _ flipped: Bool) -> CharacterSpriteFrame? {
        return instead(frame: frame, flipped: flipped)
    }
    static func keepUnflipped(_ state: TripleShotPlayerRenderer.State) -> Bool { return keepUnflipped(state: state) }
    static func hands(_ resId: ADrawableRes) -> [Float]? { return hands(resId: resId) }
    static func shotPalms(_ resId: ADrawableRes) -> [Float]? { return shotPalms(resId: resId) }
    static func shotBall(_ resId: ADrawableRes) -> [Float]? { return shotBall(resId: resId) }
}
