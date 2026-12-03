import Foundation

// Port of game/SpriteFacing.kt (Android fea74ed; new in bad1ea6), statement by statement.
// - Kotlin `object SpriteFacing` -> an enum with static members; its `enum class View` is a KotlinEnum (`ordinal`,
//   `View.values()` = `allCases`). `const val` -> `static let`.
// - `class SpriteFacingTurner` -> a final class; companion `const val`s are `static let` members.
// - Every function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin
//   defaults. Float maths in the Kotlin order: `atan2` on Double and `Math.toDegrees` (`mathToDegrees`), Kotlin Float
//   `%` is the truncating remainder, `Math.round(Float)` is `javaMathRound`, `Math.floorMod(Int, Int)` is `floorMod`.

/**
 * Which drawn view of a player shows, and how a player turns between views (owner 2026-12-02, video bb3: "There are no
 * diagonal pictures, so they turn suddenly left, suddenly right, then straight; it looks rough, not gentle enough. And
 * the throw is sometimes diagonal to the basket but they throw right, left or straight, not at the real angle.").
 *
 * Every character has four views 90 degrees apart as the camera sees them: [View.AWAY] (back to the camera, the BACK
 * pictures), [View.RIGHT] (the SIDE pictures), [View.TOWARD] (the FRONT pictures) and [View.LEFT] (the SIDE pictures
 * mirrored). Directions are angles on the floor as the camera sees it: 0 = away from the camera (up the screen),
 * 90 = to the screen's right, 180 = toward the camera, 270 = to the left.
 */
enum SpriteFacing {
    enum View: String, KotlinEnum { case AWAY, RIGHT, TOWARD, LEFT }

    /** A direction must be this many degrees inside another view's quarter before a moving player turns to it. */
    static let HYSTERESIS_DEG: Float = 14

    /** Angle (0..360) of a floor direction given as (to the screen's right, toward the camera), in any unit. */
    static func angleDeg(right: Float, toward: Float) -> Float {
        let a = mathToDegrees(atan2(Double(right), Double(-toward))).toFloat()
        return a < 0 ? a + 360 : a
    }

    /** Centre angle of a view. */
    static func centreDeg(view: View) -> Float { return Float(view.ordinal) * 90 }

    /** Signed difference a - b folded into -180..180. */
    static func deltaDeg(a: Float, b: Float) -> Float {
        var d = (a - b).truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d < -180 { d += 360 }
        return d
    }

    /** The view closest to the direction: for a shot or a pass, the picture that faces the real target best. */
    static func nearest(angleDeg: Float) -> View {
        let i = floorMod(javaMathRound(angleDeg / 90), 4)
        return Array(View.allCases)[i]
    }

    /** [nearest], but [current] stays until the direction is clearly ([HYSTERESIS_DEG]) inside another quarter. */
    static func nearestWithHysteresis(angleDeg: Float, current: View) -> View {
        if abs(deltaDeg(a: angleDeg, b: centreDeg(view: current))) <= 45 + HYSTERESIS_DEG { return current }
        return nearest(angleDeg: angleDeg)
    }

    /** Quarter turns between two views (0, 1 or 2). */
    static func steps(from: View, to: View) -> Int {
        let d = floorMod(to.ordinal - from.ordinal, 4)
        return d == 3 ? 1 : d
    }

    /**
     * The view a half turn passes through. [lateral] > 0 when the player is moving to the screen's right, [depth] > 0
     * when moving toward the camera; a turn from the back to the front goes through the side it is moving to, a turn
     * from one side to the other through the front when coming toward the camera and the back when going away.
     */
    static func between(from: View, to: View, lateral: Float, depth: Float) -> View {
        let sideways = from == View.RIGHT || from == View.LEFT
        if sideways {
            return depth < 0 ? View.AWAY : View.TOWARD
        } else {
            return lateral < 0 ? View.LEFT : View.RIGHT
        }
    }

    /** The renderer's pictures: BACK, SIDE (mirrored for the left) or FRONT. */
    static func isMirrored(view: View) -> Bool { return view == View.LEFT }

