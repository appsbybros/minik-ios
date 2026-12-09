import Foundation

// AndroidKit additions used by the screens of the Android 2026-12-09 review (Triple Shot iOS round I, UI part, Android
// aada212): the paragraph flag of the shooting games' answer feedback (ui/TripleShotGameFragment.kt
// `feedbackParagraphs`) and the "Don't show this again" check box of the leaderboard's numbers window
// (ui/LeaderboardInfoWindow.kt). Owner area: round I UI.

// MARK: - android.text.Spanned.SPAN_PARAGRAPH

extension ASpanned {
    /// Spanned.SPAN_PARAGRAPH (0x33): a paragraph span (AlignmentSpan) that starts and ends at paragraph boundaries.
    /// ASpannableString keeps the flag; ALayout reads an AlignmentSpan by the paragraph it covers whatever its flag.
    static let SPAN_PARAGRAPH = 51
}

// MARK: - android.widget.CheckBox on a light window

/// android.widget.CheckBox built in code (`CheckBox(context)`), as ACheckBox draws it, with the checked box's mark cut
/// out as on Android: btn_check_material_anim's check is a hole in the filled box, so the window behind shows through
/// it. ACheckBox paints that mark in the Topics dialog's dark navy (the only CheckBox the app had then, on a dark
/// dialog); on a light window it has to be the window's colour, [cutOutColor]. The box is filled again over ACheckBox's
/// mark (same geometry: an 18 dp box with 2 dp corners at (7, 7) dp of the 32 dp button, placed by the vertical gravity
/// at the start side) and the mark is drawn in [cutOutColor] with the same 2 dp stroke. Unchecked, nothing changes.
final class ACutOutCheckBox: ACheckBox {
    /// The colour behind the box (the window's card), shown through the check mark.
    var cutOutColor: Int = AColor.WHITE {
        didSet { invalidate() }
    }

    private let refillPaint = APaint(APaint.ANTI_ALIAS_FLAG)
    private let cutPaint = APaint(APaint.ANTI_ALIAS_FLAG)
    private let cutPath = APath()

    override func onDraw(_ canvas: ACanvas) {
        super.onDraw(canvas)
        if !isChecked { return }
        let size = ATypedValue.toDimensionPixelSize(ATypedValue.COMPLEX_UNIT_DIP, 32)
        let verticalGravity = gravity & AGravity.VERTICAL_GRAVITY_MASK
        let top: Int
        switch verticalGravity {
        case AGravity.BOTTOM: top = height - size
        case AGravity.CENTER_VERTICAL: top = (height - size) / 2
        default: top = 0
        }
        let left = isLayoutRtl ? width - size : 0
        let unit = Float(size) / 32
        let fallback = AWMaterialColors.colorControlActivated
        let color = buttonTintList?.getColorForState(drawableState, fallback) ?? fallback
        let box = ARectF(Float(left) + 7 * unit, Float(top) + 7 * unit, Float(left) + 25 * unit, Float(top) + 25 * unit)
        refillPaint.color = color
        refillPaint.style = .FILL
        canvas.drawRoundRect(box, 2 * unit, 2 * unit, refillPaint)
        cutPaint.color = cutOutColor
        cutPaint.style = .STROKE
        cutPaint.strokeWidth = 2 * unit
        cutPaint.strokeCap = .SQUARE
        cutPaint.strokeJoin = .MITER
        cutPath.reset()
        cutPath.moveTo(box.left + 3.5 * unit, box.top + 9 * unit)
        cutPath.lineTo(box.left + 7 * unit, box.top + 12.5 * unit)
        cutPath.lineTo(box.left + 14.5 * unit, box.top + 5 * unit)
        canvas.drawPath(cutPath, cutPaint)
    }
}
