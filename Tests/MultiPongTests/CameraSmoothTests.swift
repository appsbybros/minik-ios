import XCTest
@testable import MinikMultiPingPong

// Android cross/CameraSmoothTest.kt (MinikCrossPong 7a00c49). Name map: Kotlin `Box` -> `CrossBox`, `Shot` -> `CrossShot`,
// `MAX_SPEED` -> `maxSpeed`, `MAX_ACCEL` -> `maxAccel`, `MAX_STEP` -> `maxStep`.

/// v36 final QA (follow camera, landscape): "the camera must never jump". A long frame never becomes a big step, every move (the
/// hard rule's zoom-out too) starts and ends gently, and no point on screen moves faster than a set pace.
final class CameraSmoothTests: XCTestCase {
    /// The Pixel 3's landscape court below the strip.
    private let view = CrossBox(4, 147, 2024, 1010)
    private var unit: Double { min(view.width, view.height) }
    private let frame = 1.0 / 60

    // Kotlin: aLongFrameCountsAsAboutOneUsualFrame
    func testALongFrameCountsAsAboutOneUsualFrame() {
        let typical = 1.0 / 60
        XCTAssertEqual(frame, CrossFraming.cameraStep(frame, typical), accuracy: 1e-12)
        // A 90 ms hitch moves the camera as 25 ms would, never more than maxStep.
        XCTAssertEqual(1.5 / 60, CrossFraming.cameraStep(0.09, typical), accuracy: 1e-12)
        XCTAssertTrue(CrossFraming.cameraStep(0.5, 1.0 / 20) <= CrossFraming.maxStep + 1e-12)
        XCTAssertEqual(0, CrossFraming.cameraStep(-1, typical), accuracy: 0)
        // A phone that draws 30 frames a second keeps its full step.
        var t = 1.0 / 60
        for _ in 0..<200 { t = CrossFraming.typicalStep(t, 1.0 / 30) }
        XCTAssertEqual(1.0 / 30, CrossFraming.cameraStep(1.0 / 30, t), accuracy: 1e-4)
        // One long frame barely moves the running interval.
        let after = CrossFraming.typicalStep(1.0 / 60, 0.09)
        XCTAssertTrue(after < 1.0 / 60 * 1.06)
    }

    // Kotlin: shiftIsTheLargestCornerMoveOnScreen
    func testShiftIsTheLargestCornerMoveOnScreen() {
        let a = CrossShot(1, view.centerX, view.centerY)
        XCTAssertEqual(0, CrossFraming.shift(a, a, view), accuracy: 1e-9)
        // A pan of 10 base points at zoom 1 moves everything 10 points.
        XCTAssertEqual(10, CrossFraming.shift(a, CrossShot(a.zoom, a.focusX + 10, a.focusY), view), accuracy: 1e-9)
        // Zooming in 1.4x about the centre moves a corner by 0.4 of its distance from the centre.
        let corner = hypot(view.width / 2, view.height / 2)
        XCTAssertEqual(0.4 * corner, CrossFraming.shift(a, a.with(zoom: 1.4), view), accuracy: 1e-6)
    }

    /// Runs the limiter from `from` toward a fixed `to` (the hard rule's instant demand) and returns the per-frame steps.
    private func run(_ from: CrossShot, _ to: CrossShot, step: (Int) -> Double = { _ in 1.0 / 60 }, file: StaticString = #filePath, line: UInt = #line) -> [Double] {
        var previous = from, current = from, last = 0.0
        var steps: [Double] = []
        var k = 0
        while current != to && k < 600 {
            let h = step(k)
            let next = CrossFraming.smooth(previous, current, to, to, h, last, view)
            steps.append(CrossFraming.shift(current, next, view))
            previous = current; current = next; last = h; k += 1
        }
        XCTAssertEqual(to, current, "reaches the goal", file: file, line: line)
        return steps
    }

    // Kotlin: theHardRulesZoomOutStartsAndEndsGently
    func testTheHardRulesZoomOutStartsAndEndsGently() throws {
        let close = CrossShot(1.4, 1400, 700), whole = CrossFraming.whole(view)
        let steps = run(close, whole)
        let top = CrossFraming.maxSpeed * unit * frame, speedUp = CrossFraming.maxAccel * unit * frame * frame
        let first = try XCTUnwrap(steps.first), most = try XCTUnwrap(steps.max()), ending = try XCTUnwrap(steps.last)
        // Eases in: the first frame moves about a point (it was 24-28 px on the device), and it speeds up gradually.
        XCTAssertTrue(first <= speedUp + 1e-6)
        for i in 1..<steps.count { XCTAssertTrue(steps[i] - steps[i - 1] <= speedUp + 1e-6, "frame \(i) speeds up too fast") }
        // Never more than the pace limit (about 17 px a frame here; the QA's bar: no one-frame pan of 30 px).
        XCTAssertTrue(most <= top + 1e-6)
        XCTAssertTrue(top < 30)
        // Eases out: the last frames slow down.
        let peak = try XCTUnwrap(steps.firstIndex(of: most))
        XCTAssertTrue(ending < most / 3)
        let after = Array(steps[(peak + 1)...])
        for i in 1..<max(1, after.count) { XCTAssertTrue(after[i] <= after[i - 1] + speedUp + 1e-6) }
        // And it is still quick: about a second for the biggest zoom-out.
        XCTAssertTrue(Double(steps.count) * frame < 1.3)
    }

