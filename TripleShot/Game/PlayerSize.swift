import Foundation

// Port of game/PlayerSize.kt (Android fea74ed; new in 58296b9), statement by statement. Kotlin `object PlayerSize`
// -> an enum with static members (`const val` -> `static let`). Every function has the labelled form (the Kotlin
// parameter names) and the positional form. Float maths in the Kotlin operation order.

/**
 * How big the players are drawn in the 3D court (1-on-1, 2×2, 3×3, HORSE and the shooting challenge all use it).
 *
 * Owner (2026-12-02, video bb3): "The players are a bit, a bit too small. The ball is the right size, so adjust them to
 * the ball." Each picture's authored height (targetHeightDp, 0.012 m per dp) is multiplied by [WORLD_SCALE]; the ball
 * (0.26 m radius), the basket and the court keep their size. Ball sockets, hand sockets, dunk reach, the arrow over the
 * controlled player and the touch areas are all measured on the drawn picture, so they follow it.
 */
enum PlayerSize {
    /** Metres per authored dp of a player picture (the old 2D renderer's dp). */
    static let METRES_PER_DP: Float = 0.012

    /** Players are drawn 10% bigger than their authored heights (the owner asked for a small step, 8-12%). */
    static let WORLD_SCALE: Float = 1.10

    /** Height in metres of a picture authored [heightDp] tall. */
    static func pictureHeightM(heightDp: Float) -> Float { return heightDp * METRES_PER_DP * WORLD_SCALE }

    /** A length measured on an authored (unscaled) player, e.g. a fixed label height above the feet, as drawn now. */
    static func scaledM(authoredM: Float) -> Float { return authoredM * WORLD_SCALE }

    // Kotlin positional call forms.
    static func pictureHeightM(_ heightDp: Float) -> Float { return pictureHeightM(heightDp: heightDp) }
    static func scaledM(_ authoredM: Float) -> Float { return scaledM(authoredM: authoredM) }
}
