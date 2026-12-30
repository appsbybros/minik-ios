import Foundation

/// Port of `agents/AgentCodeDialog.kt` (Android Basketball), statement by statement.
///
/// "Have a referral code?" (the No ads window, after the grown-ups' step): the parent types the code of whoever
/// recommended the game, the app checks it with `referrers` and saves it ([AgentReferrals.saveTypedCode]). Each answer
/// says its real cause (not found, offline, could not check) in the error colour; a saved code says thank you and the
/// window closes with Close. The game works the same with or without a code. The same kind of window as "I have a
/// code" (CodeEntryDialog). [onSaved] runs once a code is saved.
///
/// iOS: as CodeEntryDialog, Android's `FamilyButtonAlignment.centerOnFace(button)` is not called: TripleShotButton
/// itself draws its letters centred on the raised face (ui-rules 1).
enum AgentCodeDialog {
    private static let TIMEOUT_MILLIS: Int64 = 20_000

    /** Kotlin's local `var checking` and `var timeout`. */
    private final class State {
        var checking = false
        var timeout: ARunnable? = nil
    }

    @discardableResult
    static func show(_ activity: AActivity, _ onSaved: @escaping () -> Void) -> AAlertDialog {
        let d = activity.resources.displayMetrics.density
        func dp(_ v: Int) -> Int { return (Float(v) * d).toInt() }
        let ink = argbInt(0xff17364a)
        let errorInk = argbInt(0xffc62828)
        let main = AHandler(ALooper.getMainLooper())
        let body = ALinearLayout()
        body.orientation = ALinearLayout.VERTICAL
        body.setPadding(dp(24), dp(20), dp(24), dp(20))
        body.layoutDirection = activity.resources.configuration.layoutDirection
        let card = AGradientDrawable()
        card.setColor(argbInt(0xfff7fbff))
        card.cornerRadius = Float(dp(24))
        body.background = card
        let title = ATextView()
        title.text = activity.getString(R.string.agent_code_title)
        title.textSize = 23
        title.setTextColor(ink)
        title.setTypeface(title.typeface, ATypeface.BOLD)
        title.gravity = AGravity.CENTER
        title.setTag("agent-code-title")
        body.addView(title, ALinearLayout.LayoutParams(-1, -2))
        let explain = ATextView()
        explain.text = activity.getString(R.string.agent_code_explain)
        explain.textSize = 16
        explain.setTextColor(ink)
        explain.gravity = AGravity.START
        explain.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        explain.textDirection = AView.TEXT_DIRECTION_LOCALE
        let explainParams = ALinearLayout.LayoutParams(-1, -2)
        explainParams.topMargin = dp(10)
        body.addView(explain, explainParams)
        let input = AEditText()
        input.inputType = AInputType.TYPE_CLASS_TEXT | AInputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        input.imeOptions = AEditorInfo.IME_ACTION_DONE
        input.setTextColor(ink)
        input.textSize = 20
        input.setSingleLine()
        let field = AGradientDrawable()
        field.setColor(AColor.WHITE)
        field.cornerRadius = Float(dp(12))
        field.setStroke(dp(1), argbInt(0xff87a8be))
        input.background = field
        input.setPadding(dp(16), dp(12), dp(16), dp(12))
        input.minHeight = dp(56)
        input.hint = activity.getString(R.string.agent_code_hint)
        input.setHintTextColor(argbInt(0xff52677b))
        input.contentDescription = input.hint
        // Agent codes are Latin letters and digits: written left to right, at the screen's start side.
        input.textDirection = AView.TEXT_DIRECTION_LTR
        input.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        input.gravity = AGravity.CENTER_VERTICAL | AGravity.START
        input.setTag("agent-code-input")
        let inputParams = ALinearLayout.LayoutParams(-1, -2)
        inputParams.topMargin = dp(16)
        body.addView(input, inputParams)
        let answer = ATextView()
        answer.textSize = 16
        answer.setTextColor(ink)
        answer.visibility = AView.GONE
        answer.gravity = AGravity.START | AGravity.CENTER_VERTICAL
        answer.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        answer.textDirection = AView.TEXT_DIRECTION_LOCALE
        answer.setTag("agent-code-answer")
        let answerParams = ALinearLayout.LayoutParams(-1, -2)
        answerParams.topMargin = dp(10)
        body.addView(answer, answerParams)
        let actions = EqualHeightRow()
        actions.gravity = AGravity.CENTER
        let actionsParams = ALinearLayout.LayoutParams(-1, -2)
        actionsParams.topMargin = dp(20)
        body.addView(actions, actionsParams)
        let dialog = AAlertDialog.Builder(activity).setView(body).create()
        func button(_ label: String, _ color: Int) -> TripleShotButton {
            let view = TripleShotButton()
            view.text = label
            view.isAllCaps = false
            view.textSize = 17
            view.minHeight = dp(56)
            view.minimumHeight = dp(56)
            view.maxLines = 3
            view.gravity = AGravity.CENTER
            view.setPadding(dp(12), dp(10), dp(12), dp(10))
            FamilyMenu.style(v: view, color: color)
            return view
        }
        let cancel = button(activity.getString(R.string.no_ads_code_cancel), argbInt(0xffe91e63))
        cancel.setTextColor(AColor.WHITE)
        cancel.setTag("agent-code-cancel")
        let save = button(activity.getString(R.string.agent_code_save), argbInt(0xff58bd8c))
        save.setTag("agent-code-save")
        actions.addView(cancel, ALinearLayout.LayoutParams(0, -2, 1))
        let saveParams = ALinearLayout.LayoutParams(0, -2, 1)
        saveParams.marginStart = dp(16)
        actions.addView(save, saveParams)

        let state = State()
        // The dialog is held by its activity while shown; weak captures avoid a dialog -> view -> listener cycle.
        let say: (String, Bool) -> Void = { [weak answer] text, error in
            guard let answer = answer else { return }
            answer.text = text
            answer.setTextColor(error ? errorInk : ink)
            answer.visibility = AView.VISIBLE
        }
        let ended: () -> Void = { [weak save] in
            state.checking = false
            save?.isEnabled = true
            if let timeout = state.timeout { main.removeCallbacks(timeout) }
            state.timeout = nil
        }
        let saved: () -> Void = { [weak input, weak save, weak cancel] in
            say(activity.getString(R.string.agent_code_saved), false)
            input?.isEnabled = false
            save?.visibility = AView.GONE
            cancel?.text = activity.getString(R.string.no_ads_close)
            onSaved()
        }
        let submit: () -> Void = { [weak dialog, weak input, weak save] in
            guard let input = input else { return }
            if state.checking { return }
            let code = input.text.ktrim()
            if code.isEmpty {
                input.requestFocus()
                return
            }
            state.checking = true
            save?.isEnabled = false
            say(activity.getString(R.string.no_ads_code_checking), false)
            // The server may not answer at all: after a while the parent is told, and can try again.
            let timeout = ARunnable { [weak dialog] in
                guard state.checking, let dialog = dialog, dialog.isShowing else { return }
                ended()
                say(activity.getString(R.string.no_ads_code_failed), true)
            }
            state.timeout = timeout
            _ = main.postDelayed(timeout, TIMEOUT_MILLIS)
            AgentReferrals.saveTypedCode(code) { [weak dialog] result, _ in
                guard let dialog = dialog, !activity.isFinishing, dialog.isShowing else { return }
                let kept = result == .saved || result == .already
                // A late answer after the time-out still counts when the code was saved.
                if !state.checking && !kept { return }
                ended()
                switch result {
                case .saved, .already: saved()
                case .notFound: say(activity.getString(R.string.agent_code_not_found), true)
                case .noConnection: say(activity.getString(R.string.agent_code_no_connection), true)
                case .failed: say(activity.getString(R.string.no_ads_code_failed), true)
                }
            }
        }
        save.setOnClickListener { _ in submit() }
        input.setOnEditorActionListener { _, action, _ in
            if action == AEditorInfo.IME_ACTION_DONE || action == AEditorInfo.IME_ACTION_GO {
                submit()
                return true
            }
            return false
        }
        cancel.setOnClickListener { [weak dialog] _ in dialog?.dismiss() }
        dialog.setOnDismissListener { _ in
            if let timeout = state.timeout { main.removeCallbacks(timeout) }
            state.timeout = nil
        }
        dialog.setCanceledOnTouchOutside(false)
        dialog.show()
        let window: AWindow? = dialog.window
        if let w = window {
            w.setBackgroundDrawable(AColorDrawable(AColor.TRANSPARENT))
            w.setLayout(min(activity.resources.displayMetrics.widthPixels - dp(32), dp(440)), AViewGroup.LayoutParams.WRAP_CONTENT)
            w.setSoftInputMode(AWindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE)
        }
        return dialog
    }
}
