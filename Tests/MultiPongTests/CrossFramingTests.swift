import XCTest
@testable import MinikMultiPingPong

// Android cross/CrossFramingTest.kt (MinikCrossPong e7fb968, 2039041, 0a88c47, 91541e1; final at 7a00c49): the follow camera's framing
// rules, the same cases and numbers. Name map: Kotlin `Box` -> `CrossBox`, `Shot` -> `CrossShot`, `FramingInput` ->
// `CrossFramingInput`, the SCREAMING constants -> camelCase (`ASSIST_ZOOM` -> `assistZoom`, `PORTRAIT_TILT` -> `portraitTilt`).
final class CrossFramingTests: XCTestCase {
    private let view = CrossBox(0, 0, 1000, 2000)
    private let content = CrossBox(50, 300, 950, 1900)

    // Kotlin: wholeTableIsTheIdentity
    func testWholeTableIsTheIdentity() {
        let s = CrossFraming.whole(view)
        XCTAssertEqual(1.0, s.zoom, accuracy: 0)
        XCTAssertEqual(500.0, s.screenX(500, view), accuracy: 1e-9)
        XCTAssertEqual(123.0, s.screenY(123, view), accuracy: 1e-9)
        XCTAssertEqual(view, s.window(view))
    }

    // Kotlin: targetFitsTheWantedPlayersAndStaysInsideTheContent
    func testTargetFitsTheWantedPlayersAndStaysInsideTheContent() {
        let wanted = CrossBox(600, 400, 900, 900)
        let s = CrossFraming.target(wanted, view, content, 2.1)
        let w = s.window(view)
        XCTAssertTrue(s.zoom > 1.5 && s.zoom <= 2.1)
        XCTAssertEqual(1.0, w.visibleFraction(wanted), accuracy: 1e-9)
        XCTAssertTrue(w.left >= content.left - 1e-9 && w.right <= content.right + 1e-9 && w.top >= content.top - 1e-9)
        // Never zooms past the limit even for a tiny box.
        XCTAssertEqual(2.1, CrossFraming.target(CrossBox.around(500, 500, 5), view, content, 2.1).zoom, accuracy: 1e-9)
    }

    // Kotlin: containAlwaysShowsTheMustBox
    func testContainAlwaysShowsTheMustBox() {
        let close = CrossShot(2.1, 300, 600)
        for must in [CrossBox(700, 1500, 900, 1900), CrossBox(20, 100, 980, 1950), CrossBox(400, 500, 450, 560)] {
            let s = CrossFraming.contain(close, view, must, 10)
            XCTAssertTrue(s.window(view).visibleFraction(must) >= 0.999, "\(must)")
            XCTAssertTrue(s.zoom <= close.zoom)
        }
    }

    // Kotlin: followNeverHidesTheIncomingHitterWhileEasing
    func testFollowNeverHidesTheIncomingHitterWhileEasing() {
        var s = CrossShot(2.1, 250, 500)
        let hitter = CrossBox(700, 300, 900, 700), me = CrossBox(400, 1500, 600, 1900)
        let must = hitter.union(me)
        let target = CrossFraming.target(must, view, content, 2.1)
        for _ in 0..<120 {
            s = CrossFraming.follow(s, target, 1.0 / 60, view, must)
            XCTAssertTrue(s.window(view).visibleFraction(hitter) >= 0.999)
            XCTAssertTrue(s.window(view).visibleFraction(me) >= 0.999)
        }
        XCTAssertEqual(target.zoom, s.zoom, accuracy: 0.02)
    }

    // Kotlin: followReturnsExactlyToTheWholeTable
    func testFollowReturnsExactlyToTheWholeTable() {
        var s = CrossShot(2.1, 250, 500)
        for _ in 0..<600 { s = CrossFraming.follow(s, CrossFraming.whole(view), 1.0 / 60, view, nil) }
        XCTAssertEqual(CrossFraming.whole(view).zoom, s.zoom, accuracy: 0)
        XCTAssertEqual(500.0, s.focusX, accuracy: 0.5)
        XCTAssertEqual(1000.0, s.focusY, accuracy: 0.5)
    }

    // Kotlin: zoomingOutIsFasterThanZoomingIn
    func testZoomingOutIsFasterThanZoomingIn() {
        let far = CrossShot(2.0, 500, 1000), near = CrossShot(1.0, 500, 1000)
        let out = CrossFraming.follow(far, near, 0.1, view, nil).zoom
        let zoomIn = CrossFraming.follow(near, far, 0.1, view, nil).zoom
        XCTAssertTrue(2.0 - out > zoomIn - 1.0)
    }

