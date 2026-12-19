import XCTest
@testable import MinikTripleShot

// Port of the Android unit test StealKnockTest.kt (Android fea74ed, new in 524804f, app/src/test/.../game): the same
// scenes, cases and numbers. kotlin.math hypot on Float is `khypot`; `ReboundPhysics.advance(ball, null, step)` is the
// positional form with the Kotlin defaults.

final class StealKnockTests: XCTestCase {
    /** One 1-on-1 moment in world metres: the dribbler's feet, the ball in the dribbling hand, the defender's feet. */
    private struct Scene: CustomStringConvertible {
        let handlerX: Float, handlerZ: Float
        let ballX: Float, ballY: Float, ballZ: Float
        let stealerX: Float, stealerZ: Float

        init(_ handlerX: Float, _ handlerZ: Float, _ ballX: Float, _ ballY: Float, _ ballZ: Float, _ stealerX: Float,
             _ stealerZ: Float) {
            self.handlerX = handlerX; self.handlerZ = handlerZ
            self.ballX = ballX; self.ballY = ballY; self.ballZ = ballZ
            self.stealerX = stealerX; self.stealerZ = stealerZ
        }

        /// Kotlin data-class toString.
        var description: String {
            return "Scene(handlerX=\(handlerX), handlerZ=\(handlerZ), ballX=\(ballX), ballY=\(ballY), ballZ=\(ballZ), "
                + "stealerX=\(stealerX), stealerZ=\(stealerZ))"
        }
    }

    // As measured on the emulator (2026-12-02): the ball about 0.5 m from the dribbler's feet, the defender between
    // the dribbler and the basket (smaller z), 1.0-1.7 m from the dribbler; the ball 0.5-0.85 m high.
    private let scenes: [Scene] = [
        Scene(0, 5.0, -0.35, 0.80, 4.65, -0.50, 3.58),
        Scene(0, 5.0, 0.35, 0.50, 4.65, 0.50, 3.58),
        Scene(0, 5.0, -0.45, 0.85, 4.80, -0.30, 3.55),
        Scene(0, 5.0, -0.30, 0.60, 4.60, -0.30, 3.95),
        Scene(1.0, 4.0, 1.40, 0.80, 3.75, 1.60, 2.40),
        // The person defending the computer: the same picture the other way round.
        Scene(-0.50, 3.58, -0.20, 0.70, 3.95, 0, 5.0),
    ]

    private func knockOf(_ scene: Scene, _ bucket: Float, _ roll: Float, _ side: Float) -> StealKnock.Knock {
        return StealKnock.knock(scene.ballX, scene.ballZ, scene.handlerX, scene.handlerZ, scene.stealerX, scene.stealerZ,
                                bucket, roll, side)
    }

    private func forEachKnock(_ block: (Scene, Float, StealKnock.Knock) -> Void) {
        for scene in scenes {
            var bucket: Float = 0
            while bucket < 1 {
                for roll: Float in [0, 0.5, 1] {
                    for side: Float in [-1, 1] {
                        block(scene, bucket, knockOf(scene, bucket, roll, side))
                    }
                }
                bucket += 0.025
            }
        }
    }

    /** Cosine between the knock along the floor and the line from the ball to the defender. */
    private func towardDefender(_ scene: Scene, _ k: StealKnock.Knock) -> Float {
        let dx = scene.stealerX - scene.ballX
        let dz = scene.stealerZ - scene.ballZ
        return (k.vx * dx + k.vz * dz) / (khypot(k.vx, k.vz) * khypot(dx, dz))
    }

    private func flight(_ scene: Scene, _ k: StealKnock.Knock) -> ReboundPhysics.Ball {
        return ReboundPhysics.Ball(
            ReboundPhysics.Vec3(scene.ballX, scene.ballY, scene.ballZ),
            ReboundPhysics.Vec3(k.vx, k.vy, k.vz)
        )
    }

    func testTheKnockAlwaysGoesPartlyToTheDefenderAndDownIntoTheFloor() {
        forEachKnock { scene, _, k in
            XCTAssertTrue(towardDefender(scene, k) > 0.3)
            XCTAssertEqual(StealKnock.DOWN_SPEED, k.vy, accuracy: 0)
        }
    }

