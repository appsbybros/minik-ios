import Foundation

// Port of view/TripleShotHandSockets.kt (Android 6b21d6b, new in ac5edd6), statement by statement. 6b21d6b (30884dd,
// 2720e9a, 7a66b3d, 9936142): `hands` falls back to the three-quarter pictures (BasketballDiagonalArt) and the drawn
// left-side pictures (BasketballLeftArt); the reaching side of the front and back steal pictures (`stealReachSide`),
// the ball in three of Dunkicorn's shot pictures (`shotBall`) and Flare's two side pictures drawn facing left
// (`drawnFacingLeft`) are new.
// Kotlin `object TripleShotHandSockets` -> an enum with static members. Drawable ids are their Android resource names
// (R.drawable.x is a String, DESIGN 2.7); `FloatArray` is `[Float]` with the same Float literals. The Kotlin
// `private val hands by lazy` table is the static `handTable` here (a stored property and a method may not share the
// name `hands` in Swift); the public function keeps the Kotlin name.

/**
 * The bottom of each hand in the pictures a player shows while dribbling (standing, running, the dribble poses),
 * as fractions of the source picture: image-left hand x, y, then image-right hand x, y. The top of a dribbled
 * ball meets this point at the top of every bounce (game/DribbleBall).
 *
 * Read from the drawn pixels (outermost point of each arm between 40% and 67% of the body height, followed down
 * the hand) and checked by eye on every picture; hair, tails and hidden back hands were corrected by hand.
 * Pictures without an entry keep the older fixed dribble position.
 */
