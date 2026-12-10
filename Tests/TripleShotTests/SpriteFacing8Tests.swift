import XCTest
@testable import MinikTripleShot

// Port of the Android unit test SpriteFacing8Test.kt (Android 6b21d6b, new in 7a66b3d / 527f7de,
// app/src/test/.../game): the same cases and numbers. Kotlin calls that mix positional and named arguments are
// written with all labels.

/** Eight views with the three-quarter pictures (owner 2026-12-03). */
final class SpriteFacing8Tests: XCTestCase {
    typealias View = SpriteFacing.View
    typealias View8 = SpriteFacing.View8

    func testAShotFacesTheNearestOfEightDirections() {
        XCTAssertEqual(View8.AWAY, SpriteFacing.nearest8(20))
        XCTAssertEqual(View8.AWAY_RIGHT, SpriteFacing.nearest8(30))
        XCTAssertEqual(View8.AWAY_RIGHT, SpriteFacing.nearest8(60))
        XCTAssertEqual(View8.RIGHT, SpriteFacing.nearest8(70))
        XCTAssertEqual(View8.TOWARD_RIGHT, SpriteFacing.nearest8(140))
        XCTAssertEqual(View8.TOWARD, SpriteFacing.nearest8(190))
        XCTAssertEqual(View8.TOWARD_LEFT, SpriteFacing.nearest8(220))
        XCTAssertEqual(View8.AWAY_LEFT, SpriteFacing.nearest8(320))
        XCTAssertEqual(View8.AWAY, SpriteFacing.nearest8(350))
    }

    func testCardinalsAndDiagonals() {
        XCTAssertEqual(View8.RIGHT, SpriteFacing.of(View.RIGHT))
        XCTAssertEqual(View8.LEFT, SpriteFacing.of(View.LEFT))
        XCTAssertEqual(View.TOWARD, SpriteFacing.cardinalOf(View8.TOWARD))
        XCTAssertNil(SpriteFacing.cardinalOf(View8.TOWARD_RIGHT))
        XCTAssertTrue(SpriteFacing.isDiagonal(View8.AWAY_LEFT))
        XCTAssertFalse(SpriteFacing.isDiagonal(View8.AWAY))
        XCTAssertTrue(SpriteFacing.isFrontDiagonal(View8.TOWARD_LEFT))
        XCTAssertFalse(SpriteFacing.isFrontDiagonal(View8.AWAY_RIGHT))
        XCTAssertTrue(SpriteFacing.isLeft(View8.AWAY_LEFT))
        XCTAssertFalse(SpriteFacing.isLeft(View8.TOWARD_RIGHT))
    }

    func testARunAlongTheLineBetweenTwoEighthsDoesNotFlicker() {
        for a: Float in [20, 25, 28, 14, 31] {
            XCTAssertEqual(View8.AWAY, SpriteFacing.nearest8WithHysteresis(a, View8.AWAY), "\(a)")
            XCTAssertEqual(View8.AWAY_RIGHT, SpriteFacing.nearest8WithHysteresis(a, View8.AWAY_RIGHT), "\(a)")
        }
        XCTAssertEqual(View8.AWAY_RIGHT, SpriteFacing.nearest8WithHysteresis(34, View8.AWAY))
        XCTAssertEqual(View8.AWAY, SpriteFacing.nearest8WithHysteresis(10, View8.AWAY_RIGHT))
    }

    func testTheDiagonalRefinesTheViewTheGameChoseButNeverContradictsIt() {
        // Running at 140 degrees with the side picture chosen: the front three-quarter view.
        XCTAssertEqual(View8.TOWARD_RIGHT, SpriteFacing.refine(View.RIGHT, 140, View8.RIGHT))
        // No direction known: the game's view.
        XCTAssertEqual(View8.RIGHT, SpriteFacing.refine(View.RIGHT, Float.nan, View8.TOWARD_RIGHT))
        // A defender facing the ball (toward the camera) while backing away: the run is ignored.
        XCTAssertEqual(View8.TOWARD, SpriteFacing.refine(View.TOWARD, 10, View8.TOWARD))
        // Exactly on a view: that view.
        XCTAssertEqual(View8.LEFT, SpriteFacing.refine(View.LEFT, 270, View8.LEFT))
    }

