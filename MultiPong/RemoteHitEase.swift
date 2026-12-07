import Foundation

// Android RemoteHitEase.kt (MinikCrossPong df0d02f, online remote hits; final state 1600b08): RemoteHitEase and BallTrail.

/// Drawing only (v36 round, online remote hits). Another phone's hit reaches this phone 0.1-0.4 s after it happened, so the ball
/// used to fly on past that player's drawn racket and was then drawn far away from it, or jumped back. Nothing here changes the
/// engines, the wire or the score: the courts only draw the ball and the receiver's body differently while they wait for that hit.
///
/// Incoming: the ball going to a player whose hit comes over the network is drawn easing onto that player's drawn racket in its
/// last `approach` seconds before the contact line (as a local or house return already is), slowing smoothly to rest, and it
/// waits there for the hit. `shownLeft` can spread the expected wait over the approach. Outgoing: the hit's ball leaves the
/// hitter's drawn racket; the gap to its true flight shrinks linearly to zero at the flight's first bounce (`departWeight`), the
/// model CrossScene.ballOffset already uses for local hits.
enum RemoteHitEase {
    /// The ease onto the receiver's racket: CrossScene.incomingOffset's 0.16 s, so remote returns look like local ones.
    static let approach = 0.16
    /// Longest wait on the racket (s): above the longest measured network wait (two hops, 0.42 s), shorter than the authority's
    /// own grace (0.8 s). A ball still not hit then is drawn on, as a miss.
    static let holdLimit = 0.45
    /// A ball released without a hit (a miss) rejoins its true flight in this time (s).
    static let release = 0.25
    /// Most of an expected wait spread over the approach: the ball's time constant for slowing into the racket.
    static let softMax = 0.10
    /// First guess of the wait before any hit was seen. 0 = rest on the racket at the line (no early slow-down).
    static let firstWait = 0.0

    /// Presentation time (s) still left before the contact line when the true ball has `left` s left (negative once past it).
    /// Equal to `left` until `soft` s before the line; then it decays exponentially toward 0 with time constant `soft`, with the
    /// same slope where the two meet (no speed step). `soft` = 0: it stops at 0.
    static func shownLeft(_ left: Double, _ soft: Double) -> Double {
        if soft <= 0 { return max(0, left) }
        if left >= soft { return left }
        return soft * exp((left - soft) / soft)
    }

    /// Weight (0..1) of the receiver's drawn racket in the drawn ball: a cosine from 0 at `window` s before the line to 1 at it,
    /// with zero slope at both ends (no speed step entering it; the ball comes to rest on the racket).
    static func approachWeight(_ shownLeft: Double, _ window: Double = approach) -> Double {
        if window <= 0 || shownLeft <= 0 { return 1 }
        if shownLeft >= window { return 0 }
        return (1 + cos(Double.pi * shownLeft / window)) / 2
    }

    /// Share (1..0) of the start offset still drawn after a hit: linear in the flight's own time from `startElapsed` (the first
    /// drawn frame) to the first bounce at `duration`; a constant extra speed, so no acceleration in flight, and none left at the
    /// bounce, which is drawn where and when it really happens.
    static func departWeight(_ elapsed: Double, _ startElapsed: Double, _ duration: Double) -> Double {
        if duration - startElapsed <= 1e-6 { return 0 }
        return ((duration - elapsed) / (duration - startElapsed)).mpClamp(0, 1)
    }

    /// `departWeight` one frame on: the share `weight` after `step` s more of flight with `remaining` s left to the first bounce.
    /// Equal to `departWeight` while the flight's clock runs evenly; when a follower's checkpoint moves the flight's clock, only
    /// the rate changes (the share never steps), and it still reaches 0 at the bounce.
    static func departStep(_ weight: Double, _ step: Double, _ remaining: Double) -> Double {
        if remaining <= step || remaining <= 1e-6 { return 0 }
        return (weight * (1 - step / remaining)).mpClamp(0, 1)
    }

    /// Share (1..0) of a released ball's offset still drawn `since` s after a release without a hit: smoothstep.
    static func releaseWeight(_ since: Double) -> Double {
        let s = (since / release).mpClamp(0, 1)
        return 1 - s * s * (3 - 2 * s)
    }

    /// Slow-down time constant for an expected wait: a third of it, at most `softMax` (by about three time constants after the
    /// line the ball is within a few pixels of the racket).
    static func soft(_ expectedWait: Double) -> Double { (expectedWait / 3).mpClamp(0, softMax) }

    /// The expected wait after one more observed wait (s): a running average, an outlier clamped to `holdLimit`.
    static func learn(_ expected: Double, _ observed: Double) -> Double { expected + (observed.mpClamp(0, holdLimit) - expected) * 0.3 }

    /// Seconds until a depth coordinate moving at `speed` per second reaches `line`; nil when not moving toward it.
    static func timeToLine(_ depth: Double, _ speed: Double, _ line: Double) -> Double? { speed <= 1e-4 ? nil : (line - depth) / speed }
}

/// The drawn ball's recent world positions (x, y, height) by frame time (s), to draw it a little behind its true flight.
final class BallTrail {
    private let capacity: Int
    private var times: [Double], xs: [Double], ys: [Double], hs: [Double]
    private var start = 0
    private(set) var size = 0

    init(_ capacity: Int = 48) {
        let zeros = [Double](repeating: 0, count: capacity)
        self.capacity = capacity
        times = zeros; xs = zeros; ys = zeros; hs = zeros
    }
    func clear() { start = 0; size = 0 }
    /// Appends a sample; a time not after the last one replaces it.
    func add(_ time: Double, _ x: Double, _ y: Double, _ height: Double) {
        if size > 0 && time <= times[index(size - 1)] {
            let i = index(size - 1)
            times[i] = time; xs[i] = x; ys[i] = y; hs[i] = height
            return
        }
        if size == capacity { start = (start + 1) % capacity; size -= 1 }
        let i = index(size)
        times[i] = time; xs[i] = x; ys[i] = y; hs[i] = height
        size += 1
    }
    /// The position at `time` ([x, y, height]), linearly between samples; clamped to the oldest and newest; nil when empty.
    func at(_ time: Double) -> [Double]? {
        if size == 0 { return nil }
        if time >= times[index(size - 1)] { return sample(size - 1) }
        if time <= times[index(0)] { return sample(0) }
        var k = size - 1
        while k > 0 && times[index(k - 1)] > time { k -= 1 }
        let a = index(k - 1), b = index(k)
        let f = (time - times[a]) / (times[b] - times[a])
        return [xs[a] + (xs[b] - xs[a]) * f, ys[a] + (ys[b] - ys[a]) * f, hs[a] + (hs[b] - hs[a]) * f]
    }
    private func sample(_ k: Int) -> [Double] { let i = index(k); return [xs[i], ys[i], hs[i]] }
    private func index(_ k: Int) -> Int { (start + k) % capacity }
}
