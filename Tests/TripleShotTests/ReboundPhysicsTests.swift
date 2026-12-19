import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ReboundPhysicsTest.kt (app/src/test/.../game, Android 69f01a4) — the same cases,
// numbers and assertions. Kotlin `Random(seed)` is KotlinRandom(seed:) (bit-exact XorWow), `Random(n)::nextFloat` a
// closure over one generator; FloatArray.contentEquals compares the bit patterns.

final class ReboundPhysicsTest: XCTestCase {
    private typealias MissKind = ReboundPhysics.MissKind
    private typealias Surface = ReboundPhysics.Surface
    private typealias Vec3 = ReboundPhysics.Vec3

    private let r = ReboundPhysics.BALL_RADIUS
    /** The far (top) team basket and the near (bottom) one, as the team court places them. */
    private let top = ReboundPhysics.Basket(ReboundPhysics.Vec3(0, 3.35, -7.72), 1)
    private let bottom = ReboundPhysics.Basket(ReboundPhysics.Vec3(0, 3.35, 7.72), -1)

    func testADroppedBallBouncesLowerEachTimeWithFloorRestitution() {
        let path = ReboundPhysics.simulate(Vec3(0, 3, 0), Vec3(0, 0, 0), nil)
        let heights = path.bounceHeights()
        XCTAssertTrue(heights.count >= 4, "several bounces: \(heights)")
        // Height above the resting middle scales with the square of the restitution (0.78² = 0.61).
        let e2 = ReboundPhysics.FLOOR_RESTITUTION * ReboundPhysics.FLOOR_RESTITUTION
        XCTAssertEqual((3 - r) * e2, heights[0] - r, accuracy: 0.06)
        for k in 1..<heights.count {
            XCTAssertTrue(heights[k] < heights[k - 1], "bounce \(k) lower: \(heights)")
            XCTAssertEqual(e2, (heights[k] - r) / (heights[k - 1] - r), accuracy: 0.08)
        }
        XCTAssertEqual(r, path.restPosition.y, accuracy: 0.001)
        for i in 0..<path.count { XCTAssertTrue(path.samples[i * 3 + 1] >= r - 1e-4) }
    }

    func testARollingBallSlowsDownAndStops() {
        let path = ReboundPhysics.simulate(Vec3(0, r, 0), Vec3(2, 0, 0), nil)
        let rolled = path.restPosition.x
        // v² / 2a = 4 / 1.4 = 2.86 m.
        XCTAssertEqual(2 * 2 / (2 * ReboundPhysics.ROLL_DECELERATION), rolled, accuracy: 0.15)
        XCTAssertTrue(path.durationS < 3.5)
        XCTAssertEqual(0, path.velocity(path.durationS).length(), accuracy: 1e-4)
    }

    func testTheGlassSendsTheBallBackWithLessSpeed() {
        let start = Vec3(0.6, 3.9, top.boardTouchZ + 0.4)
        let ball = ReboundPhysics.Ball(start, Vec3(0, 0, -5))
        var contacts: [ReboundPhysics.Contact] = []
        ReboundPhysics.advance(ball, top, 0.2) { contacts.append($0) }
        XCTAssertTrue(contacts.contains { $0.surface == Surface.BOARD })
        XCTAssertTrue(ball.velocity.z > 0, "bounced back toward the court")
        XCTAssertEqual(5 * ReboundPhysics.BOARD_RESTITUTION, ball.velocity.z, accuracy: 0.15)
        XCTAssertTrue(ball.position.z >= top.boardTouchZ - 1e-3)
    }

