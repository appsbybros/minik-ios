import Foundation

// Port of game/NetReaction.kt (Android fea74ed; new in 33e7e87, basketRemainingMs added by fa940d5), statement by
// statement.
// - Kotlin `object NetReaction` -> an enum with static members (`const val` -> `static let`, `private` members stay
//   private). `enum class Kind` is a KotlinEnum. `data class Pose` (companion `REST`) is a Hashable struct with the
//   Kotlin positional initialiser too; the private `class Profile` is a private struct with the Kotlin labelled
//   initialiser. A Kotlin `FloatArray` result is `[Float]`.
// - `class NetReactionClock` -> a final class. Times are System.nanoTime() values (Int64); the Long difference uses
//   the wrapping `&-` like the JVM, `Long / Float` converts the Long to Float first.
// - Every function has the labelled form (the Kotlin parameter names) and the positional form. Float maths in the
//   Kotlin operation order; kotlin.math sin / exp / atan / hypot / sqrt on Float are computed in Double like the JVM
//   (ksin, kexp, katan, khypot, ksqrt), min/max on Float are kmin/kmax (java.lang.Math), `(PI / 2.0).toFloat()` is
//   `Float(Double.pi / 2.0)` and `Float.toLong()` is the JVM f2l (`toLong()`).

/**
 * How a basket's net moves when the ball goes through it (owner, 2026-12-02: "The net doesn't move enough when the
 * ball goes through it, so sometimes it's less visible that the ball went through").
 *
 * A clean basket (swish) drags the net down and then lets it swing back; a basket that touched the rim or the board
 * first also shakes it; a dunk pulls it down hard. A ball that only brushes the net makes it twitch. Every reaction
 * is over in about a second.
 *
 * The 3D world's vertex shader (TripleShotPremiumRenderer, uNetPose / uNetBall) moves every net vertex with the
 * same formula as [displace], statement by statement. All lengths are metres, times seconds.
 */
enum NetReaction {
    enum Kind: String, KotlinEnum { case SWISH, RIM_IN, DUNK, BRUSH }

    /** The net hangs this far below the rim (TripleShotBasketMeshes). */
    static let NET_DEPTH_M: Float = 0.75
    /** The net's radius at the rim and at its bottom ring, as built in TripleShotBasketMeshes. */
    static let TOP_RADIUS_M: Float = 0.52
    static let BOTTOM_RADIUS_M: Float = 0.295
    /** The cords around a ball inside the net are pushed out to this distance from the net's axis: the drawn ball
     * (radius 0.26 m in the 3D world) plus a little, so the cords pass in front of it, not through it. */
    static let BULGE_RADIUS_M: Float = 0.28
    /** How far above and below a cord the ball still pushes it out (the bump's half-width). */
    static let BULGE_REACH_M: Float = 0.22

    /**
     * The net's shape at one moment. [swingX] / [swingZ]: how far the bottom ring has moved sideways (world x / z).
     * [stretch]: how far the bottom ring has been pulled down (negative: bounced up). [squeeze]: the part of its
     * radius the bottom ring has lost while stretched (negative: wider while bunched up).
     */
    struct Pose: Hashable {
        var swingX: Float
        var swingZ: Float
        var stretch: Float
        var squeeze: Float

        init(swingX: Float, swingZ: Float, stretch: Float, squeeze: Float) {
            self.swingX = swingX
            self.swingZ = swingZ
            self.stretch = stretch
            self.squeeze = squeeze
        }

        /// Kotlin positional constructor `Pose(swingX, swingZ, stretch, squeeze)`.
        init(_ swingX: Float, _ swingZ: Float, _ stretch: Float, _ squeeze: Float) {
            self.init(swingX: swingX, swingZ: swingZ, stretch: stretch, squeeze: squeeze)
        }

        static let REST = Pose(0, 0, 0, 0)
    }

    /** One reaction's size and timing. Each motion is a damped swing `A * e^(-decay t) * sin(w t)`. */
    private struct Profile {
        let stretchM: Float; let stretchPerStrengthM: Float; let stretchW: Float; let stretchDecay: Float
        let swingM: Float; let swingPerStrengthM: Float; let swingW: Float; let swingDecay: Float; let swingDelayS: Float
        let shakeM: Float; let shakePerStrengthM: Float; let shakeW: Float; let shakeDecay: Float
        let durationS: Float
    }