    func testTheSidewaysPartNeverPointsBackIntoTheDribbler() {
        forEachKnock { scene, _, k in
            let awayX = scene.ballX - scene.handlerX
            let awayZ = scene.ballZ - scene.handlerZ
            let toward = towardDefender(scene, k)
            let dx = scene.stealerX - scene.ballX
            let dz = scene.stealerZ - scene.ballZ
            let len = khypot(dx, dz)
            let speed = khypot(k.vx, k.vz)
            // What is left after taking away the part toward the defender is the sideways part.
            let sideX = k.vx / speed - toward * dx / len
            let sideZ = k.vz / speed - toward * dz / len
            XCTAssertTrue(sideX * awayX + sideZ * awayZ >= -1e-4)
        }
    }

    func testTwoThirdsOfTheKnocksGoStraightToTheDefender() {
        forEachKnock { scene, bucket, k in
            if bucket < StealKnock.TOWARD_SHARE { XCTAssertTrue(towardDefender(scene, k) > 0.85) }
        }
    }

    func testKnockSpeedsStayInAOneOnOneScramble() {
        forEachKnock { _, _, k in
            let speed = khypot(k.vx, k.vz)
            XCTAssertTrue(speed >= 1.5 && speed <= 3.3, "speed \(speed)")
        }
    }

    /** The reported loop: a dribbler who does not move must not get the knocked ball back. */
    func testADribblerWhoStandsStillCannotTakeTheKnockedBallBack() {
        forEachKnock { scene, _, k in
            let ball = flight(scene, k)
            var t: Float = 0
            let step: Float = 1 / 120
            while t < 4 {
                ReboundPhysics.advance(ball, nil, step)
                t += step
                if StealKnock.mayClaim(ageS: t, lostTheBall: true) {
                    let fromFeet = khypot(ball.position.x - scene.handlerX, ball.position.z - scene.handlerZ)
                    XCTAssertTrue(fromFeet > StealKnock.GRAB_RADIUS_M, "ball \(fromFeet) m from the dribbler at \(t) s in \(scene)")
                }
            }
        }
    }

    /** A knock straight to the defender comes within their reach even if they do not move. */
    func testAKnockToTheDefenderReachesTheDefender() {
        forEachKnock { scene, bucket, k in
            if bucket >= StealKnock.TOWARD_SHARE { return }
            let ball = flight(scene, k)
            var closest = Float.greatestFiniteMagnitude
            var t: Float = 0
            let step: Float = 1 / 120
            while t < 4 {
                ReboundPhysics.advance(ball, nil, step)
                t += step
                if StealKnock.mayClaim(ageS: t, lostTheBall: false) {
                    closest = Swift.min(closest, khypot(ball.position.x - scene.stealerX, ball.position.z - scene.stealerZ))
                }
            }
            XCTAssertTrue(closest <= StealKnock.GRAB_RADIUS_M, "closest \(closest) m in \(scene)")
        }
    }

    func testTheDribblerWhoLostTheBallReactsLaterThanTheDefender() {
        XCTAssertTrue(StealKnock.STRIPPED_CLAIM_DELAY_S > StealKnock.STEALER_CLAIM_DELAY_S)
        XCTAssertTrue(StealKnock.mayClaim(ageS: StealKnock.STEALER_CLAIM_DELAY_S, lostTheBall: false))
        XCTAssertFalse(StealKnock.mayClaim(ageS: StealKnock.STEALER_CLAIM_DELAY_S, lostTheBall: true))
        XCTAssertFalse(StealKnock.mayClaim(ageS: StealKnock.STRIPPED_CLAIM_DELAY_S - 0.01, lostTheBall: true))
        XCTAssertTrue(StealKnock.mayClaim(ageS: StealKnock.STRIPPED_CLAIM_DELAY_S, lostTheBall: true))
    }

    func testAHandRightOnTheBallStillKnocksItAway() {
        let k = StealKnock.knock(1, 2, 1, 2.5, 1, 2, 0.1, 0.5, 1)
        XCTAssertTrue(k.vx.isFinite && k.vz.isFinite)
        XCTAssertTrue(khypot(k.vx, k.vz) > 1.5)
        // Toward the basket side (smaller z), away from the dribbler's feet at larger z.
        XCTAssertTrue(k.vz < 0)
    }
}
