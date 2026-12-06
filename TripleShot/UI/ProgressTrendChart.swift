import Foundation

// Port of ui/ProgressTrendChart.kt (Android 6b21d6b, new in 8ff9833, d44b16d), statement by statement.
//
// `ProgressTrendChart(context)` is `ProgressTrendChart()`; `resources.displayMetrics` is `AResources.displayMetrics`
// (the same display), so `density` and `sp` need no view. Units are Android pixels. The Kotlin `data class Column` is a
// plain struct (only built and read, never compared). Kotlin `Paint(...).apply { ... }` initialisers are closures;
// `columns` / `rightToLeftLabels` custom setters are `didSet`. `maxOfOrNull` is `max()` of the measured widths.
// Kotlin `floatArrayOf(x, y)` points are `[Float]`. The texts the Kotlin draws with raw U+2066 / U+2069 isolates and
// the en dash are written as escapes. `TextPaint(labelPaint)` is APaint(labelPaint); `StaticLayout.Builder` with its
// defaults (spacing 1 / 0, no ellipsis, unlimited lines, BREAK_STRATEGY_SIMPLE) plus the Kotlin's RTL direction,
// centre alignment and includePad false is AndroidKit's ALayout.

/**
 * A small graph of [ProgressTrend.Point]s for My progress (owner, 2026-12-03): the percentage of correct answers as a
 * line with its value above each point, a light bar for how many answers each week or month has, the date under it
 * and the number of answers under the date. A period without answers is a gap in the line.
 *
 * Time runs from left (oldest) to right (newest) in both languages, as graphs do in Hebrew too; the texts are in the
 * screen's language. All numbers come from [ProgressTrend]; this view only draws them.
 */
final class ProgressTrendChart: AView {
    /** One column: its date label (already in the screen's language) and its point. */
    struct Column {
        let label: String
        let point: ProgressTrend.Point

        init(label: String, point: ProgressTrend.Point) {
            self.label = label
            self.point = point
        }

        /// Kotlin positional constructor `Column(label, point)`.
        init(_ label: String, _ point: ProgressTrend.Point) {
            self.init(label: label, point: point)
        }
    }

    var columns: [Column] = [] {
        didSet { requestLayout(); invalidate() }
    }

    /** Hebrew dates read right to left ("30 בנוב׳": the day on the right) inside a graph whose time runs left to right. */
    var rightToLeftLabels: Bool = false {
        didSet { invalidate() }
    }

    private let density: Float = AResources.displayMetrics.density
    private func dp(_ v: Float) -> Float { return v * density }
    private func sp(_ v: Float) -> Float {
        return ATypedValue.applyDimension(ATypedValue.COMPLEX_UNIT_SP, v, AResources.displayMetrics)
    }

