import Foundation

/// Port of `ui/ShootingControlsWindow.kt` (Android 26e145b, new in 6aeefb4; f7aaf84 adds the step-by-step button),
/// statement by statement (Kotlin lines 1-321).
///
/// Android aada212 (review of 2026-12-09): `dp`, `Frame`, `frame`, `body`, `button` and `addButtons` are internal, so
/// the leaderboard's numbers window (ui/LeaderboardInfoWindow) is built in the same window style. `INK` is internal
/// too here (still private in Kotlin), because `body`'s default text colour names it.
///
/// Kotlin `internal object ShootingControlsWindow` -> an enum with static members. `Context` is AContext (its
/// `getSharedPreferences` / `getString`), `Dialog(context)` is ADialog, `RadioGroup` / `RadioButton` are AndroidKit's
/// ARadioGroup / ARadioButton (AKitAdditionsScreensF.swift), `SpannableStringBuilder` is the finished text in an
/// ASpannableString with the same spans on the same ranges (flags 0: the bold title span does not grow over the
/// appended line). The view `ShootingControlsDemoView(context, kind)` is `ShootingControlsDemoView(kind:)` (AndroidKit
/// views take no context). The ScrollView subclass of `frame` is `WindowScroll` (a Swift local class cannot capture the
/// function's locals): it measures the button row at the window's width (the function's local `width`, which is what
/// the Kotlin name resolves to there) and keeps the text above it. Swift API: the Kotlin parameter names are the labels;
/// the positional forms the Kotlin calls use forward to them.
///
/// Memory (ARC): the windows' buttons, radio rows and listeners hold the dialog weakly (a showing dialog is held by its
/// activity), never the `Frame`, so a closed window and its view tree are freed; the Kotlin lambdas hold them strongly
/// and the JVM collects the cycle. Behaviour is unchanged.

/**
 * The shooting games' controls window and the controls choice (owner 2026-12-04, item 7: "It should show a popup
 * explaining it, and a way to change it. Also it should be changeable from settings"). The rules and the saved names
 * are in game/ShootingControls; this file only builds the windows.
 *
 * "How to shoot" opens by itself the first time each shooting game is played, and from the game's "How to shoot"
 * button: a moving picture, the steps for touch, what phone motion adds (or that it is off), HORSE's spot and shot
 * style, "Got it" and "Change controls". The choice window (also in Settings) picks touch and phone motion, or touch
 * only, for every shooting game.
 */
enum ShootingControlsWindow {
    private static func prefs(context: AContext) -> ASharedPreferences {
        return context.getSharedPreferences(ShootingControls.PREFS, MODE_PRIVATE)
    }

    static func method(context: AContext) -> ShootingControls.Method {
        return ShootingControls.fromSaved(prefs(context: context).getString(ShootingControls.PREF_METHOD, nil))
    }

    /// Kotlin positional call form `ShootingControlsWindow.method(context)`.
    static func method(_ context: AContext) -> ShootingControls.Method {
        return method(context: context)
    }

    static func saveMethod(context: AContext, method: ShootingControls.Method) {
        prefs(context: context).edit().putString(ShootingControls.PREF_METHOD, method.saved).apply()
    }

    static func seenGames(context: AContext) -> Set<ShootingControls.Game> {
        let p = prefs(context: context)
        return Set(ShootingControls.Game.allCases.filter { p.getBoolean($0.seenKey, false) })
    }

    /// Kotlin positional call form `ShootingControlsWindow.seenGames(context)`.
    static func seenGames(_ context: AContext) -> Set<ShootingControls.Game> {
        return seenGames(context: context)
    }

    static func markSeen(context: AContext, game: ShootingControls.Game) {
        prefs(context: context).edit().putBoolean(game.seenKey, true).apply()
    }

    static func methodName(context: AContext, method: ShootingControls.Method) -> String {
        return context.getString(
            method == ShootingControls.Method.TOUCH_AND_MOTION
                ? R.string.minik_swish_controls_method_motion : R.string.minik_swish_controls_method_touch
        )
    }

    /// Kotlin positional call form `ShootingControlsWindow.methodName(context, method)`.
    static func methodName(_ context: AContext, _ method: ShootingControls.Method) -> String {
        return methodName(context: context, method: method)
    }

    /** HORSE's shot style: [jump] is the current choice; [onChange] saves and applies a new one. */
    final class HorseStyle {
        let jump: Bool
        let onChange: (Bool) -> Void

