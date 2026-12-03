import Foundation

// Port of game/TeamCourtFloor.kt (Android fea74ed, new in 1dd9986), statement by statement.
// Kotlin `object`s are Swift enums with static members; the Kotlin parameter names are the labels (DESIGN 2.1), and
// every function also has its Kotlin positional call form. `data class PaintedHalfCourt` is a struct with the Kotlin
// default (`sidelineXAtHalfLine = sidelineX`, Swift `Float?`) and its positional constructor form.
// Numbers: Float maths in the Kotlin operation order; kotlin.math.abs on Float is Swift `abs`.

/**
 * The 2-on-2 / 3-on-3 floor drawn like a real court around the game's baskets (owner, 2026-12-03: the pole stood
 * on the painted floor and the ring hung over the key, about 2.5 m in front of the painted end line).
 *
 * The baskets and every game distance stay where they were; the court picture is laid on the floor so that its
 * painted lines match them:
 * - the painted end line on the out-of-bounds line behind each basket ([END_LINE_M]), 1.63 m behind the middle
 *   of the ring (a real court: 1.575 m);
 * - the painted basket spot (the middle of the small restricted arc under the basket) on the ring ([RING_M]),
 *   so the key, the free-throw line, the restricted arc and the 3-point arc are drawn around the real ring;
 * - the painted half-court line on the middle of the court;
 * - the painted sidelines on the out-of-bounds lines at the sides ([SIDELINE_M]).
 * Between the ring and the half-court line the picture keeps one depth scale ([courtScale], about 0.71), so its
 * circles and arcs stay round apart from that scale. The narrow strip between the painted basket spot and the
 * painted end line is stretched to the real 1.63 m: there the 3-point arc and the key run straight to the end line,
 * like the straight corner parts of a real 3-point line. Beyond the end line the floor fades to the picture's
 * own plain colour behind its end line, so no baked basket or seam shows behind our baskets.
 *
 * Positions on the floor are metres from the middle of the court: x sideways, z along the court (the floor is the
 * same at both ends). Picture positions are metres in TripleShotCourtFloorCalibration's 1-on-1 metric: dz in
 * front of its basket point, x sideways. The GPU floor (TripleShotPremiumRenderer, uTeamPaint) does the same sums.
 */
enum TeamCourtFloor {
    /** Middle of each ring from the middle of the court (TripleShotWorldCoordinates.team of source y 304 / 758). */
    static let RING_M: Float = 7.718
    /** The end line: the out-of-bounds line behind each basket (source y 255 / 805 = 9.38 / 9.32 m). */
    static let END_LINE_M: Float = 9.35
    /** The sidelines: the out-of-bounds lines at the sides (source x 309 / 1359). */
    static let SIDELINE_M: Float = 7.35
    /** The last strip before the end line keeps the picture's own scale, so the painted end line keeps its width. */
    static let LINE_KEEP_M: Float = 0.15
    /** Beyond the end line the floor starts fading to the plain colour this far out, over [APRON_FADE_M]. */
    static let APRON_START_M: Float = 0.12
    static let APRON_FADE_M: Float = 0.25
    /** The plain colour beyond the end line is the picture's floor this far behind its end line. */
    static let APRON_SAMPLE_BEHIND_M: Float = 0.25

    /** Middle of the ring to the end line. */
    static var RING_TO_END_LINE_M: Float { return END_LINE_M - RING_M }

    /**
     * Where one court picture's painted half court lies, in picture metres: its end line, its basket spot (the
     * middle of the restricted arc), its half-court line (all dz), the basket spot's x and half the distance
     * between its painted sidelines at the end line ([sidelineX]) and at the half-court line
     * ([sidelineXAtHalfLine]; only Fairy Falls' picture is not a rectangle in picture metres).
     */
    struct PaintedHalfCourt: Hashable {
        var endLineDz: Float
        var ringDz: Float
        var halfLineDz: Float
        var ringX: Float
        var sidelineX: Float
        var sidelineXAtHalfLine: Float

