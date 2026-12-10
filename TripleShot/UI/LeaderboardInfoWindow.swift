import Foundation

/// Port of `ui/LeaderboardInfoWindow.kt` (Android 01d5c69; new in aada212), statement by statement (Kotlin lines 1-103).
/// Android dc8aec4 changed only the comment below: the leaderboard's (i) opens the window at any time through `show`.
///
/// Kotlin `internal object LeaderboardInfoWindow` -> an enum with static members. `Context` is AContext (its
/// `getSharedPreferences` / `getString`); the window is ShootingControlsWindow's `frame` (ADialog in a rounded card),
/// its `body`, `button` and `addButtons`, as on Android. `CheckBox(context)` is ACutOutCheckBox (AKitAdditionsIUI.swift):
/// AndroidKit's framework CheckBox with its check mark cut out of the box in the window card's colour (#FFFDF8,
/// ShootingControlsWindow.frame), as Android's mark shows the window through it. `ContextCompat.getColor(context, id)` is
/// `ContextCompat_getColor(id)`. Prefs: the file "triple_shot_leaderboard", key "hideNumbersInfo", as on Android.
/// Memory (ARC): the X and "Got it" hold the dialog weakly. ADialog posts its dismiss listener after it has let go of
/// its views, so the box's state is kept in a shared cell (`KRef`) that its checked listener updates; the dismiss
/// listener saves that cell, which is what the Kotlin `dontShow.isChecked` reads (no view and no cycle is held). Swift
/// API: the Kotlin parameter names are the labels; the positional forms forward to them.

/**
 * What the leaderboard's numbers mean (owner 2026-12-09, item 5.2: "nobody understands the basketball and brain icons
 * and their numbers"). Opens with the leaderboard until "Don't show this again" is ticked, and from the (i) beside the
 * leaderboard's title at any time (owner 2026-12-10), with the box showing the saved choice; the choice is saved when
 * the window closes, whichever way it is closed (X, Got it, Back or a tap outside). The game's window style
 * (ShootingControlsWindow's frame), one window at a time (oneOpenDialog), the shared X in its corner.
 *
 * The numbers: "pts" is a player's best score in one ranked game (the 60-second Shooting Challenge), \u{1F3C0} the most
 * baskets in a row and \u{1F9E0} the most correct answers in a row, both from the same ranked games
 * (TripleShotFirebaseRepository.saveLeaderboardBest, TripleShotGameConfig.isRanked).
 */
enum LeaderboardInfoWindow {
    private static let PREFS = "triple_shot_leaderboard"
    private static let KEY_HIDE = "hideNumbersInfo"
    private static let openWindow = oneOpenDialog()

    /// ShootingControlsWindow.frame's card colour, which shows through the ticked box's check mark.
    private static let WINDOW_CARD = AColor.parseColor("#FFFDF8")

    private static func prefs(context: AContext) -> ASharedPreferences {
        return context.getSharedPreferences(PREFS, MODE_PRIVATE)
    }

    /** "Don't show this again" was ticked. */
    static func hidden(context: AContext) -> Bool {
        return prefs(context: context).getBoolean(KEY_HIDE, false)
    }

    /** Opens the window unless the player asked not to see it again. */
    static func showIfWanted(context: AContext) {
        if !hidden(context: context) { show(context: context) }
    }

