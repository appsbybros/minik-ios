import XCTest
@testable import MinikTripleShot

// Port of the Android unit test NetReactionTest.kt (Android fea74ed, new in 33e7e87, basketRemainingMs since fa940d5,
// app/src/test/.../game): the same cases, numbers and tolerances. kotlin.math on Float is computed in Double like the
// JVM (ksin, kexp, khypot); `assertSame` on the data class `Pose.REST` is equality here (structs); `Kind.values()` is
// `allCases`; a Pair is a Swift tuple.

final class NetReactionTests: XCTestCase {
    private typealias Kind = NetReaction.Kind

    private func samples(_ kind: Kind, strength: Float = 0.5, dirX: Float = 1, dirZ: Float = 0) -> [(Float, NetReaction.Pose)] {
        return (0...300).map { i -> (Float, NetReaction.Pose) in
            let t = Float(i) / 200
            return (t, NetReaction.pose(kind, t, strength, dirX, dirZ))
        }
    }

    private func maxStretch(_ kind: Kind, _ strength: Float = 0.5) -> Float {
        return samples(kind, strength: strength).map { $0.1.stretch }.max()!
    }

    /** The team net's old sideways sway, the most it ever moved (0.12 m * sin(35 t) * e^(-5 t)). */
    private let oldTeamSwayM: Float = (0...700).map { i -> Float in
        let t = Float(i) / 1000
        return abs(ksin(t * 35) * kexp(-t * 5) * 0.12)
    }.max()!

    func testEveryBasketMovesTheNetClearlyMoreThanBefore() {
        // The owner (2026-12-02) found the old sway too small to show the ball went in.
        for kind in [Kind.SWISH, Kind.RIM_IN, Kind.DUNK] {
            let bottomMove = samples(kind).map { khypot(khypot($0.1.swingX, $0.1.swingZ), $0.1.stretch) }.max()!
            XCTAssertTrue(bottomMove > oldTeamSwayM * 1.5, "\(kind) moves \(bottomMove) m")
        }
        XCTAssertTrue(maxStretch(Kind.SWISH, 0) >= 0.15)
        // A dunk pulls it much harder than a swish; a brush hardly stretches it.
        XCTAssertTrue(maxStretch(Kind.DUNK, 0) > maxStretch(Kind.SWISH, 1) + 0.02)
        XCTAssertTrue(maxStretch(Kind.DUNK) >= 0.28)
        XCTAssertTrue(maxStretch(Kind.BRUSH, 1) < 0.05)
        // A faster ball stretches it more.
        XCTAssertTrue(maxStretch(Kind.SWISH, 1) > maxStretch(Kind.SWISH, 0))
    }

    func testASwishPullsTheNetDownThenItSpringsBackUpAndSwingsBack() {
        let s = samples(Kind.SWISH, dirX: 1, dirZ: 0)
        // Kotlin maxByOrNull: the first maximum.
        let peak = s.kMaxBy { $0.1.stretch }!
        // Pulled down within the first 0.2 s, while the ball is in the net...
        XCTAssertTrue(peak.0 >= 0.05 && peak.0 <= 0.2)
        // ...then springs back up past its rest length before settling.
        XCTAssertTrue(s.filter { $0.0 > peak.0 }.map { $0.1.stretch }.min()! < -0.02)
        // Swings with the ball (+x) first, then back (-x).
        let firstSwing = s.first { abs($0.1.swingX) > 0.02 }!.1.swingX
        XCTAssertTrue(firstSwing > 0)
        XCTAssertTrue(s.map { $0.1.swingX }.min()! < -0.02)
        // No sideways travel: it still swings, toward the board (world -z).
        let straight = samples(Kind.SWISH, dirX: 0, dirZ: 0)
        XCTAssertTrue(straight.first { abs($0.1.swingZ) > 0.02 }!.1.swingZ < 0)
    }

    func testABasketOffTheRimShakesTheNet() {
        // Fast back-and-forth across the ball's travel (world z here): about five times a second.
        let across = samples(Kind.RIM_IN, dirX: 1, dirZ: 0).filter { $0.0 <= 0.4 }.map { $0.1.swingZ }
        let turns = zip(across, across.dropFirst()).filter { $0.0 * $0.1 < 0 }.count
        XCTAssertTrue(turns >= 4, "turns=\(turns)")
        XCTAssertTrue(across.map { abs($0) }.max()! >= 0.05)
        // A swish does not rattle like that.
        let swishAcross = samples(Kind.SWISH, dirX: 1, dirZ: 0).map { $0.1.swingZ }
        XCTAssertTrue(swishAcross.map { abs($0) }.max()! < 0.001)
    }

