import XCTest
@testable import MinikTripleShot

// Port of the Android unit test BlockBallDrawingTest.kt (Android 35474fa, new in 0497a72, app/src/test/.../game): the
// same cases and numbers. kotlin.math sqrt on Float is `ksqrt`, `minOf` on Float is `kmin`; a `Pair<Float, FloatArray>`
// is a `(first: Float, second: [Float])` tuple; `zipWithNext()` is `zip(xs, xs.dropFirst())`; `Int * Float` converts the
// Int first; Kotlin string templates in the messages print the Swift values.

/** A blocked 1-on-1 shot is drawn meeting the raised hand, with no jump (lead 2026-12-06, game/BlockBallDrawing). */
final class BlockBallDrawingTests: XCTestCase {
    private let frame: Float = 1 / 60
    // The drawn hand 0.9 m up and 0.4 m toward the shooter from the real ball (about Dunkicorn's gap; Kyra's is ~1.5 m).
    private let hand: [Float] = [-0.4, 0.9, 0.1]

    private func length(_ v: [Float]) -> Float { return ksqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]) }
    private func gap(_ a: [Float], _ b: [Float]) -> Float { return length((0..<3).map { a[$0] - b[$0] }) }

    /** Frames of a shot released at 0 s and blocked at [contactS], the look-ahead seeing the block [EASE_IN_S] ahead. */
    private func blockedShot(_ contactS: Float, until: Float? = nil) -> [(first: Float, second: [Float])] {
        let until = until ?? contactS + 0.6
        let drawing = BlockBallDrawing()
        var out: [(first: Float, second: [Float])] = []
        var t: Float = 0
        var blocked = false
        while t <= until {
            if !blocked && t >= contactS {
                drawing.contact(t, hand[0], hand[1], hand[2]); blocked = true
            } else if !blocked && contactS - t <= BlockBallDrawing.EASE_IN_S {
                drawing.expect(t, contactS - t, hand[0], hand[1], hand[2])
            }
            out.append((first: t, second: drawing.offset(t)))
            t += frame
        }
        return out
    }

    func testWithoutABlockTheBallIsDrawnWhereItIs() {
        let drawing = BlockBallDrawing()
        for i in 0...60 { XCTAssertEqual(0, length(drawing.offset(Float(i) * frame)), accuracy: 0) }
        drawing.expectNone(0.5)
        drawing.contact(0.6, 1, 1, 1) // a block nobody foresaw: drawn where it really is, no jump
        XCTAssertEqual(0, length(drawing.offset(0.6)), accuracy: 0)
        XCTAssertFalse(drawing.active)
    }

    func testTheBallIsInTheRaisedHandAtTheContact() {
        for contact: Float in [0.06, 0.12, 0.25, 0.40] {
            let drawing = BlockBallDrawing()
            var t: Float = 0
            while t < contact - 1e-4 {
                if contact - t <= BlockBallDrawing.EASE_IN_S { drawing.expect(t, contact - t, hand[0], hand[1], hand[2]) }
                t += frame
            }
            drawing.expect(contact, 0, hand[0], hand[1], hand[2])
            XCTAssertEqual(0, gap(drawing.offset(contact), hand), accuracy: 1e-5, "contact \(contact)")
            drawing.contact(contact, hand[0], hand[1], hand[2])
            XCTAssertEqual(0, gap(drawing.offset(contact), hand), accuracy: 1e-5, "bounce starts in the hand, contact \(contact)")
        }
    }

    func testNoJumpOrTeleportAnywhere() {
        for contact: Float in [0.05, 0.1, 0.2, 0.33, 0.42] {
            let frames = blockedShot(contact)
            // At the release the ball leaves the shooter's hand where it really is.
            XCTAssertEqual(0, length(frames.first!.second), accuracy: 0)
            // Frame to frame, the drawn ball never moves more than the smooth ease needs: at most 1.5x the average
            // speed of the shortest ease (from the release to an early block), never a leap of the whole gap.
            let shortest = kmin(contact, BlockBallDrawing.EASE_IN_S - frame).coerceAtLeast(frame)
            let limit = 1.5 * length(hand) * frame / shortest + 1e-4
            for (a, b) in zip(frames, frames.dropFirst()) {
                XCTAssertTrue(gap(a.second, b.second) <= limit,
                              "contact \(contact) at \(a.first): \(gap(a.second, b.second)) > \(limit)")
            }
        }
    }

    func testTheEaseTowardTheHandStartsShortlyBeforeTheContact() {
        let frames = blockedShot(0.40)
        for (t, offset) in frames where t < 0.40 - BlockBallDrawing.EASE_IN_S - 1e-4 {
            XCTAssertEqual(0, length(offset), accuracy: 0, "\(t)")
        }
        // A look-ahead that sees farther than the ease does not start it early.
        let drawing = BlockBallDrawing()
        drawing.expect(0, BlockBallDrawing.EASE_IN_S + 0.1, hand[0], hand[1], hand[2])
        XCTAssertFalse(drawing.active)
    }

    func testAfterTheBounceItRejoinsItsRealPath() {
        let contact: Float = 0.3
        let frames = blockedShot(contact, until: contact + BlockBallDrawing.EASE_OUT_S + 0.1)
        let after = frames.filter { $0.first >= contact }
        for (a, b) in zip(after, after.dropFirst()) {
            XCTAssertTrue(length(b.second) <= length(a.second) + 1e-6, "\(a.first)")
        }
        for f in frames where f.first >= contact + BlockBallDrawing.EASE_OUT_S {
            XCTAssertEqual(0, length(f.second), accuracy: 0)
        }
    }

    func testABlockThatDoesNotComeEasesBack() {
        let drawing = BlockBallDrawing()
        var t: Float = 0.2
        for _ in 0..<5 { drawing.expect(t, 0.3 - t, hand[0], hand[1], hand[2]); t += frame }
        let before = drawing.offset(t)
        XCTAssertTrue(length(before) > 0)
        drawing.expectNone(t)
        XCTAssertEqual(0, gap(before, drawing.offset(t)), accuracy: 1e-6, "no jump when the block is lost")
        var last = before
        while t < 0.2 + 5 * frame + BlockBallDrawing.EASE_OUT_S + 0.05 {
            t += frame
            let now = drawing.offset(t)
            XCTAssertTrue(length(now) <= length(last) + 1e-6)
            last = now
        }
        XCTAssertEqual(0, length(last), accuracy: 0)
        XCTAssertFalse(drawing.active)
    }

    func testANewShotStartsClean() {
        let drawing = BlockBallDrawing()
        drawing.expect(0, 0.1, hand[0], hand[1], hand[2])
        drawing.reset()
        XCTAssertFalse(drawing.active)
        XCTAssertEqual(0, length(drawing.offset(0.05)), accuracy: 0)
    }
}
