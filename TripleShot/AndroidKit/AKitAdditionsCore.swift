import Foundation
import QuartzCore
import UIKit

// AndroidKit additions used by the Android f5bc7f9 core and menus: AssetManager.list (TripleShotQuestionRepository's
// packaged-topic check), Material's tri-state MaterialCheckBox (TripleShotTopicsDialog's subject and topic boxes) and
// a ScrollView's vertical fading edges (the game's tutorial body, `requiresFadingEdge="vertical"`).

// MARK: - android.content.res.AssetManager.list

extension AResources {
    /// AssetManager.list(path): the names of the files and folders directly inside an asset folder (Res/assets/path),
    /// nil when the folder cannot be read. The order is not specified, as on Android.
    static func listAssets(_ path: String) -> [String]? {
        return try? FileManager.default.contentsOfDirectory(atPath: assetURL(path).path)
    }
}

// MARK: - com.google.android.material.checkbox.MaterialCheckBox

/// MaterialCheckBox (material-components 1.6+) built in code, as far as TripleShotTopicsDialog uses it: the tri-state
/// `checkedState` (STATE_UNCHECKED / STATE_CHECKED / STATE_INDETERMINATE), `addOnCheckedStateChangedListener`, and a
/// `buttonDrawable` drawn by CompoundButton's rules (at the start edge, placed by the vertical gravity, after the text,
/// its intrinsic width added to the start compound padding) from the view's drawable state, which carries
/// `state_checked` when checked and `state_indeterminate` when indeterminate.
///
/// MaterialCheckBox.setCheckedState: a change sets CompoundButton's checked flag to `state == STATE_CHECKED`, refreshes
/// the drawable state, then (unless it is already broadcasting) calls every OnCheckedStateChangedListener and, when the
/// new state is not indeterminate, the OnCheckedChangeListener with isChecked(). `setChecked(b)` is
/// `setCheckedState(b ? CHECKED : UNCHECKED)`; `toggle()` is `setChecked(!isChecked())`, so a tap on an indeterminate
/// box checks it. MaterialCheckBox keeps its own OnCheckedChangeListener (CompoundButton's stays unset).
///
/// Not modelled (the dialog turns them off or never uses them): Material theme colours (`isUseMaterialThemeColors`),
/// the button icon layer and its tint (`buttonIconDrawable`, `buttonIconTintList`), the error state, the centring of
/// a button-only box and the default Material button drawable (a box without `buttonDrawable` draws nothing).
class AMaterialCheckBox: ACompoundButton {
    static let STATE_UNCHECKED = 0
    static let STATE_CHECKED = 1
    static let STATE_INDETERMINATE = 2

    /// `com.google.android.material.R.attr.state_indeterminate`: an app attribute (package 0x7f), so any id outside the
    /// framework's 0x0101xxxx range; this one only has to be the same everywhere in the app.
    static let state_indeterminate = 0x7F04_0461

    private var aw_checkedState = AMaterialCheckBox.STATE_UNCHECKED
    private var aw_stateBroadcasting = false
    private var aw_stateListeners: [(AMaterialCheckBox, Int) -> Void] = []
    private var aw_materialCheckedListener: ((ACompoundButton, Bool) -> Void)?

    /// MaterialCheckBox.setUseMaterialThemeColors (no theme tint is applied in AndroidKit either way).
    var isUseMaterialThemeColors = true
    /// MaterialCheckBox.setButtonIconDrawable / setButtonIconTintList / setButtonTintList (kept, not drawn).
    var buttonIconDrawable: ADrawable? = nil
    var buttonIconTintList: AColorStateList? = nil
    var buttonTintList: AColorStateList? = nil

    /// CompoundButton.setButtonDrawable / getButtonDrawable.
    var buttonDrawable: ADrawable? {
        didSet {
            if oldValue === buttonDrawable { return }
            oldValue?.setCallback(nil)
            if let d = buttonDrawable {
                d.setCallback(self)
                if d.isStateful { _ = d.setState(drawableState) }
            }
            requestLayout()
            invalidate()
        }
    }

