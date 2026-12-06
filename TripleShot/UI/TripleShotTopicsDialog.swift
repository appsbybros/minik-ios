import Foundation

// Port of ui/TripleShotTopicsDialog.kt (Android 8720cf8), statement by statement: the topic chooser of the main menu.
// Android 8720cf8 (3be1db6, 8bb700d): a quick second tap on "Topics" no longer opens a second copy under the first
// (`openPicker`, a OneOpenWindow from oneOpenDialog(): `show` returns while the picker it opened is still showing).
// A plain android.app.Dialog with a transparent window and a code-built dark gradient panel: title, "Select all" /
// "Clear all", then one row per picker subject in a ScrollView whose height follows the screen (a tri-state subject
// box; a subject with several topics in the catalog adds a count, an arrow and a hidden list of topic boxes, even while
// only one is offered (Android cfa656a, `QuestionTopicCatalog.listsTopics`), Programming's under its group headings),
// then Cancel / Apply. Hebrew texts and an RTL panel only when the first device language
// is he/iw.
// - The check boxes are AndroidKit AMaterialCheckBox (Material's tri-state MaterialCheckBox) drawing the dialog's own
//   TriStateBoxDrawable from the view's drawable state (`state_checked`, `state_indeterminate`).
// - The pending set keeps Kotlin's LinkedHashSet order (`selected.toMutableSet()`, additions at the end).
// - The refreshers and the listeners reach the views weakly (Android's GC collects the cycles through the boxes' own
//   listeners, ARC would not); the dialog's buttons reach the dialog weakly.

/**
 * Pending choices stay local until Apply; cancelling never changes the active topics.
 * Each subject has a checkbox showing all / some / none of its topics; tapping it selects all or none.
 * A subject with several topics opens to list them (Programming under its group headings), even while only one of
 * them is offered. A topic listed under two headings is one topic: both of its boxes change together. Topics not
 * offered yet (their banks are still being written) are not shown and keep their saved state; a subject with none
 * offered is not shown.
 *
 * The app theme is MaterialComponents, whose check box draws nothing for "some selected", so every box here
 * draws itself ([TriStateBoxDrawable]): an outline when off, a tick when on, a dash when only some topics are on.
 */
enum TripleShotTopicsDialog {
    private static let ACCENT = argbInt(0xff9ad9ff)
    private static let DIALOG_INK = argbInt(0xff132841)

    private final class WeakBox<T: AnyObject> {
        weak var value: T?
        init(_ value: T) { self.value = value }
    }

    /** The picker on screen: a quick second tap on "Topics" must not open a second copy under it ([oneOpenDialog]). */
    private static let openPicker = oneOpenDialog()

