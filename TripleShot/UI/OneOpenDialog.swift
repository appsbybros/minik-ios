import Foundation

// Port of ui/OneOpenDialog.kt (Android 8720cf8, new in 8bb700d), statement by statement.
// Kotlin `internal fun oneOpenDialog(): OneOpenWindow<Dialog>` -> a top-level function returning
// `OneOpenWindow<ADialog>` (an AAlertDialog from `builder.show()` is an ADialog, as Android's AlertDialog is a Dialog).
// Kotlin's private `activityOf(context)` walks `ContextWrapper.baseContext` until it finds the Activity; AndroidKit's
// contexts are the activity itself or an AContextThemeWrapper around one, and `KitContexts.activity` is that same walk
// (nil for any other context, as Kotlin's loop ends at a context that is not a ContextWrapper).
// `Activity.isFinishing` / `isDestroyed` are AActivity's.

/**
 * [OneOpenWindow] for a dialog (owner's report of 2026-12-02 and the Home check that followed: a quick double tap
 * opened the topic picker, the character picker, the play-vs-bot setup, the nickname window and Information &
 * privacy twice). The dialog counts as open while it is showing over a screen that is still alive, so a dialog left
 * behind by a closed screen never blocks the next one.
 */
func oneOpenDialog() -> OneOpenWindow<ADialog> {
    return OneOpenWindow<ADialog> { dialog in
        dialog.isShowing && oneOpenDialogActivityOf(dialog.context).map { !$0.isFinishing && !$0.isDestroyed } != false
    }
}

/// Kotlin `private fun activityOf(context: Context): Activity?`.
private func oneOpenDialogActivityOf(_ context: AContext) -> AActivity? {
    return KitContexts.activity(context)
}
