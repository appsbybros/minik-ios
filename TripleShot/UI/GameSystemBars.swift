import Foundation

// Port of ui/GameSystemBars.kt (Android 01d5c69; new in f443b0e), statement by statement (Kotlin lines 1-44). Kotlin
// `internal object GameSystemBars` -> an enum with static members; `Window` is AWindow. The Kotlin parameter names are
// the labels; the positional forms forward to them.
//
// iOS (AndroidKit AActivity.swift): hidden navigation bars are the auto-hidden home indicator (AActivity
// prefersHomeIndicatorAutoHidden = window.isNavigationBarsHidden), and BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE defers the
// bottom edge's system gesture (preferredScreenEdgesDeferringSystemGestures), so a first swipe only shows the home
// indicator, as Android shows its navigation for a moment. The status bar stays. setDecorFitsSystemWindows and the bar
// colours are what Android 15+ does with them under edge-to-edge (AWindow.edgeToEdgeEnforced). `Color.parseColor` is
// AColor.parseColor; `Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q` is always true (AndroidKit models a current
// Android).

/**
 * Android's bars during a match, the same in the team games and in 1-on-1 (owner 2026-12-10: a tablet's taskbar stayed
 * over 1-on-1 while the team games hid it). During play the screen is drawn edge to edge and Android's navigation (the
 * three buttons, the gesture line, a tablet's taskbar) is hidden in portrait and landscape; a swipe from the edge brings
 * it back for a moment. The status bar stays. Leaving the match ([restore]) brings the navigation back for the menus.
 */
enum GameSystemBars {
    static func hideForPlay(window: AWindow) {
        AWindowCompat.setDecorFitsSystemWindows(window, false)
        window.statusBarColor = AColor.TRANSPARENT
        window.navigationBarColor = AColor.TRANSPARENT
        let controller = AWindowCompat.getInsetsController(window, window.decorView)
        controller.isAppearanceLightStatusBars = false
        controller.isAppearanceLightNavigationBars = false
        controller.systemBarsBehavior = AWindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        controller.hide(AWindowInsetsCompat.navigationBars())
        // `Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q`: always true.
        window.isNavigationBarContrastEnforced = false
    }

    static func restore(window: AWindow) {
        AWindowCompat.setDecorFitsSystemWindows(window, true)
        window.navigationBarColor = AColor.parseColor("#101820")
        let controller = AWindowCompat.getInsetsController(window, window.decorView)
        controller.isAppearanceLightStatusBars = false
        controller.isAppearanceLightNavigationBars = false
        controller.show(AWindowInsetsCompat.navigationBars())
        // `Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q`: always true.
        window.isNavigationBarContrastEnforced = false
    }

    // Kotlin positional call forms (`GameSystemBars.hideForPlay(window)`, `window?.let(GameSystemBars::restore)`).
    static func hideForPlay(_ window: AWindow) { hideForPlay(window: window) }
    static func restore(_ window: AWindow) { restore(window: window) }
}
