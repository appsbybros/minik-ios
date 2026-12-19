import Foundation

/// Port of `ui/SystemBarRoom.kt` (Android b0a04a9, new in 0b49e58), statement by statement.
///
/// Kotlin `internal fun keepInsideSystemBars(page: View, top: Boolean = true)` is a global function here (labelled
/// form with the Kotlin parameter names, and the positional form the Kotlin calls use). The window insets are
/// AndroidKit's (AInsets.swift): AViewRoot builds them from the iOS safe area, so the status bar is the safe area's
/// top, the navigation bar the home indicator's band at its bottom and the display cutout the notch sides, exactly the
/// mapping `applyGameplayInsets` (GameplayInsets.swift) already uses. Values are Android pixels.
///
/// A full-screen page keeps its own padding and gets the room of the status bar, the system navigation and a camera
/// cutout around it (SafeTop, SafeBottom), so nothing of it starts under them. Unlike applyGameplayInsets it leaves
/// the status bar's icon colour alone. [top] false leaves the top as it is, for a page that already starts with an X
/// row that keeps itself below the status bar (TripleShotControls.keepInCorner).
func keepInsideSystemBars(page: AView, top: Bool = true) {
    let left = page.paddingLeft
    let ownTop = page.paddingTop
    let right = page.paddingRight
    let bottom = page.paddingBottom
    AViewCompat.setOnApplyWindowInsetsListener(page) { view, insets in
        let bars = insets.getInsets(AWindowInsetsCompat.systemBars())
        let cutout = insets.getInsets(AWindowInsetsCompat.displayCutout())
        view.setPadding(left + max(bars.left, cutout.left), top ? SafeTop.page(ownTop, bars.top, cutout.top) : ownTop,
                        right + max(bars.right, cutout.right), bottom + SafeBottom.decorations(bars.bottom, cutout.bottom))
        return insets
    }
    AViewCompat.requestApplyInsets(page)
}

/// Kotlin positional call form `keepInsideSystemBars(page)` / `keepInsideSystemBars(page, top = false)`.
func keepInsideSystemBars(_ page: AView, top: Bool = true) {
    keepInsideSystemBars(page: page, top: top)
}
