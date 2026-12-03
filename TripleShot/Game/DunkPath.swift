import Foundation

// Port of game/DunkPath.kt (Android fea74ed; new in 6a25958, changed by c46650b), statement by statement.
// - Kotlin `object DunkPath` -> an enum with static members (`const val` -> `static let`, `private fun` -> private
//   static). `data class Glide` is a Hashable struct with the Kotlin positional initialiser too. A Kotlin
//   `Pair<Float, Float>` result is a `(first: Float, second: Float)` tuple.
// - Every function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin
//   defaults. Float maths in the Kotlin operation order; kotlin.math sqrt on Float is `ksqrt` (computed in Double like
//   the JVM), min/max on Float are `kmin`/`kmax` (java.lang.Math), `t in 0f..1f` is `t >= 0 && t <= 1`.

/**
 * The way up of a dunk (owner 2026-12-02, video bb3 at 1:05: "when she dunks it sometimes takes the hands up through
 * the basket ring, not 100% natural (though close)").
 *
 * Before: the hand with the ball reached the ring only 5 cm above the rim (the ball is 26 cm in radius, so most of it
 * was below the rim) and the body glided to the rim in a straight line during the whole rise, so the ball and the
 * hands came up into the ring from below. Now the ball rises in front of the rim, is above the rim's height before it
 * is over the ring, reaches over it at the top and is then pushed down through it.
 *
 * Lengths are metres on the 3D court; the ball is the drawn game ball, the ring the drawn rim.
 */
enum DunkPath {
    /** Radius of the drawn game ball. */
    static let BALL_RADIUS_M: Float = 0.26
    /** Radius of the drawn rim (ReboundPhysics.RIM_RADIUS). */
    static let RIM_RADIUS_M: Float = 0.55
    /** At the top of the jump the bottom of the ball is this far above the rim. */
    static let CLEARANCE_M: Float = 0.08
    /** The ball (the dunking hand's socket) at the top: this far above the rim... */
    static let HAND_ABOVE_RIM_M: Float = BALL_RADIUS_M + CLEARANCE_M
    /**
     * ...and this far in front of the rim's middle: over the front half of the ring, so the hands reach over the front
     * rim and push the ball down into it.
     */
    static let HAND_IN_FRONT_M: Float = 0.42
    /**
     * The dunker's feet (the flat picture stands on them) stay at least this far from the rim's middle: the body is in
     * front of the ring, never under it with the arms coming up through it (video bb3, 2026-12-02, Gaya at 0:27 in the
     * first check: the head inside the net).
     */
    static let BODY_FROM_RIM_M: Float = 0.66
    /** The ball stays this much further out than touching the ring while it is still below the rim. */
    static let MARGIN_M: Float = 0.05

    /**
     * How a dunk's take-off spot reaches the contact spot during the rise. [clearRise01] is the share of the rise
     * (0 = take-off, 1 = top) by which the ball is above the rim; until then the body has covered at most
     * [glideBeforeClear01] of the way, so the ball stays out in front of the ring.
     */
    struct Glide: Hashable {
        var clearRise01: Float
        var glideBeforeClear01: Float

        init(clearRise01: Float, glideBeforeClear01: Float) {
            self.clearRise01 = clearRise01
            self.glideBeforeClear01 = glideBeforeClear01
        }

        /// Kotlin positional constructor `Glide(clearRise01, glideBeforeClear01)`.
        init(_ clearRise01: Float, _ glideBeforeClear01: Float) {
            self.init(clearRise01: clearRise01, glideBeforeClear01: glideBeforeClear01)
        }
    }

    /** Height share of the jump's top reached at [rise01] of the way up (a gravity parabola). */
    static func height01(rise01: Float) -> Float {
        let s = rise01.coerceIn(0, 1)
        return 1 - (1 - s) * (1 - s)
    }