enum TripleShotHandSockets {
    private static let handTable: [ADrawableRes: [Float]] = [
        R.drawable.basket_ace_23_00: [0.026, 0.680, 0.961, 0.683],
        R.drawable.basket_ace_23_01: [0.036, 0.642, 0.943, 0.673],
        R.drawable.basket_ace_23_02: [0.400, 0.630, 0.620, 0.600],
        R.drawable.basket_ace_23_03: [0.091, 0.544, 0.934, 0.658],
        R.drawable.basket_ace_23_04: [0.084, 0.536, 0.916, 0.681],
        R.drawable.basket_ace_23_05: [0.063, 0.573, 0.952, 0.649],
        R.drawable.basket_ace_23_06: [0.059, 0.619, 0.908, 0.555],
        R.drawable.basket_ace_23_07: [0.153, 0.630, 0.935, 0.452],
        R.drawable.basket_ace_23_08: [0.181, 0.572, 0.846, 0.450],
        R.drawable.basket_bob_00: [0.048, 0.563, 0.943, 0.567],
        R.drawable.basket_bob_01: [0.056, 0.618, 0.935, 0.567],
        R.drawable.basket_bob_02: [0.420, 0.650, 0.817, 0.569],
        R.drawable.basket_bob_03: [0.087, 0.628, 0.903, 0.502],
        R.drawable.basket_bob_04: [0.092, 0.545, 0.878, 0.651],
        R.drawable.basket_bob_05: [0.085, 0.649, 0.925, 0.452],
        R.drawable.basket_bob_06: [0.065, 0.463, 0.889, 0.677],
        R.drawable.basket_bob_07: [0.264, 0.547, 0.881, 0.409],
        R.drawable.basket_bob_08: [0.241, 0.523, 0.906, 0.418],
        R.drawable.basket_buddy_23_00: [0.220, 0.580, 0.780, 0.580],
        R.drawable.basket_buddy_23_01: [0.072, 0.640, 0.914, 0.636],
        R.drawable.basket_buddy_23_02: [0.450, 0.620, 0.620, 0.600],
        R.drawable.basket_buddy_23_03: [0.057, 0.506, 0.820, 0.600],
        R.drawable.basket_buddy_23_04: [0.099, 0.520, 0.915, 0.646],
        R.drawable.basket_buddy_23_05: [0.065, 0.645, 0.899, 0.502],
        R.drawable.basket_buddy_23_06: [0.074, 0.659, 0.897, 0.483],
        R.drawable.basket_buddy_23_07: [0.450, 0.600, 0.970, 0.473],
        R.drawable.basket_buddy_23_08: [0.450, 0.600, 0.934, 0.471],
        R.drawable.basket_coach_67_02: [0.120, 0.620, 0.891, 0.595],
        R.drawable.basket_coach_67_03: [0.081, 0.582, 0.952, 0.648],
        R.drawable.basket_coach_67_04: [0.032, 0.613, 0.897, 0.590],
        R.drawable.basket_coach_67_05: [0.038, 0.685, 0.939, 0.571],
        R.drawable.basket_coach_67_06: [0.054, 0.653, 0.922, 0.586],
        R.drawable.basket_coach_67_07: [0.197, 0.584, 0.913, 0.451],
        R.drawable.basket_coach_67_08: [0.132, 0.549, 0.883, 0.455],
        R.drawable.basket_comet_ground_00: [0.212, 0.661, 0.760, 0.664],
        R.drawable.basket_comet_ground_01: [0.216, 0.480, 0.745, 0.622],
        R.drawable.basket_comet_ground_02: [0.188, 0.381, 0.510, 0.604],
        R.drawable.basket_comet_ground_03: [0.106, 0.459, 0.633, 0.655],
        R.drawable.basket_comet_ground_04: [0.120, 0.643, 0.644, 0.438],
        R.drawable.basket_comet_ground_05: [0.236, 0.444, 0.745, 0.655],
        R.drawable.basket_comet_ground_06: [0.221, 0.641, 0.712, 0.422],
        R.drawable.basket_comet_ground_07: [0.420, 0.580, 0.740, 0.581],
        R.drawable.basket_comet_ground_08: [0.420, 0.580, 0.688, 0.558],
        R.drawable.basket_comet_ground_21: [0.126, 0.619, 0.797, 0.589],
        R.drawable.basket_comet_ground_22: [0.173, 0.645, 0.875, 0.562],
        R.drawable.basket_comet_ground_23: [0.450, 0.600, 0.832, 0.592],
        R.drawable.basket_flare_02: [0.287, 0.589, 0.912, 0.447],
        R.drawable.basket_flare_03: [0.060, 0.550, 0.907, 0.633],
        R.drawable.basket_flare_04: [0.054, 0.504, 0.885, 0.625],
        R.drawable.basket_flare_05: [0.060, 0.550, 0.920, 0.620],
        R.drawable.basket_flare_06: [0.070, 0.550, 0.921, 0.638],
        R.drawable.basket_flare_07: [0.167, 0.429, 0.944, 0.352],
        R.drawable.basket_flare_08: [0.265, 0.329, 0.919, 0.351],
        R.drawable.basket_gaya_ground_00: [0.336, 0.596, 0.797, 0.599],
        R.drawable.basket_gaya_ground_01: [0.320, 0.570, 0.766, 0.567],
        R.drawable.basket_gaya_ground_02: [0.450, 0.560, 0.600, 0.560],
        R.drawable.basket_gaya_ground_03: [0.293, 0.592, 0.670, 0.480],
        R.drawable.basket_gaya_ground_04: [0.250, 0.549, 0.680, 0.563],
        R.drawable.basket_gaya_ground_05: [0.246, 0.570, 0.630, 0.470],
        R.drawable.basket_gaya_ground_06: [0.387, 0.375, 0.754, 0.594],
        R.drawable.basket_gaya_ground_07: [0.420, 0.560, 0.734, 0.554],
        R.drawable.basket_gaya_ground_08: [0.420, 0.560, 0.715, 0.542],
        R.drawable.basket_gaya_ground_21: [0.320, 0.586, 0.805, 0.532],
        R.drawable.basket_gaya_ground_22: [0.105, 0.509, 0.777, 0.649],
        R.drawable.basket_gaya_ground_23: [0.450, 0.600, 0.730, 0.667],
        R.drawable.basket_kyra_original_00: [0.421, 0.604, 0.794, 0.604],
        R.drawable.basket_kyra_original_01: [0.431, 0.604, 0.789, 0.609],
        R.drawable.basket_kyra_original_02: [0.450, 0.351, 0.651, 0.351],
        R.drawable.basket_kyra_original_03: [0.373, 0.440, 0.694, 0.591],
        R.drawable.basket_kyra_original_04: [0.268, 0.591, 0.617, 0.591],
        R.drawable.basket_kyra_original_05: [0.215, 0.596, 0.517, 0.609],
        R.drawable.basket_kyra_original_06: [0.431, 0.624, 0.742, 0.599],
        R.drawable.basket_kyra_original_07: [0.500, 0.560, 0.785, 0.589],
        R.drawable.basket_kyra_original_08: [0.500, 0.560, 0.703, 0.554],
        R.drawable.basket_nova_02: [0.350, 0.560, 0.650, 0.560],
        R.drawable.basket_nova_03: [0.022, 0.477, 0.912, 0.573],
        R.drawable.basket_nova_04: [0.077, 0.570, 0.930, 0.470],
        R.drawable.basket_nova_05: [0.060, 0.480, 0.878, 0.580],
        R.drawable.basket_nova_06: [0.040, 0.581, 0.900, 0.598],
        R.drawable.basket_nova_07: [0.337, 0.422, 0.914, 0.350],
        R.drawable.basket_nova_08: [0.407, 0.494, 0.890, 0.353],
        R.drawable.basket_rooza_00: [0.078, 0.689, 0.891, 0.680],
        R.drawable.basket_rooza_01: [0.040, 0.686, 0.927, 0.686],
        R.drawable.basket_rooza_02: [0.450, 0.670, 0.620, 0.650],
        R.drawable.basket_rooza_03: [0.086, 0.602, 0.931, 0.679],
        R.drawable.basket_rooza_04: [0.036, 0.528, 0.918, 0.676],
        R.drawable.basket_rooza_05: [0.047, 0.657, 0.934, 0.653],
        R.drawable.basket_rooza_06: [0.055, 0.689, 0.899, 0.680],
        R.drawable.basket_rooza_07: [0.450, 0.620, 0.891, 0.551],
        R.drawable.basket_rooza_08: [0.450, 0.620, 0.891, 0.530],
        R.drawable.basket_unicorn_32_00: [0.049, 0.679, 0.935, 0.655],
        R.drawable.basket_unicorn_32_01: [0.049, 0.675, 0.940, 0.683],
        R.drawable.basket_unicorn_32_02: [0.450, 0.700, 0.620, 0.660],
        R.drawable.basket_unicorn_32_03: [0.051, 0.655, 0.968, 0.490],
        R.drawable.basket_unicorn_32_04: [0.059, 0.681, 0.917, 0.598],
        R.drawable.basket_unicorn_32_05: [0.055, 0.672, 0.958, 0.504],
        R.drawable.basket_unicorn_32_06: [0.024, 0.481, 0.939, 0.689],
        R.drawable.basket_unicorn_32_07: [0.420, 0.620, 0.905, 0.498],
        R.drawable.basket_unicorn_32_08: [0.420, 0.620, 0.970, 0.485],
        R.drawable.basket_woman_dark_02: [0.300, 0.570, 0.923, 0.568],
        R.drawable.basket_woman_dark_03: [0.060, 0.610, 0.880, 0.602],
        R.drawable.basket_woman_dark_04: [0.049, 0.602, 0.900, 0.560],
        R.drawable.basket_woman_dark_05: [0.039, 0.537, 0.902, 0.604],
        R.drawable.basket_woman_dark_06: [0.038, 0.593, 0.925, 0.609],
        R.drawable.basket_woman_dark_07: [0.420, 0.580, 0.944, 0.452],
        R.drawable.basket_woman_dark_08: [0.420, 0.580, 0.903, 0.453],
        R.drawable.coach_67_back_standing: [0.075, 0.642, 0.917, 0.635],
        R.drawable.coach_67_front_defense: [0.067, 0.585, 0.960, 0.594],
        R.drawable.flare_back_standing: [0.118, 0.622, 0.841, 0.625],
        R.drawable.flare_front_defense: [0.076, 0.601, 0.938, 0.616],
        R.drawable.nova_idle_back: [0.108, 0.586, 0.795, 0.592],
        R.drawable.nova_idle_front: [0.030, 0.547, 0.845, 0.481],
        R.drawable.woman_dark_back_standing: [0.072, 0.560, 0.882, 0.552],
        R.drawable.woman_dark_front_defense: [0.083, 0.584, 0.981, 0.584]
    ]