    private static let SWISH = Profile(
        stretchM: 0.17, stretchPerStrengthM: 0.10, stretchW: 10, stretchDecay: 4.2,
        swingM: 0.09, swingPerStrengthM: 0.07, swingW: 11, swingDecay: 3.6, swingDelayS: 0.08,
        shakeM: 0, shakePerStrengthM: 0, shakeW: 0, shakeDecay: 0,
        durationS: 1.0
    )
    private static let RIM_IN = Profile(
        stretchM: 0.13, stretchPerStrengthM: 0.06, stretchW: 11, stretchDecay: 4.5,
        swingM: 0.06, swingPerStrengthM: 0.04, swingW: 11, swingDecay: 3.8, swingDelayS: 0.06,
        shakeM: 0.06, shakePerStrengthM: 0.03, shakeW: 34, shakeDecay: 5.5,
        durationS: 0.95
    )
    private static let DUNK = Profile(
        stretchM: 0.30, stretchPerStrengthM: 0.06, stretchW: 12, stretchDecay: 3.6,
        swingM: 0.16, swingPerStrengthM: 0.06, swingW: 10, swingDecay: 3.0, swingDelayS: 0.05,
        shakeM: 0.03, shakePerStrengthM: 0.02, shakeW: 30, shakeDecay: 5,
        durationS: 1.25
    )
    private static let BRUSH = Profile(
        stretchM: 0, stretchPerStrengthM: 0.03, stretchW: 12, stretchDecay: 5,
        swingM: 0.03, swingPerStrengthM: 0.05, swingW: 12, swingDecay: 5, swingDelayS: 0,
        shakeM: 0, shakePerStrengthM: 0, shakeW: 0, shakeDecay: 0,
        durationS: 0.6
    )

    private static func profile(_ kind: Kind) -> Profile {
        switch kind {
        case .SWISH: return SWISH
        case .RIM_IN: return RIM_IN
        case .DUNK: return DUNK
        case .BRUSH: return BRUSH
        }
    }

    static func durationS(kind: Kind) -> Float { return profile(kind).durationS }

    /** 0 for a ball dropping in slowly (1.5 m/s or less), 1 for a fast one (6.5 m/s or more). */
    static func strength01(ballSpeedMps: Float) -> Float { return ((ballSpeedMps - 1.5) / 5).coerceIn(0, 1) }

    /** A basket's reaction is never cut short by a brush of the net; any basket replaces a brush or a finished one. */
    static func replaces(current: Kind?, currentAgeS: Float, next: Kind) -> Bool {
        guard let current = current else { return true }
        if currentAgeS >= durationS(kind: current) { return true }
        return next != Kind.BRUSH || current == Kind.BRUSH
    }

    /** `e^(-decay t) * sin(w t)`, scaled so its first (largest) peak is 1. */
    static func swing01(ageS: Float, w: Float, decay: Float) -> Float {
        if ageS <= 0 || w <= 0 { return 0 }
        let peakS = katan(w / decay) / w
        let peak = kexp(-decay * peakS) * ksin(w * peakS)
        return kexp(-decay * ageS) * ksin(w * ageS) / peak
    }

    /** 1 for most of the reaction, easing to 0 over its last quarter so the net never jumps back at the end. */
    static func fadeOut(ageS: Float, durationS: Float) -> Float {
        let start = durationS * 0.75
        if ageS <= start { return 1 }
        if ageS >= durationS { return 0 }
        let x = (ageS - start) / (durationS - start)
        return 1 - x * x * (3 - 2 * x)
    }

    /**
     * The net's shape [ageS] seconds after the ball dropped through the rim (or touched the net, for [Kind.BRUSH]).
     * [strength01]: see [strength01]. [dirX] / [dirZ]: the ball's sideways travel on the floor (any length; zero
     * for a ball dropping straight down). The net swings that way first, then back.
     */
    static func pose(kind: Kind, ageS: Float, strength01: Float, dirX: Float, dirZ: Float) -> Pose {
        let p = profile(kind)
        if ageS < 0 || ageS >= p.durationS { return Pose.REST }
        let s = strength01.coerceIn(0, 1)
        let fade = fadeOut(ageS: ageS, durationS: p.durationS)
        let stretch = (p.stretchM + p.stretchPerStrengthM * s) * swing01(ageS: ageS, w: p.stretchW, decay: p.stretchDecay) * fade
        let length = khypot(dirX, dirZ)
        // With no sideways travel the net still swings a little, toward the far side of the rim (world -z).
        let ux: Float = length > 0.001 ? dirX / length : 0
        let uz: Float = length > 0.001 ? dirZ / length : -1
        let swingAmount = (p.swingM + p.swingPerStrengthM * s)
            * swing01(ageS: ageS - p.swingDelayS, w: p.swingW, decay: p.swingDecay) * fade
        let shakeAmount = (p.shakeM + p.shakePerStrengthM * s) * fade
        // The shake rattles the net across the ball's travel and, a quarter turn later, along it.
        let across: Float = shakeAmount > 0 ? shakeAmount * kexp(-p.shakeDecay * ageS) * ksin(p.shakeW * ageS) : 0
        let along: Float = shakeAmount > 0
            ? shakeAmount * 0.6 * kexp(-p.shakeDecay * ageS) * ksin(p.shakeW * ageS + Float(Double.pi / 2.0)) : 0
        let swingX = ux * (swingAmount + along) - uz * across
        let swingZ = uz * (swingAmount + along) + ux * across
        let squeeze = (0.4 * stretch / NET_DEPTH_M).coerceIn(-0.15, 0.25)
        return Pose(swingX, swingZ, stretch, squeeze)
    }