    /// Kotlin `input(...)`: FramingInput(follow, local, true, receiver, hitter, age, false, false, onSide, assist, assisted).
    private func input(follow: Bool = true, receiver: Int? = 2, hitter: Int? = 1, age: Double = 1.0, assist: Double = 0.0,
                       assisted: Int? = nil, onSide: Bool = false, local: Int = 0) -> CrossFramingInput {
        CrossFramingInput(follow: follow, local: local, live: true, receiver: receiver, hitter: hitter, shotAge: age, localStroke: false,
                          touching: false, ballOnSide: onSide, assist: assist, assisted: assisted)
    }

    // Kotlin: defaultViewStaysOnTheWholeTableWithoutAssistance
    func testDefaultViewStaysOnTheWholeTableWithoutAssistance() {
        XCTAssertNil(CrossFraming.seats(input(follow: false)))
        var between = input(follow: true)
        between.live = false
        XCTAssertNil(CrossFraming.seats(between))
    }

    // Kotlin: followShowsTheRallyBetweenOtherPlayersWithoutTheUser
    func testFollowShowsTheRallyBetweenOtherPlayersWithoutTheUser() throws {
        // Right player (1) hits to the top player (2): the user (0) need not be in the picture.
        let plan = try XCTUnwrap(CrossFraming.seats(input(receiver: 2, hitter: 1, age: 1.0)))
        XCTAssertEqual(Set([2]), plan.wanted)
        let young = try XCTUnwrap(CrossFraming.seats(input(receiver: 2, hitter: 1, age: 0.2)))
        XCTAssertEqual(Set([2, 1]), young.wanted)
    }

    // Kotlin: aPlayerSendingTheBallToTheUserIsAlwaysRequired
    func testAPlayerSendingTheBallToTheUserIsAlwaysRequired() throws {
        for hitter in 1...3 {
            for age in [0.0, 0.4, 2.0] {
                let plan = try XCTUnwrap(CrossFraming.seats(input(receiver: 0, hitter: hitter, age: age)))
                XCTAssertTrue(plan.must.contains(hitter))
                XCTAssertTrue(plan.must.contains(0))
            }
        }
    }

    // Kotlin: assistanceZoomsOnTheUserOnlyAfterTheBallCrossed
    func testAssistanceZoomsOnTheUserOnlyAfterTheBallCrossed() throws {
        XCTAssertNil(CrossFraming.seats(input(follow: false, receiver: 0, hitter: 2, assist: 0.8, assisted: 0, onSide: false)))
        let plan = try XCTUnwrap(CrossFraming.seats(input(follow: false, receiver: 0, hitter: 2, assist: 0.8, assisted: 0, onSide: true)))
        XCTAssertEqual(Set([0]), plan.wanted)
        XCTAssertEqual(1.0 + CrossFraming.assistZoom * 0.8, plan.maxZoom, accuracy: 1e-9)
        // In the follow view the sender stays in the picture until the assistance is strong.
        let early = try XCTUnwrap(CrossFraming.seats(input(follow: true, receiver: 0, hitter: 2, assist: 0.2, assisted: 0, onSide: true)))
        XCTAssertTrue(early.must.contains(2))
    }

    // Kotlin: projectionsAreUndistortedForTheYTableAndEqualSizedInTheFollowView
    func testProjectionsAreUndistortedForTheYTableAndEqualSizedInTheFollowView() {
        let portrait3 = CrossProjection.of(3, landscape: false, follow: false)
        XCTAssertEqual(1.0, portrait3.tilt, accuracy: 0)
        XCTAssertEqual(CrossProjection.portraitTilt, CrossProjection.of(4, landscape: false, follow: false).tilt, accuracy: 0)
        let follow = CrossProjection.of(4, landscape: false, follow: true)
        // Near and far court scale differ by less than 15% in the follow view (equal-size playing areas).
        let ratio = (follow.depth + 1.45 + 1.1) / (follow.depth + 1.45 - 1.1)
        XCTAssertTrue(ratio < 1.2)
        XCTAssertTrue(CrossProjection.of(4, landscape: true, follow: false).tilt < CrossProjection.of(4, landscape: false, follow: false).tilt)
    }

