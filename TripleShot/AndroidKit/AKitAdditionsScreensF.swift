import Foundation
import UIKit

// AndroidKit additions for the round-F screens port (Android b0a04a9, ui/ShootingControlsWindow.kt):
// android.widget.RadioButton and android.widget.RadioGroup, built in code (`RadioButton(context)`,
// `RadioGroup(context)`), with `buttonTintList`.
//
// The window insets the round-F screens read (status bar, navigation bar, display cutout, ime) already come from the
// iOS safe area and the keyboard (AInsets.swift, AViewRoot), so no inset API is added here.

// MARK: - android.widget.RadioButton

/// android.widget.RadioButton built in code (`RadioButton(context)`, Widget.Material.Light.CompoundButton.RadioButton):
/// the `?android:listChoiceIndicatorSingle` button (btn_radio_material, 32 x 32 dp) at the start, before the text
/// (CompoundButton.getCompoundPaddingLeft / Right add its width on the start side; onDraw places it by the vertical
/// gravity). The vector is drawn as the framework draws its frames: a ring of radius 9 dp outside, 7 dp inside (its
/// middle at 8 dp, 2 dp thick) around the button's centre, plus a 5 dp dot when checked; both in the button tint for the
/// state (default colorControlActivated checked, the unchecked control colour otherwise). The ring / dot animation is
/// not drawn (the end frame is).
///
/// RadioButton.toggle only checks: "if the radio button is already checked, this method will not toggle the radio
/// button". The group's own listener (CompoundButton.setOnCheckedChangeWidgetListener, set by RadioGroup) runs after
/// the button's OnCheckedChangeListener, as in CompoundButton.setChecked.
class ARadioButton: ACompoundButton {
    /// CompoundButton.setButtonTintList / getButtonTintList.
    var buttonTintList: AColorStateList? {
        didSet { invalidate() }
    }

    /// The RadioGroup this button belongs to (RadioGroup's mChildOnCheckedChangeListener, set when it is added).
    weak var aw_group: ARadioGroup?

    private let ringPaint = APaint(APaint.ANTI_ALIAS_FLAG)

    override init() {
        super.init()
        isClickable = true
        isFocusable = true
    }

    override init(style: Style) {
        super.init(style: style)
        isClickable = true
        isFocusable = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func setButtonTintList(_ tint: AColorStateList?) { buttonTintList = tint }

    /// RadioButton.toggle: an unchecked button is checked; a checked one stays checked.
    override func toggle() {
        if !isChecked {
            super.toggle()
        }
    }

    /// CompoundButton.setChecked: the button's listener (super), then the group's widget listener.
    override func setChecked(_ checked: Bool) {
        let changed = isChecked != checked
        super.setChecked(checked)
        if changed {
            aw_group?.aw_childCheckedChanged(self, checked)
        }
    }

    /// The button drawable's intrinsic size (32 dp).
    private var buttonSize: Int { ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, 32) }

    override var compoundPaddingLeft: Int {
        if isLayoutRtl { return super.compoundPaddingLeft }
        return super.compoundPaddingLeft + buttonSize
    }

    override var compoundPaddingRight: Int {
        if !isLayoutRtl { return super.compoundPaddingRight }
        return super.compoundPaddingRight + buttonSize
    }

    override func onDraw(_ canvas: ACanvas) {
        let size = buttonSize
        let verticalGravity = gravity & AGravity.VERTICAL_GRAVITY_MASK
        let top: Int
        switch verticalGravity {
        case AGravity.BOTTOM: top = height - size
        case AGravity.CENTER_VERTICAL: top = (height - size) / 2
        default: top = 0
        }
        let left = isLayoutRtl ? width - size : 0
        let unit = Float(size) / 32
        let fallback = isChecked ? AWMaterialColors.colorControlActivated : AColor.argb(0x8A, 0, 0, 0)
        let color = buttonTintList?.getColorForState(drawableState, fallback) ?? fallback
        let cx = Float(left) + 16 * unit
        let cy = Float(top) + 16 * unit
        ringPaint.color = color
        ringPaint.style = .STROKE
        ringPaint.strokeWidth = 2 * unit
        canvas.drawCircle(cx, cy, 8 * unit, ringPaint)
        if isChecked {
            ringPaint.style = .FILL
            canvas.drawCircle(cx, cy, 5 * unit, ringPaint)
        }
        super.onDraw(canvas)
    }
}

// MARK: - android.widget.RadioGroup

/// android.widget.RadioGroup built in code: a LinearLayout (vertical by default, as RadioGroup's constructor sets
/// without attributes) whose RadioButton children check one another out. A button that is already checked when it is
/// added becomes the group's checked button (RadioGroup.addView); a button that gets checked later unchecks the
/// previous one (RadioGroup.CheckedStateTracker, with mProtectFromCheckedChange around the unchecking). The checked
/// button is kept by reference (AndroidKit view ids are optional strings; RadioGroup keeps the id).
class ARadioGroup: ALinearLayout {
    // RadioGroup.HORIZONTAL / VERTICAL are LinearLayout's (ARadioGroup.VERTICAL is the inherited static).

    private weak var aw_checked: ARadioButton?
    private var aw_protectFromCheckedChange = false

    override init() {
        super.init()
        orientation = ALinearLayout.VERTICAL
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// RadioGroup.getCheckedRadioButtonId as the button itself (nil = no button checked).
    var checkedRadioButton: ARadioButton? { return aw_checked }

    /// RadioGroup.addView: a checked button becomes the group's choice; every RadioButton child reports to the group.
    override func addView(_ child: AView, _ index: Int, _ params: AViewGroup.LayoutParams) {
        if let button = child as? ARadioButton {
            if button.isChecked {
                aw_protectFromCheckedChange = true
                if let current = aw_checked, current !== button { current.setChecked(false) }
                aw_protectFromCheckedChange = false
                aw_checked = button
            }
            button.aw_group = self
        }
        super.addView(child, index, params)
    }

    /// RadioGroup.CheckedStateTracker.onCheckedChanged.
    func aw_childCheckedChanged(_ button: ARadioButton, _ isChecked: Bool) {
        // Prevents from infinite recursion.
        if aw_protectFromCheckedChange { return }
        aw_protectFromCheckedChange = true
        if let current = aw_checked, current !== button { current.setChecked(false) }
        aw_protectFromCheckedChange = false
        aw_checked = button
    }
}
