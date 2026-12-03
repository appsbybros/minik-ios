import Foundation

// Port of game/BasketballVisualMotion.kt (Android fea74ed; bad1ea6: turning goes through SpriteFacingTurner),
// statement by statement.
// Kotlin Long arithmetic never traps, so the time differences use wrapping `&-`
// (`now - Long.MIN_VALUE/2` stays in range for real clock values, as on Android).

/**
 * Presentation only: never changes the actor's position, speed, collision or basketball rules.
 *
 * Facing ints are the renderer's Facing ordinals ([backFacing], [sideFacing], [frontFacing]); [mirror] means the side
 * picture faces left. Turning goes through [SpriteFacingTurner] (owner 2026-12-02: no sudden left-right-straight flips;
 * a half turn shows the view between).
 */
final class BasketballVisualMotion {
    private let depthScale: Float
    private let backFacing: Int
    private let frontFacing: Int
    private(set) var facing = 0
    private(set) var mirror = false
    private(set) var moving = false
    private(set) var frameIndex = 0
    private var initialized = false
    private var x: Float = 0
    private var y: Float = 0
    private let turner = SpriteFacingTurner()
    /** Recent motion in metres: to the right (source x) and toward the camera (source y). */
    private var lateral: Float = 0
    private var depth: Float = 0
    private var lastTravel: Int64 = Int64.min / 2
    private var frameAt: Int64 = 0
    private var stride: Float = 0

    init(depthScale: Float = Float(0.034), backFacing: Int = 0, frontFacing: Int = 2) {
        self.depthScale = depthScale
        self.backFacing = backFacing
        self.frontFacing = frontFacing
    }

    /// Kotlin positional constructor form `BasketballVisualMotion(.017f)`.
    convenience init(_ depthScale: Float, _ backFacing: Int = 0, _ frontFacing: Int = 2) {
        self.init(depthScale: depthScale, backFacing: backFacing, frontFacing: frontFacing)
    }

    func update(now: Int64, nextX: Float, nextY: Float, wantedFacing: Int, sideFacing: Int,
                wantedMirror: Bool, committedAction: Bool) {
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
            initialized = true; turner.reset(nowMs: now, view: wanted); lateral = 0; depth = 0
            frameAt = now; stride = 0; moving = false; lastTravel = Int64.min / 2
        }
        turner.update(nowMs: now, wantedView: wanted, committed: committedAction, lateral: lateral, depth: depth)
        switch turner.view {
        case SpriteFacing.View.AWAY: facing = backFacing
        case SpriteFacing.View.TOWARD: facing = frontFacing
        default: facing = sideFacing
        }
        // Mirroring a FRONT/BACK image reverses the shirt and changes its whole silhouette.
        // Only a genuine side-facing pose uses left/right mirroring.
        mirror = SpriteFacing.isMirrored(view: turner.view)
        // Kotlin `distance in .016f..2f`.
        if distance >= 0.016 && distance <= 2 {
            lastTravel = now; stride += distance
        }
        moving = !committedAction && now &- lastTravel < 180
        if moving && stride >= 0.36 && now &- frameAt >= 180 {
            // Kotlin Float `%=` is the truncating (fmod) remainder.
            frameIndex = 1 - frameIndex; stride = stride.truncatingRemainder(dividingBy: 0.36); frameAt = now
        }
        if !moving { stride = 0 }
    }

    /// Kotlin positional call form `visual.update(now, x, y, facing, sideFacing, mirror, committed)`.
    func update(_ now: Int64, _ nextX: Float, _ nextY: Float, _ wantedFacing: Int, _ sideFacing: Int,
                _ wantedMirror: Bool, _ committedAction: Bool) {
        update(now: now, nextX: nextX, nextY: nextY, wantedFacing: wantedFacing, sideFacing: sideFacing,
               wantedMirror: wantedMirror, committedAction: committedAction)
    }
}