        init(jump: Bool, onChange: @escaping (Bool) -> Void) {
            self.jump = jump
            self.onChange = onChange
        }

        /// Kotlin positional constructor `HorseStyle(jump, onChange)` / `HorseStyle(jump) { ... }`.
        convenience init(_ jump: Bool, _ onChange: @escaping (Bool) -> Void) {
            self.init(jump: jump, onChange: onChange)
        }
    }

    private static let openWindow = oneOpenDialog()

    static let INK = argbInt(0xFF13242D)
    private static let SOFT_INK = argbInt(0xFF46555F)
    private static let STRONG_GREEN = argbInt(0xFF087E69)
    private static let PALE_BLUE = argbInt(0xFFB8D9FF)

    /// Kotlin `(v * density).toInt()`: Int * Float is a Float product, truncated.
    static func dp(_ context: AContext, _ v: Int) -> Int {
        return (v.toFloat() * context.resources.displayMetrics.density).toInt()
    }

    /** A rounded window like the game's other windows (TripleShotBotMatchSetupDialog), content scrolling inside. */
    final class Frame {
        let dialog: ADialog
        let content: ALinearLayout
        let buttons: ALinearLayout

        init(dialog: ADialog, content: ALinearLayout, buttons: ALinearLayout) {
            self.dialog = dialog
            self.content = content
            self.buttons = buttons
        }
    }

    /// Kotlin `object : ScrollView(context) { override fun onMeasure(...) }` of `frame`: the text scrolls when the
    /// window would be taller than the screen allows; the buttons always show.
    private final class WindowScroll: AScrollView {
        var measuredButtons: ALinearLayout? = nil
        var windowWidth = 0
        var maxHeight = 0
        var minRoom = 0

        override func onMeasure(_ widthMeasureSpec: Int, _ heightMeasureSpec: Int) {
            guard let buttons = measuredButtons else {
                super.onMeasure(widthMeasureSpec, heightMeasureSpec)
                return
            }
            buttons.measure(AMeasureSpec.makeMeasureSpec(windowWidth, AMeasureSpec.EXACTLY), AMeasureSpec.UNSPECIFIED)
            let room = (maxHeight - buttons.measuredHeight).coerceAtLeast(minRoom)
            super.onMeasure(widthMeasureSpec, AMeasureSpec.makeMeasureSpec(room, AMeasureSpec.AT_MOST))
        }
    }

    static func frame(context: AContext, title: String) -> Frame {
        let dialog = ADialog(context)
        dialog.requestWindowFeature(AWindow.FEATURE_NO_TITLE)
        let dm = context.resources.displayMetrics
        let width = FamilyReadingPanel.contentWidth(context: context, available: (dm.widthPixels.toFloat() * Float(0.92)).toInt())
        let maxHeight = (dm.heightPixels.toFloat() * Float(0.88)).toInt()
        let card = SkyMaterialCardView()
        card.radius = dp(context, 26).toFloat()
        card.cardElevation = dp(context, 10).toFloat()
        card.setCardBackgroundColor(AColor.parseColor("#FFFDF8"))
        card.strokeColor = AColor.parseColor("#E4DED0")
        card.strokeWidth = dp(context, 1)
        FamilySkyUi.watch(root: card)
        TripleShotControls.watch(root: card)
        let shell = ALinearLayout()
        shell.orientation = ALinearLayout.VERTICAL
        card.addView(shell, AViewGroup.LayoutParams(-1, -2))
        let buttons = ALinearLayout()
        buttons.orientation = ALinearLayout.HORIZONTAL
        buttons.gravity = AGravity.CENTER_VERTICAL
        buttons.setPadding(dp(context, 16), dp(context, 10), dp(context, 16), dp(context, 16))
        // The text scrolls when the window would be taller than the screen allows; the buttons always show.
        let scroll = WindowScroll()
        scroll.measuredButtons = buttons
        scroll.windowWidth = width
        scroll.maxHeight = maxHeight
        scroll.minRoom = dp(context, 120)
        scroll.overScrollMode = AView.OVER_SCROLL_NEVER
        scroll.isVerticalScrollBarEnabled = true
        let content = ALinearLayout()
        content.orientation = ALinearLayout.VERTICAL
        content.setPadding(dp(context, 18), dp(context, 16), dp(context, 18), dp(context, 4))
        scroll.addView(content, AViewGroup.LayoutParams(-1, -2))
        shell.addView(scroll, ALinearLayout.LayoutParams(-1, -2))
        shell.addView(buttons, ALinearLayout.LayoutParams(-1, -2))
        let titleView = ATextView()
        titleView.text = title
        titleView.textSize = 23
        titleView.setTypeface(titleView.typeface, ATypeface.BOLD)
        titleView.setTextColor(INK)
        titleView.gravity = AGravity.CENTER_HORIZONTAL
        titleView.setPadding(0, 0, 0, dp(context, 10))
        content.addView(titleView)
        dialog.setContentView(card)
        let dialogWindow: AWindow? = dialog.window
        if let window = dialogWindow {
            window.setBackgroundDrawable(AColorDrawable(AColor.TRANSPARENT))
            window.setDimAmount(0.58)
            let attributes = window.attributes
            attributes.width = width
            attributes.height = AViewGroup.LayoutParams.WRAP_CONTENT
            attributes.windowAnimations = 0
            window.attributes = attributes
        }
        dialog.setOnShowListener { [weak dialog] _ in
            let shownWindow: AWindow? = dialog?.window
            if let window = shownWindow {
                window.setBackgroundDrawable(AColorDrawable(AColor.TRANSPARENT))
                window.addFlags(AWindowManager.LayoutParams.FLAG_DIM_BEHIND)
                window.setDimAmount(0.58)
                window.setLayout(width, AViewGroup.LayoutParams.WRAP_CONTENT)
            }
        }
        return Frame(dialog: dialog, content: content, buttons: buttons)
    }

