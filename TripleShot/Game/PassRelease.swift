import Foundation

// Port of game/PassRelease.kt (Android 2ba5512, new in feed623), statement by statement.
// Kotlin `object PassRelease` -> an enum with static members. Every function has the labelled form (the Kotlin
// parameter names) and the positional form.

/**
 * How a pass leaves the passer (owner 2026-12-02: "she faces right and passes very strangely", video 6.0-6.5 s).
 *
 * A pass that goes where the picture faces uses the passing picture (ball up in both hands) and leaves from it.
 * A no-look pass (PassLookRules keeps the picture facing the run while the ball goes the other way) used the same
 * picture: the ball rose to the raised hands on the far side and flew back over the passer's head. Now the passer
 * keeps running (the run / standing picture facing the run) and the ball leaves from the hand on the receiver's
 * side, toward the receiver, like a flip pass thrown back while running.
 */
enum PassRelease {
    /** The picture faces away from the pass (the no-look fake). [passDx]/[passDy]: camera right / toward the camera. */
    static func isNoLook(look: PassLookRules.Look, passDx: Float, passDy: Float) -> Bool {
        return look != PassLookRules.toward(passDx: passDx, passDy: passDy)
    }

    /** The hand that throws a no-look pass: the one on the receiver's side (+1 camera right, -1 camera left). */
    static func throwingHandSign(passDx: Float) -> Float {
        return passDx < 0 ? -1 : 1
    }

    /// Kotlin positional call forms.
    static func isNoLook(_ look: PassLookRules.Look, _ passDx: Float, _ passDy: Float) -> Bool {
        return isNoLook(look: look, passDx: passDx, passDy: passDy)
    }
    static func throwingHandSign(_ passDx: Float) -> Float { return throwingHandSign(passDx: passDx) }
}