    static func show(c: AContext, title: String, selected: KLinkedSet<String>, available: [QuestionTopic],
                     apply: @escaping (KLinkedSet<String>) -> Void) {
        if !openPicker.mayOpen() { return }
        let he = ["he", "iw"].contains(c.resources.configuration.locales[0].language)
        let lang = he ? "he" : "en"
        func tr(_ en: String, _ h: String) -> String { return he ? h : en }
        func dp(_ n: Int) -> Int { return (n.toFloat() * c.resources.displayMetrics.density + Float(0.5)).toInt() }
        let pending = KRef(selected)
        let dialog = ADialog(c)
        let body = ALinearLayout()
        body.orientation = ALinearLayout.VERTICAL; body.setPadding(dp(22), dp(22), dp(22), dp(24))
        body.layoutDirection = he ? AView.LAYOUT_DIRECTION_RTL : AView.LAYOUT_DIRECTION_LTR
        let panel = AGradientDrawable(AGradientDrawable.Orientation.TOP_BOTTOM, [argbInt(0xff233b60), argbInt(0xff132841)])
        panel.cornerRadius = dp(26).toFloat(); panel.setStroke(dp(1), argbInt(0xff6588ad))
        body.background = panel
        let heading = ATextView()
        heading.text = title; heading.textSize = 23; heading.setTextColor(AColor.WHITE)
        heading.setTypeface(heading.typeface, ATypeface.BOLD); heading.gravity = AGravity.CENTER
        let headingLp = ALinearLayout.LayoutParams(-1, -2); headingLp.bottomMargin = dp(16)
        body.addView(heading, headingLp)
        func link(_ label: String) -> ATextView {
            let t = ATextView()
            t.text = label; t.textSize = 18; t.setTextColor(AColor.WHITE); t.setTypeface(t.typeface, ATypeface.BOLD)
            t.minHeight = dp(48); t.setPadding(dp(8), 0, dp(8), 0); t.isClickable = true; t.isFocusable = true
            return t
        }
        let all = link(tr("Select all", "בחירת הכול"))
        all.gravity = AGravity.START | AGravity.CENTER_VERTICAL
        let none = link(tr("Clear all", "ניקוי הכול"))
        none.gravity = AGravity.END | AGravity.CENTER_VERTICAL
        let linkRow = ALinearLayout()
        linkRow.addView(all, ALinearLayout.LayoutParams(0, -2, 1))
        linkRow.addView(none, ALinearLayout.LayoutParams(0, -2, 1))
        body.addView(linkRow, ALinearLayout.LayoutParams(-1, -2))

        let syncing = KRef(false)
        let refreshers = KRef<[() -> Void]>([])
        func refresh() {
            syncing.value = true
            for refresher in refreshers.value { refresher() }
            syncing.value = false
        }
        let density = c.resources.displayMetrics.density
        func box(_ label: String, _ size: Float, _ height: Int) -> AMaterialCheckBox {
            let b = AMaterialCheckBox()
            b.text = label; b.textSize = size; b.setTextColor(AColor.WHITE); b.minHeight = dp(height)
            b.gravity = AGravity.START | AGravity.CENTER_VERTICAL; b.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
            b.isUseMaterialThemeColors = false
            b.buttonIconDrawable = nil
            b.buttonDrawable = TriStateBoxDrawable(fill: ACCENT, ink: DIALOG_INK, density: density)
            b.buttonTintList = nil; b.buttonIconTintList = nil
            b.setPadding(dp(6), dp(4), dp(6), dp(4))
            return b
        }
        let choices = ALinearLayout(); choices.orientation = ALinearLayout.VERTICAL
        let scroll = AScrollView(); scroll.isFillViewport = false; scroll.addView(choices)
        var topicBoxes: [(key: String, box: WeakBox<AMaterialCheckBox>)] = []
        // Every count gets the width of the widest one ("24/24"), so the arrows of all subjects share one column.
        let widestCount = QuestionTopicCatalog.pickerSubjects.map { s in available.filter { $0.category == s }.count }.max() ?? 0
        func countLabel() -> ATextView {
            let t = ATextView()
            t.textSize = 15; t.setTextColor(ACCENT); t.maxLines = 1; t.includeFontPadding = false
            t.gravity = AGravity.CENTER_VERTICAL; t.textDirection = AView.TEXT_DIRECTION_LTR
            t.textAlignment = AView.TEXT_ALIGNMENT_VIEW_END
            return t
        }
        // `kotlin.math.ceil(paint.measureText("$widestCount/$widestCount")).toInt() + dp(2)`
        let countWidth = countLabel().paint.measureText("\(widestCount)/\(widestCount)").rounded(.up).toInt() + dp(2)
        for subject in QuestionTopicCatalog.pickerSubjects {
            let offered = available.filter { $0.category == subject }
            if offered.isEmpty { continue }
            // Selecting a whole subject also selects its topics that are not offered yet, so they arrive when written.
            let subjectKeys = QuestionTopicCatalog.topicsOf(subject).map { $0.key }
            let subjectBox = box(subject.labelFor(languageCode: lang), 18, 52)
            subjectBox.addOnCheckedStateChangedListener { _, state in
                if syncing.value { return }
                if state == AMaterialCheckBox.STATE_CHECKED {
                    pending.value.addAll(subjectKeys)
                } else if state == AMaterialCheckBox.STATE_UNCHECKED {
                    for key in subjectKeys { pending.value.remove(key) }
                }
                refresh()
            }
            let weakSubject = WeakBox(subjectBox)
            if !QuestionTopicCatalog.listsTopics(subject) {
                let subjectLp = ALinearLayout.LayoutParams(-1, -2); subjectLp.bottomMargin = dp(4)
                choices.addView(subjectBox, subjectLp)
                let onlyKey = offered[0].key
                refreshers.value.append {
                    weakSubject.value?.checkedState = pending.value.contains(onlyKey)
                        ? AMaterialCheckBox.STATE_CHECKED : AMaterialCheckBox.STATE_UNCHECKED
                }
                continue
            }
            let count = countLabel()
            let chevron = AImageView()
            chevron.setImageDrawable(ChevronDrawable(color: ACCENT, stroke: dp(2).toFloat()))
            let list = ALinearLayout()
            list.orientation = ALinearLayout.VERTICAL; list.setPaddingRelative(dp(30), 0, 0, dp(6)); list.visibility = AView.GONE
            // The arrow sits at the row's end edge (the left in Hebrew); the fixed-width count ends next to it.
            let expander = ALinearLayout()
            expander.gravity = AGravity.END | AGravity.CENTER_VERTICAL; expander.minimumWidth = dp(72)
            expander.minimumHeight = dp(48); expander.setPaddingRelative(dp(8), 0, dp(4), 0)
            expander.isClickable = true; expander.isFocusable = true
            expander.addView(count, ALinearLayout.LayoutParams(countWidth, -2))
            let chevronLp = ALinearLayout.LayoutParams(dp(24), dp(24)); chevronLp.marginStart = dp(4)
            expander.addView(chevron, chevronLp)
            let weakList = WeakBox(list)
            let weakChevron = WeakBox(chevron)
            let weakExpander = WeakBox(expander)
            let hideTopics = tr("Hide topics", "הסתרת הנושאים")
            let showTopics = tr("Show topics", "הצגת הנושאים")
            let setOpen: (Bool) -> Void = { open in
                weakList.value?.visibility = open ? AView.VISIBLE : AView.GONE
                weakChevron.value?.rotation = open ? 180 : 0
                weakExpander.value?.contentDescription = open ? hideTopics : showTopics
            }
            expander.setOnClickListener { _ in setOpen(weakList.value?.visibility != AView.VISIBLE) }
            var listedBoxes: [(key: String, box: WeakBox<AMaterialCheckBox>)] = []
            func addTopic(_ topic: QuestionTopic) {
                let topicBox = box(topic.labelFor(languageCode: lang), 16, 44)
                topicBox.setOnCheckedChangeListener { _, checked in
                    if syncing.value { return }
                    if checked {
                        pending.value.add(topic.key)
                    } else {
                        pending.value.remove(topic.key)
                        if !offered.contains(where: { pending.value.contains($0.key) }) {
                            for key in subjectKeys { pending.value.remove(key) }
                        }
                    }
                    refresh()
                }
                listedBoxes.append((key: topic.key, box: WeakBox(topicBox)))
                list.addView(topicBox, ALinearLayout.LayoutParams(-1, -2))
            }
            if subject == QuestionCategory.PROGRAMMING {
                for group in ProgrammingGroup.allCases {
                    let inGroup = QuestionTopicCatalog.topicsIn(group).filter { offered.contains($0) }
                    if inGroup.isEmpty { continue }
                    let groupHeading = ATextView()
                    groupHeading.text = group.labelFor(languageCode: lang); groupHeading.textSize = 14
                    groupHeading.setTextColor(argbInt(0xffb8d4ef))
                    groupHeading.setTypeface(groupHeading.typeface, ATypeface.BOLD)
                    groupHeading.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
                    groupHeading.setPaddingRelative(dp(6), dp(10), dp(6), dp(2))
                    list.addView(groupHeading, ALinearLayout.LayoutParams(-1, -2))
                    for topic in inGroup { addTopic(topic) }
                }
            } else {
                for topic in offered { addTopic(topic) }
            }
            topicBoxes += listedBoxes
            let subjectRow = ALinearLayout()
            subjectRow.gravity = AGravity.CENTER_VERTICAL
            subjectRow.addView(subjectBox, ALinearLayout.LayoutParams(0, -2, 1))
            subjectRow.addView(expander, ALinearLayout.LayoutParams(-2, -2))
            let rowLp = ALinearLayout.LayoutParams(-1, -2); rowLp.bottomMargin = dp(4)
            choices.addView(subjectRow, rowLp)
            choices.addView(list, ALinearLayout.LayoutParams(-1, -2))
            let weakCount = WeakBox(count)
            let offeredCount = offered.count
            refreshers.value.append {
                let n = offered.filter { pending.value.contains($0.key) }.count
                let state: Int
                if n == 0 {
                    state = AMaterialCheckBox.STATE_UNCHECKED
                } else if n == offeredCount {
                    state = AMaterialCheckBox.STATE_CHECKED
                } else {
                    state = AMaterialCheckBox.STATE_INDETERMINATE
                }
                weakSubject.value?.checkedState = state
                weakCount.value?.text = "\(n)/\(offeredCount)"
            }
            // A subject chosen in part opens, so the player sees which of its topics are on.
            let picked = offered.filter { pending.value.contains($0.key) }.count
            setOpen(picked >= 1 && picked < offeredCount)
        }
        let boxes = topicBoxes
        refreshers.value.append {
            for entry in boxes { entry.box.value?.isChecked = pending.value.contains(entry.key) }
        }
        refresh()
        all.setOnClickListener { _ in pending.value.addAll(QuestionTopicCatalog.allKeys); refresh() }
        none.setOnClickListener { _ in pending.value.clear(); refresh() }
        let maxList = (c.resources.displayMetrics.heightPixels - dp(290)).coerceAtLeast(dp(100)).coerceAtMost(dp(460))
        let scrollLp = ALinearLayout.LayoutParams(-1, maxList); scrollLp.topMargin = dp(8); scrollLp.bottomMargin = dp(20)
        body.addView(scroll, scrollLp)
        let actions = ALinearLayout(); actions.gravity = AGravity.CENTER
        func button(_ label: String, _ color: Int) -> TripleShotButton {
            let b = TripleShotButton()
            b.text = label; b.isAllCaps = false; b.textSize = 18; b.minHeight = dp(56)
            b.setPadding(dp(18), dp(12), dp(18), dp(12))
            FamilyMenu.style(v: b, color: color)
            return b
        }
        let cancel = button(tr("Cancel", "ביטול"), argbInt(0xffe91e63))
        cancel.setOnClickListener { [weak dialog] _ in dialog?.dismiss() }
        let accept = button(tr("Apply", "אישור"), FamilyMenu.PLAY)
        let chooseOne = tr("Choose at least one topic", "בחרו לפחות נושא אחד")
        accept.setOnClickListener { [weak dialog] _ in
            if !available.contains(where: { pending.value.contains($0.key) }) {
                AToast.makeText(c, chooseOne, AToast.LENGTH_SHORT).show()
            } else {
                // `apply(pending.toSet())`: a copy (KLinkedSet is a value type).
                apply(pending.value); dialog?.dismiss()
            }
        }
        let cancelLp = ALinearLayout.LayoutParams(0, -2, 1); cancelLp.marginEnd = dp(8)
        actions.addView(cancel, cancelLp)
        let acceptLp = ALinearLayout.LayoutParams(0, -2, 1); acceptLp.marginStart = dp(8)
        actions.addView(accept, acceptLp)
        body.addView(actions, ALinearLayout.LayoutParams(-1, -2))
        dialog.setContentView(body); dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show(); openPicker.opened(dialog)
        dialog.window?.setLayout(min(dp(540), c.resources.displayMetrics.widthPixels - dp(32)), -2)
    }

