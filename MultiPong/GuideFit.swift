import Foundation

// Android GuideDialog.kt `GuideFit` (MinikCrossPong 7a00c49, v36 final QA; final state 1600b08). Pure, shared with Android
// statement by statement; MPXGuideCard (MPXUI.swift) uses it for the landscape guide card's text.

/// Landscape guide cards (v36 final QA: the first card's text was cut mid-line at the fold): the largest text size, from `from`
/// down to `least` in `step`s, at which the text's `height` (points, for a size in points) fits `room`; `least` when none does
/// (the text then scrolls, with a fade at the edge it continues past).
enum GuideFit {
    static func size(_ from: Double, _ least: Double, _ step: Double, _ room: Double, _ height: (Double) -> Double) -> Double {
        var size = from
        while size > least + 1e-3 {
            if height(size) <= room { return size }
            size -= step
        }
        return least
    }
    /// Android `FROM_SP`, `LEAST_SP`, `STEP_SP`.
    static let from = 18.0
    static let least = 14.0
    static let step = 0.5
}
