import Foundation

/// Port of `ui/TripleShotControls.kt` (Android 01d5c69), statement by statement. Android b0a04a9 (f971eaa): every text
/// field the restyler meets also gets `FieldInk.centre` (its hint and text in the middle of the white field).
/// Android dc8aec4: `icon` has the kind "info" (R.drawable.triple_info, the leaderboard's round (i)).
///
/// Local navigation styling, including dynamically opened dialogs and older XML screens.
/// Swift API: the Kotlin parameter names are the labels (DESIGN 2.1); the unlabelled forms forward to them.
///
/// Android 6b21d6b (3c89b7f, d44b16d, ba39b97, 832ae1e):
/// - window buttons are never in capitals (`uncapped`: `isAllCaps = false` once per button with text);
/// - a window's own Cancel / Exit game / Back to game button that is not a TripleShotButton gets 20 dp beside its
///   words and the letter rule (`centreLetters`);
/// - the plain buttons of the shared family windows (For grown-ups, other apps) get the letter rule too: their raised
///   face is wrapped in an InsetDrawable (inset 0) IN THIS APP ONLY, so the shared family aligner (which only acts on a
///   button whose own background is a FamilySkyDrawable) leaves them to `centreLetters`; the shared Family code is
///   not changed (`faceOf` sees through the wrap);
/// - every X placed at the top of a window or card keeps equal top and end margins (`keepInCorner`, ClosePlacement),
///   moved with translation;
/// - debug builds log every window's buttons and X's (TripleShotQaLayout).
/// Kotlin `IntArray(2).also { v.getLocationOnScreen(it) }` is an inout [Int]; Kotlin `Pair<Box, Box>` is a
/// `(first:, second:)` tuple; `maxOf`/`minOf` of three Floats are nested `kmax`/`kmin`. Kotlin-internal members
/// (faceOf, windowLetterTarget, closeKind, closeInk, closeFrame) are internal here too.
enum TripleShotControls {
    private static let watched = FamilyWeakHashMap<AView, Bool>()
    private static let placed = FamilyWeakHashMap<AButton, Bool>()
    private static let uncapped = FamilyWeakHashMap<AButton, Bool>()
    private static func placeClose(button: AButton) {
        if placed.containsKey(button) || (button.getTag() as? String) == "fixed-close" { return }
        var node: AView? = button
        while let current = node { if (current.getTag() as? String) == "game-controls" { return }; node = current.parentGroup }
        guard var parent: AViewGroup = button.parentGroup else { return }
        while let linear = parent as? ALinearLayout, linear.orientation != ALinearLayout.VERTICAL {
            guard let up = linear.parentGroup else { return }
            parent = up
        }
        guard let column = parent as? ALinearLayout else { return }
        if column.orientation != ALinearLayout.VERTICAL { return }
        placed.put(button, true)
        button.post {
            guard let old = button.parentGroup else { return }
            old.removeView(button)
            if let oldRow = old as? ALinearLayout, oldRow.orientation == ALinearLayout.HORIZONTAL {
                // `old.getChildAt(i).javaClass == View::class.java`: plain View spacers only (not subclasses).
                for i in kdownTo(oldRow.childCount - 1, 0) { if type(of: oldRow.getChildAt(i)!) == AView.self { oldRow.removeViewAt(i) } }
            }
            let d = AResources.displayMetrics.density
            let row = ALinearLayout(); row.gravity = AGravity.END | AGravity.CENTER_VERTICAL; row.setPadding((12 * d).toInt(), ((19 * d).toInt() - column.paddingTop).coerceAtLeast(0), (12 * d).toInt(), (8 * d).toInt())
            row.addView(button, ALinearLayout.LayoutParams((52 * d).toInt(), (52 * d).toInt()))
            column.addView(row, 0, ALinearLayout.LayoutParams(-1, -2))
            keepInCorner(button: button)
        }
    }
    static func watch(root: AView) {
        // `watched.put(root, true) == true`: the previous value.
        let previous = watched.get(root)
        watched.put(root, true)
        if previous == true { return }
        // Build.VERSION.SDK_INT >= 29 (always on iOS): re-watch every app window when this window's focus changes
        // (a dialog opens or closes over it).
        root.viewTreeObserver.addOnWindowFocusChangeListener { [weak root] _ in
            root?.post { AWindowInspector.getGlobalWindowViews().forEach { watch(root: $0) } }
        }
        func visit(view: AView) {
            if let input = view as? ATextInputLayout {
                if input.boxBackgroundMode != ATextInputLayout.BOX_BACKGROUND_NONE {
                    input.boxBackgroundColor = AColor.WHITE
                }
            }
            if let edit = view as? AEditText {
                edit.gravity = AGravity.START | AGravity.CENTER_VERTICAL
                edit.textAlignment = AView.TEXT_ALIGNMENT_VIEW_START
                FieldInk.centre(edit)
            }
            if let button = view as? AButton {
                // The app's buttons are never in capitals; window buttons (AlertDialog, MaterialAlertDialog) are by
                // default (owner's review, 2026-12-03: the character window's CANCEL / SELECT, Information's CLOSE).
                // `view.text.isNotEmpty() && uncapped.put(view, true) == null`: put only runs for a button with text.
                if !button.text.isEmpty {
                    let wasUncapped = uncapped.get(button)
                    uncapped.put(button, true)
                    if wasUncapped == nil { button.isAllCaps = false }
                }
                let title = button.text.ktrim()
                if ["Cancel", "ביטול", "Exit game", "יציאה מהמשחק", "Back to game", "חזרה למשחק"].contains(title) {
                    let color = AColorStateList.valueOf(argbInt(0xffe91e63))
                    if faceOf(view: button)?.sourceColors()?.defaultColor != color.defaultColor {
                        FamilySkyUi.button(button: button, colors: color)
                    }
                    button.setTextColor(AColor.WHITE)
                    // A window's own button (pause: Exit game) gets the letter rule and room beside its words too;
                    // TripleShotButton draws its own.
                    if !(button is TripleShotButton) {
                        let side = (20 * button.resources.displayMetrics.density).toInt()
                        if button.paddingStart < side { button.setPaddingRelative(side, button.paddingTop, side, button.paddingBottom) }
                        centreLetters(button: button)
                    }
                }
                let kind: String?
                switch title {
                case "Back", "חזרה", "Back to table", "חזרה לטבלה", "Exit", "יציאה", "\u{2039}", "\u{203A}", "\u{2190}", "\u{2192}", "\u{27F5}", "\u{27F6}": kind = "close"
                case "Pause", "השהיה": kind = "pause"
                case "Help", "עזרה": kind = "help"
                default: kind = nil
                }
                if let kind = kind {
                    // `contentDescription?.toString()?.takeIf { it.isNotBlank() } ?: title`
                    let description = button.contentDescription
                    icon(button: button, kind: kind, label: description != nil && !description!.kotlinIsBlank ? description! : title)
                    if kind == "close" { placeClose(button: button) }
                }
                // Windows from the shared family code (For grown-ups, other apps) use plain buttons.
                else if !button.isMaterialButton && !(button is ACompoundButton) && !button.text.isEmpty &&
                    (faceOf(view: button)?.isPanel == false || (button.background is AGradientDrawable && faceOf(view: button) == nil)) {
                    centreLetters(button: button)
                }
            }
            if let group = view as? AViewGroup { for i in kuntil(0, group.childCount) { visit(view: group.getChildAt(i)!) } }
        }
        root.viewTreeObserver.addOnGlobalLayoutListener(AOnGlobalLayoutListener { [weak root] in if let root = root { visit(view: root) } })
        root.post { [weak root] in if let root = root { visit(view: root) } }
        // `if (BuildConfig.DEBUG)`: TripleShotQaLayout.debugBuild.
        if TripleShotQaLayout.debugBuild {
            root.viewTreeObserver.addOnWindowFocusChangeListener { [weak root] focused in
                if focused { root?.postDelayed({ [weak root] in if let root = root { TripleShotQaLayout.log(root: root) } }, 700) }
            }
            // A window already in focus when it is first seen (a dialog) logs too.
            root.postDelayed({ [weak root] in if let root = root, root.hasWindowFocus() { TripleShotQaLayout.log(root: root) } }, 700)
        }
    }
    static func watch(_ root: AView) { watch(root: root) }