    /** A downward chevron centred in its bounds; turned 180 degrees it points up. */
    private final class ChevronDrawable: ADrawable {
        private let paint = APaint(APaint.ANTI_ALIAS_FLAG)
        private let path = APath()

        init(color: Int, stroke: Float) {
            super.init()
            paint.style = .STROKE; paint.strokeWidth = stroke; paint.strokeCap = .ROUND; paint.strokeJoin = .ROUND
            paint.color = color
        }

        override func draw(_ canvas: ACanvas) {
            let b = bounds
            path.reset()
            path.moveTo(Float(b.left) + Float(b.width()) * 0.25, Float(b.top) + Float(b.height()) * 0.38)
            path.lineTo(b.exactCenterX(), Float(b.top) + Float(b.height()) * 0.62)
            path.lineTo(Float(b.left) + Float(b.width()) * 0.75, Float(b.top) + Float(b.height()) * 0.38)
            canvas.drawPath(path, paint)
        }

        /// Drawable.setAlpha -> `paint.alpha = alpha` (setColorFilter is not modelled: APaint has no colour filter).
        override var alpha: Int {
            get { return paint.alpha }
            set { paint.alpha = newValue }
        }
    }

    /**
     * The dialog's check box, drawn from the box's own drawable state: unchecked is an outline, checked is a filled
     * box with a tick, and Material's indeterminate state ("some topics of this subject") is a filled box with a
     * dash. It ignores tints, so the theme cannot turn it into a plain empty box. A tick is not mirrored in
     * right-to-left; the dash is symmetric.
     */
    private final class TriStateBoxDrawable: ADrawable {
        private enum Mark { case NONE, CHECK, DASH }
        private let density: Float
        private let boxPaint = APaint(APaint.ANTI_ALIAS_FLAG)
        private let markPaint = APaint(APaint.ANTI_ALIAS_FLAG)
        private let rect = ARectF()
        private let path = APath()
        private var mark = Mark.NONE