    func testABallOnTheOutsideOfTheRingIsKickedOutward() {
        // Falling onto the front of the ring, a little outside it.
        let start = Vec3(0, 3.9, top.rim.z + ReboundPhysics.RIM_RADIUS + 0.12)
        let path = ReboundPhysics.simulate(start, Vec3(0, -1, -0.5), top)
        XCTAssertTrue(path.contacts.first!.surface == Surface.RIM)
        XCTAssertFalse(path.droppedThroughRim)
        let landing = path.contacts.first(where: { $0.surface == Surface.FLOOR })!.position
        XCTAssertTrue(landing.z > top.rim.z + ReboundPhysics.RIM_RADIUS, "lands in front of the basket, not under it: \(landing)")
    }

    func testABallDroppedInTheMiddleOfTheRingIsSeenAsGoingIn() {
        let path = ReboundPhysics.simulate(Vec3(0, 4, top.rim.z), Vec3(0, -2, 0), top)
        XCTAssertTrue(path.droppedThroughRim)
    }

    func testTheShotArrivesWithTheSpeedOfItsGravityArc() {
        let from = Vec3(1, 2.4, -2)
        let to = Vec3(0.2, 3.6, -7.2)
        let flightMs: Int64 = 1200
        let v = ReboundPhysics.incomingVelocity(from, to, Float(flightMs) / 1000)
        // The view draws: from + (to - from)·t + arcLiftM(t) upward.
        func y(_ t: Float) -> Float { return from.y + (to.y - from.y) * t + TeamShotPlanner.arcLiftM(t, flightMs) }
        let dt: Float = 0.0005
        let numeric = (y(1) - y(1 - dt)) / (dt * Float(flightMs) / 1000)
        XCTAssertEqual(numeric, v.y, accuracy: 0.05)
        XCTAssertEqual((to.z - from.z) / 1.2, v.z, accuracy: 1e-4)
    }

    func testMissesNeverDropThroughTheRingAndLandNearTheBasket() {
        let random = KotlinRandom(seed: 7)
        var kinds: [MissKind: Int] = [:]
        var landings: [Float] = []
        for basket in [top, bottom] {
            let toward = basket.towardCourtZ
            for i in 0..<150 {
                let angle = (random.nextFloat() * 2 - 1) * 1.45
                let distance = 1 + random.nextFloat() * 6.5
                let fromX = basket.rim.x + ksin(angle) * distance
                let fromY = 2.2 + random.nextFloat() * 0.6
                let fromZ = basket.rim.z + toward * kcos(angle) * distance
                let from = Vec3(fromX, fromY, fromZ)
                let flight = TeamShotPlanner.flightMs(TeamShotPlanner.Finish.JUMP_SHOT, distance).toFloat() / 1000
                let plan = ReboundPhysics.planMiss(basket, from, flight, layup: distance < 2.5) { random.nextFloat() }
                kinds[plan.kind] = (kinds[plan.kind] ?? 0) + 1
                XCTAssertFalse(plan.path.droppedThroughRim, "plan \(i) drops through the ring")
                let first = plan.path.contacts.first!
                XCTAssertEqual(0, first.timeS, accuracy: 0)
                XCTAssertTrue(first.surface == Surface.RIM || first.surface == Surface.BOARD)
                XCTAssertTrue(first.speed > 0.5, "the shot meets the basket moving into it")
                XCTAssertEqual(plan.contact, plan.path.position(0))
                // Never inside the glass, the pole or its base.
                for k in 0..<plan.path.count {
                    let p = plan.path.position(Float(k) * ReboundPhysics.SAMPLE_S)
                    XCTAssertTrue(outsideBox(p, basket.boardCentre, basket.boardHalf))
                    XCTAssertTrue(outsideBox(p, basket.poleCentre, basket.poleHalf))
                }
                let landing = plan.path.contacts.first(where: { $0.surface == Surface.FLOOR })!.position
                landings.append(khypot(landing.x - basket.rim.x, landing.z - basket.rim.z))
                XCTAssertEqual(r, plan.path.restPosition.y, accuracy: 0.001)
            }
        }
        landings.sort()
        let median = landings[landings.count / 2]
        XCTAssertTrue(median >= 0.6 && median <= 4.0, "median first landing \(String(format: "%.2f", median)) m from the rim")
        XCTAssertTrue(landings.last! < 8, "longest first landing \(landings.last!) m")
        XCTAssertTrue([MissKind.FRONT_RIM, MissKind.SIDE_RIM, MissKind.BACK_RIM, MissKind.BACKBOARD].allSatisfy { kinds[$0] != nil },
                      "every kind happens: \(kinds)")
    }

