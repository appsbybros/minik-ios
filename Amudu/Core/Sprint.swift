import Foundation

/// Android `core/Sprint.kt`: a long run gets faster (the owner, 2026-12-23: "maybe give 2 seconds like now, and if you
/// keep moving the same way, faster and faster"). The first STEADY seconds of a run are at the normal speed; then the
/// pace grows evenly to TOP over RAMP seconds. Stopping, slowing to a walk or turning sharply starts a new run. The same
/// for everyone: people, house players, online and offline (the host's engine decides; guests are told the pace, see
/// MotionState).
enum Sprint {
    static let STEADY = 2.0
    static let RAMP = 2.5
    static let TOP = 1.6
    /// A run continues while it keeps within about 45 degrees of its direction; a smaller push is a walk.
    static let TURN = 0.70
    static let RUNNING = 0.5

    static func pace(_ running: Double) -> Double {
        return 1 + (TOP - 1) * Kotlin.clamp((running - STEADY) / RAMP, 0.0, 1.0)
    }

    static func update(_ a: GameActor, _ time: Double) {
        let m = a.move
        if m.length() < RUNNING {
            a.runSince = -1.0
            a.pace = 1.0
            return
        }
        let d = m.unit()
        if a.runSince < 0 || d.x * a.runDir.x + d.y * a.runDir.y < TURN {
            a.runSince = time
            a.runDir = d
        } else {
            // A gentle curve keeps the run going: its direction follows slowly.
            a.runDir = (a.runDir * 0.85 + d * 0.15).unit()
        }
        a.pace = pace(time - a.runSince)
    }

    static func reset(_ a: GameActor) {
        a.runSince = -1.0
        a.pace = 1.0
    }
}
