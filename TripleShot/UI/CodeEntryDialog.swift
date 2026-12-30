import Foundation

/// Port of `ui/CodeEntryDialog.kt` (Android cc31da2), statement by statement.
///
/// "I have a code": the code field, the answer in words that say the real cause (AccessCodeCheck), Cancel and Check
/// code. The same kind of window as the grown-ups' step. [onDone] gets true when the code removed the ads (the access is
/// already saved).
///
/// iOS: Android's `FamilyButtonAlignment.centerOnFace(button)` (newer than this port's family module) is not called:
/// TripleShotButton itself draws its letters centred on the raised face (TripleShotButton.onDraw, ui-rules 1). The
/// texts of the window name no store, so they are the synced strings.
enum CodeEntryDialog {
    /** Whether the window already answered (Kotlin's local `var done`). */
    private final class State {
        var done = false
    }

    @discardableResult
    static func show(_ activity: AActivity, _ onDone: @escaping (Bool) -> Void) -> AAlertDialog {
        let d = activity.resources.displayMetrics.density
        func dp(_ v: Int) -> Int { return (Float(v) * d).toInt() }
        let ink = argbInt(0xff17364a)
        let body = ALinearLayout()
        body.orientation = ALinearLayout.VERTICAL
        body.setPadding(dp(24), dp(20), dp(24), dp(20))
        body.layoutDirection = activity.resources.configuration.layoutDirection
        let card = AGradientDrawable()
        card.setColor(argbInt(0xfff7fbff))
        card.cornerRadius = Float(dp(24))
        body.background = card
        let title = ATextView()
        title.text = activity.getString(R.string.no_ads_code_title)
        title.textSize = 23
        title.setTextColor(ink)
        title.setTypeface(title.typeface, ATypeface.BOLD)
        title.gravity = AGravity.CENTER
        body.addView(title, ALinearLayout.LayoutParams(-1, -2))
        let input = AEditText()
        input.inputType = AInputType.TYPE_CLASS_TEXT | AInputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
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
        input.hint = activity.getString(R.string.no_ads_code_hint)
        input.setHintTextColor(argbInt(0xff52677b))
        input.contentDescription = input.hint
        // Codes are Latin letters and digits: always written left to right, at the screen's start side (the right on
        // a Hebrew screen, with the hint).
        input.textDirection = AView.TEXT_DIRECTION_LTR
        input.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        input.gravity = AGravity.CENTER_VERTICAL | AGravity.START
        input.setTag("no-ads-code-input")
        let inputParams = ALinearLayout.LayoutParams(-1, -2)
        inputParams.topMargin = dp(18)
        body.addView(input, inputParams)
        let answer = ATextView()
        answer.textSize = 16
        answer.setTextColor(ink)
        answer.visibility = AView.GONE
        answer.gravity = AGravity.START | AGravity.CENTER_VERTICAL
        answer.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
        answer.textDirection = AView.TEXT_DIRECTION_LOCALE
        answer.setTag("no-ads-code-answer")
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
        let check = button(activity.getString(R.string.no_ads_code_check), argbInt(0xff58bd8c))
        check.setTag("no-ads-code-check")
        actions.addView(cancel, ALinearLayout.LayoutParams(0, -2, 1))
        let checkParams = ALinearLayout.LayoutParams(0, -2, 1)
        checkParams.marginStart = dp(16)
        actions.addView(check, checkParams)
        let state = State()
        let finish: (Bool) -> Void = { accepted in
            if !state.done {
                state.done = true
                onDone(accepted)
            }
        }
        // The dialog is held by its activity while shown; weak captures avoid a dialog -> view -> listener cycle.
        cancel.setOnClickListener { [weak dialog] _ in
            dialog?.dismiss()
            finish(false)
        }
        dialog.setOnCancelListener { _ in finish(false) }
        check.setOnClickListener { [weak dialog, weak check, weak input, weak answer] _ in
            guard let input = input, let answer = answer else { return }
            let code = input.text.ktrim()
            if code.isEmpty {
                input.requestFocus()
                return
            }
            check?.isEnabled = false
            answer.setTextColor(ink)
            answer.text = activity.getString(R.string.no_ads_code_checking)
            answer.visibility = AView.VISIBLE
            AccessCodeCheck.check(code) { result in
                guard let dialog = dialog, !activity.isFinishing, dialog.isShowing else { return }
                check?.isEnabled = true
                if result.accepted, let receipt = result.receipt {
                    NoAdsAccess.recordCodeAccepted(receipt)
                    dialog.dismiss()
                    finish(true)
                } else {
                    answer.setTextColor(argbInt(0xffc62828))
                    answer.text = activity.getString(AccessCodeCheck.messageRes(result.outcome))
                }
            }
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