    /**
     * How much a ball at ([ballX], [ballY], [ballZ]) from the middle of the rim (y up) pushes the net out: 1 while
     * it is inside the net, fading to 0 within 0.3 m above the rim, below the stretched net or toward the rim's
     * edge. The vertex shader receives it as uNetBall.w.
     */
    static func ballWeight(ballX: Float, ballY: Float, ballZ: Float, stretch: Float) -> Float {
        let across = khypot(ballX, ballZ)
        let sideways = (1 - (across - 0.30) / 0.15).coerceIn(0, 1)
        let above = (1 - ballY / 0.30).coerceIn(0, 1)
        let bottom = -(NET_DEPTH_M + kmax(0, stretch))
        let below = (1 - (bottom - ballY) / 0.30).coerceIn(0, 1)
        return sideways * above * below
    }

    /**
     * One net vertex at ([x], [y], [z]) from the middle of the rim (y up, so the net hangs at y = 0 to -0.75), moved
     * to [pose], with a ball centred [ballY] from the rim pushing it out by [ballWeight]. Returns x, y, z.
     * TripleShotPremiumRenderer's vertex shader does exactly this.
     */
    static func displace(x: Float, y: Float, z: Float, pose: Pose, ballY: Float, ballWeight: Float) -> [Float] {
        let d = (-y / NET_DEPTH_M).coerceIn(0, 1)
        var qx = x * (1 - pose.squeeze * d)
        var qz = z * (1 - pose.squeeze * d)
        let qy = y - pose.stretch * d + (pose.swingX * pose.swingX + pose.swingZ * pose.swingZ) / (2 * NET_DEPTH_M) * d * d
        let r = kmax(khypot(qx, qz), 0.001)
        let reach = (qy - ballY) / BULGE_REACH_M
        let bump = ballWeight * kexp(-reach * reach)
        let push = 1 + (kmax(1, BULGE_RADIUS_M / r) - 1) * bump
        qx *= push
        qz *= push
        return [qx + pose.swingX * d * d, qy, qz + pose.swingZ * d * d]
    }

    /**
     * A team-game basket: the ball's centre this far below the middle of the rim [ageS] seconds after it dropped in
     * at [entrySpeedMps]. The net slows it while it passes (it drops at 60 % of its speed, at least 1.8 m/s); below
     * the net it falls freely.
     */
    static func ballDropM(ageS: Float, entrySpeedMps: Float) -> Float {
        if ageS <= 0 { return 0 }
        let inNet = kmax(entrySpeedMps * 0.6, 1.8)
        let netExitM = NET_DEPTH_M + 0.10
        let netS = netExitM / inNet
        if ageS <= netS { return inNet * ageS }
        let t = ageS - netS
        return netExitM + inNet * t + 0.5 * GRAVITY * t * t
    }

    /** How long that ball takes to drop [fallM] (from the rim to the floor), so it can stop being drawn there. */
    static func ballDropS(fallM: Float, entrySpeedMps: Float) -> Float {
        let inNet = kmax(entrySpeedMps * 0.6, 1.8)
        let netExitM = NET_DEPTH_M + 0.10
        let netS = netExitM / inNet
        if fallM <= netExitM { return fallM / inNet }
        let rest = fallM - netExitM
        // rest = inNet t + g t^2 / 2
        let t = (-inNet + ksqrt(inNet * inNet + 2 * GRAVITY * rest)) / GRAVITY
        return netS + t
    }

    private static let GRAVITY: Float = 9.8

    /** True when the reaction has visibly ended (every part under 1 mm). */
    static func isRest(pose: Pose) -> Bool {
        return abs(pose.swingX) < 0.001 && abs(pose.swingZ) < 0.001 && abs(pose.stretch) < 0.001
    }

