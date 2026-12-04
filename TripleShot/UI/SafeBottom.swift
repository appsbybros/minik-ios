import Foundation

// Port of ui/SafeBottom.kt (Android b0a04a9, new in 2951792), statement by statement.
// Kotlin `object SafeBottom` -> an enum with static members. Values are Android pixels from the window's bottom edge:
// on iOS AViewRoot builds the window insets from the safe area (navigation bar = the home indicator's band at the
// bottom of the safe area) and the keyboard's overlap (ime), AInsets.swift, so the same numbers arrive here. Swift API:
// the Kotlin parameter names are the labels; the unlabelled forms forward to them (Kotlin positional calls).

/**
 * How much room a screen keeps free at its bottom edge, so that nothing of the game sits under the system navigation
 * (the 3-button bar or the gesture handle), a bottom cutout or the keyboard (lead, 2026-12-04: the "More below" strip
 * was under the 3-button bar; the keyboard covered the Room code field). All values are pixels from the window's
 * bottom edge, as Android's window insets give them. Pure, so the iOS port can copy it.
 */
enum SafeBottom {
    /**
     * Under a menu that scrolls (with its "More below" strip): above the navigation and a bottom cutout, and above the
     * keyboard while it is open. The keyboard's height already counts the navigation under it.
     */
    static func menu(navigation: Int, cutout: Int, keyboard: Int) -> Int {
        return max(navigation, cutout, keyboard, 0)
    }

    static func menu(_ navigation: Int, _ cutout: Int, _ keyboard: Int) -> Int {
        return menu(navigation: navigation, cutout: cutout, keyboard: keyboard)
    }

    /**
     * Under the decorations that stand on the bottom edge (the two players and the ball that comes to rest there):
     * above the navigation and a bottom cutout. The keyboard covers them only while it is open, so they do not jump.
     */
    static func decorations(navigation: Int, cutout: Int) -> Int {
        return max(navigation, cutout, 0)
    }

    static func decorations(_ navigation: Int, _ cutout: Int) -> Int {
        return decorations(navigation: navigation, cutout: cutout)
    }

    /** For a screen that already keeps [bars] free at the bottom: the extra room the open keyboard needs. */
    static func keyboardBeyond(bars: Int, keyboard: Int) -> Int {
        return max(0, keyboard - bars)
    }

    static func keyboardBeyond(_ bars: Int, _ keyboard: Int) -> Int {
        return keyboardBeyond(bars: bars, keyboard: keyboard)
    }
}