    /** The raised face painted behind [view]; also when [centreLetters] wrapped it. */
    static func faceOf(view: AView) -> FamilySkyDrawable? {
        let b = view.background
        if let sky = b as? FamilySkyDrawable { return sky }
        if let inset = b as? AInsetDrawable { return inset.drawable as? FamilySkyDrawable }
        return nil
    }
    static func faceOf(_ view: AView) -> FamilySkyDrawable? { return faceOf(view: view) }

    /** Where the middle of [button]'s letters belongs, in its own coordinates: [letterTarget] on a raised face, the
     * middle of a flat one. Window buttons sit 0.4 dp lower (see [centreLetters]). */
    static func windowLetterTarget(button: AButton) -> Float? {
        let d = button.resources.displayMetrics.density
        let face = faceOf(view: button)
        if let face = face {
            if face.isPanel { return nil }
            // `button.background` is the face itself or the InsetDrawable that wraps it (never null here).
            if let painted = button.background,
               painted.bounds.width() != button.width || painted.bounds.height() != button.height {
                painted.setBounds(0, 0, button.width, button.height)
            }
            return letterTarget(face: face, state: button.drawableState) + 0.4 * d
        }
        if button.background is AGradientDrawable { return button.height.toFloat() / 2 + 0.4 * d } // flat
        return nil
    }
    static func windowLetterTarget(_ button: AButton) -> Float? { return windowLetterTarget(button: button) }