    static func body(context: AContext, text: String, size: Float = 16, color: Int = ShootingControlsWindow.INK,
                     top: Int = 6) -> ATextView {
        let view = ATextView()
        view.text = text
        view.textSize = size
        view.setTextColor(color)
        // Instructions start at the reading side (left in English, right in Hebrew).
        view.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        view.setPadding(0, dp(context, top), 0, 0)
        view.setLineSpacing(0, 1.08)
        return view
    }

    static func button(context: AContext, label: String, strong: Bool, onClick: @escaping () -> Void) -> TripleShotButton {
        let view = TripleShotButton()
        view.text = label
        view.isAllCaps = false
        view.textSize = 15
        view.maxLines = 2
        view.setCornerRadius(dp(context, 16))
        if strong { view.setTypeface(view.typeface, ATypeface.BOLD) }
        view.setBackgroundTintList(AColorStateList.valueOf(strong ? STRONG_GREEN : PALE_BLUE))
        view.setTextColor(strong ? AColor.WHITE : INK)
        view.setPadding(dp(context, 8), view.paddingTop, dp(context, 8), view.paddingBottom)
        view.setOnClickListener { _ in onClick() }
        return view
    }

    static func addButtons(frame: Frame, context: AContext, _ buttons: TripleShotButton...) {
        for (index, b) in buttons.enumerated() {
            let params = ALinearLayout.LayoutParams(0, dp(context, 56), index == buttons.count - 1 ? Float(1.1) : Float(1))
            if index > 0 { params.marginStart = dp(context, 7) }
            if index < buttons.count - 1 { params.marginEnd = dp(context, 7) }
            frame.buttons.addView(b, params)
        }
    }

