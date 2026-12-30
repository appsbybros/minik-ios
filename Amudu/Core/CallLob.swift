import Foundation

/// Android `core/CallLob.kt`: the name-call toss (gentle, medium and strong lobs per arena).
enum CallLob {
    static let WIND_FACTOR = 0.90

    static func maximumVz(_ scene: ArenaScene) -> Double {
        let old = 9.8 * 4.0 / 2 - 1.2 / 4.0
        let vz = scene == .andromeda ? old : old * (0.75).squareRoot()
        let apex = (1.2 + vz * vz / (2 * scene.gravity)) * 0.90
        return (2 * scene.gravity * (apex - 1.2)).squareRoot()
    }

    static func spreadFactor(_ scene: ArenaScene, _ vz: Double) -> Double {
        return 1.2 + vz * vz / (2 * scene.gravity) > (1.2 + pow(maximumVz(scene), 2.0) / (2 * scene.gravity)) * 0.50 ? 0.95 : 0.85
    }

    static func minimumApex(_ scene: ArenaScene, _ human: Bool) -> Double {
        return (scene == .beach ? 3.08 : 2.8) * (human ? 1.15 : 1.0) * 1.20 * 1.10 * 1.15
    }

    static func velocity(_ scene: ArenaScene, _ human: Bool, _ power: Double) -> Double {
        let low = (2 * scene.gravity * (minimumApex(scene, human) - 1.2)).squareRoot()
        return low + (maximumVz(scene) - low) * pow(Kotlin.clamp(power, 0.0, 1.0), 2.0)
    }

    /// Andromeda's name-call ball spends a long time high up (an apex of up to 36 m). Above 5 m it moves faster, up to
    /// 1.5 times from 12 m, on the same path; below 5 m nothing changes, so the time to react as it comes down is the
    /// same (owner, 2026-12-18; Android 3ef1ec6). The host and the guests' playback (`MotionState`) use the same rule.
    ///
    /// `slowDescent`: the ball comes down to a person (not a bot) and has not touched the ground. Going up stays the same,
    /// but coming down it slows more and more (the owner, 2026-12-29: from that high it came down too fast to catch): its
    /// speed on the screen is at most SLOW_CATCH m/s at catching height, SLOW_PER_METRE more for each metre above it. A
    /// ball from up to about 20 m is below that already and is not changed; one from 36 m comes in like one from 20 m.
    static let WARP_FROM = 5.0
    private static let WARP_FULL = 12.0
    private static let WARP_EXTRA = 0.5
    static let SLOW_CATCH = 10.5
    private static let SLOW_PER_METRE = 0.5
    private static let SLOW_FLOOR = 0.45
    private static let CATCH_HEIGHT = 1.5

    static func timeWarp(_ scene: ArenaScene, _ height: Double, _ vz: Double = 0.0, _ slowDescent: Bool = false) -> Double {
        if scene != .andromeda { return 1.0 }
        let p = Kotlin.clamp((height - WARP_FROM) / (WARP_FULL - WARP_FROM), 0.0, 1.0)
        let warp = height <= WARP_FROM ? 1.0 : 1.0 + WARP_EXTRA * p * p * (3 - 2 * p)
        if !slowDescent || vz >= 0 { return warp }
        let limit = SLOW_CATCH + SLOW_PER_METRE * max(0.0, height - CATCH_HEIGHT)
        return max(SLOW_FLOOR, min(warp, limit / -vz))
    }

    /// Real seconds until a ball falling with `vz` from `height` is down at `to` m, with the warp above (no wind or walls:
    /// height only). Nil when it does not get there within `limit` seconds. For the camera, which zooms in on time.
    static func secondsDown(_ scene: ArenaScene, _ height: Double, _ vz: Double, _ slowDescent: Bool, _ to: Double, _ limit: Double = 8.0) -> Double? {
        var h = height, v = vz, t = 0.0
        let dt = 1.0 / 120, g = scene.gravity
        while h > to {
            if t > limit { return nil }
            let k = timeWarp(scene, h, v, slowDescent)
            h += v * dt * k - 0.5 * g * dt * dt * k * k
            v -= g * dt * k
            t += dt
        }
        return t
    }

    static func high(_ scene: ArenaScene, _ vz: Double) -> Bool {
        return (1.2 + vz * vz / (2 * scene.gravity)) >= 0.80 * (1.2 + pow(maximumVz(scene), 2.0) / (2 * scene.gravity))
    }

    /// A deliberate sideways swipe overrides random sideways spread; depth variation remains.
    static func aimedOffset(_ random: V, _ drift: Double, _ radius: Double) -> V {
        let d = Kotlin.clamp(drift, -1.0, 1.0)
        if abs(d) < 0.08 { return random }
        let x = d * radius
        let y = random.y * max(0.0, 1 - d * d).squareRoot()
        let v = V(x, y)
        return v.length() > radius ? v.unit() * radius : v
    }
}
