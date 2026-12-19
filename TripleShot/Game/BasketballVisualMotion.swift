import Foundation

// Port of game/BasketballVisualMotion.kt (Android 6b21d6b; bad1ea6: turning goes through SpriteFacingTurner; 7a66b3d /
// 527f7de: eight views through SpriteFacingTurner8 for characters with three-quarter pictures), statement by
// statement. The companion's `const val`s are `static let` members; the Kotlin-private `setFacing` and
// `cameraAngleDeg` are internal.
// Kotlin Long arithmetic never traps, so the time differences use wrapping `&-`
// (`now - Long.MIN_VALUE/2` stays in range for real clock values, as on Android).

/**
 * Presentation only: never changes the actor's position, speed, collision or basketball rules.
 *
 * Facing ints are the renderer's Facing ordinals ([backFacing], [sideFacing], [frontFacing]); [mirror] means the side
 * picture faces left. Turning goes through [SpriteFacingTurner] (owner 2026-12-02: no sudden left-right-straight flips;
 * a half turn shows the view between).
 *
 * Characters with three-quarter pictures (update with diagonals = true, owner 2026-12-03) turn through eight views
 * ([SpriteFacingTurner8], [view8]): the view the game chose is refined to the diagonal next to it when the real direction
 * (the aim given by the caller, e.g. the basket for a shot, or else the run) is nearer the diagonal. [facing] and
 * [mirror] then stay the four-view picture, for actions that have no three-quarter picture. [cameraRightX] and
 * [cameraRightZ] turn the floor (source x, source y) into the camera's right and toward-the-camera directions.
 */
final class BasketballVisualMotion {
    private let depthScale: Float
    private let backFacing: Int
    private let frontFacing: Int
    private let cameraRightX: Float
    private let cameraRightZ: Float
    private(set) var facing = 0
    private(set) var mirror = false
    private(set) var moving = false
    private(set) var frameIndex = 0
    /** The eight-view direction shown (the four views only, unless updated with diagonals = true). */
    private(set) var view8 = SpriteFacing.View8.AWAY
    private var initialized = false
    private var x: Float = 0
    private var y: Float = 0
    private let turner = SpriteFacingTurner()
    private let turner8 = SpriteFacingTurner8()
    /** Recent motion in metres: to the right (source x) and toward the camera (source y). */
    private var lateral: Float = 0
    private var depth: Float = 0
    private var lastTravel: Int64 = Int64.min / 2
    private var frameAt: Int64 = 0
    private var stride: Float = 0
    private var runAngle: Float = Float.nan
    private var runAngleAt: Int64 = Int64.min / 2

    init(depthScale: Float = Float(0.034), backFacing: Int = 0, frontFacing: Int = 2,
         cameraRightX: Float = 1, cameraRightZ: Float = 0) {
        self.depthScale = depthScale
        self.backFacing = backFacing
        self.frontFacing = frontFacing
        self.cameraRightX = cameraRightX
        self.cameraRightZ = cameraRightZ
    }

    /// Kotlin positional constructor form `BasketballVisualMotion(.017f, cameraRightX = ..., cameraRightZ = ...)`.
    convenience init(_ depthScale: Float, _ backFacing: Int = 0, _ frontFacing: Int = 2,
                     cameraRightX: Float = 1, cameraRightZ: Float = 0) {
        self.init(depthScale: depthScale, backFacing: backFacing, frontFacing: frontFacing,
                  cameraRightX: cameraRightX, cameraRightZ: cameraRightZ)
    }

