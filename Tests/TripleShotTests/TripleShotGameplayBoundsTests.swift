import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../view/TripleShotGameplayBoundsTest.kt (Android f5bc7f9): the same
// cases and numbers. Runs the real solo camera (TripleShotWorldCamera) on a portrait phone (1080 x 2211 court view)
// and checks what the tutorial panel is told to keep clear: the shooter, the basket with room for the ball's arc
// above the board, and every answer spot.

final class TripleShotGameplayBoundsTest: XCTestCase {
    private let width = 1080
    private let height = 2211
    private let density: Float = 2.625

    private func soloScene(_ shooterX: Float, _ shooterY: Float) -> TripleShotWorldSnapshot {
        let shooter = TripleShotWorldActor(
            id: "human",
            position: TripleShotWorldCoordinates.solo(sourceX: shooterX, sourceY: shooterY),
            state: TripleShotPlayerRenderer.State(x: 0, footY: 0, fineAim: 0, pullBack: 0, dribbleBouncePx: 0,
                                                  hotHand: false),
            controlled: true
        )
        // The practice spots for four answers (TripleShotCourtView.stationForAnswer fallbacks).
        let spots: [(Float, Float)] = [(205, 1045), (380, 1180), (560, 1110), (760, 1005)]
        var markers: [TripleShotWorldMarker] = []
        for (i, spot) in spots.enumerated() {
            markers.append(TripleShotWorldMarker(
                position: TripleShotWorldCoordinates.solo(sourceX: spot.0, sourceY: spot.1, lift: 0.03),
                text: String(Character(UnicodeScalar(UInt8(65 + i)))), selected: false))
        }
        let hoop = TripleShotWorldCoordinates.solo(sourceX: 750, sourceY: 948, lift: TripleShotWorldCoordinates.RIM_HEIGHT)
        return TripleShotWorldSnapshot(timeNanos: 0, courtId: "enchanted_forest", teamSize: 1, actors: [shooter],
                                       balls: [], hoops: [hoop], atmosphere: TripleShotCourtAtmosphere.NONE,
                                       markers: markers)
    }

    private func framed(_ scene: TripleShotWorldSnapshot) -> (CourtPoint) -> (first: Float, second: Float)? {
        let camera = TripleShotWorldCamera()
        for _ in 0..<600 { camera.update(scene: scene, aspect: Float(width) / Float(height), dt: Float(1) / 60) }
        let matrix = camera.viewProjection
        let w = width
        let h = height
        return { p in TripleShotWorldMath.project(m: matrix, p: p, width: w, height: h) }
    }

    func testPortraitLeavesTheFloorInFrontOfTheShooterFree() {
        let spots: [(Float, Float)] = [(205, 1045), (380, 1180), (560, 1110), (760, 1005)]
        for (x, y) in spots {
            let scene = soloScene(x, y)
            let project = framed(scene)
            let found = TripleShotGameplayBounds.of(scene: scene, project: project, actorBox: { _ in nil },
                                                    markerPadPx: 22 * density, ballPadPx: 12 * density)
            XCTAssertNotNil(found)
            guard let box = found else { return }
            let hoop = scene.hoops.first!
            let boardTop = project(CourtPoint(x: hoop.x, y: 4.6, z: hoop.z - 0.67))!.second
            let feet = project(scene.actors.first!.position)!.second
            XCTAssertTrue(box.top < boardTop - 40, "arc head-room above the board: \(box.top) vs \(boardTop)")
            XCTAssertTrue(feet >= box.top && feet <= box.bottom, "shooter's feet inside: \(feet)")
            for m in scene.markers {
                let p = project(m.position)!
                XCTAssertTrue(p.second < box.bottom && p.first >= box.left && p.first <= box.right, "spot \(m.text) inside")
            }
            // A full tutorial page (about 210dp) fits under the action on the tall phone.
            let freeBelow = Float(height) - box.bottom
            XCTAssertTrue(freeBelow > 210 * density, "free floor below the action: \(freeBelow) px for spot \(x),\(y)")
        }
    }

    func testNothingFramedGivesNoBounds() {
        var scene = soloScene(205, 1045)
        scene.actors = []
        scene.hoops = []
        scene.markers = []
        XCTAssertNil(TripleShotGameplayBounds.of(scene: scene, project: { _ in nil }, actorBox: { _ in nil },
                                                 markerPadPx: 1, ballPadPx: 1))
    }
}