    private static let lettered = FamilyWeakHashMap<AButton, Bool>()

    /** Rule 1 for window (AlertDialog) buttons, which the game does not create itself: the letters sit in the middle
     * of the painted face, exactly as on TripleShotButton (letterTarget). The shared family aligner skips these
     * buttons (their text layout is 1,048,576 px wide), so this moves the letters with the top and bottom padding,
     * keeping the total. Window buttons sit 0.4 dp lower than that: centred exactly, the owner found the character
     * picker's Cancel and Select "maybe bit bit bit too high" (2026-11-30).
     *
     * The same for the plain buttons of the shared family windows (owner, 2026-12-03: For grown-ups' Cancel and
     * Continue sat "very low", the other-apps buttons were not centred). The family aligner puts letters 3 dp below
     * the face's gloss line, another app's choice; it only acts on a button whose own background is the raised
     * face, so the face is wrapped (it draws and changes state as before) and the game's rule applies. A flat face
     * (the other-apps window) is centred on its whole height. */
    static func centreLetters(button: AButton) {
        // `lettered.put(button, true) == true`: the previous value.
        let previous = lettered.get(button)
        lettered.put(button, true)
        if previous == true { return }
        let face = button.background as? FamilySkyDrawable
        if let face = face, !face.isPanel, !button.isMaterialButton { button.background = AInsetDrawable(face, 0) }
        var tries = 0
        var triedText = ""
        // The listener holds the button weakly (the button's own observer holds the listener: an ARC cycle).
        button.viewTreeObserver.addOnPreDrawListener(AOnPreDrawListener { [weak button] in
            guard let button = button else { return true }
            if button.width == 0 || button.height == 0 || button.text.isEmpty { return true }
            guard let target = windowLetterTarget(button: button) else { return true }
            guard let middle = letterMiddle(view: button) else { return true }
            // Java Math.round(float) = Kotlin roundToInt.
            let shift = (target - middle).roundToInt()
            if shift == 0 { return true }
            // A button whose height does not follow its padding may need several steps; never loop forever.
            if button.text != triedText { triedText = button.text; tries = 0 }
            tries += 1
            if tries > 4 { return true }
            var top = button.paddingTop + shift
            var bottom = button.paddingBottom - shift
            if top < 0 || bottom < 0 {
                // Almost no padding to trade (the other-apps buttons): the letters follow half the difference
                // between top and bottom padding inside the button's minimum height.
                let difference = button.paddingTop - button.paddingBottom + 2 * shift
                top = max(0, difference)
                bottom = max(0, -difference)
            }
            button.setPadding(button.paddingLeft, top, button.paddingRight, bottom)
            return false // draw once the letters are in place
        })
    }
    static func centreLetters(_ button: AButton) { centreLetters(button: button) }