    private let purple = AColor.parseColor("#7042B8")
    private let gridPaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#DCD6E6"); p.strokeWidth = 1 * AResources.displayMetrics.density; p.style = APaint.Style.STROKE
        return p
    }()
    private let barPaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#E9E4F1")
        return p
    }()
    private let linePaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#7042B8"); p.strokeWidth = 2.5 * AResources.displayMetrics.density; p.style = APaint.Style.STROKE
        p.strokeJoin = APaint.Join.ROUND
        p.strokeCap = APaint.Cap.ROUND
        return p
    }()
    private let dotPaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#7042B8")
        return p
    }()
    private let dotRing: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.WHITE
        return p
    }()
    private let valuePaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#3B2A63"); p.typeface = ATypeface.DEFAULT_BOLD; p.textAlign = APaint.Align.CENTER
        return p
    }()
    private let labelPaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#3B4C54"); p.textAlign = APaint.Align.CENTER
        return p
    }()
    private let countPaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#7B888D"); p.textAlign = APaint.Align.CENTER
        return p
    }()
    private let axisPaint: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.color = AColor.parseColor("#8A949A"); p.textAlign = APaint.Align.RIGHT
        return p
    }()

    /** Space for the value above a 100% point, the plot, the date row and the count row. */
    private var valueRoom: Float { return sp(12) + dp(8) }
    private var plotHeight: Float { return dp(84) }
    private var labelRow: Float { return sp(12) + dp(8) }
    private var countRow: Float { return sp(11) + dp(4) }
    private var axisWidth: Float { return dp(34) }

    override func onMeasure(_ widthMeasureSpec: Int, _ heightMeasureSpec: Int) {
        let height = (valueRoom + plotHeight + labelRow + countRow + dp(4)).toInt()
        setMeasuredDimension(AMeasureSpec.getSize(widthMeasureSpec), AView.resolveSize(height, heightMeasureSpec))
    }

    override func onDraw(_ canvas: ACanvas) {
        let list = columns
        if list.isEmpty { return }
        let left = axisWidth
        let right = width.toFloat() - dp(4)
        let top = valueRoom
        let bottom = top + plotHeight
        let column = (right - left) / list.count.toFloat()

        // Fit the texts in a column: never smaller than 10 sp.
        func fit(_ paint: APaint, _ size: Float, _ texts: [String]) {
            paint.textSize = sp(size)
            let widest = texts.map { paint.measureText($0) }.max() ?? 0
            if widest > column - dp(4) { paint.textSize = (paint.textSize * (column - dp(4)) / widest).coerceAtLeast(sp(10)) }
        }
        fit(labelPaint, 12, list.map { $0.label })
        fit(valuePaint, 12, list.map { _ in "100%" })
        countPaint.textSize = sp(11)
        axisPaint.textSize = sp(10)

        // Grid at 0, 50 and 100% with its labels on the left.
        for level in [0, 50, 100] {
            let y = bottom - plotHeight * level.toFloat() / 100
            canvas.drawLine(left, y, right, y, gridPaint)
            canvas.drawText("\u{2066}\(level)%\u{2069}", left - dp(6), y + axisPaint.textSize * 0.35, axisPaint)
        }

        // Light bars: the number of answers, the busiest period reaching 40% of the plot.
        let most = (list.map { $0.point.total }.max() ?? 0).coerceAtLeast(1)
        for (i, c) in list.enumerated() {
            if c.point.total == 0 { continue }
            let middle = left + column * (i.toFloat() + 0.5)
            let barHeight = (plotHeight * 0.4 * c.point.total.toFloat() / most.toFloat()).coerceAtLeast(dp(3))
            let half = (column * 0.28).coerceAtMost(dp(12))
            canvas.drawRoundRect(ARectF(middle - half, bottom - barHeight, middle + half, bottom), dp(3), dp(3), barPaint)
        }

        // The line joins neighbouring periods only: a period without answers is a gap.
        let points: [[Float]?] = list.enumerated().map { (i, c) -> [Float]? in
            guard let p = c.point.percent else { return nil }
            return [left + column * (i.toFloat() + 0.5), bottom - plotHeight * p.toFloat() / 100]
        }
        let line = APath()
        for i in kuntil(1, points.count) {
            guard let a = points[i - 1] else { continue }
            guard let b = points[i] else { continue }
            line.moveTo(a[0], a[1]); line.lineTo(b[0], b[1])
        }
        canvas.drawPath(line, linePaint)
        for (i, p) in points.enumerated() {
            guard let p = p else { continue }
            canvas.drawCircle(p[0], p[1], dp(5), dotRing)
            canvas.drawCircle(p[0], p[1], dp(3.6), dotPaint)
            let percent = list[i].point.percent.map { String($0) } ?? "null"
            canvas.drawText("\u{2066}\(percent)%\u{2069}", p[0], p[1] - dp(8), valuePaint)
        }

        // Dates, then the number of answers ("–" for none).
        for (i, c) in list.enumerated() {
            let middle = left + column * (i.toFloat() + 0.5)
            let labelBaseline = bottom + dp(6) + labelPaint.textSize * 0.8
            drawLabel(canvas: canvas, label: c.label, middle: middle, baseline: labelBaseline)
            let count = c.point.total == 0 ? "\u{2013}" : String(c.point.total)
            canvas.drawText(count, middle, labelBaseline + dp(3) + countPaint.textSize, countPaint)
        }
    }

    /** A date label centred on [middle], its baseline at [baseline]; laid out right to left for Hebrew (Canvas.drawText
     * would order "30 בנוב׳" left to right). */
    private func drawLabel(canvas: ACanvas, label: String, middle: Float, baseline: Float) {
        if !rightToLeftLabels {
            canvas.drawText(label, middle, baseline, labelPaint)
            return
        }
        let paint = APaint(labelPaint)
        paint.textAlign = APaint.Align.LEFT
        let width = paint.measureText(label).rounded(.up).toInt() + 2
        // `StaticLayout.Builder.obtain(label, 0, label.length, paint, width).setTextDirection(RTL)
        //  .setAlignment(ALIGN_CENTER).setIncludePad(false).build()`.
        let layout = ALayout(text: label, paint: paint, width: width, alignment: .ALIGN_CENTER, textDir: .RTL,
                             spacingMult: 1, spacingAdd: 0, includePad: false, ellipsize: nil,
                             ellipsizedWidth: width, maxLines: Int(Int32.max),
                             breakStrategy: ALayout.BREAK_STRATEGY_SIMPLE)
        canvas.save()
        canvas.translate(middle - width.toFloat() / 2, baseline - layout.getLineBaseline(0).toFloat())
        layout.draw(canvas)
        canvas.restore()
    }
}
