import CoreGraphics
import Foundation

// The Magic Lab's movements in time, as Android's ViewPropertyAnimator and ValueAnimator run them: a card or a
// bottle moves, turns, grows and fades along segments, each with Android's interpolator. The screen asks where a
// piece is at the frame's time (TimelineView), so every move keeps Android's timing exactly.

/// Where a piece is, from its place in the layout.
struct LabPose: Equatable, Sendable {
    var dx: CGFloat = 0
    var dy: CGFloat = 0
    var scale: CGFloat = 1
    /// Degrees, clockwise.
    var rotation: Double = 0
    var alpha: Double = 1

    static let rest = LabPose()

    func mixed(_ other: LabPose, _ t: Double) -> LabPose {
        let k = CGFloat(t)
        return LabPose(
            dx: dx + (other.dx - dx) * k,
            dy: dy + (other.dy - dy) * k,
            scale: scale + (other.scale - scale) * k,
            rotation: rotation + (other.rotation - rotation) * t,
            alpha: alpha + (other.alpha - alpha) * t
        )
    }
}

/// Android's interpolators.
enum LabCurve: Equatable, Sendable {
    case linear
    /// DecelerateInterpolator(1).
    case decelerate
    /// AccelerateInterpolator(factor).
    case accelerate(Double)
    /// AccelerateDecelerateInterpolator (ValueAnimator's default).
    case accelerateDecelerate
    /// OvershootInterpolator(tension).
    case overshoot(Double)

    func value(_ t: Double) -> Double {
        let u = min(max(t, 0), 1)
        switch self {
        case .linear: return u
        case .decelerate: return 1 - (1 - u) * (1 - u)
        case .accelerate(let factor): return pow(u, 2 * factor)
        case .accelerateDecelerate: return (cos((u + 1) * Double.pi) / 2) + 0.5
        case .overshoot(let tension):
            let v = u - 1
            return v * v * ((tension + 1) * v + tension) + 1
        }
    }
}

struct LabSegment: Equatable, Sendable {
    let start: Date
    let seconds: Double
    let from: LabPose
    let to: LabPose
    let curve: LabCurve

    var end: Date { start.addingTimeInterval(seconds) }
}

/// A piece's moves, one after another. Before the first it is where the first starts; between two it stays where
/// the last ended; after the last it stays at its end.
struct LabTrack: Equatable, Sendable {
    private(set) var segments: [LabSegment] = []

    static let rest = LabTrack()

    init() {}

    /// A track that starts with the piece at `pose`.
    init(at pose: LabPose, from date: Date) {
        segments = [LabSegment(start: date, seconds: 0, from: pose, to: pose, curve: .linear)]
    }

    var isRest: Bool { segments.isEmpty }
    var end: Date { segments.last?.end ?? .distantPast }
    var last: LabPose { segments.last?.to ?? .rest }

    func pose(at date: Date) -> LabPose {
        guard let first = segments.first else { return .rest }
        if date < first.start { return first.from }
        var pose = first.from
        for segment in segments {
            if date < segment.start { break }
            let t = segment.seconds > 0 ? date.timeIntervalSince(segment.start) / segment.seconds : 1
            pose = segment.from.mixed(segment.to, segment.curve.value(t))
        }
        return pose
    }

    /// Adds a move from where the track ends: `delay` after its end, `seconds` long, to `to` (only the fields
    /// `change` changes).
    mutating func then(
        after delay: Double = 0, seconds: Double, curve: LabCurve, from now: Date = Date(), change: (inout LabPose) -> Void
    ) {
        let startPose = last
        var to = startPose
        change(&to)
        let start = segments.isEmpty ? now.addingTimeInterval(delay) : end.addingTimeInterval(delay)
        segments.append(LabSegment(start: start, seconds: seconds, from: startPose, to: to, curve: curve))
    }
}

enum LabKeyframes {
    /// ObjectAnimator.ofFloat(view, ROTATION or TRANSLATION_X, values...) over `seconds`, with its default
    /// AccelerateDecelerateInterpolator over the whole run.
    static func value(_ values: [Double], seconds: Double, elapsed: Double) -> Double {
        guard values.count > 1, seconds > 0, elapsed > 0, elapsed < seconds else { return values.last ?? 0 }
        let t = LabCurve.accelerateDecelerate.value(elapsed / seconds) * Double(values.count - 1)
        let i = min(Int(t), values.count - 2)
        let f = t - Double(i)
        return values[i] + (values[i + 1] - values[i]) * f
    }

    /// A wrong card's shake (degrees), 380 ms.
    static func cardShake(_ elapsed: Double) -> Double { value([0, -6, 6, -3, 3, 0], seconds: 0.38, elapsed: elapsed) }

    /// A locked row of the book (points), 360 ms.
    static func rowShake(_ elapsed: Double) -> Double { value([0, -10, 10, -5, 5, 0], seconds: 0.36, elapsed: elapsed) }

    /// The hint's glow: 0 to 1 in 700 ms and back, six times over (ValueAnimator REVERSE, repeatCount 5).
    static func pulse(_ elapsed: Double) -> Double {
        guard elapsed > 0 else { return 0 }
        let pass = Int(elapsed / 0.7)
        guard pass < 6 else { return 0 }
        let f = LabCurve.accelerateDecelerate.value(elapsed / 0.7 - Double(pass))
        return pass % 2 == 0 ? f : 1 - f
    }
}
