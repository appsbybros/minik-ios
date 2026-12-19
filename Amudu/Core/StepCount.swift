import Foundation

/// Android `core/StepCount.kt` (3ef1ec6): how many steps a thrower may still take, as shown: one decimal, and no ".0"
/// on whole numbers (owner, 2026-12-18).
enum StepCount {
    static func shown(_ steps: Double) -> String {
        // Kotlin `Math.round(x * 10)`: floor(x * 10 + 0.5).
        let tenths = Int64((max(steps, 0.0) * 10 + 0.5).rounded(.down))
        if tenths % 10 == 0 { return String(tenths / 10) }
        return String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), Double(tenths) / 10.0)
    }
}