    // Kotlin: aPlayerTheFrameWouldCutIsFramedWholeAndOthersStayOut
    func testAPlayerTheFrameWouldCutIsFramedWholeAndOthersStayOut() {
        let wanted = CrossBox(600, 400, 900, 900)
        let plain = CrossFraming.target(wanted, view, content, 2.1)
        let w = plain.window(view)
        // Straddles the frame's left edge: framed whole. Far away: stays out.
        let cut = CrossBox(w.left - 60, 500, w.left + 60, 800)
        let away = CrossBox(100, 1600, 200, 1800)
        XCTAssertTrue((0.01...0.99).contains(w.visibleFraction(cut)))
        let s = CrossFraming.framedWhole(wanted, [cut, away], view, content, 2.1)
        let f = s.window(view)
        XCTAssertEqual(1.0, f.visibleFraction(wanted), accuracy: 1e-9)
        XCTAssertEqual(1.0, f.visibleFraction(cut), accuracy: 1e-9)
        XCTAssertEqual(0.0, f.visibleFraction(away), accuracy: 1e-9)
        XCTAssertTrue(s.zoom < plain.zoom)
        // Nobody cut: the plain target.
        XCTAssertEqual(plain, CrossFraming.framedWhole(wanted, [away], view, content, 2.1))
    }

    /// v36 QA: the court's room changes (a status line more or less): the picture stays exactly where it was, and the follow eases
    /// to the new framing from there instead of jumping to the whole table.
    // Kotlin: aRelayoutKeepsThePictureThenEases
    func testARelayoutKeepsThePictureThenEases() {
        let from = CrossBox(10, 300, 1070, 1990), to = CrossBox(10, 350, 1070, 1990)
        let ox = 540.0, oy = 1100.0, nx = 545.0, ny = 1150.0, ratio = 0.965
        for shot in [CrossShot(1.0, from.centerX, from.centerY), CrossShot(2.1, 400, 1500), CrossShot(1.4, 700, 900)] {
            let carried = CrossFraming.carry(shot, from, to, ox, oy, nx, ny, ratio)
            for (x, y) in [(0.0, 0.0), (540.0, 1100.0), (300.0, 1800.0), (900.0, 500.0)] {
                // The same table point, laid out again around the new origin at the new size, is painted at the same pixel.
                let bx = nx + (x - ox) * ratio, by = ny + (y - oy) * ratio
                XCTAssertEqual(shot.screenX(x, from), carried.screenX(bx, to), accuracy: 1e-6)
                XCTAssertEqual(shot.screenY(y, from), carried.screenY(by, to), accuracy: 1e-6)
            }
            // Then it eases: each frame's step is small, and it settles on the target.
            var s = carried
            let target = CrossFraming.whole(to)
            for _ in 0..<240 {
                let next = CrossFraming.follow(s, target, 1.0 / 60, to, nil)
                XCTAssertTrue(abs(next.zoom - s.zoom) < 0.1 * s.zoom)
                XCTAssertTrue(abs(next.focusX - s.focusX) < 60)
                XCTAssertTrue(abs(next.focusY - s.focusY) < 60)
                s = next
            }
            XCTAssertEqual(1.0, s.zoom, accuracy: 1e-3)
        }
        // A broken size falls back to the whole view.
        XCTAssertEqual(CrossFraming.whole(to), CrossFraming.carry(CrossShot(2.0, 1, 1), from, to, ox, oy, nx, ny, 0))
    }

    /// v36 QA: the hard rule's instant zoom-out (the user to show at once when a shot comes to them) takes a few frames, never one;
    /// what both pictures show (the sender) stays on screen on the way.
    // Kotlin: thePictureNeverJumps
    func testThePictureNeverJumps() {
        let view = CrossBox(0, 0, 1080, 1300), dt = 1.0 / 60
        let close = CrossShot(1.95, 900, 400), wide = CrossShot(1.14, 560, 620)
        let sender = CrossBox(780, 250, 900, 420)
        XCTAssertTrue(close.window(view).visibleFraction(sender) > 0.999 && wide.window(view).visibleFraction(sender) > 0.999)
        var s = close
        var frames = 0
        while s != wide && frames < 120 {
            let next = CrossFraming.limit(s, wide, dt, view)
            // On screen, no edge of the picture moves more than edgeSpeed viewport sizes per second.
            let a = s.window(view), b = next.window(view), z = max(s.zoom, next.zoom)
            XCTAssertTrue(max(abs(b.left - a.left), abs(b.right - a.right)) * z <= CrossFraming.edgeSpeed * dt * view.width + 1e-6)
            XCTAssertTrue(max(abs(b.top - a.top), abs(b.bottom - a.bottom)) * z <= CrossFraming.edgeSpeed * dt * view.height + 1e-6)
            XCTAssertTrue(next.window(view).visibleFraction(sender) > 0.999, "sender stays shown")
            s = next
            frames += 1
        }
        XCTAssertEqual(wide, s)
        XCTAssertTrue((3...20).contains(frames), "a few frames, not one: \(frames)")
        // Small eased steps pass unchanged.
        let eased = CrossShot(1.94, 899, 401)
        XCTAssertEqual(eased, CrossFraming.limit(close, eased, dt, view))
    }

