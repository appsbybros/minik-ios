import Foundation

// Port of game/BlockFacing.kt (Android 35474fa; new in 521cb6c), statement by statement.
// Kotlin `object BlockFacing` -> an enum with static members; its nested `class Lock` is a final class (a reference, as
// the Kotlin class each team actor keeps). kotlin.math hypot on Float is `khypot`; `Long.MIN_VALUE` is `Int64.min`;
// `view?.takeIf { ... }` is an optional checked in place. Lock's private `view` is `lockedView` here (its methods are
// named `view`). Every function has the labelled form (the Kotlin parameter names) and the positional form.

/**
 * Which way a blocker's picture faces (lead 2026-12-05, after the block pictures with one hand higher: "A blocker faces the
 * shooter. In side views, during a block, the picture faces the shooter, not the last direction of movement, so the raised
 * hand reaches toward the ball (like StealReach does for steals). The facing is chosen when the block jump starts and kept
 * until the blocker lands: no switching front/back/side mid-jump. In front and back views, leave the raised hand where it
 * is.").
 *
 * Before, a 2x2/3x3 blocker showed the side picture whenever the shooter was more to the side than in depth on the court
 * picture, but mirrored it the way he last stepped, so the raised hand often reached away from the ball; and other moves
 * (guarding, stepping) turned the picture while he was in the air. Now the view is the nearest of the four to the shooter
 * as the camera sees him (the side picture faces right, mirrored for the left), chosen at take-off and kept to the landing.
 * The front and back pictures are never mirrored, so their raised hand stays where it is drawn.
 *
 * Presentation only: whether a block succeeds is decided as before. Directions are floor offsets as the camera sees them:
 * (to the screen's right, toward the camera), any unit.
 */
enum BlockFacing {
    /** The view toward a shooter [rightM] / [towardM] metres away; [current] when he is right on top of the blocker. */
    static func view(rightM: Float, towardM: Float, current: SpriteFacing.View) -> SpriteFacing.View {
        if khypot(rightM, towardM) < DefenderFacing.MIN_DISTANCE_M { return current }
        return SpriteFacing.nearest(angleDeg: SpriteFacing.angleDeg(right: rightM, toward: towardM))
    }

    /** The view a blocker took off with, kept until he lands. Times are the game clock's (ms). */
    final class Lock {
        private var lockedView: SpriteFacing.View? = nil
        private var jumpStarted: Int64 = Int64.min
        private var landsAt: Int64 = Int64.min

        init() {}

        /** The jump that started at [jumpStartedMs] and lands at [landsAtMs] faces [view]. */
        func start(view: SpriteFacing.View, jumpStartedMs: Int64, landsAtMs: Int64) {
            lockedView = view; jumpStarted = jumpStartedMs; landsAt = landsAtMs
        }

        /** The view to show at [nowMs] during the jump that started at [jumpStartedMs], or null (another jump, or landed). */
        func view(nowMs: Int64, jumpStartedMs: Int64) -> SpriteFacing.View? {
            guard let shown = lockedView, jumpStartedMs == jumpStarted && nowMs < landsAt else { return nil }
            return shown
        }

        // Kotlin positional call forms.
        func start(_ view: SpriteFacing.View, _ jumpStartedMs: Int64, _ landsAtMs: Int64) {
            start(view: view, jumpStartedMs: jumpStartedMs, landsAtMs: landsAtMs)
        }
        func view(_ nowMs: Int64, _ jumpStartedMs: Int64) -> SpriteFacing.View? {
            return view(nowMs: nowMs, jumpStartedMs: jumpStartedMs)
        }
    }

    // Kotlin positional call form.
    static func view(_ rightM: Float, _ towardM: Float, _ current: SpriteFacing.View) -> SpriteFacing.View {
        return view(rightM: rightM, towardM: towardM, current: current)
    }
}
