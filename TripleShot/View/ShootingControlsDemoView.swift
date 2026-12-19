import Foundation

// Port of view/ShootingControlsDemoView.kt (Android b0a04a9, new in 6aeefb4), statement by statement.
//
// `ShootingControlsDemoView(context, kind)` is `ShootingControlsDemoView(kind:)` (or `ShootingControlsDemoView(kind)`);
// `resources.displayMetrics.density` is `AResources.displayMetrics.density` (the same display). Units are Android
// pixels. `SystemClock.uptimeMillis()` is ASystemClock.uptimeMillis(); `sin` is computed in Double like kotlin.math on
// the JVM (ksin); colours `0xFF...toInt()` are argbInt(0xFF...). android.graphics.Camera is AndroidKit's ACamera
// (AKitAdditionsWorld.swift).
//
// iOS change required by the platform: Android's `canvas.concat(matrix)` keeps the camera matrix's perspective, but a
// Core Graphics context only takes affine transforms (ACanvas.concat applies the affine part). So the tilted phone
// (its body, its screen and the ball on it, drawn between canvas.save() and canvas.restore() in Kotlin) is drawn
// through the same matrix point by point: each outline is sampled, mapped with AMatrix.mapPoints (perspective
// included) and filled or stroked as a path. Straight lines stay straight under the projective map, so the ball's two
// lines map by their ends. The picture is the Android one.

/**
 * The small moving picture in the shooting controls window (owner 2026-12-04: the controls "should show a popup
 * explaining it"). [Kind.DRAG]: a finger drags down from the ball, the arc grows, the finger lets go and the ball flies
 * into the basket. [Kind.TILT]: a phone turns left and right (aim), tilts back (arc) and flicks forward (shoot). It loops
 * while it is on screen and has no words, so it needs no translation.
 */
final class ShootingControlsDemoView: AView {
    enum Kind: String, KotlinEnum {
        case DRAG
        case TILT
    }

