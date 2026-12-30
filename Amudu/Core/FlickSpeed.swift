import Foundation

/// Android `core/FlickSpeed.kt`: how fast a flick is, in points a second, for Pro's throw (from the ball or on Throw).
/// The owner, 2026-12-29 (landscape, Andromeda): "every throw is very weak". The speed was the whole way divided by the
/// whole time since the finger went down, so a finger that rested on Throw first, as fingers do on a button, or sped up
/// at the end (a flick does), gave a weak throw. Now it is the speed of the last `WINDOW` ms before the finger lifts: how
/// fast it was going when it let go. A gesture shorter than that counts from where it began (at least `MIN_MS`).
enum FlickSpeed {
    static let WINDOW: Int64 = 60
    static let MIN_MS: Int64 = 45

    /// One point of the finger: time in ms, place in points.
    struct Sample {
        let at: Int64
        let x: Double
        let y: Double
    }

    /// `samples` in time order, the last one where the finger lifted.
    static func speed(_ samples: [Sample]) -> Double {
        guard samples.count >= 2, let end = samples.last, let first = samples.first else { return 0.0 }
        let from = end.at - WINDOW
        let start: Sample
        if first.at >= from {
            start = first
        } else {
            // The finger's place WINDOW ms before it lifted, between the two samples around that moment.
            let i = samples.lastIndex { $0.at <= from } ?? 0
            let a = samples[i]
            let b = samples[min(i + 1, samples.count - 1)]
            if b.at <= a.at {
                start = a
            } else {
                let k = Double(from - a.at) / Double(b.at - a.at)
                start = Sample(at: from, x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k)
            }
        }
        let ms = max(MIN_MS, end.at - start.at)
        let d = hypot(end.x - start.x, end.y - start.y)
        return d.isFinite ? d / Double(ms) * 1000 : 0.0
    }
}