    /**
     * "How to shoot". [horse]: also HORSE's spot and, when [horseStyle] is given, its shot style. [stepByStep]: the
     * step-by-step guide on the court, opened from a button under the text. [onMethodChanged] runs when the player picks other
     * controls; the window then opens again with the new explanation. [onClosed] runs once when it is gone for good.
     */
    static func showHelp(
        context: AContext,
        horse: Bool,
        horseStyle: HorseStyle?,
        stepByStep: (() -> Void)?,
        onMethodChanged: @escaping (ShootingControls.Method) -> Void,
        onClosed: @escaping () -> Void
    ) {
        if !openWindow.mayOpen() { return }
        let method = ShootingControlsWindow.method(context: context)
        let frame = ShootingControlsWindow.frame(context: context, title: context.getString(R.string.minik_swish_controls_title))
        let c = frame.content
        let dialog = frame.dialog

        // The moving pictures: dragging, and the phone's tilt and flick when phone motion is on.
        let pictures = ALinearLayout()
        pictures.orientation = ALinearLayout.HORIZONTAL
        func picture(_ kind: ShootingControlsDemoView.Kind, _ caption: AStringRes) {
            let column = ALinearLayout()
            column.orientation = ALinearLayout.VERTICAL
            column.gravity = AGravity.CENTER_HORIZONTAL
            column.addView(ShootingControlsDemoView(kind: kind), ALinearLayout.LayoutParams(-1, -2))
            let captionView = ATextView()
            captionView.text = context.getString(caption)
            captionView.textSize = 14
            captionView.setTypeface(captionView.typeface, ATypeface.BOLD)
            captionView.setTextColor(SOFT_INK)
            captionView.gravity = AGravity.CENTER_HORIZONTAL
            captionView.setPadding(0, dp(context, 4), 0, 0)
            column.addView(captionView, ALinearLayout.LayoutParams(-1, -2))
            let params = ALinearLayout.LayoutParams(0, -2, 1)
            if pictures.childCount > 0 { params.marginStart = dp(context, 10) }
            pictures.addView(column, params)
        }
        picture(ShootingControlsDemoView.Kind.DRAG, R.string.minik_swish_controls_drag_caption)
        if ShootingControls.usesMotion(method) {
            picture(ShootingControlsDemoView.Kind.TILT, R.string.minik_swish_controls_tilt_caption)
        }
        c.addView(pictures, ALinearLayout.LayoutParams(-1, -2))

        if horse {
            let spot = context.getString(R.string.minik_swish_controls_horse_spot) +
                (ShootingControls.usesMotion(method) ? " " + context.getString(R.string.minik_swish_controls_horse_spot_motion) : "")
            c.addView(body(context: context, text: spot, top: 12))
        }
        // HORSE shows no answer letters on the court.
        c.addView(body(context: context, text: context.getString(
            horse ? R.string.minik_swish_controls_step_answer_horse : R.string.minik_swish_controls_step_answer), top: 12))
        c.addView(body(context: context, text: context.getString(R.string.minik_swish_controls_step_aim)))
        c.addView(body(context: context, text: context.getString(R.string.minik_swish_controls_step_arc)))
        c.addView(body(context: context, text: context.getString(R.string.minik_swish_controls_step_shoot)))
        c.addView(body(context: context, text: context.getString(
            ShootingControls.usesMotion(method) ? R.string.minik_swish_controls_motion_on : R.string.minik_swish_controls_motion_off
        ), top: 10))

        if horse, let horseStyle = horseStyle {
            let styleTitle = body(context: context, text: context.getString(R.string.minik_swish_controls_horse_style), size: 16, top: 12)
            styleTitle.setTypeface(styleTitle.typeface, ATypeface.BOLD)
            c.addView(styleTitle)
            c.addView(choiceGroup(context: context,
                                  options: [(context.getString(R.string.minik_swish_controls_horse_arc), nil),
                                            (context.getString(R.string.minik_swish_controls_horse_jump), nil)],
                                  selected: horseStyle.jump ? 1 : 0) { index in horseStyle.onChange(index == 1) })
        }

        c.addView(body(context: context, text: context.getString(R.string.minik_swish_controls_now, methodName(context: context, method: method)),
                       size: 15, color: SOFT_INK, top: 12))
        c.addView(body(context: context, text: context.getString(R.string.minik_swish_controls_again), size: 15, color: SOFT_INK, top: 4))
        if let stepByStep = stepByStep {
            // A real button, not a link (owner 2026-12-04, item 6: navigation is never a link).
            let guide = button(context: context, label: context.getString(R.string.minik_swish_controls_step_by_step), strong: false) { [weak dialog] in
                dialog?.dismiss(); stepByStep()
            }
            let guideParams = ALinearLayout.LayoutParams(-1, dp(context, 52))
            guideParams.topMargin = dp(context, 12)
            c.addView(guide, guideParams)
        }

        var reopening = false
        addButtons(frame: frame, context: context,
            button(context: context, label: context.getString(R.string.minik_swish_controls_change), strong: false) { [weak dialog] in
                reopening = true
                dialog?.dismiss()
                showChooser(context: context, onChosen: { chosen in
                    onMethodChanged(chosen)
                }, onClosed: {
                    showHelp(context: context, horse: horse,
                             horseStyle: horseStyle.map { HorseStyle(jump: ShootingControlsWindow.horseJump(context: context), onChange: $0.onChange) },
                             stepByStep: stepByStep, onMethodChanged: onMethodChanged, onClosed: onClosed)
                })
            },
            button(context: context, label: context.getString(R.string.minik_swish_controls_got_it), strong: true) { [weak dialog] in
                dialog?.dismiss()
            }
        )
        dialog.setCanceledOnTouchOutside(true)
        dialog.setOnDismissListener { _ in if !reopening { onClosed() } }
        dialog.show()
        openWindow.opened(dialog)
    }