    static func show(context: AContext) {
        if !openWindow.mayOpen() { return }
        let dp = { (v: Int) -> Int in ShootingControlsWindow.dp(context, v) }
        let frame = ShootingControlsWindow.frame(context: context, title: context.getString(R.string.minik_swish_leaderboard_info_title))
        let c = frame.content
        let dialog = frame.dialog

        // The shared X, in the window's top corner (TripleShotControls.keepInCorner), above the title.
        let closeLabel = context.getString(R.string.minik_swish_progress_back)
        let close = TripleShotButton()
        close.setOnClickListener { [weak dialog] _ in dialog?.dismiss() }
        let closeRow = ALinearLayout()
        closeRow.gravity = AGravity.END | AGravity.CENTER_VERTICAL
        closeRow.addView(close, ALinearLayout.LayoutParams(dp(52), dp(52)))
        TripleShotControls.icon(button: close, kind: "close", label: closeLabel)
        close.setTag("fixed-close")
        c.addView(closeRow, 0, ALinearLayout.LayoutParams(-1, -2))
        TripleShotControls.keepInCorner(button: close)

        c.addView(ShootingControlsWindow.body(context: context, text: context.getString(R.string.minik_swish_leaderboard_info_intro), top: 0))
        // ContextCompat.getColor(context, R.color.triple_shot_green)
        let green = ContextCompat_getColor(R.color.triple_shot_green)
        c.addView(row(context: context, badge: context.getString(R.string.minik_swish_leaderboard_info_points_badge), badgeColor: green,
                      words: context.getString(R.string.minik_swish_leaderboard_info_points)))
        c.addView(row(context: context, badge: "\u{1F3C0}", badgeColor: green, words: context.getString(R.string.minik_swish_leaderboard_info_baskets)))
        c.addView(row(context: context, badge: "\u{1F9E0}", badgeColor: green, words: context.getString(R.string.minik_swish_leaderboard_info_answers)))
        c.addView(ShootingControlsWindow.body(context: context, text: context.getString(R.string.minik_swish_leaderboard_info_tabs), size: 15, top: 12))

        let dontShow = ACutOutCheckBox()
        dontShow.cutOutColor = WINDOW_CARD
        dontShow.text = context.getString(R.string.minik_swish_leaderboard_info_dont_show)
        dontShow.textSize = 16
        dontShow.isChecked = hidden(context: context)
        dontShow.minHeight = dp(48)
        dontShow.gravity = AGravity.START | AGravity.CENTER_VERTICAL
        dontShow.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        let dontShowParams = ALinearLayout.LayoutParams(-2, -2)
        dontShowParams.topMargin = dp(10)
        c.addView(dontShow, dontShowParams)

        ShootingControlsWindow.addButtons(frame: frame, context: context,
            ShootingControlsWindow.button(context: context, label: context.getString(R.string.minik_swish_controls_got_it), strong: true) { [weak dialog] in
                dialog?.dismiss()
            })
        dialog.setCanceledOnTouchOutside(true)
        // `setOnDismissListener { prefs(context).edit().putBoolean(KEY_HIDE, dontShow.isChecked).apply() }`: ADialog runs
        // the listener after it has let go of its views, so the box's state is kept in a shared cell that follows it.
        let ticked = KRef(dontShow.isChecked)
        dontShow.setOnCheckedChangeListener { _, isChecked in ticked.value = isChecked }
        dialog.setOnDismissListener { _ in
            prefs(context: context).edit().putBoolean(KEY_HIDE, ticked.value).apply()
        }
        dialog.show()
        openWindow.opened(dialog)
    }

    /** One number explained: its sign ("pts", \u{1F3C0}, \u{1F9E0}) at the reading edge, the words beside it, both centred up and down. */
    private static func row(context: AContext, badge: String, badgeColor: Int, words: String) -> AView {
        let dp = { (v: Int) -> Int in ShootingControlsWindow.dp(context, v) }
        let line = ALinearLayout()
        line.orientation = ALinearLayout.HORIZONTAL
        line.gravity = AGravity.CENTER_VERTICAL
        line.setPadding(0, dp(8), 0, 0)
        let sign = ATextView()
        sign.text = badge
        sign.textSize = 20
        sign.setTypeface(sign.typeface, ATypeface.BOLD)
        sign.setTextColor(badgeColor)
        sign.gravity = AGravity.CENTER
        sign.includeFontPadding = false
        line.addView(sign, ALinearLayout.LayoutParams(dp(52), -2))
        let text = ShootingControlsWindow.body(context: context, text: words, size: 16, top: 0)
        text.gravity = AGravity.START | AGravity.CENTER_VERTICAL
        let textParams = ALinearLayout.LayoutParams(0, -2, 1)
        textParams.marginStart = dp(8)
        line.addView(text, textParams)
        return line
    }

    // Kotlin positional call forms.
    static func hidden(_ context: AContext) -> Bool { return hidden(context: context) }
    static func showIfWanted(_ context: AContext) { showIfWanted(context: context) }
    static func show(_ context: AContext) { show(context: context) }
}
