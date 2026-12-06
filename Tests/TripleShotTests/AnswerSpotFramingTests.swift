import XCTest
@testable import MinikTripleShot

// Port of app/src/test/.../view/AnswerSpotFramingTest.kt (Android b0a04a9, new in f7aaf84 / c25a68f), same cases and
// numbers: the shooting camera (TripleShotWorldCamera with the snapshot's `framed` answer spots, game/FrameFit) keeps
// every answer spot between the question card and the exit button.

/**
 * Owner 2026-12-04: answer spots must always be fully on screen and readable. With the person's player far to the
 * left (the emulator's seed 777), spot D was off the left edge; the camera now frames the spots between the question
 * card and the exit button while an answer can be chosen.
 */
final class AnswerSpotFramingTests: XCTestCase {
    private func actor(_ id: String, _ x: Float, _ z: Float) -> TripleShotWorldActor {
        return TripleShotWorldActor(id: id, position: CourtPoint(x, 0, z),
                                    state: TripleShotPlayerRenderer.State(x: 0, footY: 0, fineAim: 0, pullBack: 0, dribbleBouncePx: 0,
                                                                          hotHand: false),
                                    controlled: id == "human")
    }

    // The shooting court's basket and the spots of the emulator's first question (seed 777), in world metres.
    private let hoop = CourtPoint(3.332, 3.35, 0)
    private let spots: [CourtPoint] = [CourtPoint(-3.79, 0, -0.48), CourtPoint(2.21, 0, 2.67), CourtPoint(4.66, 0, 1.14),
                                       CourtPoint(-3.39, 0, 2.50)]

    private func scene(framed: Bool, top: Float, bottom: Float) -> TripleShotWorldSnapshot {
        return TripleShotWorldSnapshot(timeNanos: 0, courtId: "enchanted_forest", teamSize: 1,
                                       actors: [actor("human", -3.8, -0.4), actor("bot", 0.32, 1.39)], balls: [], hoops: [hoop],
                                       atmosphere: TripleShotCourtAtmosphere.NONE,
                                       framed: framed ? spots : [], framedTop: top, framedBottom: bottom)
    }

    private func settle(_ camera: TripleShotWorldCamera, _ s: TripleShotWorldSnapshot, _ aspect: Float) {
        for _ in 0..<900 { camera.update(scene: s, aspect: aspect, dt: 1 / 60) }
    }

    private func inside(_ camera: TripleShotWorldCamera, _ w: Int, _ h: Int, _ top: Float, _ bottom: Float) -> [String] {
        var outside: [String] = []
        let letters = Array("ABCD")
        for (i, p) in spots.enumerated() {
            let at = TripleShotWorldMath.project(m: camera.viewProjection, p: p, width: w, height: h)
            let ok: Bool
            if let at = at {
                ok = at.first >= 0.03 * Float(w) && at.first <= 0.97 * Float(w) &&
                    at.second >= (top - 0.015) * Float(h) && at.second <= (bottom + 0.015) * Float(h)
            } else {
                ok = false
            }
            if !ok { outside.append("\(letters[i])=\(at.map { "(\($0.first), \($0.second))" } ?? "null")") }
        }
        return outside
    }

    func testEverySpotIsBetweenTheQuestionCardAndTheExitButtonInPortrait() {
        let camera = TripleShotWorldCamera()
        settle(camera, scene(framed: true, top: 0.38, bottom: 0.86), Float(1080) / Float(2400))
        let outside = inside(camera, 1080, 2400, 0.38, 0.86)
        XCTAssertTrue(outside.isEmpty, "outside the band: \(outside)")
    }

    func testAndInLandscape() {
        let camera = TripleShotWorldCamera()
        settle(camera, scene(framed: true, top: 0.42, bottom: 0.85), Float(2400) / Float(1080))
        let outside = inside(camera, 2400, 1080, 0.42, 0.85)
        XCTAssertTrue(outside.isEmpty, "outside the band: \(outside)")
    }

    func testWithTheGuidesPanelAtTheBottomThePlayersAndSpotsStayAboveIt() {
        // Question card bottom at 0.38, the step-by-step panel's top at 0.66 of the height.
        let players = [CourtPoint(-3.8, 0, -0.4), CourtPoint(0.32, 0, 1.39)]
        var s = scene(framed: true, top: 0.38, bottom: 0.66)
        s.framed = s.framed + players
        let camera = TripleShotWorldCamera()
        settle(camera, s, Float(1080) / Float(2400))
        for p in spots + players {
            guard let at = TripleShotWorldMath.project(m: camera.viewProjection, p: p, width: 1080, height: 2400) else {
                XCTFail("\(p) is behind the lens")
                continue
            }
            XCTAssertTrue(at.first >= 0.03 * 1080 && at.first <= 0.97 * 1080 &&
                          at.second >= (0.38 - 0.015) * 2400 && at.second <= (0.66 + 0.015) * 2400, "\(p) at \(at)")
        }
    }

    /// iOS: without framed points (every other view) the camera frames exactly as before b0a04a9.
    func testNoFramedPointsLeaveTheCameraAsItWas() {
        let a = TripleShotWorldCamera()
        let b = TripleShotWorldCamera()
        let plain = scene(framed: false, top: 0.38, bottom: 0.86)
        var other = plain
        other.framedTop = 0.1
        other.framedBottom = 0.2
        for _ in 0..<120 {
            a.update(scene: plain, aspect: 0.45, dt: 1 / 60)
            b.update(scene: other, aspect: 0.45, dt: 1 / 60)
        }
        XCTAssertEqual(a.viewProjection, b.viewProjection, "the band matters only for framed points")
    }
}