    private static let cornered = FamilyWeakHashMap<AView, Bool>()

    /** True for an X that [keepInCorner] places. */
    static func closeKind(button: AView) -> Bool { return cornered.containsKey(button) }
    static func closeKind(_ button: AView) -> Bool { return closeKind(button: button) }

    /** [ClosePlacement] for an X at the top of a window or card: its picture as far below the window's top edge as
     * in from its end edge. Moved with translation, so nothing else on the window moves. */
    static func keepInCorner(button: AView) {
        // `cornered.put(button, true) == true`: the previous value.
        let previous = cornered.get(button)
        cornered.put(button, true)
        if previous == true { return }
        button.addOnLayoutChangeListener(AOnLayoutChangeListener { v, _, _, _, _, _, _, _, _ in
            v.post { [weak v] in if let v = v { placeInCorner(button: v) } }
        })
        button.post { [weak button] in if let button = button { placeInCorner(button: button) } }
    }
    static func keepInCorner(_ button: AView) { keepInCorner(button: button) }

    /** The X picture inside [button] (its icon or its inset picture), on screen, without its own translation. */
    static func closeInk(button: AView) -> ClosePlacement.Box {
        var at = [0, 0]
        button.getLocationOnScreen(&at)
        let left = at[0].toFloat() - button.translationX
        let top = at[1].toFloat() - button.translationY
        let d = button.resources.displayMetrics.density
        let insetX: Float
        let insetY: Float
        if let material = button as? AButton, material.isMaterialButton, material.icon != nil {
            insetX = (material.width - material.iconSize).toFloat() / 2
            insetY = (material.height - material.iconSize).toFloat() / 2
        } else {
            insetX = 7 * d; insetY = 7 * d
        }
        return ClosePlacement.Box(left + insetX, top + insetY, left + button.width.toFloat() - insetX, top + button.height.toFloat() - insetY)
    }
    static func closeInk(_ button: AView) -> ClosePlacement.Box { return closeInk(button: button) }

    /** The window's visible edges around [column] (the first view up the tree that paints a background, inside the
     * window's own painted panel and the screen's safe area) and the area its content uses (inside [column]'s side
     * padding), on screen. */
    static func closeFrame(column: AView) -> (first: ClosePlacement.Box, second: ClosePlacement.Box) {
        func box(_ v: AView) -> ClosePlacement.Box {
            var at = [0, 0]
            v.getLocationOnScreen(&at)
            let raised = faceOf(view: v)
            if let raised = raised, raised.bounds.width() == v.width {
                let face = ARectF()
                raised.copyFaceBounds(face)
                return ClosePlacement.Box(at[0].toFloat() + face.left, at[1].toFloat() + face.top, at[0].toFloat() + face.right, at[1].toFloat() + face.bottom)
            }
            return ClosePlacement.Box(at[0].toFloat(), at[1].toFloat(), (at[0] + v.width).toFloat(), (at[1] + v.height).toFloat())
        }
        // `when (val b = v.background) { null -> v is MaterialCardView; is ColorDrawable -> alpha > 0; else -> true }`
        func paints(_ v: AView) -> Bool {
            guard let b = v.background else { return v is ACardView }
            if let color = b as? AColorDrawable { return AColor.alpha(color.color) > 0 }
            return true
        }
        var node: AView = column
        // `while (!paints(node) && node.parent is View) node = node.parent as View`
        while !paints(node), let up = node.parentGroup { node = up }
        var panel = box(node)
        let root = column.rootView
        let window = box(root)
        let bars = AWindowInsetsCompat.Types.systemBars() | AWindowInsetsCompat.Types.displayCutout()
        let insets: AInsets? = AViewCompat.getRootWindowInsets(root)?.getInsets(bars)
        let safe: ClosePlacement.Box
        if let insets = insets {
            safe = ClosePlacement.Box(window.left + insets.left.toFloat(), window.top + insets.top.toFloat(), window.right - insets.right.toFloat(), window.bottom - insets.bottom.toFloat())
        } else {
            safe = window
        }
        panel = ClosePlacement.Box(kmax(panel.left, kmax(window.left, safe.left)), kmax(panel.top, kmax(window.top, safe.top)),
                                   kmin(panel.right, kmin(window.right, safe.right)), kmin(panel.bottom, kmin(window.bottom, safe.bottom)))
        var at = [0, 0]
        column.getLocationOnScreen(&at)
        let content = ClosePlacement.Box(at[0].toFloat() + column.paddingLeft.toFloat(), at[1].toFloat(),
                                         (at[0] + column.width).toFloat() - column.paddingRight.toFloat(), (at[1] + column.height).toFloat())
        return (first: panel, second: content)
    }
    static func closeFrame(_ column: AView) -> (first: ClosePlacement.Box, second: ClosePlacement.Box) { return closeFrame(column: column) }