    // Kotlin: aHitchNeverBecomesABigStep
    func testAHitchNeverBecomesABigStep() throws {
        let close = CrossShot(1.4, 600, 500), whole = CrossFraming.whole(view)
        let frame = self.frame
        // Every fifth frame is a 90 ms hitch.
        let steps = run(close, whole, step: { k in CrossFraming.cameraStep(k % 5 == 4 ? 0.09 : frame, frame) })
        let most = try XCTUnwrap(steps.max())
        XCTAssertTrue(most < 30, "max \(most)")
    }

    // Kotlin: whatBothPicturesShowStaysShownOnTheWay
    func testWhatBothPicturesShowStaysShownOnTheWay() {
        let close = CrossShot(1.4, 1500, 650), wide = CrossShot(1.1, 1200, 600)
        let sender = CrossBox(1500, 420, 1700, 700)
        XCTAssertTrue(close.window(view).visibleFraction(sender) > 0.999 && wide.window(view).visibleFraction(sender) > 0.999)
        var previous = close, current = close, last = 0.0
        var k = 0
        while current != wide && k < 600 {
            let next = CrossFraming.smooth(previous, current, wide, wide, frame, last, view)
            XCTAssertTrue(next.window(view).visibleFraction(sender) > 0.999)
            previous = current; current = next; last = frame; k += 1
        }
        XCTAssertEqual(wide, current)
    }

    /// One frame as CrossCamera.update runs it (spring, then the motion limit; the spring goes on from the real speed).
    private final class Camera {
        var shot: CrossShot
        var velocity = CrossFraming.Motion(), previous: CrossShot, last = 0.0, changed = 0
        init(_ shot: CrossShot) { self.shot = shot; previous = shot }
        func frame(_ goal: CrossShot, _ h: Double, _ view: CrossBox) {
            let (eased, motion) = CrossFraming.glide(shot, velocity, goal, h)
            let next = CrossFraming.smooth(previous, shot, eased, goal, h, last, view)
            if next != eased { changed += 1 }
            func toward(_ speed: Double, _ from: Double, _ to: Double) -> Double { speed * (to - from) > 0 ? speed : 0 }
            if next == eased { velocity = motion }
            else {
                velocity = CrossFraming.Motion(zoom: toward((next.zoom - shot.zoom) / h, next.zoom, goal.zoom),
                                               x: toward((next.focusX - shot.focusX) / h, next.focusX, goal.focusX),
                                               y: toward((next.focusY - shot.focusY) / h, next.focusY, goal.focusY))
            }
            previous = shot; last = h; shot = next
        }
    }

    // Kotlin: theSpringsGlideSettlesAndStaysGentle
    func testTheSpringsGlideSettlesAndStaysGentle() throws {
        let whole = CrossFraming.whole(view)
        for from in [CrossShot(1.3, 900, 600), CrossShot(1.4, 1500, 700), CrossShot(1.1, 1100, 560)] {
            let cam = Camera(from)
            var steps: [Double] = []
            for _ in 0..<240 {
                let before = cam.shot
                cam.frame(whole, frame, view)
                steps.append(CrossFraming.shift(before, cam.shot, view))
            }
            XCTAssertEqual(whole, cam.shot)
            XCTAssertTrue(try XCTUnwrap(steps.max()) <= CrossFraming.maxSpeed * unit * frame + 1e-6)
        }
    }

    // Kotlin: aTurnAroundStartsFromRest
    func testATurnAroundStartsFromRest() {
        // Moving right at full pace; the goal flips to the left: no speed is carried into the new direction.
        let a = CrossShot(1.2, 1000, 600)
        let moving = CrossShot(a.zoom, 1000 + CrossFraming.maxSpeed * unit * frame / 1.2, a.focusY)
        let back = CrossShot(a.zoom, 500, a.focusY)
        let next = CrossFraming.smooth(a, moving, back, back, frame, frame, view)
        XCTAssertTrue(CrossFraming.shift(moving, next, view) <= CrossFraming.maxAccel * unit * frame * frame + 1e-6)
    }
}