    /**
     * Plans the glide. [handX]/[handZ]: the ball in the hand above the take-off spot; [contactX]/[contactZ]: the ball at
     * the top; [rimX]/[rimZ]: the middle of the ring; [liftM]: how high the feet rise; [apexAboveRimM]: the ball's
     * centre above the rim at the top (normally [HAND_ABOVE_RIM_M], less when the jump is capped).
     */
    static func plan(handX: Float, handZ: Float, contactX: Float, contactZ: Float, rimX: Float, rimZ: Float,
                     liftM: Float, apexAboveRimM: Float = DunkPath.HAND_ABOVE_RIM_M) -> Glide {
        // The ball's centre is a ball radius above the rim (its bottom at the rim) once the drop from the top left is
        // no more than apexAboveRim - ballRadius: (1 - s)^2 * lift <= apexAboveRim - ballRadius.
        let spare = apexAboveRimM - BALL_RADIUS_M
        let clear: Float = liftM <= 0.001 ? 0
            : (spare <= 0 ? 1
            : (1 - ksqrt(kmin(1, spare / liftM))).coerceIn(0, 1))
        // How far along the straight take-off -> contact line the ball can go and still be clear of the ring:
        // the first point of that line within (ring + ball + margin) of the ring's middle.
        let keepOut = RIM_RADIUS_M + BALL_RADIUS_M + MARGIN_M
        let glide = firstInside(handX, handZ, contactX, contactZ, rimX, rimZ, keepOut)
        return Glide(clear, glide)
    }

    /**
     * Share (0..1) of the take-off -> contact way covered at [rise01] of the rise. Up to the moment the ball clears
     * the rim the body moves smoothly to [Glide.glideBeforeClear01]; after it, it reaches over to the contact spot.
     */
    static func glide01(rise01: Float, glide: Glide) -> Float {
        let s = rise01.coerceIn(0, 1)
        let clear = glide.clearRise01
        let before = glide.glideBeforeClear01.coerceIn(0, 1)
        if clear >= 1 { return s >= 1 ? 1 : before * smooth(s) }
        if s <= clear { return clear <= 0 ? before : before * smooth(s / clear) }
        return before + (1 - before) * smooth((s - clear) / (1 - clear))
    }

    /**
     * True when the ball on its way up is over the ring (or touching its edge from below) while not yet above the rim:
     * the "hands up through the ring" the owner saw. [ballAboveRimM] is the ball's centre above the rim.
     */
    static func ballUnderRingEdge(ballX: Float, ballZ: Float, ballAboveRimM: Float, rimX: Float, rimZ: Float) -> Bool {
        let dx = ballX - rimX
        let dz = ballZ - rimZ
        let d = ksqrt(dx * dx + dz * dz)
        return d < RIM_RADIUS_M + BALL_RADIUS_M - 0.01 && ballAboveRimM < BALL_RADIUS_M - 0.01
    }

    /**
     * A take-off so close that the ball would already be over the ring is moved out (a gather step back) along the
     * line from the contact spot through the ball, until the ball is just clear of the ring. Returns how far to move the
     * take-off spot (x, z); (0, 0) when it is already far enough.
     */
    static func takeOffShift(handX: Float, handZ: Float, contactX: Float, contactZ: Float, rimX: Float,
                             rimZ: Float) -> (first: Float, second: Float) {
        let keepOut = RIM_RADIUS_M + BALL_RADIUS_M + MARGIN_M
        let fx = handX - rimX
        let fz = handZ - rimZ
        if fx * fx + fz * fz >= keepOut * keepOut { return (first: 0, second: 0) }
        // Out from the contact spot through the ball; straight out of the front of the ring when they coincide.
        var ux = handX - contactX
        var uz = handZ - contactZ
        var len = ksqrt(ux * ux + uz * uz)
        if len < 1e-4 {
            ux = contactX - rimX; uz = contactZ - rimZ; len = ksqrt(ux * ux + uz * uz)
            if len < 1e-4 { ux = 0; uz = 1; len = 1 }
        }
        ux /= len; uz /= len
        // Smallest t >= 0 with |hand + u t - rim| = keepOut.
        let b = fx * ux + fz * uz
        let c = fx * fx + fz * fz - keepOut * keepOut
        let t = -b + ksqrt(kmax(0, b * b - c))
        return (first: ux * t, second: uz * t)
    }