    /// v36 QA (motion sickness): no zoom-in within zoomHold of a zoom-out, small differences ignored; out passes.
    // Kotlin: zoomHysteresisHoldsBeforeZoomingInAgain
    func testZoomHysteresisHoldsBeforeZoomingInAgain() {
        let now = CrossShot(1.1, 500, 1000)
        let closer = CrossShot(1.4, 520, 900)
        XCTAssertEqual(1.1, CrossFraming.hold(now, closer, 0.5).zoom, accuracy: 0)
        XCTAssertEqual(520.0, CrossFraming.hold(now, closer, 0.5).focusX, accuracy: 0)  // the pan still follows
        XCTAssertEqual(1.4, CrossFraming.hold(now, closer, CrossFraming.zoomHold + 0.1).zoom, accuracy: 0)
        XCTAssertEqual(1.1, CrossFraming.hold(now, CrossShot(1.15, 500, 1000), 5.0).zoom, accuracy: 0)  // inside the deadband
        XCTAssertEqual(1.0, CrossFraming.hold(now, CrossShot(1.0, 500, 1000), 0.0).zoom, accuracy: 0)  // out: at once
    }

    /// The spring starts and stops gently (no speed jump), reaches the target and settles exactly on the whole table.
    // Kotlin: glideStartsAndStopsGentlyAndSettles
    func testGlideStartsAndStopsGentlyAndSettles() {
        var s = CrossShot(1.4, 300, 700)
        var v = CrossFraming.Motion()
        let whole = CrossFraming.whole(view)
        var lastSpeed = 0.0, maxJerk = 0.0
        for _ in 0..<600 {
            let (n, m) = CrossFraming.glide(s, v, whole, 1.0 / 60)
            maxJerk = max(maxJerk, abs(abs(m.zoom) - lastSpeed))
            lastSpeed = abs(m.zoom)
            s = n
            v = m
        }
        XCTAssertEqual(whole, s)
        // The first frame moves the zoom by far less than the plain exponential ease's first step (0.4 * 1/60 / .16).
        let first = CrossFraming.glide(CrossShot(1.4, 500, 1000), CrossFraming.Motion(), whole, 1.0 / 60).0
        XCTAssertTrue(1.4 - first.zoom < 0.4 * (1 - exp(-1.0 / 60 / CrossFraming.zoomOut)) / 3)
        // Its speed changes gradually: never by more than 0.15 zoom/s from one frame to the next (the plain ease jumps to 2.5).
        XCTAssertTrue(maxJerk < 0.15)
    }

    /// v36 QA: Ball assistance zooms to about 1.4x at most, in both views; the follow view never goes past 1.4 either.
    // Kotlin: assistanceAndFollowZoomStayCalm
    func testAssistanceAndFollowZoomStayCalm() throws {
        for follow in [false, true] {
            let plan = try XCTUnwrap(CrossFraming.seats(input(follow: follow, receiver: 0, hitter: 2, assist: 1.0, assisted: 0, onSide: true)))
            XCTAssertTrue(plan.maxZoom <= 1.4 + 1e-9)
            XCTAssertTrue(plan.quick)
        }
        XCTAssertTrue(try XCTUnwrap(CrossFraming.seats(input(follow: true))).maxZoom <= 1.4 + 1e-9)
    }

    /// v36 QA: in landscape the user is always in the follow picture (and so never cut below the waist).
    // Kotlin: landscapeAlwaysFramesTheUser
    func testLandscapeAlwaysFramesTheUser() throws {
        var always = input(receiver: 2, hitter: 1, age: 2.0)
        always.alwaysLocal = true
        XCTAssertTrue(try XCTUnwrap(CrossFraming.seats(always)).must.contains(0))
        XCTAssertFalse(try XCTUnwrap(CrossFraming.seats(input(receiver: 2, hitter: 1, age: 2.0))).must.contains(0))
    }

