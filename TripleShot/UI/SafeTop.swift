import Foundation

// Port of ui/SafeTop.kt (Android b0a04a9, new in 0b49e58), statement by statement.
// Kotlin `object SafeTop` -> an enum with static members. Values are Android pixels from the window's top edge: on iOS
// AViewRoot builds the window insets from the safe area (status bar = the safe area's top, display cutout = the notch
// sides, AInsets.swift), so the same numbers arrive here. Swift API: the Kotlin parameter names are the labels; the
// unlabelled forms forward to them (Kotlin positional calls).

/**
 * How far a screen's first line sits from the top edge, so that it is never under the status bar or a camera cutout
 * (lead, 2026-12-04: the home title used a fixed 34 dp, which a tall status bar or notch can cover). All values are
 * pixels from the window's top edge, as Android's window insets give them. Pure, so the iOS port can copy it. The
 * bottom edge is SafeBottom.
 */
enum SafeTop {
    /**
     * Top padding of a heading that was designed [designed] from the top of the screen, which leaves room for an
     * ordinary status bar. It keeps that look, and goes [gap] below a taller status bar or cutout.
     */
    static func heading(designed: Int, statusBar: Int, cutout: Int, gap: Int) -> Int {
        return max(designed, max(statusBar, cutout, 0) + gap)
    }

    static func heading(_ designed: Int, _ statusBar: Int, _ cutout: Int, _ gap: Int) -> Int {
        return heading(designed: designed, statusBar: statusBar, cutout: cutout, gap: gap)
    }

    /** Top padding of a page whose own padding [own] was meant to start below the status bar: the bar's room plus it. */
    static func page(own: Int, statusBar: Int, cutout: Int) -> Int {
        return own + max(statusBar, cutout, 0)
    }

    static func page(_ own: Int, _ statusBar: Int, _ cutout: Int) -> Int {
        return page(own: own, statusBar: statusBar, cutout: cutout)
    }
}
