import XCTest
@testable import MinikTripleShot

// Port of the Android unit test DunkPathTest.kt (Android fea74ed, new in 6a25958, app/src/test/.../game): the same cases,
// numbers and tolerances. kotlin.math hypot on Float is `khypot`; a destructured Pair is the `(first:, second:)` tuple.

final class DunkPathTests: XCTestCase {
    private let rimX: Float = 0
    private let rimZ: Float = -10

    /** Ball centre (x, z, height above the rim) along the rise for a take-off hand at (hx, hz). */
    private func walk(_ hx: Float, _ hz: Float, _ liftM: Float, _ glide: (Float) -> Float,
                      apexAbove: Float = DunkPath.HAND_ABOVE_RIM_M, check: (Float, Float, Float, Float) -> Void) {
        let cx = rimX
        let cz = rimZ + DunkPath.HAND_IN_FRONT_M
        for i in 0...200 {
            let s = Float(i) / 200
            let g = glide(s)
            let x = hx + (cx - hx) * g
            let z = hz + (cz - hz) * g
            let above = apexAbove - liftM * (1 - DunkPath.height01(s))
            check(s, x, z, above)
        }
    }

    private func neverUnderTheRing(_ hx: Float, _ hz: Float, _ liftM: Float, file: StaticString = #filePath, line: UInt = #line) {
        let cz = rimZ + DunkPath.HAND_IN_FRONT_M
        let plan = DunkPath.plan(hx, hz, rimX, cz, rimX, rimZ, liftM)
        walk(hx, hz, liftM, { DunkPath.glide01($0, plan) }) { s, x, z, above in
            XCTAssertFalse(DunkPath.ballUnderRingEdge(x, z, above, rimX, rimZ),
                           "ball under the ring at rise \(s) (x=\(x) z=\(z) above=\(above))", file: file, line: line)
        }
    }

    func testTheOldStraightGlideBroughtTheBallUpIntoTheRing() {
        // Before: 5 cm over the rim at the top and a straight glide during the whole rise.
        var seen = false
        walk(0, rimZ + 2.0, 0.8, { $0 }, apexAbove: 0.05) { _, x, z, above in
            if DunkPath.ballUnderRingEdge(x, z, above, rimX, rimZ) { seen = true }
        }
        XCTAssertTrue(seen)
    }

    func testFromTheFrontTheBallRisesInFrontOfTheRimThenGoesOver() {
        for lift: Float in [0.55, 0.8, 1.0, 1.25] {
            for d: Float in [0.9, 1.4, 2.2, 3.0] { neverUnderTheRing(0, rimZ + d, lift) }
        }
    }

    func testFromTheSidesAndDiagonalsToo() {
        for lift: Float in [0.6, 1.1] {
            neverUnderTheRing(1.6, rimZ + 0.3, lift)
            neverUnderTheRing(-1.6, rimZ + 0.3, lift)
            neverUnderTheRing(1.2, rimZ + 1.2, lift)
            neverUnderTheRing(-1.0, rimZ + 1.6, lift)
        }
    }

    func testItReachesTheContactSpotAtTheTop() {
        let plan = DunkPath.plan(0, rimZ + 2, 0, rimZ + 0.18, rimX, rimZ, 1)
        XCTAssertEqual(0, DunkPath.glide01(0, plan), accuracy: 1e-4)
        XCTAssertEqual(1, DunkPath.glide01(1, plan), accuracy: 1e-4)
        // The glide never goes back.
        var last: Float = 0
        for i in 0...100 { let g = DunkPath.glide01(Float(i) / 100, plan); XCTAssertTrue(g >= last - 1e-5); last = g }
    }

    func testTheWholeBallIsAboveTheRimAtTheTop() {
        XCTAssertTrue(DunkPath.HAND_ABOVE_RIM_M - DunkPath.BALL_RADIUS_M >= 0.05)
    }

