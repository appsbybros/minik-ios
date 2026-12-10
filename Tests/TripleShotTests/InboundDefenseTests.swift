import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/InboundDefenseTest.kt (Android 01d5c69; new in 4366215, ca17c01:
// the denier coming from behind): the same cases, numbers and tolerances. JUnit `assertEquals(expected, actual, delta)`
// is XCTAssertEqual with that accuracy; kotlin.math.hypot on Float is khypot; `x in a..b` on Float is
// `a <= x && x <= b`. A Kotlin call with named arguments uses the labelled Swift form, a positional one the positional
// form. The Kotlin local `guard` is `guardSpot` (a Swift keyword).

/** Owner 2026-12-10: "I think in real game a throw-in can be stolen" - the defence guards during the throw-in. */
final class InboundDefenseTests: XCTestCase {
    private typealias Job = InboundDefense.Job
    private typealias Point = InboundRules.Point

    private func dist(_ a: Point, _ b: Point) -> Float { return khypot(a.x - b.x, a.z - b.z) }

    /** The normal pass rule's chance for a clean pass from [from] to [to] past a defender at [d] (stealing 0.7, passing 0.6). */
    private func passChance(_ from: Point, _ to: Point, _ d: Point) -> Float {
        let lane = TeamPassRules.laneDistanceM(d.x - from.x, d.z - from.z, to.x - from.x, to.z - from.z)
        return TeamPassRules.interceptionChance(0.7, lane, 0, 0.6, 1)
    }

    func testAfterAWhistleEachDefenderGuardsHisMan() {
        XCTAssertEqual(Job.DENY, InboundDefense.job(afterBasket: false, guardsReceiver: true, guardsInbounder: false, presses: false))
        XCTAssertEqual(Job.GUARD_INBOUNDER, InboundDefense.job(afterBasket: false, guardsReceiver: false, guardsInbounder: true, presses: false))
        XCTAssertEqual(Job.MARK, InboundDefense.job(afterBasket: false, guardsReceiver: false, guardsInbounder: false, presses: false))
    }

    func testAfterABasketOnlyThePresserDeniesAndTheRestRunBack() {
        XCTAssertEqual(Job.DENY, InboundDefense.job(afterBasket: true, guardsReceiver: false, guardsInbounder: false, presses: true))
        XCTAssertEqual(Job.RETREAT, InboundDefense.job(afterBasket: true, guardsReceiver: true, guardsInbounder: false, presses: false))
        XCTAssertEqual(Job.RETREAT, InboundDefense.job(afterBasket: true, guardsReceiver: false, guardsInbounder: true, presses: false))
        XCTAssertEqual(Job.RETREAT, InboundDefense.job(afterBasket: true, guardsReceiver: false, guardsInbounder: false, presses: false))
    }

    func testThePresserIsTheNearestDefenderWithinReachOfTheCatchSpot() {
        XCTAssertEqual(1, InboundDefense.presser([5, 2, 3]))
        XCTAssertEqual(0, InboundDefense.presser([InboundDefense.PRESS_REACH_M]))
        XCTAssertEqual(-1, InboundDefense.presser([InboundDefense.PRESS_REACH_M + 0.1, 8]))
        XCTAssertEqual(-1, InboundDefense.presser([]))
    }

    func testTheDenialStandsInFrontOfTheReceiverBetweenHimAndTheBall() {
        let spots = [InboundRules.afterWhistle(-5, 1.5), InboundRules.afterWhistle(2.5, 8.9),
                     InboundRules.afterBasket(-TeamCourtFloor.RING_M, 1), InboundRules.afterBasket(TeamCourtFloor.RING_M, -1)]
        for spot in spots {
            let deny = InboundDefense.denySpot(spot.receiver, spot.inbounder)
            XCTAssertTrue(InboundDefense.inside(deny))
            XCTAssertEqual(InboundDefense.DENY_M, dist(deny, spot.receiver), accuracy: 0.35)
            XCTAssertTrue(dist(deny, spot.inbounder) < dist(spot.receiver, spot.inbounder))
            // In the ball's path: by the normal pass rule the receiver is not open.
            XCTAssertTrue(passChance(spot.inbounder, spot.receiver, deny) > InboundRules.OPEN_RISK)
        }
    }

    func testADenierComingFromBehindGoesRoundTheReceiverIntoTheBallsPath() {
        let spot = InboundRules.afterBasket(-TeamCourtFloor.RING_M, -1)
        let r = spot.receiver
        let ball = spot.inbounder
        let deny = InboundDefense.denySpot(r, ball)
        // Straight behind the receiver (further from the ball): first to his side, clear of his body, not into his back.
        let ux: Float = (ball.x - r.x) / dist(ball, r)
        let uz: Float = (ball.z - r.z) / dist(ball, r)
        let behind = Point(r.x - ux * 2, r.z - uz * 2)
        let way = InboundDefense.denyApproach(behind, r, ball)
        XCTAssertTrue(dist(way, r) > 0.88)
        XCTAssertTrue(dist(way, deny) > 0.5)
        // Each side goes round its own side.
        let left = InboundDefense.denyApproach(Point(behind.x - uz * 0.3, behind.z + ux * 0.3), r, ball)
        let right = InboundDefense.denyApproach(Point(behind.x + uz * 0.3, behind.z - ux * 0.3), r, ball)
        XCTAssertTrue(dist(left, right) > 2)
        // From that point the way to the denial stays clear of the receiver, and once in front he goes straight there.
        let inFrontX: Float = r.x + ux * 0.7 + uz * 0.6
        let inFrontZ: Float = r.z + uz * 0.7 - ux * 0.6
        let inFront = Point(inFrontX, inFrontZ)
        XCTAssertEqual(deny, InboundDefense.denyApproach(inFront, r, ball))
        XCTAssertEqual(deny, InboundDefense.denyApproach(deny, r, ball))
    }

    func testAReceiverNearTheBallIsDeniedFromHalfwayAndNeverFromOutside() {
        let ball = Point(TeamCourtFloor.SIDELINE_M + InboundRules.OUTSIDE_M, 0)
        let deny = InboundDefense.denySpot(Point(TeamCourtFloor.SIDELINE_M - 0.2, 0), ball)
        XCTAssertTrue(InboundDefense.inside(deny))
        XCTAssertEqual(TeamCourtFloor.SIDELINE_M - InboundDefense.STAY_IN_M, deny.x, accuracy: 0.001)
        let near = InboundDefense.denySpot(Point(0, 0), Point(1, 0))
        XCTAssertEqual(0.5, near.x, accuracy: 0.001)
    }

    func testTheInboundersDefenderStandsInsideTheLineTowardTheBasketItProtects() {
        let hoop = Point(0, TeamCourtFloor.RING_M)
        for spot in [InboundRules.afterWhistle(-5, 1.5), InboundRules.afterWhistle(6, -3), InboundRules.afterWhistle(1, 8.8)] {
            let guardSpot = InboundDefense.guardInbounderSpot(spot.inbounder, hoop)
            XCTAssertTrue(InboundDefense.inside(guardSpot))
            XCTAssertTrue(dist(guardSpot, hoop) < dist(spot.inbounder, hoop))
            // A step inside the line in front of him (the line is InboundRules.OUTSIDE_M away).
            let gap = dist(guardSpot, spot.inbounder)
            XCTAssertTrue(InboundRules.OUTSIDE_M <= gap && gap <= 2)
        }
    }

    func testKeepInsideMovesOnlyPointsNearOrOutsideTheLines() {
        XCTAssertEqual(Point(1, -2), InboundDefense.keepInside(Point(1, -2)))
        let p = InboundDefense.keepInside(Point(-20, 20))
        XCTAssertEqual(-(TeamCourtFloor.SIDELINE_M - InboundDefense.STAY_IN_M), p.x, accuracy: 0.001)
        XCTAssertEqual(TeamCourtFloor.END_LINE_M - InboundDefense.STAY_IN_M, p.z, accuracy: 0.001)
        XCTAssertTrue(InboundDefense.inside(p))
    }

    func testAnOffBallMarkerLeavesAWingOpenForTheThrowIn() {
        // Sideline throw-in, a wing 5 m up the court marked off the ball (sagging toward the basket and the ball).
        let spot = InboundRules.afterWhistle(-6, 0)
        let wing = Point(-4.5, 5)
        let (mx, mz) = TeamSpacing.offBallDefenderSpot(wing.x, wing.z, 0, TeamCourtFloor.RING_M, spot.inbounder.x,
                                                       spot.inbounder.z, 0.5)
        XCTAssertTrue(passChance(spot.inbounder, wing, Point(mx, mz)) <= InboundRules.OPEN_RISK)
    }
}