    /// v36 QA (motion sickness): a duel rally in the follow view, shots every 1.4 s. Each shot asks for both ends of the table
    /// (zoom 1) and, once the hit has been seen, for the receiver alone (zoom 1.4). With the hysteresis and the spring the zoom no
    /// longer swings by more than 30% of picture area (14% zoom) on every shot.
    // Kotlin: aDuelRallyNoLongerPumpsTheZoom
    func testADuelRallyNoLongerPumpsTheZoom() throws {
        let near = CrossBox(300, 1500, 700, 1900), far = CrossBox(350, 200, 650, 500)
        var s = CrossFraming.whole(view)
        var v = CrossFraming.Motion()
        var t = 0.0, out = -10.0
        var zooms: [Double] = []
        let dt = 1.0 / 60
        while t < 60.0 {
            let age = t.truncatingRemainder(dividingBy: 1.4), receiverNear = Int(t / 1.4) % 2 == 0
            let receiver = receiverNear ? near : far, hitter = receiverNear ? far : near
            let wanted = age < CrossFraming.seeHit ? receiver.union(hitter) : receiver
            let target = CrossFraming.target(wanted, view, content, CrossFraming.followZoom)
            let goal = CrossFraming.hold(s, target, t - out)
            let (eased, m) = CrossFraming.glide(s, v, goal, dt)
            let next = CrossFraming.limit(s, CrossFraming.contain(eased, view, receiverNear ? receiver.union(hitter) : nil), dt, view)
            func toward(_ speed: Double, _ from: Double, _ to: Double) -> Double { speed * (to - from) > 0 ? speed : 0 }
            v = next == eased ? m : CrossFraming.Motion(zoom: toward((next.zoom - s.zoom) / dt, next.zoom, goal.zoom),
                                                        x: toward((next.focusX - s.focusX) / dt, next.focusX, goal.focusX),
                                                        y: toward((next.focusY - s.focusY) / dt, next.focusY, goal.focusY))
            if next.zoom < s.zoom - 0.0008 { out = t }
            s = next
            zooms.append(s.zoom)
            t += dt
        }
        var swings = 0, ref = zooms[0], dir = 0
        for k in 1..<zooms.count {
            let d = zooms[k] > zooms[k - 1] ? 1 : (zooms[k] < zooms[k - 1] ? -1 : 0)
            if d != 0 && dir != 0 && d != dir {
                let r = zooms[k - 1] / ref
                if abs(r * r - 1) > 0.3 { swings += 1; ref = zooms[k - 1] }
            }
            if d != 0 { dir = d }
        }
        let low = try XCTUnwrap(zooms.min()), high = try XCTUnwrap(zooms.max())
        print("duel rally simulation: \(swings) zoom swings over 30% area per minute, zoom \(String(format: "%.2f", low))..\(String(format: "%.2f", high))")
        XCTAssertTrue(swings <= 6, "swings per minute \(swings)")
        XCTAssertTrue(high <= CrossFraming.followZoom + 1e-9)
    }

    /// v36 device check: a zoom held by the hysteresis must not drift on with a speed left over from the hard rule (the follow camera
    /// sank to 0.53, far below the whole table).
    // Kotlin: aHeldZoomRestsAndNeverSinksBelowTheWholeTable
    func testAHeldZoomRestsAndNeverSinksBelowTheWholeTable() {
        let held = CrossShot(1.0, 500, 1000)
        var s = held
        var v = CrossFraming.Motion(zoom: -2.0)
        for _ in 0..<120 {
            let (n, m) = CrossFraming.glide(s, v, CrossFraming.hold(s, held.with(zoom: 1.06), 0.1), 1.0 / 60)
            s = n
            v = m
        }
        XCTAssertEqual(1.0, s.zoom, accuracy: 1e-9)
        // Below the whole table (after a relayout) the hysteresis never holds it there.
        XCTAssertEqual(1.0, CrossFraming.hold(CrossShot(0.9, 500, 1000), held, 0.0).zoom, accuracy: 0)
    }

    /// v36 final QA: landscape follow mode showed the table at 37-43 % of the width and smaller players than the whole table
    /// (56-57 %). Its picture at rest is now the whole table's (the same projection and fit), never smaller.
    // Kotlin: landscapeFollowAtRestIsTheWholeTable (7a00c49)
    func testLandscapeFollowAtRestIsTheWholeTable() {
        for players in 2...4 {
            XCTAssertEqual(CrossProjection.of(players, landscape: true, follow: false), CrossProjection.of(players, landscape: true, follow: true))
        }
        // Portrait keeps its own equal-sized follow courts.
        XCTAssertNotEqual(CrossProjection.of(4, landscape: false, follow: false), CrossProjection.of(4, landscape: false, follow: true))
    }
}