    func testATakeOffTooCloseToTheRingStepsOutFirst() {
        let hx: Float = 0.2
        let hz: Float = rimZ + 0.5
        let (dx, dz) = DunkPath.takeOffShift(hx, hz, 0, rimZ + 0.18, rimX, rimZ)
        XCTAssertTrue(khypot(dx, dz) > 0.1)
        let keepOut = DunkPath.RIM_RADIUS_M + DunkPath.BALL_RADIUS_M + DunkPath.MARGIN_M
        XCTAssertEqual(keepOut, khypot(hx + dx - rimX, hz + dz - rimZ), accuracy: 0.01)
        neverUnderTheRing(hx + dx, hz + dz, 0.9)
        // Far enough already: no step.
        let none = DunkPath.takeOffShift(0, rimZ + 2, 0, rimZ + 0.18, rimX, rimZ)
        XCTAssertEqual(0, none.first)
        XCTAssertEqual(0, none.second)
    }

    func testTheBodyStaysInFrontOfTheRingAndTheBallOverItsFrontHalf() {
        // Hands straight up (the ball right above the feet, 0.2 m toward the rim in depth).
        let (fx, fz) = DunkPath.feetAtContact(0, -0.2, rimX, rimZ, 0, 1)
        let feetFromRim = khypot(fx - rimX, fz - rimZ)
        XCTAssertTrue(feetFromRim >= DunkPath.BODY_FROM_RIM_M - 0.001, "feet \(feetFromRim)")
        let ballFromRim = khypot(fx - rimX, fz - 0.2 - rimZ)
        XCTAssertTrue(ballFromRim < DunkPath.RIM_RADIUS_M, "ball \(ballFromRim)")
        // A long reach (a side dunk, the hand 0.6 m ahead of the body): the ball is where it should be, the body further out.
        let (sx, sz) = DunkPath.feetAtContact(0, -0.6, rimX, rimZ, 0, 1)
        XCTAssertEqual(DunkPath.HAND_IN_FRONT_M, sz - 0.6 - rimZ, accuracy: 0.001)
        XCTAssertEqual(0, sx, accuracy: 0.001)
        // From the side: along that side.
        let (ex, ez) = DunkPath.feetAtContact(0, 0, rimX, rimZ, 1, 0)
        XCTAssertTrue(ex - rimX >= DunkPath.BODY_FROM_RIM_M - 0.001)
        XCTAssertEqual(rimZ, ez, accuracy: 0.001)
    }

    func testThePushGoesAcrossBeforeItGoesDown() {
        // From the front half of the ring, the ball is over the opening (within ring - ball of the middle) while its
        // bottom is still above the rim.
        let start = DunkPath.HAND_IN_FRONT_M
        let above = DunkPath.HAND_ABOVE_RIM_M
        let endBelow: Float = -0.18
        for i in 0...100 {
            let (across, down) = DunkPath.push01(Float(i) / 100)
            let d = start * (1 - across)
            let y = above + (endBelow - above) * down
            if y < DunkPath.BALL_RADIUS_M - 0.01 {
                XCTAssertTrue(d <= DunkPath.RIM_RADIUS_M - DunkPath.BALL_RADIUS_M + 0.01, "t=\(Float(i) / 100) d=\(d) y=\(y)")
            }
        }
    }

    func testACappedJumpStillGoesOverOnlyAtTheTop() {
        // The jump cap leaves the ball's bottom 2 cm over the rim: it may reach over only at the very top.
        let apex = DunkPath.BALL_RADIUS_M + 0.02
        let plan = DunkPath.plan(handX: 0, handZ: rimZ + 1.6, contactX: 0, contactZ: rimZ + 0.18, rimX: rimX, rimZ: rimZ,
                                 liftM: 1.25, apexAboveRimM: apex)
        XCTAssertTrue(plan.clearRise01 > 0.8)
        walk(0, rimZ + 1.6, 1.25, { DunkPath.glide01($0, plan) }, apexAbove: apex) { s, x, z, above in
            XCTAssertFalse(DunkPath.ballUnderRingEdge(x, z, above, rimX, rimZ), "rise \(s)")
        }
    }
}