    /** [image-left x, y, image-right x, y] or null. */
    static func hands(resId: ADrawableRes) -> [Float]? {
        return handTable[resId] ?? BasketballDiagonalArt.hands(resId: resId) ?? BasketballLeftArt.hands(resId: resId)
    }

    /**
     * The screen side (+1 right, -1 left) the reaching hand of a front or back steal picture points to, for the
     * pictures that reach with one arm and may be mirrored (no shirt number or writing). Checked by eye 2026-12-03;
     * the others reach with both arms or carry a number, and are never mirrored (0).
     */
    private static let stealReach: [ADrawableRes: Int] = [
        R.drawable.woman_dark_steal_back: -1,
        R.drawable.woman_dark_steal_front: 1,
        R.drawable.nova_steal_back: 1,
        R.drawable.nova_steal_front: -1
    ]

    static func stealReachSide(resId: ADrawableRes) -> Int {
        return stealReach[resId] ?? 0
    }

    /**
     * Where the ball sits in shot pictures whose table point put it somewhere the hands are not (owner 2026-12-03,
     * bb6.png: "the ball looks like it's on his hand like he doesn't have a palm; part of the palm should be seen"), as
     * fractions of the picture; measured on labelled grids 2026-12-03. Dunkicorn's side gather had the ball on his
     * shoulder (now in front of his open palms), his side set had it over the fingers (now resting on the palm, the
     * palm and wrist seen under it), his back gather had it at the middle of his back (now up between his raised hands).
     */
    private static let shotBallTable: [ADrawableRes: [Float]] = [
        R.drawable.basket_unicorn_32_extra_02: [0.97, 0.35],
        R.drawable.basket_unicorn_32_14: [0.76, -0.02],
        R.drawable.basket_unicorn_32_extra_01: [0.50, 0.24]
    ]