    private static let openedRows = FamilyWeakHashMap<AView, Bool>()

    private static func placeInCorner(button: AView) {
        if !button.isAttachedToWindow || button.width == 0 { return }
        // The X sits in its own row at the top of the window's column.
        guard let row = button.parentGroup else { return }
        guard let column = row.parentGroup else { return }
        // `openedRows.put(row, true) != true`: the previous value.
        let opened = openedRows.get(row)
        openedRows.put(row, true)
        if opened != true {
            // The row reaches the window's edges (its padding keeps the X and everything under it where they were),
            // so the whole X can be seen and tapped where it is moved.
            if let lp = row.layoutParams as? AViewGroup.MarginLayoutParams {
                lp.marginStart = -column.paddingStart; lp.marginEnd = -column.paddingEnd; lp.topMargin = -column.paddingTop
                row.setPaddingRelative(row.paddingStart + column.paddingStart, row.paddingTop + column.paddingTop,
                                       row.paddingEnd + column.paddingEnd, row.paddingBottom)
                row.layoutParams = lp
            }
            column.clipToPadding = false
            row.clipToPadding = false
            button.post { [weak button] in if let button = button { placeInCorner(button: button) } } // after the new layout
            return
        }
        let frame = closeFrame(column: column)
        let panel = frame.first
        let content = frame.second
        let move = ClosePlacement.move(ink: closeInk(button: button), panel: panel, content: content,
                                       rtl: button.layoutDirection == AView.LAYOUT_DIRECTION_RTL,
                                       minimum: 12 * button.resources.displayMetrics.density)
        if abs(move.dx - button.translationX) > 0.5 { button.translationX = move.dx }
        if abs(move.dy - button.translationY) > 0.5 { button.translationY = move.dy }
    }

    static func icon(button: AButton, kind: String, label: String) {
        let d = AResources.displayMetrics.density
        let resource: ADrawableRes
        switch kind { case "close": resource = R.drawable.triple_close; case "pause": resource = R.drawable.triple_pause; case "play": resource = R.drawable.triple_play; case "info": resource = R.drawable.triple_info; default: resource = R.drawable.triple_help }
        button.contentDescription = label; button.text = ""; button.minWidth = 0; button.minimumWidth = 0
        button.minimumHeight = (48 * d).toInt(); button.setPadding((8 * d).toInt(), (8 * d).toInt(), (8 * d).toInt(), (8 * d).toInt())
        if button.isMaterialButton {
            button.iconTint = nil; button.iconSize = (36 * d).toInt(); button.iconPadding = 0
            button.iconGravity = AButton.ICON_GRAVITY_TEXT_START; button.setIconResource(resource)
            button.backgroundTintList = AColorStateList.valueOf(AColor.TRANSPARENT)
            button.insetTop = 0; button.insetBottom = 0; button.strokeWidth = 0
        } else {
            button.background = AInsetDrawable(ContextCompat_getDrawable(resource), (7 * d).toInt())
        }
        if let lp = button.layoutParams {
            lp.width = (52 * d).toInt(); lp.height = (52 * d).toInt()
            if let linear = lp as? ALinearLayout.LayoutParams { linear.weight = 0; linear.marginStart = (6 * d).toInt(); linear.marginEnd = (6 * d).toInt() }
            button.layoutParams = lp
        }
    }
    static func icon(_ button: AButton, _ kind: String, _ label: String) { icon(button: button, kind: kind, label: label) }
}
