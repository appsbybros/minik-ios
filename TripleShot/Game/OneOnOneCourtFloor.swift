import Foundation

// Port of game/OneOnOneCourtFloor.kt (Android fea74ed; new in 1dd9986), statement by statement. Kotlin
// `object OneOnOneCourtFloor` -> an enum with static members. Every function has the labelled form (the Kotlin
// parameter names) and the positional form. Float maths in the Kotlin operation order. TeamCourtFloor (its constants,
// `RING_TO_END_LINE_M` and the `PaintedHalfCourt` struct) is game/TeamCourtFloor.kt's port.

/**
 * The 1-on-1 floor (also HORSE and the shooting challenge on a landscape court picture) laid like a real court
 * around its one basket, the same way as [TeamCourtFloor] (owner, 2026-12-03): the painted basket spot under the
 * ring and the painted end line [TeamCourtFloor.RING_TO_END_LINE_M] behind it. In front of the ring the picture
 * keeps its own scale (the 1-on-1 floor is in real metres: the painted 3-point arc is 6.4-7.5 m out); only the
 * narrow strip between the painted basket spot and the painted end line is stretched, so the key and the 3-point
 * line run straight to the end line. Beyond the end line the floor fades to the picture's plain colour.
 *
 * [dzM] is metres in front of the ring (negative behind it); picture dz as in [TeamCourtFloor.PaintedHalfCourt].
 * The GPU floor (TripleShotPremiumRenderer, 1-on-1 branch) does the same sums.
 */
enum OneOnOneCourtFloor {
    /** The picture dz shown [dzM] metres in front of the ring. */
    static func pictureDz(p: TeamCourtFloor.PaintedHalfCourt, dzM: Float) -> Float {
        if dzM >= 0 { return p.ringDz + dzM }
        let keepFrom = TeamCourtFloor.RING_TO_END_LINE_M - TeamCourtFloor.LINE_KEEP_M
        let behind = -dzM
        if behind <= keepFrom {
            let keptLine = p.endLineDz + TeamCourtFloor.LINE_KEEP_M
            return p.ringDz - behind * (p.ringDz - keptLine) / keepFrom
        }
        return p.endLineDz + TeamCourtFloor.LINE_KEEP_M - (behind - keepFrom)
    }

    /** The picture x shown [xM] metres right of the ring. */
    static func pictureX(p: TeamCourtFloor.PaintedHalfCourt, xM: Float) -> Float { return p.ringX + xM }

    /** 0 on the court, rising to 1 (the plain colour) just behind the end line. */
    static func apron01(dzM: Float) -> Float {
        return ((-dzM - TeamCourtFloor.RING_TO_END_LINE_M - TeamCourtFloor.APRON_START_M) / TeamCourtFloor.APRON_FADE_M)
            .coerceIn(0, 1)
    }

    // Kotlin positional call forms.
    static func pictureDz(_ p: TeamCourtFloor.PaintedHalfCourt, _ dzM: Float) -> Float { return pictureDz(p: p, dzM: dzM) }
    static func pictureX(_ p: TeamCourtFloor.PaintedHalfCourt, _ xM: Float) -> Float { return pictureX(p: p, xM: xM) }
    static func apron01(_ dzM: Float) -> Float { return apron01(dzM: dzM) }
}