    // Kotlin positional call forms.
    static func durationS(_ kind: Kind) -> Float { return durationS(kind: kind) }
    static func strength01(_ ballSpeedMps: Float) -> Float { return strength01(ballSpeedMps: ballSpeedMps) }
    static func replaces(_ current: Kind?, _ currentAgeS: Float, _ next: Kind) -> Bool {
        return replaces(current: current, currentAgeS: currentAgeS, next: next)
    }
    static func swing01(_ ageS: Float, _ w: Float, _ decay: Float) -> Float { return swing01(ageS: ageS, w: w, decay: decay) }
    static func fadeOut(_ ageS: Float, _ durationS: Float) -> Float { return fadeOut(ageS: ageS, durationS: durationS) }
    static func pose(_ kind: Kind, _ ageS: Float, _ strength01: Float, _ dirX: Float, _ dirZ: Float) -> Pose {
        return pose(kind: kind, ageS: ageS, strength01: strength01, dirX: dirX, dirZ: dirZ)
    }
    static func ballWeight(_ ballX: Float, _ ballY: Float, _ ballZ: Float, _ stretch: Float) -> Float {
        return ballWeight(ballX: ballX, ballY: ballY, ballZ: ballZ, stretch: stretch)
    }
    static func displace(_ x: Float, _ y: Float, _ z: Float, _ pose: Pose, _ ballY: Float, _ ballWeight: Float) -> [Float] {
        return displace(x: x, y: y, z: z, pose: pose, ballY: ballY, ballWeight: ballWeight)
    }
    static func ballDropM(_ ageS: Float, _ entrySpeedMps: Float) -> Float {
        return ballDropM(ageS: ageS, entrySpeedMps: entrySpeedMps)
    }
    static func ballDropS(_ fallM: Float, _ entrySpeedMps: Float) -> Float {
        return ballDropS(fallM: fallM, entrySpeedMps: entrySpeedMps)
    }
    static func isRest(_ pose: Pose) -> Bool { return isRest(pose: pose) }
}

/**
 * One basket's running net reaction. Times are System.nanoTime() values. Views keep one per basket and give
 * [pose] to the 3D world every frame.
 */
final class NetReactionClock {
    private(set) var kind: NetReaction.Kind? = nil
    private var startedAtNanos: Int64 = 0
    private var strength01: Float = 0
    private var dirX: Float = 0
    private var dirZ: Float = 0

    init() {}

    private func ageS(_ nowNanos: Int64) -> Float { return Float(nowNanos &- startedAtNanos) / 1_000_000_000 }

    /** Starts [kind] unless a basket's reaction is still running and [kind] is only a brush. */
    @discardableResult
    func trigger(kind: NetReaction.Kind, nowNanos: Int64, strength01: Float, dirX: Float, dirZ: Float) -> Bool {
        if !NetReaction.replaces(current: self.kind, currentAgeS: ageS(nowNanos), next: kind) { return false }
        self.kind = kind
        startedAtNanos = nowNanos
        self.strength01 = strength01
        self.dirX = dirX
        self.dirZ = dirZ
        return true
    }

    /// Kotlin positional call form `clock.trigger(kind, now, strength01, dirX, dirZ)`.
    @discardableResult
    func trigger(_ kind: NetReaction.Kind, _ nowNanos: Int64, _ strength01: Float, _ dirX: Float, _ dirZ: Float) -> Bool {
        return trigger(kind: kind, nowNanos: nowNanos, strength01: strength01, dirX: dirX, dirZ: dirZ)
    }

    func pose(nowNanos: Int64) -> NetReaction.Pose {
        guard let running = kind else { return NetReaction.Pose.REST }
        return NetReaction.pose(kind: running, ageS: ageS(nowNanos), strength01: strength01, dirX: dirX, dirZ: dirZ)
    }

    /// Kotlin positional call form `clock.pose(now)`.
    func pose(_ nowNanos: Int64) -> NetReaction.Pose { return pose(nowNanos: nowNanos) }

    /**
     * Milliseconds until a basket's reaction (swish, off the rim, dunk) is over; 0 when none is running or the net
     * was only brushed. A question that opens over the basket waits this long (owner, 2026-12-03: it opened 0.4 s
     * after the score and hid the net).
     */
    func basketRemainingMs(nowNanos: Int64) -> Int64 {
        guard let running = kind else { return 0 }
        if running == NetReaction.Kind.BRUSH { return 0 }
        let leftS = NetReaction.durationS(kind: running) - ageS(nowNanos)
        return leftS > 0 ? (leftS * 1000).toLong() + 1 : 0
    }

    /// Kotlin positional call form `clock.basketRemainingMs(now)`.
    func basketRemainingMs(_ nowNanos: Int64) -> Int64 { return basketRemainingMs(nowNanos: nowNanos) }

    func clear() {
        kind = nil
    }
}