    func testALongHeaveStillReboundsNearTheBasketAndASoftLayupStillTouchesTheRim() {
        // Owner's video: a missed shot crossed the court. A 15 m heave arrives at 12-13 m/s.
        for seed in 0..<40 {
            let random = KotlinRandom(seed: seed)
            let from = Vec3((random.nextFloat() * 2 - 1) * 6, 2.5, top.rim.z + 15)
            let plan = ReboundPhysics.planMiss(top, from, 1.35, false) { random.nextFloat() }
            XCTAssertTrue(plan.incoming.length() > 9)
            XCTAssertTrue(plan.path.velocity(0.005).length() <= ReboundPhysics.MAX_REBOUND_SPEED + 0.1, "leaves the basket at most 5 m/s")
            let landing = plan.path.contacts.first(where: { $0.surface == Surface.FLOOR })!.position
            XCTAssertTrue(khypot(landing.x - top.rim.x, landing.z - top.rim.z) <= 6, "first landing \(landing)")
        }
        // A layup from 0.9 m arrives at about 2 m/s: it still really touches the rim (and makes its sound).
        let layupRandom = KotlinRandom(seed: 1)
        let layup = ReboundPhysics.planMiss(bottom, Vec3(0.3, 2.6, bottom.rim.z - 0.9), 0.6, true) { layupRandom.nextFloat() }
        XCTAssertTrue(layup.path.contacts.first!.surface == Surface.RIM || layup.path.contacts.first!.surface == Surface.BOARD)
        XCTAssertFalse(layup.path.droppedThroughRim)
    }

    func testTheSameRandomNumbersGiveTheSamePlan() {
        let from = Vec3(2, 2.5, -2)
        let ra = KotlinRandom(seed: 3)
        let a = ReboundPhysics.planMiss(top, from, 1.2, false) { ra.nextFloat() }
        let rb = KotlinRandom(seed: 3)
        let b = ReboundPhysics.planMiss(top, from, 1.2, false) { rb.nextFloat() }
        XCTAssertEqual(a.contact, b.contact)
        XCTAssertEqual(a.path.samples.map { $0.bitPattern }, b.path.samples.map { $0.bitPattern })
    }

    func testABankMissNeedsTheShooterInFrontOfTheBoard() {
        // From the baseline corner, beside the board: never off the glass first.
        let corner = Vec3(5, 2.4, top.rim.z + 0.1)
        for seed in 0..<60 {
            let random = KotlinRandom(seed: seed)
            let plan = ReboundPhysics.planMiss(top, corner, 1.2, false) { random.nextFloat() }
            XCTAssertTrue(plan.kind != MissKind.BACKBOARD)
        }
    }

    func testAMissedDunkPushedIntoTheRingComesOffItInsteadOfGoingIn() {
        let at = Vec3(top.rim.x + 0.34, top.rim.y, top.rim.z)
        let plan = ReboundPhysics.reboundFrom(top, at, Vec3(-0.5, -4, -1))
        XCTAssertFalse(plan.path.droppedThroughRim)
        XCTAssertTrue(plan.path.contacts.first!.surface == Surface.RIM)
        // Far from the basket (a blocked shot) the ball simply flies on.
        let free = ReboundPhysics.reboundFrom(top, Vec3(0, 2, 0), Vec3(1, 1, 1))
        XCTAssertEqual(MissKind.NONE, free.kind)
        XCTAssertTrue(free.path.contacts.first!.surface == Surface.FLOOR)
    }