    func update(now: Int64, nextX: Float, nextY: Float, wantedFacing: Int, sideFacing: Int,
                wantedMirror: Bool, committedAction: Bool, aimAngleDeg: Float = Float.nan, diagonals: Bool = false) {
        let distance: Float = initialized ? khypot((nextX - x) * 0.014, (nextY - y) * depthScale) : 0
        if initialized && distance <= 2 {
            lateral = lateral * 0.8 + (nextX - x) * 0.014 * 0.2
            depth = depth * 0.8 + (nextY - y) * depthScale * 0.2
        }
        x = nextX; y = nextY
        let wanted: SpriteFacing.View
        switch wantedFacing {
        case sideFacing: wanted = wantedMirror ? SpriteFacing.View.LEFT : SpriteFacing.View.RIGHT
        case backFacing: wanted = SpriteFacing.View.AWAY
        default: wanted = SpriteFacing.View.TOWARD
        }
        if !initialized || distance > 2 {
            initialized = true; turner.reset(nowMs: now, view: wanted)
            turner8.reset(nowMs: now, view: SpriteFacing.of(view: wanted)); lateral = 0; depth = 0
            frameAt = now; stride = 0; moving = false; lastTravel = Int64.min / 2
        }
        // Kotlin `distance in .016f..2f`.
        if distance >= 0.016 && distance <= 2 {
            lastTravel = now; stride += distance
        }
        if diagonals {
            if now &- lastTravel < 180 && khypot(lateral, depth) > 0.0005 {
                runAngle = cameraAngleDeg(lateral, depth); runAngleAt = now
            }
            // A short stop keeps the run's direction (no flicker between the diagonal and the straight view).
            let run: Float = now &- runAngleAt < BasketballVisualMotion.RUN_MEMORY_MS ? runAngle : Float.nan
            // The run turns the body only when it goes the way the game faces the player: a defender sliding sideways
            // while facing the ball keeps facing the ball.
            var agreeing: Float = Float.nan
            if !run.isNaN
                && abs(SpriteFacing.deltaDeg(a: run, b: SpriteFacing.centreDeg(view: wanted)))
                    <= BasketballVisualMotion.RUN_AGREE_DEG {
                agreeing = run
            }
            let angle: Float = aimAngleDeg.isNaN ? agreeing : aimAngleDeg
            turner8.update(nowMs: now, wantedView: SpriteFacing.refine(cardinal: wanted, angleDeg: angle, current: turner8.view),
                           committed: committedAction, moveAngleDeg: run)
            view8 = turner8.view
            // A three-quarter view keeps the four-view picture the game chose, for actions without a diagonal picture.
            let shown = SpriteFacing.cardinalOf(view: view8) ?? wanted
            turner.reset(nowMs: now, view: shown)
            setFacing(shown, sideFacing)
        } else {
            turner.update(nowMs: now, wantedView: wanted, committed: committedAction, lateral: lateral, depth: depth)
            view8 = SpriteFacing.of(view: turner.view)
            turner8.reset(nowMs: now, view: view8)
            setFacing(turner.view, sideFacing)
        }
        moving = !committedAction && now &- lastTravel < 180
        if moving && stride >= 0.36 && now &- frameAt >= 180 {
            // Kotlin Float `%=` is the truncating (fmod) remainder.
            frameIndex = 1 - frameIndex; stride = stride.truncatingRemainder(dividingBy: 0.36); frameAt = now
        }
        if !moving { stride = 0 }
    }

    /// Kotlin positional call form `visual.update(now, x, y, facing, sideFacing, mirror, committed[, aim, diagonals])`.
    func update(_ now: Int64, _ nextX: Float, _ nextY: Float, _ wantedFacing: Int, _ sideFacing: Int,
                _ wantedMirror: Bool, _ committedAction: Bool, _ aimAngleDeg: Float = Float.nan, _ diagonals: Bool = false) {
        update(now: now, nextX: nextX, nextY: nextY, wantedFacing: wantedFacing, sideFacing: sideFacing,
               wantedMirror: wantedMirror, committedAction: committedAction, aimAngleDeg: aimAngleDeg,
               diagonals: diagonals)
    }

    func setFacing(_ view: SpriteFacing.View, _ sideFacing: Int) {
        switch view {
        case SpriteFacing.View.AWAY: facing = backFacing
        case SpriteFacing.View.TOWARD: facing = frontFacing
        default: facing = sideFacing
        }
        // Mirroring a FRONT/BACK image reverses the shirt and changes its whole silhouette.
        // Only a genuine side-facing pose uses left/right mirroring.
        mirror = SpriteFacing.isMirrored(view: view)
    }

    /** How long after the last step the run's direction still counts (a short stop is not a turn). */
    static let RUN_MEMORY_MS: Int64 = 500
    /** The run may turn the body to a diagonal only when it is this close to the way the game faces the player. */
    static let RUN_AGREE_DEG: Float = 50

    /** Camera angle (SpriteFacing convention) of a floor movement given in metres along source x and source y. */
    func cameraAngleDeg(_ dx: Float, _ dz: Float) -> Float {
        return SpriteFacing.angleDeg(right: dx * cameraRightX + dz * cameraRightZ, toward: -dx * cameraRightZ + dz * cameraRightX)
    }
}
