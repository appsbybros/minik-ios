import Foundation

// Port of game/HorseShotChoice.kt (Android b0a04a9; 6aeefb4: comment only), statement by statement.
// Kotlin `object HorseShotChoice` -> an enum with static members (`const val` -> `static let`). `askAtStart` has the
// labelled form (the Kotlin parameter names) and the positional form the game fragment calls.

/**
 * The HORSE shot style (aiming arc, or a jump shot with no arc; owner's feedback item 26, October 2026). The choice
 * is remembered, so the window opens by itself only at the first HORSE game, until the player has picked a style
 * or seen the window once. Afterwards the "?" button in the game opens it. Before 2026-12-02 it opened at the start
 * of every HORSE game. Since 2026-12-04 the style is chosen in the "How to shoot" window (ui/ShootingControlsWindow),
 * which opens by itself at the first HORSE game (game/ShootingControls) and from the game's "How to shoot" button.
 */
enum HorseShotChoice {
    /** Saved after any pick: "horseJump" in the "basketball_controls" preferences. */
    static let PREF_JUMP = "horseJump"

    /** Saved once the window has opened by itself. */
    static let PREF_ASKED = "horseShotChoiceAsked"

    static func askAtStart(pickedBefore: Bool, askedBefore: Bool) -> Bool {
        return !pickedBefore && !askedBefore
    }

    static func askAtStart(_ pickedBefore: Bool, _ askedBefore: Bool) -> Bool {
        return askAtStart(pickedBefore: pickedBefore, askedBefore: askedBefore)
    }
}