    /** HORSE's saved shot style (HorseShotChoice.PREF_JUMP). */
    static func horseJump(context: AContext) -> Bool {
        return prefs(context: context).getBoolean(HorseShotChoice.PREF_JUMP, false)
    }

    /// Kotlin positional call form `ShootingControlsWindow.horseJump(context)`.
    static func horseJump(_ context: AContext) -> Bool {
        return horseJump(context: context)
    }

    /** Radio rows with a title and an optional line under it; [onPick] runs on a new choice. */
    private static func choiceGroup(context: AContext, options: [(String, String?)], selected: Int,
                                    onPick: @escaping (Int) -> Void) -> ARadioGroup {
        let group = ARadioGroup()
        group.orientation = ARadioGroup.VERTICAL
        group.setPadding(0, dp(context, 4), 0, 0)
        // Kotlin `var current = selected`, shared by every row's listener.
        let current = KRef(selected)
        for (index, option) in options.enumerated() {
            let (title, line) = option
            let radio = ARadioButton()
            // View.generateViewId() (AndroidKit view ids are strings).
            radio.viewId = "\(AView.generateViewId())"
            // SpannableStringBuilder(title), bold over the title; "\n" + line at 0.88 size in SOFT_INK.
            var full = title
            var lineStart = -1
            if let line = line {
                lineStart = full.length + 1
                full += "\n" + line
            }
            let label = ASpannableString(full)
            label.setSpan(AStyleSpan(ATypeface.BOLD), 0, title.length, 0)
            if lineStart >= 0 {
                label.setSpan(ARelativeSizeSpan(0.88), lineStart, full.length, 0)
                label.setSpan(AForegroundColorSpan(SOFT_INK), lineStart, full.length, 0)
            }
            radio.setText(label)
            radio.textSize = 16
            radio.setTextColor(INK)
            radio.buttonTintList = AColorStateList.valueOf(STRONG_GREEN)
            radio.minHeight = dp(context, 52)
            radio.setPaddingRelative(dp(context, 8), dp(context, 8), 0, dp(context, 8))
            radio.isChecked = index == selected
            group.addView(radio, ALinearLayout.LayoutParams(-1, -2))
            radio.setOnCheckedChangeListener { _, checked in
                if checked && index != current.value { current.value = index; onPick(index) }
            }
        }
        return group
    }

    /** The controls choice, for every shooting game. [onChosen] runs with a new choice (already saved). */
    static func showChooser(context: AContext, onChosen: @escaping (ShootingControls.Method) -> Void,
                            onClosed: @escaping () -> Void = {}) {
        if !openWindow.mayOpen() { return }
        let current = method(context: context)
        let frame = ShootingControlsWindow.frame(context: context, title: context.getString(R.string.minik_swish_controls_choose_title))
        let dialog = frame.dialog
        frame.content.addView(body(context: context, text: context.getString(R.string.minik_swish_controls_choose_body),
                                   size: 15, color: SOFT_INK, top: 0))
        let methods = [ShootingControls.Method.TOUCH_AND_MOTION, ShootingControls.Method.TOUCH_ONLY]
        // Kotlin `var picked = current`, shared by the radio rows and Save.
        let picked = KRef(current)
        frame.content.addView(choiceGroup(context: context, options: [
            (context.getString(R.string.minik_swish_controls_method_motion), context.getString(R.string.minik_swish_controls_method_motion_desc)),
            (context.getString(R.string.minik_swish_controls_method_touch), context.getString(R.string.minik_swish_controls_method_touch_desc))
        ], selected: methods.firstIndex(of: current) ?? -1) { index in picked.value = methods[index] })
        addButtons(frame: frame, context: context,
            button(context: context, label: context.getString(android.R.string.cancel), strong: false) { [weak dialog] in
                dialog?.dismiss()
            },
            button(context: context, label: context.getString(R.string.minik_swish_controls_save), strong: true) { [weak dialog] in
                if picked.value != current {
                    saveMethod(context: context, method: picked.value)
                    onChosen(picked.value)
                }
                dialog?.dismiss()
            }
        )
        dialog.setCanceledOnTouchOutside(true)
        dialog.setOnDismissListener { _ in onClosed() }
        dialog.show()
        openWindow.opened(dialog)
    }
}
