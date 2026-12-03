import Foundation

// Port of game/SpriteFacing.kt (Android 6b21d6b; new in bad1ea6, eight views and SpriteFacingTurner8 in 7a66b3d /
// 527f7de), statement by statement.
// - Kotlin `object SpriteFacing` -> an enum with static members; its `enum class View` and `enum class View8` are
//   KotlinEnums (`ordinal`, `View.values()` = `allCases`). `const val` -> `static let`.
// - `class SpriteFacingTurner` and `class SpriteFacingTurner8` -> final classes; companion `const val`s are
//   `static let` members.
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

    /*
     * Eight views (owner 2026-12-03: "let's try with the diagonal pictures"): the four above plus the three-quarter views
     * between them, 45 degrees apart, in the same angle convention (0 = away from the camera, 90 = to the screen's right).
     * Used only for characters that have three-quarter pictures, and only while [SpriteSet.DIAGONAL_VIEWS] is on.
     */
    enum View8: String, KotlinEnum { case AWAY, AWAY_RIGHT, RIGHT, TOWARD_RIGHT, TOWARD, TOWARD_LEFT, LEFT, AWAY_LEFT }

    /** A direction must be this many degrees inside another eighth before the view changes to it. */
    static let HYSTERESIS8_DEG: Float = 10

    static func centreDeg(view: View8) -> Float { return Float(view.ordinal) * 45 }

    /** The eighth closest to the direction: for a shot, the picture that faces the basket best. */
    static func nearest8(angleDeg: Float) -> View8 {
        return Array(View8.allCases)[floorMod(javaMathRound(angleDeg / 45), 8)]
    }

    /** [nearest8], but [current] stays until the direction is clearly ([HYSTERESIS8_DEG]) inside another eighth. */
    static func nearest8WithHysteresis(angleDeg: Float, current: View8) -> View8 {
        if abs(deltaDeg(a: angleDeg, b: centreDeg(view: current))) <= 22.5 + HYSTERESIS8_DEG { return current }
        return nearest8(angleDeg: angleDeg)
    }

    static func of(view: View) -> View8 { return Array(View8.allCases)[view.ordinal * 2] }

    /** The four-view picture of an eighth, or null for a three-quarter view. */
    static func cardinalOf(view: View8) -> View? {
        return view.ordinal % 2 == 0 ? Array(View.allCases)[view.ordinal / 2] : nil
    }

    static func isDiagonal(view: View8) -> Bool { return view.ordinal % 2 == 1 }

    /** A three-quarter view that shows the front (toward the camera), as opposed to the back. */
    static func isFrontDiagonal(view: View8) -> Bool { return view == View8.TOWARD_RIGHT || view == View8.TOWARD_LEFT }

    /** The three-quarter pictures face right; the left ones are the same pictures mirrored (or drawn for the left). */
    static func isLeft(view: View8) -> Bool {
        return view == View8.TOWARD_LEFT || view == View8.LEFT || view == View8.AWAY_LEFT
    }

    /** Eighth turns between two views (0..4). */
    static func steps(from: View8, to: View8) -> Int {
        let d = floorMod(to.ordinal - from.ordinal, 8)
        return d > 4 ? 8 - d : d
    }

    /**
     * The next view, one eighth from [from], on the way to [to]: the short way round. A half turn goes through the
     * views nearer the way the player is moving ([moveAngleDeg], when known); when both ways are as near, through the
     * front (the face toward the camera), as the four-view turn did.
     */
    static func stepToward(from: View8, to: View8, moveAngleDeg: Float = Float.nan) -> View8 {
        let d = floorMod(to.ordinal - from.ordinal, 8)
        if d == 0 { return from }
        let sign: Int
        if d < 4 {
            sign = 1
        } else if d > 4 {
            sign = -1
        } else {
            let all = Array(View8.allCases)
            let viaPlus = centreDeg(view: all[floorMod(from.ordinal + 2, 8)])
            let viaMinus = centreDeg(view: all[floorMod(from.ordinal - 2, 8)])
            let towardPlus: Float = moveAngleDeg.isNaN ? 0 : abs(deltaDeg(a: moveAngleDeg, b: viaPlus))
            let towardMinus: Float = moveAngleDeg.isNaN ? 0 : abs(deltaDeg(a: moveAngleDeg, b: viaMinus))
            if towardMinus < towardPlus - 1 {
                sign = -1
            } else if towardPlus < towardMinus - 1 {
                sign = 1
            } else if abs(deltaDeg(a: viaMinus, b: 180)) < abs(deltaDeg(a: viaPlus, b: 180)) {
                sign = -1
            } else {
                sign = 1
            }
        }
        return Array(View8.allCases)[floorMod(from.ordinal + sign, 8)]
    }

    /**
     * The eighth a player shows: the four-view [cardinal] the game chose (running, facing the ball, facing the basket),
     * refined to the three-quarter view next to it when the real direction ([angleDeg], NaN when unknown) is nearer
     * that diagonal. A direction more than 45 degrees from the chosen view is ignored (the game turned the player on
     * purpose, e.g. a defender running backwards while facing the ball).
     */
    static func refine(cardinal: View, angleDeg: Float, current: View8) -> View8 {
        let base = of(view: cardinal)
        if angleDeg.isNaN { return base }
        let candidate = nearest8WithHysteresis(angleDeg: angleDeg, current: current)
        return abs(deltaDeg(a: centreDeg(view: candidate), b: centreDeg(view: base))) <= 45 ? candidate : base
    }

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
    static func centreDeg(_ view: View8) -> Float { return centreDeg(view: view) }
    static func nearest8(_ angleDeg: Float) -> View8 { return nearest8(angleDeg: angleDeg) }
    static func nearest8WithHysteresis(_ angleDeg: Float, _ current: View8) -> View8 {
        return nearest8WithHysteresis(angleDeg: angleDeg, current: current)
    }
    static func of(_ view: View) -> View8 { return of(view: view) }
    static func cardinalOf(_ view: View8) -> View? { return cardinalOf(view: view) }
    static func isDiagonal(_ view: View8) -> Bool { return isDiagonal(view: view) }
    static func isFrontDiagonal(_ view: View8) -> Bool { return isFrontDiagonal(view: view) }
    static func isLeft(_ view: View8) -> Bool { return isLeft(view: view) }
    static func steps(_ from: View8, _ to: View8) -> Int { return steps(from: from, to: to) }
    static func stepToward(_ from: View8, _ to: View8, _ moveAngleDeg: Float = Float.nan) -> View8 {
        return stepToward(from: from, to: to, moveAngleDeg: moveAngleDeg)
    }
    static func refine(_ cardinal: View, _ angleDeg: Float, _ current: View8) -> View8 {
        return refine(cardinal: cardinal, angleDeg: angleDeg, current: current)
    }
}