    /**
     * Where the dunker's feet are at the top of the jump. [handOffX]/[handOffZ]: the ball in the hand relative to the
     * feet (metres on the floor); [dirX]/[dirZ]: unit direction from the rim's middle toward the side the dunker comes
     * from. The ball goes [HAND_IN_FRONT_M] out from the middle along it; if that would put the feet closer than
     * [BODY_FROM_RIM_M], the dunker (feet and ball) moves out along the same direction until the feet are that far.
     */
    static func feetAtContact(handOffX: Float, handOffZ: Float, rimX: Float, rimZ: Float, dirX: Float,
                              dirZ: Float) -> (first: Float, second: Float) {
        var fx = rimX + dirX * HAND_IN_FRONT_M - handOffX
        var fz = rimZ + dirZ * HAND_IN_FRONT_M - handOffZ
        let ox = fx - rimX
        let oz = fz - rimZ
        if ox * ox + oz * oz < BODY_FROM_RIM_M * BODY_FROM_RIM_M {
            // Smallest t >= 0 with |o + dir t| = BODY_FROM_RIM_M.
            let b = ox * dirX + oz * dirZ
            let c = ox * ox + oz * oz - BODY_FROM_RIM_M * BODY_FROM_RIM_M
            let t = -b + ksqrt(kmax(0, b * b - c))
            fx += dirX * t
            fz += dirZ * t
        }
        return (first: fx, second: fz)
    }

    /**
     * The push after the top: the ball moves over the ring's opening first and then drops ([t01] 0..1 of the push).
     * Returns (share of the way to the rim's middle, share of the drop).
     */
    static func push01(t01: Float) -> (first: Float, second: Float) {
        let t = t01.coerceIn(0, 1)
        return (first: 1 - (1 - t) * (1 - t), second: t * t)
    }

    private static func smooth(_ t: Float) -> Float {
        let x = t.coerceIn(0, 1)
        return x * x * (3 - 2 * x)
    }

    /** First share (0..1) along a -> b that is within [radius] of (cx, cz); 1 if never, 0 if a already is. */
    private static func firstInside(_ ax: Float, _ az: Float, _ bx: Float, _ bz: Float, _ cx: Float, _ cz: Float,
                                    _ radius: Float) -> Float {
        let fx = ax - cx
        let fz = az - cz
        if fx * fx + fz * fz <= radius * radius { return 0 }
        let dx = bx - ax
        let dz = bz - az
        let a = dx * dx + dz * dz
        if a < 1e-6 { return 1 }
        let b = 2 * (fx * dx + fz * dz)
        let c = fx * fx + fz * fz - radius * radius
        let disc = b * b - 4 * a * c
        if disc < 0 { return 1 }
        let t = (-b - ksqrt(disc)) / (2 * a)
        return t >= 0 && t <= 1 ? kmax(0, t) : 1
    }

    // Kotlin positional call forms.
    static func height01(_ rise01: Float) -> Float { return height01(rise01: rise01) }
    static func plan(_ handX: Float, _ handZ: Float, _ contactX: Float, _ contactZ: Float, _ rimX: Float, _ rimZ: Float,
                     _ liftM: Float, _ apexAboveRimM: Float = DunkPath.HAND_ABOVE_RIM_M) -> Glide {
        return plan(handX: handX, handZ: handZ, contactX: contactX, contactZ: contactZ, rimX: rimX, rimZ: rimZ,
                    liftM: liftM, apexAboveRimM: apexAboveRimM)
    }
    static func glide01(_ rise01: Float, _ glide: Glide) -> Float { return glide01(rise01: rise01, glide: glide) }
    static func ballUnderRingEdge(_ ballX: Float, _ ballZ: Float, _ ballAboveRimM: Float, _ rimX: Float,
                                  _ rimZ: Float) -> Bool {
        return ballUnderRingEdge(ballX: ballX, ballZ: ballZ, ballAboveRimM: ballAboveRimM, rimX: rimX, rimZ: rimZ)
    }
    static func takeOffShift(_ handX: Float, _ handZ: Float, _ contactX: Float, _ contactZ: Float, _ rimX: Float,
                             _ rimZ: Float) -> (first: Float, second: Float) {
        return takeOffShift(handX: handX, handZ: handZ, contactX: contactX, contactZ: contactZ, rimX: rimX, rimZ: rimZ)
    }
    static func feetAtContact(_ handOffX: Float, _ handOffZ: Float, _ rimX: Float, _ rimZ: Float, _ dirX: Float,
                              _ dirZ: Float) -> (first: Float, second: Float) {
        return feetAtContact(handOffX: handOffX, handOffZ: handOffZ, rimX: rimX, rimZ: rimZ, dirX: dirX, dirZ: dirZ)
    }
    static func push01(_ t01: Float) -> (first: Float, second: Float) { return push01(t01: t01) }
}
