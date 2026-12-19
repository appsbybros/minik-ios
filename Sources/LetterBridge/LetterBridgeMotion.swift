import CoreGraphics
import Foundation

/// Android's interpolators, as the game's animations use them.
enum LetterBridgeEasing: Equatable, Sendable {
    case linear
    /// DecelerateInterpolator(): 1 - (1 - t)^2.
    case decelerate
    /// AccelerateDecelerateInterpolator, the default of ViewPropertyAnimator, ObjectAnimator and ValueAnimator.
    case accelerateDecelerate
    /// OvershootInterpolator(tension).
    case overshoot(CGFloat)

    func value(_ fraction: CGFloat) -> CGFloat {
        let t = min(max(fraction, 0), 1)
        switch self {
        case .linear:
            return t
        case .decelerate:
            return 1 - (1 - t) * (1 - t)
        case .accelerateDecelerate:
            return CGFloat(cos(Double(t + 1) * Double.pi)) / 2 + 0.5
        case .overshoot(let tension):
            let s = t - 1
            return s * s * ((tension + 1) * s + tension) + 1
        }
    }
}

/// One step of an animated value: to `to` in `duration` seconds.
struct LetterBridgeStep: Equatable, Sendable {
    let to: CGFloat
    let duration: TimeInterval
    let easing: LetterBridgeEasing
}

/// A value that may be animating: fixed, a run of steps one after another (ViewPropertyAnimator chains), or
/// evenly spaced key values with one easing over the whole run (ObjectAnimator.ofFloat(v0, v1, ...)).
/// The screen reads it at the time of each frame (TimelineView).
enum LetterBridgeChannel: Equatable, Sendable {
    case fixed(CGFloat)
    case steps(from: CGFloat, start: Date, steps: [LetterBridgeStep])
    case keyframes(values: [CGFloat], start: Date, duration: TimeInterval, easing: LetterBridgeEasing)

    static func tween(
        from: CGFloat,
        to: CGFloat,
        start: Date,
        duration: TimeInterval,
        easing: LetterBridgeEasing
    ) -> LetterBridgeChannel {
        .steps(from: from, start: start, steps: [LetterBridgeStep(to: to, duration: duration, easing: easing)])
    }

    func value(at date: Date) -> CGFloat {
        switch self {
        case .fixed(let value):
            return value
        case let .steps(from, start, steps):
            var value = from
            var elapsed = date.timeIntervalSince(start)
            if elapsed <= 0 { return from }
            for step in steps {
                if elapsed < step.duration, step.duration > 0 {
                    return value + (step.to - value) * step.easing.value(CGFloat(elapsed / step.duration))
                }
                elapsed -= step.duration
                value = step.to
            }
            return value
        case let .keyframes(values, start, duration, easing):
            guard let first = values.first, let last = values.last else { return 0 }
            let elapsed = date.timeIntervalSince(start)
            if elapsed <= 0 || values.count == 1 { return first }
            if elapsed >= duration { return last }
            let position = easing.value(CGFloat(elapsed / duration)) * CGFloat(values.count - 1)
            let index = min(max(Int(position), 0), values.count - 2)
            let local = position - CGFloat(index)
            return values[index] + (values[index + 1] - values[index]) * local
        }
    }

    /// The value once the animation is over.
    var finalValue: CGFloat {
        switch self {
        case .fixed(let value):
            return value
        case let .steps(from, _, steps):
            return steps.last?.to ?? from
        case let .keyframes(values, _, _, _):
            return values.last ?? 0
        }
    }

    /// When the animation is over.
    var end: Date {
        switch self {
        case .fixed:
            return .distantPast
        case let .steps(_, start, steps):
            return start.addingTimeInterval(steps.reduce(0) { $0 + $1.duration })
        case let .keyframes(_, start, duration, _):
            return start.addingTimeInterval(duration)
        }
    }
}

/// Where a brick is drawn: moved from its place in the tray by (x, y), scaled and turned (degrees).
struct LetterBridgeBrickPose: Equatable, Sendable {
    var x: CGFloat = 0
    var y: CGFloat = 0
    var scale: CGFloat = 1
    var rotation: CGFloat = 0
}