    // Kotlin positional call forms.
    static func angleDeg(_ right: Float, _ toward: Float) -> Float { return angleDeg(right: right, toward: toward) }
    static func centreDeg(_ view: View) -> Float { return centreDeg(view: view) }
    static func deltaDeg(_ a: Float, _ b: Float) -> Float { return deltaDeg(a: a, b: b) }
    static func nearest(_ angleDeg: Float) -> View { return nearest(angleDeg: angleDeg) }
    static func nearestWithHysteresis(_ angleDeg: Float, _ current: View) -> View {
        return nearestWithHysteresis(angleDeg: angleDeg, current: current)
    }
    static func steps(_ from: View, _ to: View) -> Int { return steps(from: from, to: to) }
    static func between(_ from: View, _ to: View, _ lateral: Float, _ depth: Float) -> View {
        return between(from: from, to: to, lateral: lateral, depth: depth)
    }
    static func isMirrored(_ view: View) -> Bool { return isMirrored(view: view) }
}

/**
 * Turns one player's drawn view gently (presentation only). A wanted view must stay wanted for [STABLE_MS] before the
 * turn starts (no flicker from a steering correction), every view shows at least [HOLD_MS], and a half turn shows the
 * view between for [BETWEEN_MS] instead of flipping straight from left to right or from back to front. Committed actions
 * (shots, steals, blocks, dunks) turn at once: their picture must match the action.
 */
final class SpriteFacingTurner {
    private(set) var view: SpriteFacing.View = SpriteFacing.View.AWAY
    private var initialized = false
    private var shownSince: Int64 = 0
    private var wanted = SpriteFacing.View.AWAY
    private var wantedSince: Int64 = 0
    private var target: SpriteFacing.View? = nil

    init() {}

    func update(nowMs: Int64, wantedView: SpriteFacing.View, committed: Bool, lateral: Float = 0, depth: Float = 0) {
        if !initialized || committed {
            initialized = true
            if view != wantedView { shownSince = nowMs }
            view = wantedView; wanted = wantedView; wantedSince = nowMs; target = nil
            return
        }
        if wantedView != wanted { wanted = wantedView; wantedSince = nowMs }
        // A half turn already under way finishes when the view between has been seen long enough.
        let pending = target
        if let pending = pending {
            if wanted != pending && SpriteFacing.steps(from: view, to: wanted) <= 1 { target = nil }
            else if nowMs - shownSince >= SpriteFacingTurner.BETWEEN_MS { show(pending, nowMs); target = nil; return }
            else { return }
        }
        if wanted == view || nowMs - wantedSince < SpriteFacingTurner.STABLE_MS
            || nowMs - shownSince < SpriteFacingTurner.HOLD_MS { return }
        if SpriteFacing.steps(from: view, to: wanted) == 2 {
            target = wanted
            show(SpriteFacing.between(from: view, to: wanted, lateral: lateral, depth: depth), nowMs)
        } else { show(wanted, nowMs) }
    }

    /// Kotlin positional call form `turner.update(now, wanted, committed[, lateral, depth])`.
    func update(_ nowMs: Int64, _ wantedView: SpriteFacing.View, _ committed: Bool, _ lateral: Float = 0, _ depth: Float = 0) {
        update(nowMs: nowMs, wantedView: wantedView, committed: committed, lateral: lateral, depth: depth)
    }

    /** Puts the turner straight on [view] (a player placed somewhere new). */
    func reset(nowMs: Int64, view: SpriteFacing.View) {
        initialized = true; self.view = view; wanted = view; wantedSince = nowMs; shownSince = nowMs; target = nil
    }

    /// Kotlin positional call form `turner.reset(now, view)`.
    func reset(_ nowMs: Int64, _ view: SpriteFacing.View) { reset(nowMs: nowMs, view: view) }

    private func show(_ next: SpriteFacing.View, _ nowMs: Int64) { view = next; shownSince = nowMs }

    static let STABLE_MS: Int64 = 130
    static let HOLD_MS: Int64 = 220
    static let BETWEEN_MS: Int64 = 120
}
