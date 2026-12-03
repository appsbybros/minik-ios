import Foundation

// Port of ui/ClosePlacement.kt (Android 6b21d6b, new in 3c89b7f), statement by statement.
// Kotlin `object ClosePlacement` -> an enum with static members; its data classes `Box` and `Move` -> Hashable structs
// with the Kotlin property names (memberwise labelled init, plus the positional form the Kotlin calls use).
// `maxOf(Float, Float)` is `kmax`. Swift API: the Kotlin parameter names are the labels; the unlabelled forms forward.

/**
 * Where the X (close) picture of a window or card goes (owner, 2026-12-03: in Settings its top margin looked too
 * big, in the other-apps window its end margin was much bigger than its top margin, "maybe these should be tested
 * in all dialogs"). The X's ink sits as far below the window's top edge as it sits in from the window's end edge
 * (right in English, left in Hebrew). That distance is the window's own side margin, measured from its edge to
 * where its content ends, so the X lines up with the buttons under it.
 *
 * Plain Kotlin on screen coordinates (pixels), so the iOS port can copy it.
 */
enum ClosePlacement {
    /** A rectangle on screen, in pixels. */
    struct Box: Hashable {
        var left: Float
        var top: Float
        var right: Float
        var bottom: Float

        init(left: Float, top: Float, right: Float, bottom: Float) {
            self.left = left
            self.top = top
            self.right = right
            self.bottom = bottom
        }

        /// Kotlin positional constructor `Box(left, top, right, bottom)`.
        init(_ left: Float, _ top: Float, _ right: Float, _ bottom: Float) {
            self.init(left: left, top: top, right: right, bottom: bottom)
        }
    }

    /** How far to move the X: [dx] to the right and [dy] down, in pixels. */
    struct Move: Hashable {
        var dx: Float
        var dy: Float

        init(dx: Float, dy: Float) {
            self.dx = dx
            self.dy = dy
        }

        /// Kotlin positional constructor `Move(dx, dy)`.
        init(_ dx: Float, _ dy: Float) {
            self.init(dx: dx, dy: dy)
        }
    }

    /**
     * [ink] is the X picture as laid out (before any move), [panel] the window's visible edges and [content] the
     * area its content uses (inside the window's side margins). [rtl]: the end is the left side.
     * The margin is the end-side distance from [panel] to [content], never less than [minimum].
     */
    static func move(ink: Box, panel: Box, content: Box, rtl: Bool, minimum: Float) -> Move {
        let margin = kmax(minimum, rtl ? content.left - panel.left : panel.right - content.right)
        let dx = rtl ? (panel.left + margin) - ink.left : (panel.right - margin) - ink.right
        let dy = (panel.top + margin) - ink.top
        return Move(dx, dy)
    }

    static func move(_ ink: Box, _ panel: Box, _ content: Box, _ rtl: Bool, _ minimum: Float) -> Move {
        return move(ink: ink, panel: panel, content: content, rtl: rtl, minimum: minimum)
    }
}
