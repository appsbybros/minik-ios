import Foundation

// Port of game/BlockBallDrawing.kt (Android 890dd28; new in 0497a72; 890dd28 changed only its comment: a 1-on-1 block is
// decided by game/BlockHand), statement by statement.
// Kotlin `class BlockBallDrawing` -> a final class; its private `enum class Mode` is a private enum; the companion's
// `const val`s and `smooth` are static members. A Kotlin `FloatArray(3)` is a three-element `[Float]` (a new array for
// every `offset`, as Kotlin returns a new FloatArray); `fill(0f)` sets the three elements to 0. Float maths in the Kotlin
// operation order. Every function has the labelled form (the Kotlin parameter names) and the positional form.

/**
 * Where a blocked 1-on-1 shot is DRAWN (lead 2026-12-06: "In 1-on-1, the ball must visibly meet the raised hand at contact
 * and bounce away from it; it should not hit the face 0.3-0.9 m (Kyra ~1.5 m) below the hand. The odds stay exactly as they
 * are now ... Choose the smoothest way with no visible jump or teleport").
 *
 * A 1-on-1 block is decided at the blocker's hand from his height, jump and Blocking (game/BlockHand, owner 2026-12-06),
 * which lies near, but not exactly at, the raised hand that is drawn (each picture's hand is where the artist put it). So
 * the ball is drawn a little away from where it really flies: as a block nears, the drawn ball eases toward the drawn hand
 * and is in it at the contact; then, as it bounces away, it eases back onto its real path. The real ball, and so every
 * decision (block, bounce, loose ball, rebound), is untouched: this only says how far from the real ball to draw it, as an
 * offset in metres (x, y, z of the court).
 *
 * The caller looks ahead (at most [EASE_IN_S]) for the coming contact and calls [expect] every frame while it sees one,
 * [expectNone] when it no longer does, [contact] when the block happens and [reset] when a new shot starts.
 */
final class BlockBallDrawing {
    private enum Mode { case NONE, TOWARD_HAND, BACK_TO_PATH }

    private var mode = Mode.NONE
    private var from: [Float] = [0, 0, 0]
    private var to: [Float] = [0, 0, 0]
    private var startS: Float = 0
    private var endS: Float = 0

    init() {}

    /** True while the drawn ball is (or may be) away from the real one. */
    var active: Bool { return mode != Mode.NONE }

    func reset() {
        mode = Mode.NONE
        for i in 0...2 { from[i] = 0; to[i] = 0 }
    }

    /**
     * A block is expected [inS] seconds after [nowS], with the drawn hand ([toX], [toY], [toZ]) metres from where the real
     * ball will then be. The ease toward the hand starts no earlier than [EASE_IN_S] before the contact.
     */
    func expect(nowS: Float, inS: Float, toX: Float, toY: Float, toZ: Float) {
        if mode != Mode.TOWARD_HAND {
            if inS > BlockBallDrawing.EASE_IN_S { return }
            startFrom(nowS: nowS)
            mode = Mode.TOWARD_HAND
        }
        endS = nowS + inS.coerceAtLeast(0)
        to[0] = toX; to[1] = toY; to[2] = toZ
    }

    /** No block is expected any more (the look-ahead lost it): ease back onto the real path. */
    func expectNone(nowS: Float) {
        if mode != Mode.TOWARD_HAND { return }
        backToPath(nowS: nowS, keep: 1, x: 0, y: 0, z: 0)
    }

    /**
     * The block happened at [nowS], with the drawn hand ([toX], [toY], [toZ]) metres from the real ball. The bounce starts
     * in the hand when the ease toward it was complete (the contact was foreseen), from the real ball when no contact was
     * foreseen, and in between as far as the ease had come; then the drawn ball eases back onto the real path in
     * [EASE_OUT_S].
     */
    func contact(nowS: Float, toX: Float, toY: Float, toZ: Float) {
        if mode == Mode.NONE { return }
        let share: Float = mode == Mode.TOWARD_HAND ? towardWeight(nowS: nowS) : 0
        backToPath(nowS: nowS, keep: 1 - share, x: toX * share, y: toY * share, z: toZ * share)
    }

    /** How far from the real ball to draw it at [nowS], in metres. */
    func offset(nowS: Float) -> [Float] {
        switch mode {
        case .NONE:
            return [0, 0, 0]
        case .TOWARD_HAND:
            let w = towardWeight(nowS: nowS)
            return (0..<3).map { from[$0] + (to[$0] - from[$0]) * w }
        case .BACK_TO_PATH:
            let left = 1 - BlockBallDrawing.smooth(x: progress(nowS: nowS))
            if nowS >= endS { mode = Mode.NONE }
            return (0..<3).map { from[$0] * left }
        }
    }

    private func towardWeight(nowS: Float) -> Float { return BlockBallDrawing.smooth(x: progress(nowS: nowS)) }

    private func progress(nowS: Float) -> Float {
        return endS <= startS ? 1 : ((nowS - startS) / (endS - startS)).coerceIn(0, 1)
    }

    /** The current drawn offset becomes the start of the next ease. */
    private func startFrom(nowS: Float) {
        let current = offset(nowS: nowS)
        for i in 0...2 { from[i] = current[i] }
        startS = nowS
    }

    /** Back to the real path from [keep] of the current offset plus ([x], [y], [z]). */
    private func backToPath(nowS: Float, keep: Float, x: Float, y: Float, z: Float) {
        let current = offset(nowS: nowS)
        for i in 0...2 { from[i] = current[i] * keep }
        from[0] += x; from[1] += y; from[2] += z
        startS = nowS
        endS = nowS + BlockBallDrawing.EASE_OUT_S
        mode = Mode.BACK_TO_PATH
    }

    /** The longest ease toward the hand before a contact; a shot blocked sooner after its release eases from the release. */
    static let EASE_IN_S: Float = 0.18
    /** How long the drawn ball takes after the bounce (or a block that did not come) to be back on its real path. */
    static let EASE_OUT_S: Float = 0.30

    /** 0 to 1 with no sudden start or stop. */
    static func smooth(x: Float) -> Float {
        let t = x.coerceIn(0, 1)
        return t * t * (3 - 2 * t)
    }

    // Kotlin positional call forms.
    func expect(_ nowS: Float, _ inS: Float, _ toX: Float, _ toY: Float, _ toZ: Float) {
        expect(nowS: nowS, inS: inS, toX: toX, toY: toY, toZ: toZ)
    }
    func expectNone(_ nowS: Float) { expectNone(nowS: nowS) }
    func contact(_ nowS: Float, _ toX: Float, _ toY: Float, _ toZ: Float) {
        contact(nowS: nowS, toX: toX, toY: toY, toZ: toZ)
    }
    func offset(_ nowS: Float) -> [Float] { return offset(nowS: nowS) }
    static func smooth(_ x: Float) -> Float { return smooth(x: x) }
}