    private let kind: Kind
    private let d: Float = AResources.displayMetrics.density
    private let started: Int64 = ASystemClock.uptimeMillis()
    private let fill = APaint(APaint.ANTI_ALIAS_FLAG)
    private let stroke: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.style = APaint.Style.STROKE; p.strokeCap = APaint.Cap.ROUND; p.strokeJoin = APaint.Join.ROUND
        return p
    }()
    private let dots: APaint = {
        let p = APaint(APaint.ANTI_ALIAS_FLAG)
        p.style = APaint.Style.STROKE; p.strokeCap = APaint.Cap.ROUND
        return p
    }()
    private let camera = ACamera()
    private let matrix = AMatrix()
    private let path = APath()
    private let rect = ARectF()

    init(kind: Kind) {
        self.kind = kind
        super.init()
        contentDescription = nil
        importantForAccessibility = AView.IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    /// Kotlin positional constructor form `ShootingControlsDemoView(context, kind)` without the context.
    convenience init(_ kind: Kind) {
        self.init(kind: kind)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func onMeasure(_ widthMeasureSpec: Int, _ heightMeasureSpec: Int) {
        let w = AMeasureSpec.getSize(widthMeasureSpec)
        let h = Int(118 * d)
        setMeasuredDimension(w, AView.resolveSize(h, heightMeasureSpec))
    }

    override func onDraw(_ canvas: ACanvas) {
        let w = Float(width)
        let h = Float(height)
        if w <= 0 || h <= 0 { return }
        let t: Float = Float((ASystemClock.uptimeMillis() - started) % Self.CYCLE_MS) / Float(Self.CYCLE_MS)
        // A soft card behind the picture.
        fill.color = argbInt(0xFFEAF6FF)
        rect.set(0, 0, w, h)
        canvas.drawRoundRect(rect, 16 * d, 16 * d, fill)
        let hoopX: Float = w * 0.80
        let hoopY: Float = h * 0.30
        drawBasket(canvas, hoopX, hoopY)
        if kind == .DRAG { drawDrag(canvas, t, w, h, hoopX, hoopY) } else { drawTilt(canvas, t, w, h, hoopX, hoopY) }
        postInvalidateOnAnimation()
    }

    private func drawBasket(_ canvas: ACanvas, _ x: Float, _ y: Float) {
        stroke.color = argbInt(0xFF5B6B7A)
        stroke.strokeWidth = 2.5 * d
        canvas.drawLine(x + 17 * d, y - 22 * d, x + 17 * d, y + 8 * d, stroke) // the glass, from the side
        stroke.color = argbInt(0xFFE8541E)
        stroke.strokeWidth = 3 * d
        canvas.drawLine(x - 15 * d, y, x + 15 * d, y, stroke) // the rim
        stroke.color = argbInt(0xFFB8C4CE)
        stroke.strokeWidth = 1.2 * d
        for i in 0...3 {
            let top: Float = x - 15 * d + Float(i) * 10 * d
            canvas.drawLine(top, y, x - 8 * d + Float(i) * 5.3 * d, y + 16 * d, stroke) // the net
        }
    }

    private func drawBall(_ canvas: ACanvas, _ x: Float, _ y: Float, _ alpha: Int = 255) {
        let r: Float = 9 * d
        fill.color = argbInt(0xFFF28A2E); fill.alpha = alpha
        canvas.drawCircle(x, y, r, fill)
        fill.alpha = 255
        stroke.color = argbInt(0xFF6B2E0C); stroke.alpha = alpha; stroke.strokeWidth = 1.2 * d
        canvas.drawCircle(x, y, r, stroke)
        canvas.drawLine(x - r, y, x + r, y, stroke)
        canvas.drawLine(x, y - r, x, y + r, stroke)
        stroke.alpha = 255
    }

    /** A point on the arc from (x0, y0) to the basket, [u] 0..1, rising [lift] above the straight line. */
    private func arcX(_ x0: Float, _ x1: Float, _ u: Float) -> Float { return x0 + (x1 - x0) * u }
    private func arcY(_ y0: Float, _ y1: Float, _ u: Float, _ lift: Float) -> Float { return y0 + (y1 - y0) * u - lift * 4 * u * (1 - u) }

    private func drawArc(_ canvas: ACanvas, _ x0: Float, _ y0: Float, _ x1: Float, _ y1: Float, _ lift: Float, _ upTo: Float, _ alpha: Int) {
        dots.color = argbInt(0xFFF2B630); dots.alpha = alpha
        dots.strokeWidth = 3 * d
        dots.pathEffect = ADashPathEffect([0.1, 7 * d], 0)
        path.reset()
        path.moveTo(x0, y0)
        let steps = 24
        for i in 1...steps {
            let u: Float = upTo * Float(i) / Float(steps)
            path.lineTo(arcX(x0, x1, u), arcY(y0, y1, u, lift))
        }
        canvas.drawPath(path, dots)
    }

    private func drawFinger(_ canvas: ACanvas, _ x: Float, _ y: Float, _ alpha: Int) {
        fill.color = argbInt(0xFF2869BD); fill.alpha = Int(Float(alpha) * 0.25)
        canvas.drawCircle(x, y, 17 * d, fill)
        fill.color = argbInt(0xFFFFFFFF); fill.alpha = alpha
        canvas.drawCircle(x, y, 10 * d, fill)
        stroke.color = argbInt(0xFF2869BD); stroke.alpha = alpha; stroke.strokeWidth = 2.5 * d
        canvas.drawCircle(x, y, 10 * d, stroke)
        fill.alpha = 255; stroke.alpha = 255
    }

    private func arrow(_ canvas: ACanvas, _ x: Float, _ y0: Float, _ y1: Float, _ alpha: Int) {
        stroke.color = argbInt(0xFF2869BD); stroke.alpha = alpha; stroke.strokeWidth = 2.5 * d
        canvas.drawLine(x, y0, x, y1, stroke)
        let dir: Float = y1 > y0 ? -1 : 1
        canvas.drawLine(x, y1, x - 5 * d, y1 + dir * 6 * d, stroke)
        canvas.drawLine(x, y1, x + 5 * d, y1 + dir * 6 * d, stroke)
        stroke.alpha = 255
    }

    private func ease(_ x: Float) -> Float {
        let it = x.coerceIn(0, 1)
        return it * it * (3 - 2 * it)
    }
    private func phase(_ t: Float, _ from: Float, _ to: Float) -> Float { return ((t - from) / (to - from)).coerceIn(0, 1) }

    private func drawDrag(_ canvas: ACanvas, _ t: Float, _ w: Float, _ h: Float, _ hoopX: Float, _ hoopY: Float) {
        let ballX: Float = w * 0.24
        let ballY: Float = h * 0.62
        let pull = ease(phase(t, 0.10, 0.42))
        let aim: Float = ksin(phase(t, 0.10, 0.42) * 2 * PI_F) * 8 * d
        let released = t >= 0.50
        let flight = ease(phase(t, 0.50, 0.78))
        let lift: Float = h * (0.08 + 0.20 * pull)
        if !released {
            if pull > 0.02 { drawArc(canvas, ballX, ballY, hoopX, hoopY - 6 * d, lift, 1, Int(255 * pull)) }
            drawBall(canvas, ballX, ballY)
            let fingerAlpha = Int(255 * phase(t, 0.02, 0.10) * (1 - phase(t, 0.44, 0.50)))
            let fy: Float = ballY + pull * h * 0.26
            if pull > 0.05 { arrow(canvas, ballX - 24 * d, ballY + 2 * d, ballY + 2 * d + pull * h * 0.24, fingerAlpha) }
            drawFinger(canvas, ballX + aim, fy, fingerAlpha)
        } else {
            let finalLift: Float = h * 0.28
            if t < 0.80 {
                drawArc(canvas, ballX, ballY, hoopX, hoopY - 6 * d, finalLift, 1, Int(255 * (1 - flight)))
                drawBall(canvas, arcX(ballX, hoopX, flight), arcY(ballY, hoopY - 6 * d, flight, finalLift))
            } else {
                // Through the net and down.
                let drop = ease(phase(t, 0.80, 0.97))
                drawBall(canvas, hoopX, hoopY - 6 * d + drop * h * 0.5, Int(255 * (1 - phase(t, 0.90, 0.99))))
            }
        }
    }

    private func drawTilt(_ canvas: ACanvas, _ t: Float, _ w: Float, _ h: Float, _ hoopX: Float, _ hoopY: Float) {
        let cx: Float = w * 0.30
        let cy: Float = h * 0.58
        // Aim: turn left and right; arc: tilt back; shoot: a quick flick forward.
        let turn: Float = t < 0.32 ? ksin(phase(t, 0, 0.32) * 2 * PI_F) * 22 : 0
        let back: Float
        if t < 0.34 {
            back = 0
        } else if t < 0.56 {
            back = 34 * ease(phase(t, 0.34, 0.56))
        } else if t < 0.62 {
            back = 34 - 50 * ease(phase(t, 0.56, 0.62))
        } else if t < 0.74 {
            back = -16 + 16 * ease(phase(t, 0.62, 0.74))
        } else {
            back = 0
        }
        canvas.save()
        camera.save()
        camera.rotateX(back)
        camera.rotateY(turn)
        camera.getMatrix(matrix)
        camera.restore()
        matrix.preTranslate(-cx, -cy)
        matrix.postTranslate(cx, cy)
        // Kotlin `canvas.concat(matrix)`: the shapes below are mapped through the matrix instead (see the header).
        let pw: Float = 34 * d
        let ph: Float = 62 * d
        rect.set(cx - pw / 2, cy - ph / 2, cx + pw / 2, cy + ph / 2)
        fill.color = argbInt(0xFF243850)
        drawMappedRoundRect(canvas, rect, 7 * d, fill)
        rect.inset(3 * d, 5 * d)
        fill.color = argbInt(0xFF9ED8F5)
        drawMappedRoundRect(canvas, rect, 4 * d, fill)
        if t < 0.60 { drawMappedBall(canvas, cx, cy + 6 * d) }
        canvas.restore()
        // The curved arrows say how the phone moves at each moment.
        stroke.color = argbInt(0xFF2869BD); stroke.strokeWidth = 2.5 * d
        let armAlpha = t < 0.32 ? 255 : 0
        if armAlpha > 0 {
            stroke.alpha = armAlpha
            rect.set(cx - 30 * d, cy - 46 * d, cx + 30 * d, cy - 30 * d)
            canvas.drawArc(rect, 200, 140, false, stroke)
            stroke.alpha = 255
        }
        let flight = ease(phase(t, 0.60, 0.86))
        if t >= 0.60 && t <= 0.86 {
            let lift: Float = h * 0.16
            drawBall(canvas, arcX(cx, hoopX, flight), arcY(cy - 34 * d, hoopY - 6 * d, flight, lift))
        } else if t > 0.86 {
            let drop = ease(phase(t, 0.86, 0.99))
            drawBall(canvas, hoopX, hoopY - 6 * d + drop * h * 0.5, Int(255 * (1 - phase(t, 0.92, 0.99))))
        }
    }

    // MARK: - iOS: drawing through the camera's perspective matrix (Kotlin `canvas.concat(matrix)` + the draws)

    /** The outline [points] (x, y pairs) mapped through [matrix] as one closed path. */
    private func mappedPath(_ points: [Float]) -> APath {
        var mapped = points
        matrix.mapPoints(&mapped)
        let p = APath()
        var i = 0
        while i + 1 < mapped.count {
            if i == 0 { p.moveTo(mapped[0], mapped[1]) } else { p.lineTo(mapped[i], mapped[i + 1]) }
            i += 2
        }
        p.close()
        return p
    }

    /** `canvas.drawRoundRect(r, radius, radius, paint)` under the matrix: each corner sampled every 15 degrees. */
    private func drawMappedRoundRect(_ canvas: ACanvas, _ r: ARectF, _ radius: Float, _ paint: APaint) {
        var points: [Float] = []
        let corners: [(Float, Float, Float)] = [
            (r.right - radius, r.top + radius, -90), (r.right - radius, r.bottom - radius, 0),
            (r.left + radius, r.bottom - radius, 90), (r.left + radius, r.top + radius, 180)
        ]
        for (ccx, ccy, start) in corners {
            for k in 0...6 {
                let a = Double(start + Float(k) * 15) * Double.pi / 180
                points.append(ccx + radius * Float(cos(a)))
                points.append(ccy + radius * Float(sin(a)))
            }
        }
        canvas.drawPath(mappedPath(points), paint)
    }

    /** `canvas.drawCircle(x, y, radius, paint)` under the matrix, sampled every 10 degrees. */
    private func drawMappedCircle(_ canvas: ACanvas, _ x: Float, _ y: Float, _ radius: Float, _ paint: APaint) {
        var points: [Float] = []
        for k in 0..<36 {
            let a = Double(k) * 10 * Double.pi / 180
            points.append(x + radius * Float(cos(a)))
            points.append(y + radius * Float(sin(a)))
        }
        canvas.drawPath(mappedPath(points), paint)
    }

    /** `canvas.drawLine(...)` under the matrix (a straight line stays straight). */
    private func drawMappedLine(_ canvas: ACanvas, _ x0: Float, _ y0: Float, _ x1: Float, _ y1: Float, _ paint: APaint) {
        var ends: [Float] = [x0, y0, x1, y1]
        matrix.mapPoints(&ends)
        canvas.drawLine(ends[0], ends[1], ends[2], ends[3], paint)
    }

    /** [drawBall] at full alpha under the matrix (the ball on the tilted phone). */
    private func drawMappedBall(_ canvas: ACanvas, _ x: Float, _ y: Float) {
        let r: Float = 9 * d
        fill.color = argbInt(0xFFF28A2E); fill.alpha = 255
        drawMappedCircle(canvas, x, y, r, fill)
        fill.alpha = 255
        stroke.color = argbInt(0xFF6B2E0C); stroke.alpha = 255; stroke.strokeWidth = 1.2 * d
        drawMappedCircle(canvas, x, y, r, stroke)
        drawMappedLine(canvas, x - r, y, x + r, y, stroke)
        drawMappedLine(canvas, x, y - r, x, y + r, stroke)
        stroke.alpha = 255
    }

    static let CYCLE_MS: Int64 = 3600
}