    func testEveryReactionIsShortAndEndsSmoothly() {
        for kind in Kind.allCases {
            let duration = NetReaction.durationS(kind)
            XCTAssertTrue(duration <= 1.25)
            XCTAssertEqual(NetReaction.Pose.REST, NetReaction.pose(kind, duration, 1, 1, 0))
            XCTAssertEqual(NetReaction.Pose.REST, NetReaction.pose(kind, -0.1, 1, 1, 0))
            // In the last 2 % it is already within 5 mm of rest: no jump when it stops.
            let late = NetReaction.pose(kind, duration * 0.98, 1, 1, 0)
            XCTAssertTrue(abs(late.stretch) < 0.005 && khypot(late.swingX, late.swingZ) < 0.005, kind.name)
        }
        // The fade starts in the last quarter only.
        XCTAssertEqual(1, NetReaction.fadeOut(0.7, 1), accuracy: 0)
        XCTAssertEqual(0, NetReaction.fadeOut(1, 1), accuracy: 0)
    }

    func testABrushNeverCutsABasketShortButABasketReplacesABrush() {
        XCTAssertTrue(NetReaction.replaces(nil, 0, Kind.BRUSH))
        XCTAssertFalse(NetReaction.replaces(Kind.SWISH, 0.1, Kind.BRUSH))
        XCTAssertTrue(NetReaction.replaces(Kind.SWISH, 1.1, Kind.BRUSH))
        XCTAssertTrue(NetReaction.replaces(Kind.BRUSH, 0.1, Kind.SWISH))
        XCTAssertTrue(NetReaction.replaces(Kind.BRUSH, 0.1, Kind.BRUSH))
        XCTAssertTrue(NetReaction.replaces(Kind.SWISH, 0.1, Kind.DUNK))

        let clock = NetReactionClock()
        XCTAssertEqual(NetReaction.Pose.REST, clock.pose(0))
        XCTAssertTrue(clock.trigger(Kind.SWISH, 1_000_000_000, 0.5, 1, 0))
        XCTAssertFalse(clock.trigger(Kind.BRUSH, 1_050_000_000, 1, -1, 0))
        XCTAssertEqual(Kind.SWISH, clock.kind)
        let at = clock.pose(1_100_000_000)
        XCTAssertEqual(NetReaction.pose(Kind.SWISH, 0.1, 0.5, 1, 0), at)
        XCTAssertEqual(NetReaction.Pose.REST, clock.pose(3_000_000_000))
    }

    func testAQuestionAfterABasketWaitsForTheNetToFinish() {
        // Owner 2026-12-03: the question opened 0.4 s after the score and hid the net.
        let clock = NetReactionClock()
        XCTAssertEqual(0, clock.basketRemainingMs(0))
        clock.trigger(Kind.SWISH, 1_000_000_000, 0.5, 1, 0)
        XCTAssertEqual(1001, clock.basketRemainingMs(1_000_000_000))
        XCTAssertTrue((Int64(599)...Int64(601)).contains(clock.basketRemainingMs(1_400_000_000)))
        XCTAssertEqual(0, clock.basketRemainingMs(2_000_000_000))
        // A dunk's longer reaction, and nothing to wait for after a brush of the net.
        clock.trigger(Kind.DUNK, 3_000_000_000, 1, 0, -1)
        XCTAssertEqual((NetReaction.durationS(Kind.DUNK) * 1000).toLong() + 1, clock.basketRemainingMs(3_000_000_000))
        let brushed = NetReactionClock()
        brushed.trigger(Kind.BRUSH, 0, 1, 1, 0)
        XCTAssertEqual(0, brushed.basketRemainingMs(100_000_000))
    }