    /** [x, y] fractions of the picture for the ball in a shot picture, or null to keep the picture's own point. */
    static func shotBall(resId: ADrawableRes) -> [Float]? {
        return shotBallTable[resId] ?? BasketballLeftArt.shotBall(resId: resId)
    }

    /**
     * Side pictures drawn facing left, unlike every other side picture (all face right and are mirrored for the left).
     * Checked on a sheet of every character's side pictures, 2026-12-03: Flare's side set and side follow-through
     * (his layups and side shots ended with his body and arm turned away from the basket).
     */
    private static let drawnFacingLeftSet: Set<ADrawableRes> = [R.drawable.basket_flare_14, R.drawable.basket_flare_17]

    static func drawnFacingLeft(resId: ADrawableRes) -> Bool {
        return drawnFacingLeftSet.contains(resId)
    }

    /** [stealReachSide] of [characterId]'s front or back steal picture (0 for the side picture or none). */
    static func stealReachSide(characterId: String?, facing: TripleShotPlayerRenderer.Facing) -> Int {
        guard let steal = TripleShotCharacterVisualCatalog.find(characterId: characterId)?.steal else { return 0 }
        switch facing {
        case .BACK: return stealReachSide(resId: steal.back.resId)
        case .FRONT: return stealReachSide(resId: steal.front.resId)
        case .SIDE: return 0
        }
    }

    /// Kotlin positional call form `TripleShotHandSockets.hands(resId)`.
    static func hands(_ resId: ADrawableRes) -> [Float]? {
        return hands(resId: resId)
    }
    // Kotlin positional call forms of the 6b21d6b functions. `stealReachSide(resId)` and `stealReachSide(characterId,
    // facing)` differ by their number of arguments, as in Kotlin.
    static func stealReachSide(_ resId: ADrawableRes) -> Int { return stealReachSide(resId: resId) }
    static func shotBall(_ resId: ADrawableRes) -> [Float]? { return shotBall(resId: resId) }
    static func drawnFacingLeft(_ resId: ADrawableRes) -> Bool { return drawnFacingLeft(resId: resId) }
    static func stealReachSide(_ characterId: String?, _ facing: TripleShotPlayerRenderer.Facing) -> Int {
        return stealReachSide(characterId: characterId, facing: facing)
    }
}