    func testAPlayerRunsToWhereTheBallCanBeTaken() {
        let path = ReboundPhysics.simulate(Vec3(0, 3.6, -7), Vec3(0, 2, 3), top)
        // Standing on the landing line: meets the ball as it comes down within reach.
        let near = path.interceptPoint(0, 0, -4, 6)
        XCTAssertTrue(near.y <= ReboundPhysics.REACH_HEIGHT_M + 1e-3)
        // Far away and slow: goes to where the ball will be when it can get there (or where it stops).
        let far = path.interceptPoint(0, 7, 8, 2)
        let reachableAt = (khypot(far.x - 7, far.z - 8) - ReboundPhysics.GRAB_RADIUS_M) / 2
        XCTAssertTrue(reachableAt <= path.durationS + 1e-3 || far == path.restPosition)
    }

    func testGrabbingNeedsTheBallCloseAndLowEnough() {
        XCTAssertTrue(ReboundPhysics.canGrab(2.0, 0.5, 0))
        XCTAssertFalse(ReboundPhysics.canGrab(2.0, 1.5, 0))
        XCTAssertFalse(ReboundPhysics.canGrab(3.0, 0.3, 0))
        XCTAssertTrue(ReboundPhysics.canGrab(3.0, 0.3, 0.7))
    }

    func testAPlayerJumpsOnlyForABallComingDownJustAboveTheHands() {
        // Straight up and down over the spot (0, 0): above the hands on the way down at about 1.1 s.
        let path = ReboundPhysics.simulate(Vec3(0, 2.5, 0), Vec3(0, 5, 0), nil)
        let apexS = 5 / ReboundPhysics.GRAVITY
        XCTAssertFalse(ReboundPhysics.shouldJump(path, 0.1, 0, 0, 0.5), "not on the way up")
        var jumpedAt: Float = -1
        var t = apexS
        while t < 2 && jumpedAt < 0 {
            if ReboundPhysics.shouldJump(path, t, 0, 0, 0.5) { jumpedAt = t }
            t += 0.01
        }
        XCTAssertTrue(jumpedAt > apexS, "jumps on the way down: \(jumpedAt)")
        let atTop = path.position(jumpedAt + ReboundPhysics.JUMP_RISE_S).y
        XCTAssertTrue(atTop > ReboundPhysics.REACH_HEIGHT_M && atTop <= ReboundPhysics.REACH_HEIGHT_M + 0.5)
        XCTAssertFalse(ReboundPhysics.shouldJump(path, jumpedAt, 3, 0, 0.5), "too far away")
    }

    func testABallIsOutOnlyClearlyBeyondWherePlayersCanStand() {
        XCTAssertFalse(ReboundPhysics.outOfBounds(7.6, 0, -7.35, 7.35, -9.4, 9.3))
        XCTAssertTrue(ReboundPhysics.outOfBounds(7.8, 0, -7.35, 7.35, -9.4, 9.3))
        XCTAssertTrue(ReboundPhysics.outOfBounds(0, -9.9, -7.35, 7.35, -9.4, 9.3))
        XCTAssertFalse(ReboundPhysics.outOfBounds(0, 9.6, -7.35, 7.35, -9.4, 9.3))
        // Every ball still in is within reach of a player standing at the edge.
        XCTAssertTrue(ReboundPhysics.OUT_OF_BOUNDS_MARGIN_M < ReboundPhysics.GRAB_RADIUS_M)
    }

    private func outsideBox(_ p: Vec3, _ centre: Vec3, _ half: Vec3) -> Bool {
        let dx = max(0, abs(p.x - centre.x) - half.x)
        let dy = max(0, abs(p.y - centre.y) - half.y)
        let dz = max(0, abs(p.z - centre.z) - half.z)
        return dx * dx + dy * dy + dz * dz >= (r - 0.02) * (r - 0.02)
    }
}