        init(fill: Int, ink: Int, density: Float) {
            self.density = density
            super.init()
            boxPaint.color = fill
            markPaint.style = .STROKE; markPaint.strokeWidth = 2.4 * density; markPaint.strokeCap = .ROUND
            markPaint.strokeJoin = .ROUND; markPaint.color = ink
        }

        override var isStateful: Bool { return true }

        override func onStateChange(_ state: [Int]) -> Bool {
            let next: Mark
            if state.contains(AMaterialCheckBox.state_indeterminate) {
                next = .DASH
            } else if state.contains(AStateSet.state_checked) {
                next = .CHECK
            } else {
                next = .NONE
            }
            if next == mark { return false }
            mark = next
            invalidateSelf()
            return true
        }

        override var intrinsicWidth: Int { return (32 * density + 0.5).toInt() }
        override var intrinsicHeight: Int { return (32 * density + 0.5).toInt() }

        override func draw(_ canvas: ACanvas) {
            let side = 18 * density
            let cx = bounds.exactCenterX()
            let cy = bounds.exactCenterY()
            rect.set(cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2)
            let corner = 2.5 * density
            if mark == .NONE {
                let stroke = 2 * density
                boxPaint.style = .STROKE; boxPaint.strokeWidth = stroke
                rect.inset(stroke / 2, stroke / 2)
                canvas.drawRoundRect(rect, corner, corner, boxPaint)
                return
            }
            boxPaint.style = .FILL
            canvas.drawRoundRect(rect, corner, corner, boxPaint)
            path.reset()
            if mark == .CHECK {
                path.moveTo(rect.left + side * 0.22, rect.top + side * 0.52)
                path.lineTo(rect.left + side * 0.42, rect.top + side * 0.71)
                path.lineTo(rect.left + side * 0.79, rect.top + side * 0.31)
            } else {
                path.moveTo(rect.left + side * 0.25, cy)
                path.lineTo(rect.right - side * 0.25, cy)
            }
            canvas.drawPath(path, markPaint)
        }

        /// Drawable.setAlpha -> both paints, then invalidateSelf().
        override var alpha: Int {
            get { return boxPaint.alpha }
            set { boxPaint.alpha = newValue; markPaint.alpha = newValue; invalidateSelf() }
        }
    }
}
