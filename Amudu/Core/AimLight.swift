import Foundation

/// Android `core/AimLight.kt` (the owner, 2026-12-29): the light a thrower moves with the Aim stick, a spot on the
/// ground where the throw goes. It lives only on the thrower's own screen; the throw itself is the usual command
/// (PointThrow in Easy and Standard, Aim + Throw in Pro), so online games and the house players need nothing new.
enum AimLight {
    /// Metres a second with the stick pushed all the way (a gentle push is much slower: `RESPONSE`).
    static let SPEED = 7.0
    /// The speed grows as the push to this power, for fine aiming with a small push.
    static let RESPONSE = 1.5
    /// In Easy the light slows down this much while it is on a player, so a child can stop it there.
    static let EASY_ON_PLAYER = 0.45
    /// The ball's height when it reaches the light: a player's body.
    static let HEIGHT = 1.0
    /// The light may go this far past the players in play (metres), never off the field.
    static let MARGIN = 2.0

    /// How close the light must be to a player to be "on" them: Easy helps more, and the throw goes at that player.
    static func lockRadius(_ mode: ThrowMode) -> Double { return mode == .easy ? 1.8 : 1.0 }

    /// The other players the light can be on. In a challenge none: there the light is on the challenge's target (the
    /// tree, the ring, the island, the marked partner: `onTarget`), as the house players stand only to throw back.
    private static func others(_ e: AmuduEngine, _ uid: String) -> [GameActor] {
        if e.practice != nil { return [] }
        return e.activeActors.filter { $0.member.id != uid }
    }

    /// Where the light starts: on the nearest other player still in (in a challenge, on its target), or a few steps in
    /// front of the thrower.
    static func start(_ e: AmuduEngine, _ uid: String) -> V? {
        guard let me = e.actor(uid) else { return nil }
        if let d = e.practice { return clamp(d.target, e, uid) }
        let near = others(e, uid).min { ($0.position - me.position).length() < ($1.position - me.position).length() }?.position
        return clamp(near ?? (me.position + me.facing.unit() * 4.0), e, uid)
    }

    /// The other player the light is on, if any: the nearest one within `lockRadius`.
    static func locked(_ e: AmuduEngine, _ uid: String, _ spot: V) -> String? {
        let r = lockRadius(e.config.throwMode)
        return others(e, uid).map { ($0, ($0.position - spot).length()) }.filter { $0.1 <= r }.min { $0.1 < $1.1 }?.0.member.id
    }

    /// In a challenge: the light is on its target (as near as `lockRadius` is to a player).
    static func onTarget(_ e: AmuduEngine, _ spot: V) -> Bool {
        guard let d = e.practice else { return false }
        return (d.target - spot).length() <= lockRadius(e.config.throwMode)
    }

    /// The ball's height where it reaches the light: a body's (`HEIGHT`); on a challenge's target, the target's own
    /// height (the ring in the air, the island on the ground).
    static func throwHeight(_ e: AmuduEngine, _ uid: String, _ spot: V) -> Double {
        if let d = e.practice, onTarget(e, spot) { return d.targetHeight }
        return HEIGHT
    }

    /// Keeps the light on the field and near the players in play, where a throw can matter (in a challenge near the
    /// thrower and its target).
    static func clamp(_ spot: V, _ e: AmuduEngine, _ uid: String) -> V {
        let players: [V]
        if let d = e.practice { players = [e.actor(uid)?.position, d.target].compactMap { $0 } } else { players = e.activeActors.map { $0.position } }
        let minX = max(0.3, (players.map { $0.x }.min() ?? spot.x) - MARGIN)
        let maxX = min(e.config.width - 0.3, (players.map { $0.x }.max() ?? spot.x) + MARGIN)
        let minY = max(0.3, (players.map { $0.y }.min() ?? spot.y) - MARGIN)
        let maxY = min(e.config.depth - 0.3, (players.map { $0.y }.max() ?? spot.y) + MARGIN)
        return V(Kotlin.clamp(spot.x, min(minX, maxX), max(minX, maxX)), Kotlin.clamp(spot.y, min(minY, maxY), max(minY, maxY)))
    }

    /// Metres a second for a push of `tilt` (0...1).
    static func speed(_ tilt: Double, _ e: AmuduEngine, _ uid: String, _ spot: V) -> Double {
        let base = SPEED * pow(Kotlin.clamp(tilt, 0.0, 1.0), RESPONSE)
        return e.config.throwMode == .easy && (locked(e, uid, spot) != nil || onTarget(e, spot)) ? base * EASY_ON_PLAYER : base
    }

    /// The light after `dt` seconds with the stick pushed `tilt` (0...1) toward world `direction`.
    static func move(_ spot: V, _ direction: V, _ tilt: Double, _ dt: Double, _ e: AmuduEngine, _ uid: String) -> V {
        if !direction.finite() || direction.length() < 1e-6 || !tilt.isFinite || !dt.isFinite { return spot }
        return clamp(spot + direction.unit() * (speed(tilt, e, uid, spot) * Kotlin.clamp(dt, 0.0, 0.05)), e, uid)
    }

    /// Easy: the throw goes at the player the light is on (in a challenge at its target); otherwise at the light itself.
    static func throwPoint(_ e: AmuduEngine, _ uid: String, _ spot: V) -> V {
        if e.config.throwMode != .easy { return spot }
        if let d = e.practice { return onTarget(e, spot) ? d.target : spot }
        if let id = locked(e, uid, spot), let a = e.actor(id) { return a.position }
        return spot
    }

    /// Pro's flick, from the ball or on Throw: its speed in dp (points) a second gives the power.
    static func flickPower(_ speedDp: Double) -> Double {
        return speedDp.isFinite ? Kotlin.clamp((speedDp - 100) / 1700, 0.0, 1.0) : 0.0
    }
}