    func testStepsGoTheShortWayAndAHalfTurnFollowsTheRun() {
        XCTAssertEqual(2, SpriteFacing.steps(View8.TOWARD, View8.RIGHT))
        XCTAssertEqual(4, SpriteFacing.steps(View8.LEFT, View8.RIGHT))
        XCTAssertEqual(1, SpriteFacing.steps(View8.AWAY_LEFT, View8.AWAY))
        XCTAssertEqual(View8.TOWARD_RIGHT, SpriteFacing.stepToward(View8.TOWARD, View8.RIGHT))
        XCTAssertEqual(View8.AWAY_LEFT, SpriteFacing.stepToward(View8.AWAY, View8.LEFT))
        // Left to right while running away from the camera: through the back.
        XCTAssertEqual(View8.AWAY_LEFT, SpriteFacing.stepToward(View8.LEFT, View8.RIGHT, 30))
        // ... and toward the camera: through the front.
        XCTAssertEqual(View8.TOWARD_LEFT, SpriteFacing.stepToward(View8.LEFT, View8.RIGHT, 150))
        // Straight sideways (both ways as near): through the front, as the four-view turn did.
        XCTAssertEqual(View8.TOWARD_LEFT, SpriteFacing.stepToward(View8.LEFT, View8.RIGHT, 90))
        XCTAssertEqual(View8.TOWARD_LEFT, SpriteFacing.stepToward(View8.LEFT, View8.RIGHT))
    }

    func testAQuarterTurnPassesThroughTheThreeQuarterView() {
        let t = SpriteFacingTurner8()
        t.update(nowMs: 0, wantedView: View8.TOWARD, committed: false)
        var shown: [View8] = []
        var now: Int64 = 0
        while now < 1000 {
            now += 16
            t.update(nowMs: now, wantedView: View8.RIGHT, committed: false)
            if shown.last != t.view { shown.append(t.view) }
        }
        XCTAssertEqual([View8.TOWARD, View8.TOWARD_RIGHT, View8.RIGHT], shown)
    }

    func testAHalfTurnShowsEveryViewBetween() {
        let t = SpriteFacingTurner8()
        t.update(nowMs: 0, wantedView: View8.LEFT, committed: false)
        var shown: [View8] = [t.view]
        var now: Int64 = 0
        var reachedAt: Int64 = -1
        while now < 2000 {
            now += 16
            t.update(nowMs: now, wantedView: View8.RIGHT, committed: false, moveAngleDeg: 120)
            if shown.last != t.view { shown.append(t.view) }
            if reachedAt < 0 && t.view == View8.RIGHT { reachedAt = now }
        }
        XCTAssertEqual([View8.LEFT, View8.TOWARD_LEFT, View8.TOWARD, View8.TOWARD_RIGHT, View8.RIGHT], shown)
        // About half a second for a full about-turn, never a flip.
        XCTAssertTrue(reachedAt >= 300 && reachedAt <= 700, "\(reachedAt)")
    }

    func testASteeringWobbleDoesNotTurn() {
        let t = SpriteFacingTurner8()
        t.update(nowMs: 0, wantedView: View8.RIGHT, committed: false)
        var now: Int64 = 0
        for it in 0..<20 {
            now += 50
            t.update(nowMs: now, wantedView: it % 2 == 0 ? View8.TOWARD_RIGHT : View8.RIGHT, committed: false)
            XCTAssertEqual(View8.RIGHT, t.view)
        }
    }

    func testAShotTurnsAtOnce() {
        let t = SpriteFacingTurner8()
        t.update(nowMs: 0, wantedView: View8.AWAY, committed: false)
        t.update(nowMs: 16, wantedView: View8.TOWARD_LEFT, committed: true)
        XCTAssertEqual(View8.TOWARD_LEFT, t.view)
    }
}
