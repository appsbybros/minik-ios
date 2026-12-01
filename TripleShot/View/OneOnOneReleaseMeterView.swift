import Foundation

/// Port of `view/OneOnOneReleaseMeterView.kt` (Android f5bc7f9), statement by statement.
///
/// `OneOnOneReleaseMeterView(context, attrs)` is `OneOnOneReleaseMeterView()`; `resources.displayMetrics.density` is
/// `AResources.displayMetrics.density` (the same display). Units are Android pixels. `minOf`/`maxOf` on Floats are
/// `kmin`/`kmax`. Swift API: the Kotlin parameter names are the labels; the unlabelled forms forward to them.

/**
 * 1-on-1 jump-shot release meter (owner, 2026-11-30): while the shot button is held, a bar fills from the
 * gather to the landing; the green band is the top of the jump (ShotRelease.perfectBand01). No percentage is
 * shown before the ball leaves the hand. Mirrored for right-to-left layouts so it fills in reading order.
 */
final class OneOnOneReleaseMeterView: AView {
    private let density: Float = AResources.displayMetrics.density
    private let track: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.rgb(216, 229, 225)
        return p
    }()
    private let band: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.rgb(46, 196, 107)
        return p
    }()
    private let fill: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.argb(205, 8, 126, 112)
        return p
    }()
    private let marker: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.rgb(20, 33, 41)
        return p
    }()
    private let bandEdge: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.rgb(20, 120, 62)
        p.style = APaint.Style.STROKE
        p.strokeWidth = 1.2 * AResources.displayMetrics.density
        return p
    }()
    private let rect = ARectF()

    private(set) var progress01: Float = 0
    private(set) var bandStart01: Float = 0.45
    private(set) var bandEnd01: Float = 0.6

    func setBand(start01: Float, end01: Float) {
        bandStart01 = start01.coerceIn(0, 1)
        bandEnd01 = end01.coerceIn(bandStart01, 1)
        invalidate()
    }

    /// Kotlin positional call form `setBand(start01, end01)`.
    func setBand(_ start01: Float, _ end01: Float) {
        setBand(start01: start01, end01: end01)
    }

    func setProgress(value01: Float) {
        progress01 = value01.coerceIn(0, 1)
        invalidate()
    }

    /// Kotlin positional call form `setProgress(value01)`.
    func setProgress(_ value01: Float) {
        setProgress(value01: value01)
    }

    override func onDraw(_ canvas: ACanvas) {
        super.onDraw(canvas)
        let rtl = layoutDirection == AView.LAYOUT_DIRECTION_RTL
        let markerHalf: Float = 2 * density
        let left = Float(paddingLeft) + markerHalf
        let right = Float(width - paddingRight) - markerHalf
        let barHeight = Float(height - paddingTop - paddingBottom) * 0.62
        let top = Float(paddingTop) + (Float(height - paddingTop - paddingBottom) - barHeight) / 2
        let bottom = top + barHeight
        let radius = barHeight / 2
        let span = (right - left).coerceAtLeast(1)
        func x(_ v01: Float) -> Float { return rtl ? right - span * v01 : left + span * v01 }

        rect.set(left, top, right, bottom)
        canvas.drawRoundRect(rect, radius, radius, track)

        let fillEnd = x(progress01)
        rect.set(kmin(x(0), fillEnd), top, kmax(x(0), fillEnd), bottom)
        canvas.drawRoundRect(rect, radius, radius, fill)

        let b0 = x(bandStart01)
        let b1 = x(bandEnd01)
        rect.set(kmin(b0, b1), top - barHeight * 0.18, kmax(b0, b1), bottom + barHeight * 0.18)
        canvas.drawRoundRect(rect, radius * 0.6, radius * 0.6, band)
        canvas.drawRoundRect(rect, radius * 0.6, radius * 0.6, bandEdge)

        // The live moment: a dark needle that runs over the band.
        let needle = x(progress01)
        rect.set(needle - markerHalf, Float(paddingTop), needle + markerHalf, Float(height - paddingBottom))
        canvas.drawRoundRect(rect, markerHalf, markerHalf, marker)
    }
}
