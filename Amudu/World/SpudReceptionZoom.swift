import Foundation

/// Android `world/SpudReceptionZoom`: presentation only. Never advances, slows or writes authoritative gameplay state.
final class SpudReceptionZoom {
    /// `lead`: seconds before the catch when zooming starts; `span`: how long it takes. `landing`: where the ball comes
    /// down, framed too, so the player can run there (Android 3ef1ec6).
    struct Focus {
        let receiver: String
        let position: V
        let ball: Ball
        let seconds: Double
        var lead = 1.4
        var span = 1.1
        var landing: V? = nil

        func desired() -> Double {
            let p = Kotlin.clamp((lead - seconds) / span, 0.0, 1.0)
            return p * p * (3 - 2 * p)
        }
    }

    /// Landscape, the called player: zooming starts this long before the ball is at catching height (owner,
    /// 2026-12-18: the camera stayed far out while the ball came down) and is complete EARLY_LEAD-EARLY_SPAN before.
    static let EARLY_LEAD = 2.8
    static let EARLY_SPAN = 1.9
    private static let CATCH_HEIGHT = 1.5

    private(set) var amount = 0.0
    private var retained: Focus?

    func incoming(_ e: AmuduEngine, _ ownId: String, _ own: Bool, _ others: Bool, early: Bool = false) -> Focus? {
        if e.paused || e.sharedPause || e.result != nil || (e.phase != .air && e.phase != .flight) { return nil }
        let balls: [Ball]
        if let practice = e.practice {
            balls = practice.shots.filter { $0.incoming || $0.rebounded }.map { $0.ball }
        } else {
            balls = [e.ball]
        }
        let candidates = e.activeActors.filter { !$0.member.bot && ($0.member.id == ownId ? own : others) }
        var choices: [Focus] = []
        for a in candidates {
            for b in balls {
                let skip = e.practice == nil && ((e.phase == .air && a.member.id != e.called) || (e.phase == .flight && a.member.id == e.thrower))
                if b.holder != nil || b.height < 0.23 || skip { continue }
                let delta = a.position - b.position
                let closing = delta.x * b.velocity.x + delta.y * b.velocity.y
                if closing <= 0.0 && !(delta.length() < 1.8 && b.vz < 0) { continue }
                // Predict the real gravity/wind corridor, including high tosses and defensive drills.
                for i in 0...34 {
                    let t = Double(i) * 0.04
                    let z = b.height + b.vz * t - 0.5 * e.config.scene.gravity * t * t
                    if z < 0.23 { break }
                    let p = b.position + b.velocity * t + e.windVector * (0.5 * t * t)
                    if z >= 0.3 && z <= 2.5 && (p - a.position).length() < 1.8 {
                        choices.append(Focus(receiver: a.member.id, position: a.position, ball: b, seconds: t))
                        break
                    }
                }
            }
        }
        // Landscape, and in both orientations when the ball comes down slowly to this player (Andromeda's high call).
        if own && (early || e.slowCatch()), let f = earlyFocus(e, ownId) { choices.append(f) }
        return choices.min { l, r in
            let lo = l.receiver == ownId ? 0 : 1
            let ro = r.receiver == ownId ? 0 : 1
            if lo != ro { return lo < ro }
            let ld = l.desired()
            let rd = r.desired()
            if ld != rd { return ld > rd }
            return l.seconds < r.seconds
        }
    }

    /// The called player's name-call ball on its way down, from well before it is close to the player.
    private func earlyFocus(_ e: AmuduEngine, _ ownId: String) -> Focus? {
        if e.practice != nil || e.phase != .air || e.called != ownId { return nil }
        guard let a = e.actor(ownId) else { return nil }
        let b = e.ball
        if a.member.bot || !a.active || b.holder != nil || b.vz >= 0 || b.height <= SpudReceptionZoom.CATCH_HEIGHT { return nil }
        let g = e.config.scene.gravity
        // Real seconds: Andromeda's call ball moves faster high up and, to a person, slower coming down (CallLob.timeWarp).
        guard let t = CallLob.secondsDown(e.config.scene, b.height, b.vz, e.slowCatch(), SpudReceptionZoom.CATCH_HEIGHT,
                                          SpudReceptionZoom.EARLY_LEAD + 0.5) else { return nil }
        if t > SpudReceptionZoom.EARLY_LEAD { return nil }
        let down = (b.vz + (b.vz * b.vz + 2 * g * b.height).squareRoot()) / g
        let landing = b.position + b.velocity * down + e.windVector * (0.5 * down * down)
        return Focus(receiver: ownId, position: a.position, ball: b, seconds: t, lead: SpudReceptionZoom.EARLY_LEAD,
                     span: SpudReceptionZoom.EARLY_SPAN, landing: landing)
    }

    func step(_ focus: Focus?, _ dt: Double) -> Focus? {
        let desired = focus?.desired() ?? 0.0
        if focus != nil { retained = focus }
        amount += (desired - amount) * (1 - exp(-Kotlin.clamp(dt, 0.0, 0.05) * (desired > amount ? 8.0 : 4.5)))
        if focus == nil && amount < 0.001 {
            amount = 0.0
            retained = nil
        }
        return retained
    }

    /// Kotlin keeps a reference to the live ball object; Swift keeps a copy, so the same flight is looked up again
    /// (the engine's ball, or the practice shot) while it still exists.
    func live(_ f: Focus, _ e: AmuduEngine) -> Ball {
        let id = f.ball.flightId
        if !id.isEmpty {
            if e.ball.flightId == id { return e.ball }
            if let shot = e.practice?.shots.first(where: { $0.ball.flightId == id }) { return shot.ball }
        }
        return f.ball
    }
}