    override init() {
        super.init()
        isClickable = true
        isFocusable = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// MaterialCheckBox.getCheckedState / setCheckedState.
    var checkedState: Int {
        get { return aw_checkedState }
        set { setCheckedState(newValue) }
    }

    func setCheckedState(_ checkedState: Int) {
        if aw_checkedState == checkedState { return }
        aw_checkedState = checkedState
        super.setChecked(checkedState == AMaterialCheckBox.STATE_CHECKED)
        refreshDrawableState()
        // Avoid infinite recursions if setChecked() is called from a listener.
        if aw_stateBroadcasting { return }
        aw_stateBroadcasting = true
        for listener in aw_stateListeners { listener(self, aw_checkedState) }
        if aw_checkedState != AMaterialCheckBox.STATE_INDETERMINATE, let listener = aw_materialCheckedListener {
            listener(self, isChecked)
        }
        aw_stateBroadcasting = false
    }

    override func setChecked(_ checked: Bool) {
        setCheckedState(checked ? AMaterialCheckBox.STATE_CHECKED : AMaterialCheckBox.STATE_UNCHECKED)
    }

    override func toggle() { setChecked(!isChecked) }

    /// MaterialCheckBox.setOnCheckedChangeListener: its own listener, called by setCheckedState.
    override func setOnCheckedChangeListener(_ listener: ((ACompoundButton, Bool) -> Void)?) {
        aw_materialCheckedListener = listener
    }

    /// MaterialCheckBox.addOnCheckedStateChangedListener (Kotlin `{ checkBox, state -> }`).
    func addOnCheckedStateChangedListener(_ listener: @escaping (AMaterialCheckBox, Int) -> Void) {
        aw_stateListeners.append(listener)
    }

    /// MaterialCheckBox.clearOnCheckedStateChangedListeners.
    func clearOnCheckedStateChangedListeners() { aw_stateListeners.removeAll() }

    /// MaterialCheckBox.onCreateDrawableState: CompoundButton's (checked) plus state_indeterminate.
    override func onCreateDrawableState(_ extraSpace: Int) -> [Int] {
        var state = super.onCreateDrawableState(extraSpace + 2)
        if aw_checkedState == AMaterialCheckBox.STATE_INDETERMINATE {
            state = AView.mergeDrawableStates(state, [AMaterialCheckBox.state_indeterminate])
        }
        return state
    }

    /// CompoundButton.drawableStateChanged: the button drawable follows the view's state.
    override func drawableStateChanged() {
        super.drawableStateChanged()
        if let d = buttonDrawable, d.isStateful, d.setState(drawableState) {
            invalidate()
        }
    }

    /// CompoundButton.getCompoundPaddingLeft / Right: the button's intrinsic width on the start side.
    override var compoundPaddingLeft: Int {
        var padding = super.compoundPaddingLeft
        if !isLayoutRtl, let d = buttonDrawable { padding += d.intrinsicWidth }
        return padding
    }

    override var compoundPaddingRight: Int {
        var padding = super.compoundPaddingRight
        if isLayoutRtl, let d = buttonDrawable { padding += d.intrinsicWidth }
        return padding
    }

    /// CompoundButton.onDraw: the button bounds from the vertical gravity, the text, then the button on top.
    override func onDraw(_ canvas: ACanvas) {
        if let d = buttonDrawable {
            let verticalGravity = gravity & AGravity.VERTICAL_GRAVITY_MASK
            let drawableHeight = d.intrinsicHeight
            let drawableWidth = d.intrinsicWidth
            let top: Int
            switch verticalGravity {
            case AGravity.BOTTOM: top = height - drawableHeight
            case AGravity.CENTER_VERTICAL: top = (height - drawableHeight) / 2
            default: top = 0
            }
            let bottom = top + drawableHeight
            let left = isLayoutRtl ? width - drawableWidth : 0
            let right = isLayoutRtl ? width : drawableWidth
            d.setBounds(left, top, right, bottom)
        }
        super.onDraw(canvas)
        buttonDrawable?.draw(canvas)
    }

    override var accessibilityValue: String? {
        get { return aw_checkedState == AMaterialCheckBox.STATE_INDETERMINATE ? "2" : super.accessibilityValue }
        set { super.accessibilityValue = newValue }
    }
}

// MARK: - ScrollView with android:requiresFadingEdge="vertical"

/// android.widget.ScrollView with `requiresFadingEdge="vertical"` and `fadingEdgeLength`: View.draw fades the content
/// out towards a scrolled edge over `fadingEdgeLength * strength` px, with ScrollView's strengths
/// (getTopFadingEdgeStrength: `scrollY / length`, at most 1, 0 without a child; getBottomFadingEdgeStrength:
/// `(child.bottom - scrollY - (height - paddingBottom)) / length`, at most 1). Drawn as a gradient mask over the view
/// (transparent at the edge, opaque after the fade), updated after every layout and scroll.
final class AFadingEdgeScrollView: AScrollView {
    /// View.setFadingEdgeLength, in px; 0 = no fading edges.
    var fadingEdgeLengthPx: Int = 0 {
        didSet { aw_updateFadingEdges() }
    }

    private let aw_fadeMask = CAGradientLayer()

    override func onLayout(_ changed: Bool, _ l: Int, _ t: Int, _ r: Int, _ b: Int) {
        super.onLayout(changed, l, t, r, b)
        aw_updateFadingEdges()
    }

    override func onScrollChanged(_ l: Int, _ t: Int, _ oldl: Int, _ oldt: Int) {
        super.onScrollChanged(l, t, oldl, oldt)
        aw_updateFadingEdges()
    }

    private func aw_updateFadingEdges() {
        let length = fadingEdgeLengthPx
        guard length > 0, height > 0, let child = getChildAt(0) else {
            layer.mask = nil
            return
        }
        let topStrength: Float = scrollY < length ? Float(scrollY) / Float(length) : 1
        let span = child.bottom - scrollY - (height - paddingBottom)
        let bottomStrength: Float = span < length ? Float(span) / Float(length) : 1
        let top = Swift.max(Float(0), topStrength) * Float(length) / Float(height)
        let bottom = Swift.max(Float(0), bottomStrength) * Float(length) / Float(height)
        if top <= 0 && bottom <= 0 {
            layer.mask = nil
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        aw_fadeMask.frame = CGRect(origin: .zero, size: bounds.size)
        let opaque = UIColor.black.cgColor
        let clear = UIColor.clear.cgColor
        aw_fadeMask.colors = [clear, opaque, opaque, clear]
        aw_fadeMask.locations = [
            NSNumber(value: 0),
            NSNumber(value: Double(Swift.min(top, Float(0.5)))),
            NSNumber(value: Double(1 - Swift.min(bottom, Float(0.5)))),
            NSNumber(value: 1)
        ]
        layer.mask = aw_fadeMask
        CATransaction.commit()
    }
}
