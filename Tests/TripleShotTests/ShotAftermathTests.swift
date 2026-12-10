import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ShotAftermathTest.kt (Android b0a04a9, new in 5c4a67e, bc12c16: the net slows a
// basket's ball, app/src/test/.../game): the same cases and numbers. JUnit `assertEquals(expected, actual, delta)` is
// XCTAssertEqual with that accuracy and JUnit's message argument comes last in XCTest; the Kotlin imports of
// ReboundPhysics.Basket / Surface / Vec3 are class-scoped typealiases. Kotlin calls that mix positional and named
// arguments are written with all labels.

final class ShotAftermathTests: XCTestCase {
    private typealias Basket = ReboundPhysics.Basket
    private typealias Surface = ReboundPhysics.Surface
    private typealias Vec3 = ReboundPhysics.Vec3

    // Flight coordinates: y grows downward. Rim at 400, net bottom at 560, ball radius 30.
    private func miss(made: Bool = false, falling: Bool = true, touched: Bool = true, elapsed: Float = 1, y: Float) -> Bool {
        return ShotAftermath.missIsOver(made: made, fallingDown: falling, touchedBasket: touched, elapsedS: elapsed,
                                        ballY: y, hoopY: 400, netBottomY: 560, ballRadius: 30, airBallBelowNet: 120)
    }

    func testAMissIsHandedOverOnlyWhenItFallsAwayBelowTheRim() {
        XCTAssertTrue(miss(y: 470))
        XCTAssertFalse(miss(y: 440), "still at the rim")
        XCTAssertFalse(miss(falling: false, y: 470), "going up")
        XCTAssertFalse(miss(made: true, y: 700), "a basket keeps the net rule")
        XCTAssertFalse(miss(elapsed: 0.3, y: 470), "too soon after the release")
    }

    func testAnAirBallIsHandedOverBelowTheNet() {
        XCTAssertFalse(miss(touched: false, y: 600))
        XCTAssertTrue(miss(touched: false, y: 690))
        XCTAssertFalse(miss(touched: false, elapsed: 0.5, y: 690))
    }

    func testTheNetSlowsABasketsBallButNeverStopsIt() {
        let fast = ShotAftermath.leavingNet(1, -6, -2)
        XCTAssertEqual(-6 * ShotAftermath.NET_KEEP_DOWN, fast[1], accuracy: 1e-4)
        XCTAssertEqual(0.5, fast[0], accuracy: 1e-4)
        XCTAssertEqual(-1, fast[2], accuracy: 1e-4)
        XCTAssertEqual(-ShotAftermath.NET_MIN_DROP_MPS, ShotAftermath.leavingNet(0, -1, 0)[1], accuracy: 1e-4)
        XCTAssertEqual(-ShotAftermath.NET_MIN_DROP_MPS, ShotAftermath.leavingNet(0, 2, 0)[1], accuracy: 1e-4)
    }

    func testABasketsBallFallsBouncesAndIsStillThereWhenItStartsToFade() {
        // The shooting court's basket; the ball leaves the bottom of the net.
        let basket = Basket(Vec3(3.3, 3.35, 0), 1)
        let v = ShotAftermath.leavingNet(0.1, -5, 0.3)
        let path = ReboundPhysics.simulate(Vec3(3.3, 2.35, 0.05), Vec3(v[0], v[1], v[2]), basket)
        let floorHits = path.contacts.filter {
            $0.surface == Surface.FLOOR && $0.timeS < ShotAftermath.LATEST_FADE_START_S
        }
        XCTAssertTrue(floorHits.count >= 2, "bounces on the floor before it fades: \(floorHits.map { $0.timeS })")
        XCTAssertTrue(floorHits.first!.speed > 4, "the first bounce is a real one")
    }

    func testTheClockFadesASettledBallSoonAndAMovingOneByTheLatestTime() {
        let moving = ShotAftermathClock()
        for _ in 0..<152 { moving.advance(seconds: Float(1) / Float(60), settled: false) } // just over 2.5 s
        XCTAssertTrue(moving.finished)
        let early = ShotAftermathClock()
        for _ in 0..<90 { early.advance(seconds: Float(1) / Float(60), settled: false) } // 1.5 s
        XCTAssertEqual(1, early.alpha, accuracy: 0)
        XCTAssertFalse(early.finished)

        let resting = ShotAftermathClock()
        resting.advance(seconds: 0.6, settled: false)
        resting.advance(seconds: 0.1, settled: true) // settles at 0.7 s
        XCTAssertEqual(1, resting.alpha, accuracy: 0)
        resting.advance(seconds: 0.3 + ShotAftermath.FADE_S / 2, settled: true)
        XCTAssertTrue(resting.alpha >= 0.01 && resting.alpha <= 0.99)
        resting.advance(seconds: ShotAftermath.FADE_S, settled: true)
        XCTAssertTrue(resting.finished)
    }

    func testABallCollectedEarlyFadesQuickly() {
        let clock = ShotAftermathClock()
        clock.advance(seconds: 0.5, settled: false)
        clock.collectSoon()
        XCTAssertFalse(clock.finished)
        clock.advance(seconds: ShotAftermath.QUICK_FADE_S, settled: false)
        XCTAssertTrue(clock.finished)
    }

    func testSettledMeansOnTheFloorAndAlmostStill() {
        let r = ReboundPhysics.BALL_RADIUS
        XCTAssertTrue(ShotAftermath.settled(r, 0.02, 0, 0.01))
        XCTAssertFalse(ShotAftermath.settled(r, 0.5, 0, 0))
        XCTAssertFalse(ShotAftermath.settled(r + 0.3, 0, 0, 0))
    }

    func testAlphaGoesSmoothlyFromOneToZero() {
        XCTAssertEqual(1, ShotAftermath.alpha(1, 2, 0.5), accuracy: 0)
        XCTAssertEqual(0.5, ShotAftermath.alpha(2.25, 2, 0.5), accuracy: 1e-4)
        XCTAssertEqual(0, ShotAftermath.alpha(3, 2, 0.5), accuracy: 0)
    }
}
