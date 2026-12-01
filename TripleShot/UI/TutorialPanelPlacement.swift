import Foundation

/// Port of `ui/TutorialPanelPlacement.kt` (Android f5bc7f9), statement by statement.
///
/// Kotlin `internal object` -> an enum with static members; the data classes are Hashable structs (`width` and
/// `height` are computed); the memberwise / positional initialisers keep the Kotlin parameter order. The `needed`
/// lambda is the last parameter, so a Kotlin trailing lambda stays a Swift trailing closure.

/**
 * Where the tutorial panel stands while the player aims and shoots (the question card is hidden then).
 *
 * The court view reports the rectangle it draws the player, the basket, the ball's path and the answer spots in;
 * the panel goes into the free band beside that rectangle. Below the action is preferred: the ball rises above
 * the hoop, while the floor in front of the player stays empty. On a wide screen the free space is usually to the
 * left or right of the action instead.
 *
 * Pure geometry in one coordinate space (pixels), so it is unit tested without a device.
 */
enum TutorialPanelPlacement {
    enum Edge: String, KotlinEnum { case TOP, BOTTOM, LEFT, RIGHT }

    struct Box: Hashable, CustomStringConvertible {
        let left: Int
        let top: Int
        let right: Int
        let bottom: Int

        init(left: Int, top: Int, right: Int, bottom: Int) {
            self.left = left
            self.top = top
            self.right = right
            self.bottom = bottom
        }

        /// Kotlin positional constructor `Box(left, top, right, bottom)`.
        init(_ left: Int, _ top: Int, _ right: Int, _ bottom: Int) {
            self.init(left: left, top: top, right: right, bottom: bottom)
        }

        var width: Int { return right - left }
        var height: Int { return bottom - top }

        /// Kotlin data-class `toString()`.
        var description: String { return "Box(left=\(left), top=\(top), right=\(right), bottom=\(bottom))" }
    }

    struct Dock: Hashable {
        let edge: Edge
        let band: Box

        init(edge: Edge, band: Box) {
            self.edge = edge
            self.band = band
        }

        /// Kotlin positional constructor `Dock(edge, band)`.
        init(_ edge: Edge, _ band: Box) {
            self.init(edge: edge, band: band)
        }
    }

    /**
     * @param safe where the panel may be at all: under the HUD, above bottom bars and buttons
     * @param action what the court draws for this shot; null before the first framed frame
     * @param gap clear space kept between the panel and the action
     * @param wide wider-than-tall screen, where side bands are considered too
     * @param minSideWidth narrowest side band that is used
     * @param current the edge in use now; kept while the panel still fits there, so it does not jump around
     * @param needed panel height needed in the given dock (its width can differ from dock to dock)
     */
    static func choose(
        safe: Box,
        action: Box?,
        gap: Int,
        wide: Bool,
        minSideWidth: Int,
        current: Edge?,
        needed: (Dock) -> Int
    ) -> Dock {
        guard let action = action else { return Dock(.BOTTOM, safe) }
        func clampY(_ y: Int) -> Int { return y.coerceIn(safe.top, safe.bottom) }
        func clampX(_ x: Int) -> Int { return x.coerceIn(safe.left, safe.right) }
        let bottom = Dock(.BOTTOM, Box(safe.left, clampY(action.bottom + gap), safe.right, safe.bottom))
        let top = Dock(.TOP, Box(safe.left, safe.top, safe.right, clampY(action.top - gap)))
        let right = Dock(.RIGHT, Box(clampX(action.right + gap), safe.top, safe.right, safe.bottom))
        let left = Dock(.LEFT, Box(safe.left, safe.top, clampX(action.left - gap), safe.bottom))

        let candidates = (wide ? [bottom, top, right, left] : [bottom, top]).filter { dock in
            dock.band.height > 0 && dock.band.width > 0 &&
                (dock.edge == .TOP || dock.edge == .BOTTOM || dock.band.width >= minSideWidth)
        }
        // Kotlin `HashMap.getOrPut`: `needed` runs at most once per edge.
        var need: [Edge: Int] = [:]
        func neededFor(_ dock: Dock) -> Int {
            if let known = need[dock.edge] { return known }
            let value = needed(dock)
            need[dock.edge] = value
            return value
        }
        func fits(_ dock: Dock) -> Bool { return dock.band.height >= neededFor(dock) }

        if let kept = candidates.first(where: { $0.edge == current && fits($0) }) { return kept }
        if let first = candidates.first(where: { fits($0) }) { return first }
        // Nothing fits whole: the band that shows the largest share of the panel (its text scrolls there).
        // Kotlin `maxByOrNull`: the first of equal maxima.
        var best: Dock? = nil
        var bestShare: Float = 0
        for dock in candidates {
            let share = Float(dock.band.height) / Float(neededFor(dock).coerceAtLeast(1))
            if best == nil || share > bestShare {
                best = dock
                bestShare = share
            }
        }
        return best ?? Dock(.BOTTOM, Box(safe.left, safe.bottom, safe.right, safe.bottom))
    }

    /// Kotlin positional call form `TutorialPanelPlacement.choose(safe, action, gap, wide, minSideWidth, current) { ... }`.
    static func choose(
        _ safe: Box,
        _ action: Box?,
        _ gap: Int,
        _ wide: Bool,
        _ minSideWidth: Int,
        _ current: Edge?,
        _ needed: (Dock) -> Int
    ) -> Dock {
        return choose(safe: safe, action: action, gap: gap, wide: wide, minSideWidth: minSideWidth, current: current,
                      needed: needed)
    }
}