/**
 * [SpriteFacingTurner] for eight views. A wanted view must stay wanted for [STABLE_MS] and the shown view must have been
 * seen for [HOLD_MS] before a turn starts; then the body turns one eighth every [STEP_MS], so a quarter turn passes
 * through the three-quarter view and a half turn through three views. Committed actions turn at once.
 */
final class SpriteFacingTurner8 {
    private(set) var view: SpriteFacing.View8 = SpriteFacing.View8.AWAY
    private var initialized = false
    private var shownSince: Int64 = 0
    private var wanted = SpriteFacing.View8.AWAY
    private var wantedSince: Int64 = 0
    private var turning = false

    init() {}

    func update(nowMs: Int64, wantedView: SpriteFacing.View8, committed: Bool, moveAngleDeg: Float = Float.nan) {
        if !initialized || committed {
            initialized = true
            if view != wantedView { shownSince = nowMs }
            view = wantedView; wanted = wantedView; wantedSince = nowMs; turning = false
            return
        }
        if wantedView != wanted { wanted = wantedView; wantedSince = nowMs }
        if wanted == view { turning = false; return }
        if turning {
            if nowMs - shownSince >= SpriteFacingTurner8.STEP_MS {
                show(SpriteFacing.stepToward(from: view, to: wanted, moveAngleDeg: moveAngleDeg), nowMs)
            }
            return
        }
        if nowMs - wantedSince < SpriteFacingTurner8.STABLE_MS || nowMs - shownSince < SpriteFacingTurner8.HOLD_MS {
            return
        }
        turning = true
        show(SpriteFacing.stepToward(from: view, to: wanted, moveAngleDeg: moveAngleDeg), nowMs)
    }

    /// Kotlin positional call form `turner.update(now, wanted, committed[, moveAngleDeg])`.
    func update(_ nowMs: Int64, _ wantedView: SpriteFacing.View8, _ committed: Bool, _ moveAngleDeg: Float = Float.nan) {
        update(nowMs: nowMs, wantedView: wantedView, committed: committed, moveAngleDeg: moveAngleDeg)
    }

    /** Puts the turner straight on [view] (a player placed somewhere new). */
    func reset(nowMs: Int64, view: SpriteFacing.View8) {
        initialized = true; self.view = view; wanted = view; wantedSince = nowMs; shownSince = nowMs; turning = false
    }

    /// Kotlin positional call form `turner.reset(now, view)`.
    func reset(_ nowMs: Int64, _ view: SpriteFacing.View8) { reset(nowMs: nowMs, view: view) }

    private func show(_ next: SpriteFacing.View8, _ nowMs: Int64) {
        view = next; shownSince = nowMs
        if next == wanted { turning = false }
    }

    static let STABLE_MS: Int64 = 130
    static let HOLD_MS: Int64 = 260
    static let STEP_MS: Int64 = 85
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