        init(endLineDz: Float, ringDz: Float, halfLineDz: Float, ringX: Float, sidelineX: Float,
             sidelineXAtHalfLine: Float? = nil) {
            self.endLineDz = endLineDz
            self.ringDz = ringDz
            self.halfLineDz = halfLineDz
            self.ringX = ringX
            self.sidelineX = sidelineX
            self.sidelineXAtHalfLine = sidelineXAtHalfLine ?? sidelineX
        }

        /// Kotlin positional constructor form `PaintedHalfCourt(endLineDz, ringDz, halfLineDz, ringX, sidelineX[, atHalf])`.
        init(_ endLineDz: Float, _ ringDz: Float, _ halfLineDz: Float, _ ringX: Float, _ sidelineX: Float,
             _ sidelineXAtHalfLine: Float? = nil) {
            self.init(endLineDz: endLineDz, ringDz: ringDz, halfLineDz: halfLineDz, ringX: ringX, sidelineX: sidelineX,
                      sidelineXAtHalfLine: sidelineXAtHalfLine)
        }
    }

    /** Floor metres per picture metre between the ring and the half-court line. */
    static func courtScale(p: PaintedHalfCourt) -> Float { return RING_M / (p.halfLineDz - p.ringDz) }

    /** Floor metres per picture metre sideways, at the end line. */
    static func sideScale(p: PaintedHalfCourt) -> Float { return SIDELINE_M / p.sidelineX }

    /** Half the distance between the painted sidelines at picture depth [dz]. */
    static func sidelineXAt(p: PaintedHalfCourt, dz: Float) -> Float {
        let f: Float = ((dz - p.endLineDz) / (p.halfLineDz - p.endLineDz)).coerceIn(0, 1)
        return p.sidelineX + (p.sidelineXAtHalfLine - p.sidelineX) * f
    }

    /** The picture dz shown at [zM] metres from the middle of the court (either half). */
    static func pictureDz(p: PaintedHalfCourt, zM: Float) -> Float {
        let a = abs(zM)
        if a <= RING_M { return p.ringDz + (RING_M - a) * (p.halfLineDz - p.ringDz) / RING_M }
        let keepFrom: Float = END_LINE_M - LINE_KEEP_M
        if a <= keepFrom {
            let keptLine: Float = p.endLineDz + LINE_KEEP_M
            return p.ringDz - (a - RING_M) * (p.ringDz - keptLine) / (keepFrom - RING_M)
        }
        return p.endLineDz + LINE_KEEP_M - (a - keepFrom)
    }

    /** The picture x shown at [xM] metres from the middle of the court sideways, at picture depth [dz]. */
    static func pictureX(p: PaintedHalfCourt, xM: Float, dz: Float) -> Float {
        return p.ringX + xM * sidelineXAt(p: p, dz: dz) / SIDELINE_M
    }

    /** 0 on the court, rising to 1 (the plain colour) just beyond the end line. */
    static func apron01(zM: Float) -> Float {
        return ((abs(zM) - END_LINE_M - APRON_START_M) / APRON_FADE_M).coerceIn(0, 1)
    }

    /// Kotlin positional call forms.
    static func courtScale(_ p: PaintedHalfCourt) -> Float { return courtScale(p: p) }
    static func sideScale(_ p: PaintedHalfCourt) -> Float { return sideScale(p: p) }
    static func sidelineXAt(_ p: PaintedHalfCourt, _ dz: Float) -> Float { return sidelineXAt(p: p, dz: dz) }
    static func pictureDz(_ p: PaintedHalfCourt, _ zM: Float) -> Float { return pictureDz(p: p, zM: zM) }
    static func pictureX(_ p: PaintedHalfCourt, _ xM: Float, _ dz: Float) -> Float {
        return pictureX(p: p, xM: xM, dz: dz)
    }
    static func apron01(_ zM: Float) -> Float { return apron01(zM: zM) }
}