    func testTheVertexFormulaKeepsTheNetOnTheRimAndMovesItsBottom() {
        let pose = NetReaction.Pose(swingX: 0.1, swingZ: -0.05, stretch: 0.2, squeeze: 0.1)
        // At rest nothing moves.
        let still = NetReaction.displace(0.3, -0.5, 0.1, NetReaction.Pose.REST, 0, 0)
        XCTAssertEqual(0.3, still[0], accuracy: 1e-6); XCTAssertEqual(-0.5, still[1], accuracy: 1e-6)
        XCTAssertEqual(0.1, still[2], accuracy: 1e-6)
        // The top row stays tied to the rim.
        let top = NetReaction.displace(NetReaction.TOP_RADIUS_M, 0, 0, pose, 0, 0)
        XCTAssertEqual(NetReaction.TOP_RADIUS_M, top[0], accuracy: 1e-6); XCTAssertEqual(0, top[1], accuracy: 1e-6)
        XCTAssertEqual(0, top[2], accuracy: 1e-6)
        // The bottom ring goes down by the stretch (plus the swing's small lift), narrows by the squeeze and swings.
        let r = NetReaction.BOTTOM_RADIUS_M
        let bottom = NetReaction.displace(r, -NetReaction.NET_DEPTH_M, 0, pose, 0, 0)
        let lift: Float = (0.1 * 0.1 + 0.05 * 0.05) / (2 * NetReaction.NET_DEPTH_M)
        XCTAssertEqual(-NetReaction.NET_DEPTH_M - 0.2 + lift, bottom[1], accuracy: 1e-5)
        XCTAssertEqual(r * 0.9 + 0.1, bottom[0], accuracy: 1e-5)
        XCTAssertEqual(-0.05, bottom[2], accuracy: 1e-5)
    }

    func testABallInsideTheNetPushesTheCordsOutSoItIsSeenInside() {
        // The bottom ring (0.295 m) at rest, a ball (drawn radius 0.26 m) centred at the same height.
        let y = -NetReaction.NET_DEPTH_M
        let pushed = NetReaction.displace(NetReaction.BOTTOM_RADIUS_M * 0.9, y, 0, NetReaction.Pose.REST, y, 1)
        XCTAssertEqual(NetReaction.BULGE_RADIUS_M, khypot(pushed[0], pushed[2]), accuracy: 1e-4)
        // Cords far above the ball are not moved.
        let far = NetReaction.displace(0.45, -0.1, 0, NetReaction.Pose.REST, y, 1)
        XCTAssertEqual(0.45, far[0], accuracy: 1e-3)
        // Cords already wider than the ball stay where they are.
        let wide = NetReaction.displace(0.4, -0.3, 0, NetReaction.Pose.REST, -0.3, 1)
        XCTAssertEqual(0.4, wide[0], accuracy: 1e-6)
        // Weight: inside the net 1; above the rim, beside it or below the stretched net 0.
        XCTAssertEqual(1, NetReaction.ballWeight(0.05, -0.4, 0, 0), accuracy: 1e-6)
        XCTAssertEqual(0, NetReaction.ballWeight(0, 0.4, 0, 0), accuracy: 1e-6)
        XCTAssertEqual(0, NetReaction.ballWeight(0.6, -0.4, 0, 0), accuracy: 1e-6)
        XCTAssertEqual(0, NetReaction.ballWeight(0, -1.2, 0, 0), accuracy: 1e-6)
        // A stretched net still holds a ball a little lower.
        XCTAssertTrue(NetReaction.ballWeight(0, -1.0, 0, 0.25) > NetReaction.ballWeight(0, -1.0, 0, 0))
    }

    func testATeamBasketsBallDropsThroughTheNetSlowerThenFallsToTheFloor() {
        let entry: Float = 4.5
        // Slowed by the net: it takes longer to pass than it would at its entry speed.
        let inNetS = (NetReaction.NET_DEPTH_M + 0.10) / kmax(entry * 0.6, 1.8)
        XCTAssertTrue(inNetS > (NetReaction.NET_DEPTH_M + 0.10) / entry)
        // Visible inside the net for at least 0.2 s (5 frames at 24 fps).
        XCTAssertTrue(inNetS >= 0.2)
        // Continuous where it leaves the net, and always moving down.
        XCTAssertEqual(NetReaction.ballDropM(inNetS - 1e-4, entry), NetReaction.ballDropM(inNetS + 1e-4, entry), accuracy: 1e-3)
        let drops = (0...60).map { NetReaction.ballDropM(Float($0) / 100, entry) }
        XCTAssertTrue(zip(drops, drops.dropFirst()).allSatisfy { $0.1 > $0.0 })
        // ballDropS is when it reaches the floor (rim 3.35 m, ball radius 0.26 m), and that is short.
        let fall: Float = 3.35 - 0.26
        let reach = NetReaction.ballDropS(fall, entry)
        XCTAssertEqual(fall, NetReaction.ballDropM(reach, entry), accuracy: 1e-3)
        XCTAssertTrue(reach >= 0.5 && reach <= 0.9)
        XCTAssertEqual(0.3, NetReaction.ballDropM(0.3 / kmax(entry * 0.6, 1.8), entry), accuracy: 1e-4)
        XCTAssertEqual(0, NetReaction.strength01(1), accuracy: 0)
        XCTAssertEqual(1, NetReaction.strength01(9), accuracy: 0)
    }
}
