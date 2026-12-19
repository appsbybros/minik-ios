import Foundation

// Port of view/BasketballSupplement.kt (Android 26e145b; 0d923d8 / 4b3a52a: Bob's extras and Rooza's raised-arm
// heights; 091a554: picture heights, round 3; b9f70d8 / 3276ae1: round 4; 4add0ad: Bob's front middle shot stage),
// statement by statement (spec 07 §3.3, §4.1.3, §6.3.2). The 12-frame tables are transcribed literally (pre-multiplied
// sockets, same Float literals).

/** Drawn heights (last number) of the pictures more than 7% off the standing picture: round 4 of 2026-12-04, see TripleShotCharacterVisualCatalog. */
enum BasketballSupplement {
    /// Kotlin `private val frames by lazy { mapOf(...) }` (only looked up).
    private static let frames: [String: [CharacterSpriteFrame]] = {
        var frames: [String: [CharacterSpriteFrame]] = [:]
        frames["buddy_23"] = [
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_00, anchorX01: 0.5, anchorY01: 1, ballSourceX: 106.500, ballSourceY: 125.600, targetHeightDp: 235.9),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_01, anchorX01: 0.5, anchorY01: 1, ballSourceX: 103.500, ballSourceY: 125.200, targetHeightDp: 219.7),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_02, anchorX01: 0.5, anchorY01: 1, ballSourceX: 101.500, ballSourceY: 126.400, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_03, anchorX01: 0.5, anchorY01: 1, ballSourceX: 114.400, ballSourceY: 13.200, targetHeightDp: 253.2),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_04, anchorX01: 0.5, anchorY01: 1, ballSourceX: 101.200, ballSourceY: 13.280, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_05, anchorX01: 0.5, anchorY01: 1, ballSourceX: 95.150, ballSourceY: 13.400, targetHeightDp: 251.4),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_06, anchorX01: 0.5, anchorY01: 1, ballSourceX: 102.300, ballSourceY: 13.240, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_07, anchorX01: 0.5, anchorY01: 1, ballSourceX: 108.350, ballSourceY: 13.280, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_08, anchorX01: 0.5, anchorY01: 1, ballSourceX: 101.200, ballSourceY: 13.240, targetHeightDp: 252.9),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_09, anchorX01: 0.5, anchorY01: 1, ballSourceX: 114.400, ballSourceY: 12.600, targetHeightDp: 232.4),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_10, anchorX01: 0.5, anchorY01: 1, ballSourceX: 112.200, ballSourceY: 12.640, targetHeightDp: 228.9),
            CharacterSpriteFrame(resId: R.drawable.basket_buddy_23_extra_11, anchorX01: 0.5, anchorY01: 1, ballSourceX: 107.800, ballSourceY: 12.720, targetHeightDp: 235.6)
        ]
        frames["ace_23"] = [
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_00, anchorX01: 0.5, anchorY01: 1, ballSourceX: 114.000, ballSourceY: 135.600, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_01, anchorX01: 0.5, anchorY01: 1, ballSourceX: 115.500, ballSourceY: 135.200, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_02, anchorX01: 0.5, anchorY01: 1, ballSourceX: 94.000, ballSourceY: 138.400, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_03, anchorX01: 0.5, anchorY01: 1, ballSourceX: 113.850, ballSourceY: 13.600, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_04, anchorX01: 0.5, anchorY01: 1, ballSourceX: 101.750, ballSourceY: 13.840, targetHeightDp: 235.6),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_05, anchorX01: 0.5, anchorY01: 1, ballSourceX: 96.250, ballSourceY: 14.040, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_06, anchorX01: 0.5, anchorY01: 1, ballSourceX: 113.300, ballSourceY: 13.600, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_07, anchorX01: 0.5, anchorY01: 1, ballSourceX: 110.000, ballSourceY: 13.600, targetHeightDp: 214),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_08, anchorX01: 0.5, anchorY01: 1, ballSourceX: 105.050, ballSourceY: 13.960, targetHeightDp: 213),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_09, anchorX01: 0.5, anchorY01: 1, ballSourceX: 112.750, ballSourceY: 13.520, targetHeightDp: 215),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_10, anchorX01: 0.5, anchorY01: 1, ballSourceX: 101.200, ballSourceY: 13.360, targetHeightDp: 200),
            CharacterSpriteFrame(resId: R.drawable.basket_ace_23_extra_11, anchorX01: 0.5, anchorY01: 1, ballSourceX: 99.550, ballSourceY: 13.400, targetHeightDp: 200)
        ]
        frames["rooza"] = [
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_00, anchorX01: 0.5, anchorY01: 1, ballSourceX: 116.500, ballSourceY: 135.200, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_01, anchorX01: 0.5, anchorY01: 1, ballSourceX: 112.500, ballSourceY: 133.200, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_02, anchorX01: 0.5, anchorY01: 1, ballSourceX: 113.500, ballSourceY: 135.200, targetHeightDp: 190),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_03, anchorX01: 0.5, anchorY01: 1, ballSourceX: 144.650, ballSourceY: 14.000, targetHeightDp: 206.8),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_04, anchorX01: 0.5, anchorY01: 1, ballSourceX: 141.350, ballSourceY: 12.840, targetHeightDp: 192.5),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_05, anchorX01: 0.5, anchorY01: 1, ballSourceX: 116.050, ballSourceY: 12.840, targetHeightDp: 210.4),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_06, anchorX01: 0.5, anchorY01: 1, ballSourceX: 108.350, ballSourceY: 13.560, targetHeightDp: 214.1),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_07, anchorX01: 0.5, anchorY01: 1, ballSourceX: 108.900, ballSourceY: 13.560, targetHeightDp: 212.9),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_08, anchorX01: 0.5, anchorY01: 1, ballSourceX: 107.250, ballSourceY: 14.040, targetHeightDp: 208.7),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_09, anchorX01: 0.5, anchorY01: 1, ballSourceX: 121.000, ballSourceY: 13.600, targetHeightDp: 186),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_10, anchorX01: 0.5, anchorY01: 1, ballSourceX: 106.700, ballSourceY: 13.800, targetHeightDp: 200),
            CharacterSpriteFrame(resId: R.drawable.basket_rooza_extra_11, anchorX01: 0.5, anchorY01: 1, ballSourceX: 113.850, ballSourceY: 13.960, targetHeightDp: 212)
        ]
        frames["unicorn_32"] = [
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_00, anchorX01: 0.5, anchorY01: 1, ballSourceX: 131.500, ballSourceY: 130.800, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_01, anchorX01: 0.5, anchorY01: 1, ballSourceX: 117.500, ballSourceY: 128.400, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_02, anchorX01: 0.5, anchorY01: 1, ballSourceX: 120.500, ballSourceY: 130.000, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_03, anchorX01: 0.5, anchorY01: 1, ballSourceX: 138.600, ballSourceY: 13.440, targetHeightDp: 243),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_04, anchorX01: 0.5, anchorY01: 1, ballSourceX: 120.450, ballSourceY: 13.120, targetHeightDp: 253.4),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_05, anchorX01: 0.5, anchorY01: 1, ballSourceX: 105.050, ballSourceY: 13.760, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_06, anchorX01: 0.5, anchorY01: 1, ballSourceX: 103.950, ballSourceY: 13.760, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_07, anchorX01: 0.5, anchorY01: 1, ballSourceX: 109.450, ballSourceY: 13.400, targetHeightDp: 250.5),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_08, anchorX01: 0.5, anchorY01: 1, ballSourceX: 121.000, ballSourceY: 14.240, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_09, anchorX01: 0.5, anchorY01: 1, ballSourceX: 132.000, ballSourceY: 13.440, targetHeightDp: 218.5),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_10, anchorX01: 0.5, anchorY01: 1, ballSourceX: 125.400, ballSourceY: 13.760, targetHeightDp: 200),
            CharacterSpriteFrame(resId: R.drawable.basket_unicorn_32_extra_11, anchorX01: 0.5, anchorY01: 1, ballSourceX: 127.600, ballSourceY: 13.720, targetHeightDp: 223.7)
        ]
        frames["kyra"] = [
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_00, anchorX01: 0.5, anchorY01: 1, ballSourceX: 111.000, ballSourceY: 140.000, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_01, anchorX01: 0.5, anchorY01: 1, ballSourceX: 107.000, ballSourceY: 140.800, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_02, anchorX01: 0.5, anchorY01: 1, ballSourceX: 90.500, ballSourceY: 143.200, targetHeightDp: 205),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_03, anchorX01: 0.5, anchorY01: 1, ballSourceX: 103.400, ballSourceY: 14.400, targetHeightDp: 258.7),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_04, anchorX01: 0.5, anchorY01: 1, ballSourceX: 105.050, ballSourceY: 14.400, targetHeightDp: 198),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_05, anchorX01: 0.5, anchorY01: 1, ballSourceX: 96.250, ballSourceY: 14.400, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_06, anchorX01: 0.5, anchorY01: 1, ballSourceX: 102.850, ballSourceY: 14.400, targetHeightDp: 247.2),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_07, anchorX01: 0.5, anchorY01: 1, ballSourceX: 103.400, ballSourceY: 14.400, targetHeightDp: 237),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_08, anchorX01: 0.5, anchorY01: 1, ballSourceX: 90.200, ballSourceY: 14.400, targetHeightDp: 213),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_09, anchorX01: 0.5, anchorY01: 1, ballSourceX: 117.700, ballSourceY: 14.400, targetHeightDp: 233.8),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_10, anchorX01: 0.5, anchorY01: 1, ballSourceX: 111.100, ballSourceY: 14.400, targetHeightDp: 232.6),
            CharacterSpriteFrame(resId: R.drawable.basket_kyra_extra_11, anchorX01: 0.5, anchorY01: 1, ballSourceX: 123.200, ballSourceY: 14.400, targetHeightDp: 231.7)
        ]
        // Bob is drawn at 0.88 of the others (see his pack in BasketballSpriteCompletion); these extras were not.
        frames["bob"] = [
            // 172 -> 160.8 dp (review 7.7, 2026-12-09): this front shot middle stage drew BOB's head 10% and feet 19% bigger than
            // standing, 7% bigger than the stage before it (basket_bob_09); now as big as that stage.
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_00, anchorX01: 0.5, anchorY01: 1, ballSourceX: 94.000, ballSourceY: 123.200, targetHeightDp: 160.8),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_01, anchorX01: 0.5, anchorY01: 1, ballSourceX: 87.000, ballSourceY: 122.400, targetHeightDp: 162.5),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_02, anchorX01: 0.5, anchorY01: 1, ballSourceX: 78.000, ballSourceY: 120.400, targetHeightDp: 162.3),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_03, anchorX01: 0.5, anchorY01: 1, ballSourceX: 94.600, ballSourceY: 13.400, targetHeightDp: 180.6),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_04, anchorX01: 0.5, anchorY01: 1, ballSourceX: 92.400, ballSourceY: 13.280, targetHeightDp: 181.7),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_05, anchorX01: 0.5, anchorY01: 1, ballSourceX: 96.250, ballSourceY: 13.200, targetHeightDp: 196.8),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_06, anchorX01: 0.5, anchorY01: 1, ballSourceX: 102.850, ballSourceY: 13.440, targetHeightDp: 187),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_07, anchorX01: 0.5, anchorY01: 1, ballSourceX: 94.600, ballSourceY: 13.360, targetHeightDp: 178.6),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_08, anchorX01: 0.5, anchorY01: 1, ballSourceX: 79.200, ballSourceY: 13.080, targetHeightDp: 187.3),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_09, anchorX01: 0.5, anchorY01: 1, ballSourceX: 99.550, ballSourceY: 12.680, targetHeightDp: 160),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_10, anchorX01: 0.5, anchorY01: 1, ballSourceX: 90.750, ballSourceY: 12.800, targetHeightDp: 176),
            CharacterSpriteFrame(resId: R.drawable.basket_bob_extra_11, anchorX01: 0.5, anchorY01: 1, ballSourceX: 90.750, ballSourceY: 12.760, targetHeightDp: 176)
        ]
        return frames
    }()

    static func enrich(old: CharacterSpriteSet) -> CharacterSpriteSet {
        guard let f = frames[old.characterId] else { return old }
        var copy = old
        copy.shotFront.mid = f[0]
        copy.shotBack.mid = f[1]
        copy.shotSide.mid = f[2]
        copy.block = CharacterDirectionalActionSprites(back: f[4], side: f[5], front: f[3])
        copy.rebound = CharacterDirectionalActionSprites(back: f[7], side: f[8], front: f[6])
        copy.winner = f[9]
        copy.loser = f[10]
        copy.spectator = f[11]
        return copy
    }

    /// Kotlin positional call form.
    static func enrich(_ old: CharacterSpriteSet) -> CharacterSpriteSet { return enrich(old: old) }
}
