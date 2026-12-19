import Foundation

// Port of ui/TripleShotQaLayout.kt (Android 6b21d6b, new in 3c89b7f), statement by statement. It is ported because
// TripleShotControls.watch calls it in debug builds.
// Kotlin `internal object TripleShotQaLayout` -> an enum with static members. `BuildConfig.DEBUG` is the Swift DEBUG
// build flag (`debugBuild`, as in QaTapLog); `Log.i` is ALog.i, which also writes in DEBUG builds only. Release builds
// log nothing, as on Android. `IntArray(2).also { v.getLocationOnScreen(it) }` is an inout [Int];
// `javaClass.simpleName` is the Swift type name (AndroidKit's class, e.g. "AButton" where Android says
// "MaterialButton"); a Kotlin string template of null prints "null", so do these lines.

/**
 * Debug builds only: when a window gains focus, logs (tag TRIPLE_UI) every visible button's painted face and text
 * colour, and every X's picture and window edges, so a screenshot can be checked against rule 1 (letters in the
 * middle of the face) and the X rule (equal top and end margins) without guessing the faces from pixels.
 * Release builds log nothing.
 */
enum TripleShotQaLayout {
    static let TAG = "TRIPLE_UI"

    /// `BuildConfig.DEBUG`.
    static var debugBuild: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    static func log(root: AView) {
        if !debugBuild || !root.isAttachedToWindow { return }
        ALog.i(TAG, "window \(String(describing: type(of: root))) \(root.width)x\(root.height)")
        visit(view: root)
    }

    static func log(_ root: AView) { log(root: root) }

    private static func visit(view: AView) {
        if !view.isShown { return }
        if let button = view as? AButton, button.width > 0 { describe(button: button) }
        if let group = view as? AViewGroup { for i in kuntil(0, group.childCount) { visit(view: group.getChildAt(i)!) } }
    }

    /// A Kotlin string template of a nullable value: "null" for nil.
    private static func shown(_ value: Int?) -> String {
        guard let value = value else { return "null" }
        return String(value)
    }

    private static func describe(button: AButton) {
        var at = [0, 0]
        button.getLocationOnScreen(&at)
        // `button.text?.toString()?.takeIf { it.isNotBlank() } ?: "[${button.contentDescription}]"`
        let name = !button.text.kotlinIsBlank ? button.text : "[\(button.contentDescription ?? "null")]"
        if button.text.isEmpty {
            if TripleShotControls.closeKind(button: button) {
                let ink = TripleShotControls.closeInk(button: button)
                let moved = ARectF(ink.left + button.translationX, ink.top + button.translationY,
                                   ink.right + button.translationX, ink.bottom + button.translationY)
                let column: AView? = button.parentGroup?.parentGroup
                let frame = column.map { TripleShotControls.closeFrame(column: $0) }
                let panel = frame?.first
                let rtl = button.layoutDirection == AView.LAYOUT_DIRECTION_RTL
                let endGap = panel.map { rtl ? moved.left - $0.left : $0.right - moved.right }
                let topGap = panel.map { moved.top - $0.top }
                let panelText = panel.map { "\($0.left.toInt()),\($0.top.toInt()),\($0.right.toInt()),\($0.bottom.toInt())" } ?? "null"
                ALog.i(TAG, "close \(name) ink=\(box(r: moved)) panel=\(panelText) topGap=\(shown(topGap?.toInt())) endGap=\(shown(endGap?.toInt())) rtl=\(rtl)")
            }
            return
        }
        let face = ARectF()
        let raised = TripleShotControls.faceOf(view: button)
        let kind: String
        if let raised = raised, !raised.isPanel {
            raised.copyFaceBounds(face)
            kind = raised.bounds.width() == button.width ? "raised" : "raised?"
        } else if button.isMaterialButton {
            face.set(0, button.insetTop.toFloat(), button.width.toFloat(), (button.height - button.insetBottom).toFloat())
            kind = "material"
        } else {
            face.set(0, 0, button.width.toFloat(), button.height.toFloat())
            kind = "flat"
        }
        face.offset(at[0].toFloat(), at[1].toFloat())
        let middle = letterMiddle(view: button).map { $0 + at[1].toFloat() }
        let colour = AFormat.format("%06X", button.currentTextColor & 0xffffff)
        ALog.i(TAG, "button \"\(name)\" class=\(String(describing: type(of: button))) kind=\(kind) view=\(at[0]),\(at[1]),\(button.width),\(button.height) face=\(box(r: face)) edge=\(((at[1] + button.height).toFloat() - face.bottom).toInt()) ink=#\(colour) layoutMiddle=\(shown(middle?.toInt()))")
    }

    private static func box(r: ARectF) -> String {
        return "\(r.left.toInt()),\(r.top.toInt()),\(r.right.toInt()),\(r.bottom.toInt())"
    }
}
