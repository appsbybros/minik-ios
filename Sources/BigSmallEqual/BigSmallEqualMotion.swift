import CoreGraphics
import Foundation

/// Android's interpolators, as the game's animations use them (the game's own copy, so it does not depend on
/// another game's code).
enum BigSmallEqualEasing: Hashable, Sendable {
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

/// A value that may be animating: fixed, or evenly spaced key values (two for a plain tween) with one easing
/// over the whole run (Android ValueAnimator / ObjectAnimator.ofFloat(v0, v1, ...)). The screen reads it at the
/// time of each frame (TimelineView).
struct BigSmallEqualChannel: Hashable, Sendable {
    let values: [CGFloat]
    let start: Date
    let duration: TimeInterval
    let easing: BigSmallEqualEasing

    static func fixed(_ value: CGFloat) -> BigSmallEqualChannel {
        BigSmallEqualChannel(values: [value], start: .distantPast, duration: 0, easing: .linear)
    }

    static func tween(
        from: CGFloat,
        to: CGFloat,
        start: Date,
        duration: TimeInterval,
        easing: BigSmallEqualEasing
    ) -> BigSmallEqualChannel {
        BigSmallEqualChannel(values: [from, to], start: start, duration: duration, easing: easing)
    }

    static func keyframes(
        _ values: [CGFloat],
        start: Date,
        duration: TimeInterval,
        easing: BigSmallEqualEasing
    ) -> BigSmallEqualChannel {
        BigSmallEqualChannel(values: values, start: start, duration: duration, easing: easing)
    }

    func value(at date: Date) -> CGFloat {
        guard let first = values.first, let last = values.last else { return 0 }
        if values.count == 1 || duration <= 0 { return last }
        let elapsed = date.timeIntervalSince(start)
        if elapsed <= 0 { return first }
        if elapsed >= duration { return last }
        let f = easing.value(CGFloat(elapsed / duration))
        if values.count == 2 {
            // A tween follows its easing past the end value (the overshoot).
            return first + (last - first) * f
        }
        let position = f * CGFloat(values.count - 1)
        let index = min(max(Int(position), 0), values.count - 2)
        let local = position - CGFloat(index)
        return values[index] + (values[index + 1] - values[index]) * local
    }

    var finalValue: CGFloat { values.last ?? 0 }

    /// When the animation is over.
    var end: Date {
        values.count > 1 && duration > 0 ? start.addingTimeInterval(duration) : .distantPast
    }
}

/// Where a sign button is drawn: moved from its home by (x, y) points, scaled and turned (degrees).
struct BigSmallEqualPose: Hashable, Sendable {
    var x: CGFloat = 0
    var y: CGFloat = 0
    var scale: CGFloat = 1
    var rotation: CGFloat = 0
}

/// A sign button's four animated values (Android's translation, scale and rotation of SignButtonView).
struct BigSmallEqualSignMotion: Hashable, Sendable {
    var x: BigSmallEqualChannel = .fixed(0)
    var y: BigSmallEqualChannel = .fixed(0)
    var scale: BigSmallEqualChannel = .fixed(1)
    var rotation: BigSmallEqualChannel = .fixed(0)

    func pose(at date: Date) -> BigSmallEqualPose {
        BigSmallEqualPose(x: x.value(at: date), y: y.value(at: date), scale: scale.value(at: date), rotation: rotation.value(at: date))
    }

    var end: Date { max(max(x.end, y.end), max(scale.end, rotation.end)) }

    static func at(_ pose: BigSmallEqualPose) -> BigSmallEqualSignMotion {
        BigSmallEqualSignMotion(x: .fixed(pose.x), y: .fixed(pose.y), scale: .fixed(pose.scale), rotation: .fixed(pose.rotation))
    }
}
