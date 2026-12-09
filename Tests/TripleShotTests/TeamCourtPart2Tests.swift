import XCTest
import UIKit
@testable import MinikTripleShot

// Area w-team2: TripleShotTeamCourtView lines 2328-4096 (spec 12-team2), ported in
// TripleShot/View/TripleShotTeamCourtView+Part2.swift (now Kotlin f5bc7f9 lines 2993-4864).
//
// Android f5bc7f9 changed some of the values below: the computer's shot quality is measured in floor metres against
// the painted 3-point line (82eb337, 04b5e70), no computer player runs faster than full speed (travelScale <= 1),
// defensive and rebound jumps follow one gravity (TeamShotPlanner.jumpHeightM). Those expected values were produced
// by a float32 emulation of the f5bc7f9 Kotlin formulas (numpy, IEEE single precision in the Kotlin operation
// order), checked first against the unchanged JVM goldens of this file (contest01, distances, the planned-movement
// steps at travel scale 1.35) - not on the JVM. They are marked "f5bc7f9".
//
// Every expected value below was computed on the JVM by the VERBATIM Kotlin code of TripleShotTeamCourtView.kt
// (snapshot dd722e5): a harness copies the Kotlin lines of both halves of the class, replaces only the Android-only
// pieces (GPU world, sprite renderer, animator) by fakes and prints IEEE float32 bit patterns. Floats are compared
// bit for bit. Camera/gap values depend on the view's pixel size and density, so they are tabulated for the device
// densities 1, 2 and 3 with the view laid out at 393x852 dp (portrait) or 852x393 dp (landscape) in px.
//
// No GPU is needed: the court is created detached (its 32 ms AI tick never runs), AndroidKit's fake clock drives
// gameTime(), System.nanoTime() and the postAction/ValueAnimator callbacks, and the GPU geometry services are only
// called where their result is not asserted.
//
// Android 69f01a4 replaced the source-space loose ball (gravity 720, floor bounce 0.42) with a world-metre path from
// game/ReboundPhysics: the loose-ball tests now check that the court follows that path (computed independently here
// with the same ReboundPhysics calls), that a floor bounce beyond the court is a dead ball, and that the nearest player
// whose hands reach the ball takes it; the rebound chase runs to the path's intercept point. A screener's roll may now
// go up for an alley-oop: the go-up roll is the draw after the test's own nextInt() check (seed 6: raw value 5, 0.1408,
// below the 0.34 teammate chance; seed 10: raw value 4, 0.4807, not; Kotlin XorWowRandom reproduced in Python).
// Android 26e145b (review 7.2-7.4): a ball that goes out stays on the floor as the dead ball, and the players who do
// not crash the boards wait at the spots of game/ReboundJumpRules (computed in the tests with that same rule from the
// same positions, as no JVM harness ran for this change).
//
// Android fea74ed: the painted 3-point line tables changed (4.80 m straight on at sunset_pulse), so the computer's shot
// quality values below were recomputed with the same float32 emulation (it reproduces every earlier f5bc7f9 value bit
// for bit with the old tables); they are marked "fea74ed". The off-ball rule of 2026-12-02 (TeamOffBallRules)
// replaced maybePlanOffBallAction, and a run faces the nearest of the four views as the camera sees it
// (game/SpriteFacing, with the 14-degree hysteresis).
//
// Android 6b21d6b: real heights (the scores weigh BasketballRatings.sizeRating), the owner's new ratings (Maya: ball
// handling 92, mid-range 85, jumping 85; Flare's passing proxy), a contest that counts the defender's reach against the
// shooter's release (BlockRules.jumpShotContestSize), jumps as high and as long as the Jumping rating lets a player go
// (PlayerBody, TeamShotPlanner.airMsForHeight; Gaya and Comet no longer have their own 760 ms) and Coach 67's roll
// chance (Jumping 75). The values marked "6b21d6b" were printed by a JVM harness over the 6b21d6b Kotlin (the
// functions copied verbatim with the 6b21d6b model and game files); the same harness over the fea74ed Kotlin gave the
// previous values.
//
// Android 111205e: a screener runs to TeamOffBallRules.screenSpot beside the guard (flat out from farther than
// SCREEN_SPRINT_FROM_M), gets screenReachMs for the run, sets the screen when the bodies touch on the floor
// (screenTouches) and stamps screenOverAt; one screen at a time per team (the later of two screeners gives way, giveBall
// clears the catcher's screen and every screen at a change of possession). The expected spots below are the
// TeamOffBallRules.screenSpot arithmetic on the placed players (0.85 m beside the guard, 0.15 m forward).

private typealias Court = TripleShotTeamCourtView
private typealias CourtActor = TripleShotTeamCourtView.Actor
private typealias Facing = TripleShotPlayerRenderer.Facing
private typealias Motion = TripleShotPlayerRenderer.Motion

private let MAYA = "woman_dark"

private func F(_ bits: UInt32) -> Float { return Float(bitPattern: bits) }

private func assertBits(_ actual: Float, _ expectedBits: UInt32, _ label: String,
                        file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(actual.bitPattern, expectedBits,
                   "\(label): got \(actual) (0x\(String(actual.bitPattern, radix: 16))), Kotlin \(F(expectedBits))",
                   file: file, line: line)
}

private func assertPoint(_ x: Float, _ y: Float, _ ex: UInt32, _ ey: UInt32, _ label: String,
                         file: StaticString = #filePath, line: UInt = #line) {
    assertBits(x, ex, label + ".x", file: file, line: line)
    assertBits(y, ey, label + ".y", file: file, line: line)
}

/// `Random(seed)` advanced by `draws` calls, then one more nextInt(): what the court's generator must return next.
private func nextIntAfter(seed: Int64, draws: Int) -> Int32 {
    let reference = KotlinRandom(seed: seed)
    for _ in 0..<draws { _ = reference.nextInt() }
    return reference.nextInt()
}

/// Records the dead balls of a loose ball that goes out (the other callbacks use the protocol defaults or do nothing).
private final class DeadBallListener: TripleShotTeamCourtView.Listener {
    var deadBalls: [TripleShotTeamCourtView.Team] = []
    func onTeamBasket(team: TripleShotTeamCourtView.Team, points: Int) {}
    func onPossessionChanged(team: TripleShotTeamCourtView.Team) {}
    func onStatus(message: String, team: TripleShotTeamCourtView.Team?) {}
    func onShotQuality(percent: Int, visible: Bool) {}
    func onDeadBall(defaultNextTeam: TripleShotTeamCourtView.Team) { deadBalls.append(defaultNextTeam) }
}

final class TeamCourtPart2Tests: XCTestCase {
    private let T0: Int64 = 1_000_000_000_000
    private var savedConfiguration: AConfiguration!

    override func setUp() {
        super.setUp()
        AndroidKitTestLoop.install(startNanos: T0)
        savedConfiguration = AConfiguration.current
        setOrientation(portrait: true)
    }

    override func tearDown() {
        AConfiguration.current = savedConfiguration
        AndroidKitTestLoop.uninstall()
        super.tearDown()
    }

    // MARK: - Fixtures

    private var density: Float { return AResources.density }

    private func setOrientation(portrait: Bool) {
        let size = portrait ? CGSize(width: 393, height: 852) : CGSize(width: 852, height: 393)
        AConfiguration.current = AConfiguration.make(windowSize: size, screenSize: CGSize(width: 393, height: 852),
                                                     scale: CGFloat(AResources.density), dark: false)
    }

    /// A configured, detached court laid out at `widthDp` x `heightDp` (in px), every actor reset to the harness
    /// start state: role WING (the Kotlin Actor default), H_i at (400 + 100 i, 700), O_i at (400 + 100 i, 300).
    private func makeCourt(_ humans: [String], _ opponents: [String], widthDp: Int = 393, heightDp: Int = 852) -> Court {
        let court = Court()
        court.configure(teamSize: humans.count, humanCharacterId: humans[0],
                        teammateCharacterIds: Array(humans.dropFirst()), opponentCharacterIds: opponents, seed: 1)
        let d = Int(AResources.density)
        court.layout(0, 0, widthDp * d, heightDp * d)
        var humanIndex = 0
        var opponentIndex = 0
        for actor in court.actors {
            actor.role = .WING
            if actor.team == .HUMAN {
                actor.x = 400 + Float(humanIndex) * 100; actor.y = 700; humanIndex += 1
            } else {
                actor.x = 400 + Float(opponentIndex) * 100; actor.y = 300; opponentIndex += 1
            }
        }
        return court
    }

    private func actor(_ court: Court, _ id: String) -> CourtActor {
        return court.actors.first(where: { $0.id == id })!
    }

    private func place(_ court: Court, _ id: String, _ x: Float, _ y: Float) {
        let a = actor(court, id)
        a.x = x
        a.y = y
    }

    // MARK: - Rating composites (spec 12 §7.3, §7.8)

    func testRatingCompositesMatchKotlin() {
        let court = makeCourt([MAYA, "nova", "coach_67"], ["zephyr", "flare", "kyra"])
        let expected: [(String, UInt32, UInt32, UInt32, UInt32)] = [
            // id, passingSkillProxy, interceptionChance, collisionHalfWidthDp, collisionHalfDepthDp
            ("H0", 0x3f65a1ca, 0x3f41a9fc, 0x42320000, 0x41f00000),  // Maya 0.89699996 (6b21d6b) / 0.7565 / 44.5 / 30
            ("H1", 0x3f63bcd4, 0x3f59ba5f, 0x42320000, 0x41f00000),  // nova 0.88960004 / 0.85050005
            ("H2", 0x3f221965, 0x3f18d4fd, 0x422c0000, 0x41e80000),  // coach_67 0.6332 / 0.59699994 / 43 / 29
            ("O0", 0x3f5ba5e4, 0x3f5e3540, 0x42340000, 0x41f00000),  // zephyr 0.85800004 / 0.86800003 / 45
            ("O1", 0x3f5930bd, 0x3f47ceda, 0x42440000, 0x41f00000),  // flare 0.84839994 (6b21d6b) / 0.78050005 / 49
            ("O2", 0x3f5ba5e4, 0x3f5e3540, 0x42340000, 0x41f00000),  // kyra
        ]
        for (id, pass, intercept, halfW, halfD) in expected {
            let a = actor(court, id)
            assertBits(court.passingSkillProxy(actor: a), pass, "passingSkillProxy \(id)")
            assertBits(court.interceptionChance(actor: a), intercept, "interceptionChance \(id)")
            assertBits(court.collisionHalfWidthDp(actor: a), halfW, "collisionHalfWidthDp \(id)")
            assertBits(court.collisionHalfDepthDp(actor: a), halfD, "collisionHalfDepthDp \(id)")
        }
        // 6b21d6b: the defender's size is the sizeRating of his real height.
        assertBits(court.driveAdvantage(attacker: actor(court, "H0"), defender: actor(court, "H0")), 0x3dec56e1,
                   "drive Maya vs Maya (0.11540008, 6b21d6b)")
        assertBits(court.driveAdvantage(attacker: actor(court, "H1"), defender: actor(court, "H2")), 0x3dbc360a,
                   "drive nova vs coach_67 (0.09189995, 6b21d6b)")
        assertBits(court.driveAdvantage(attacker: actor(court, "H2"), defender: actor(court, "H1")), 0xbdfced9a,
                   "drive coach_67 vs nova (-0.12350006, 6b21d6b)")
        assertBits(court.driveAdvantage(attacker: actor(court, "O1"), defender: actor(court, "O0")), 0x3d336785,
                   "drive flare vs zephyr (0.0437999, 6b21d6b)")
        assertBits(court.driveAdvantage(attacker: actor(court, "H0"), defender: nil), 0x3eb33333, "drive without defender")
        XCTAssertTrue(court.isHumanOwned(actor: actor(court, "H0")))
        XCTAssertFalse(court.isHumanOwned(actor: actor(court, "H1")))
    }

    func testContestShotQualityAndPassLaneMatchKotlin() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        place(court, "H0", 834, 504); place(court, "H1", 400, 700); place(court, "O0", 934, 504); place(court, "O1", 1300, 800)
        let h0 = actor(court, "H0")
        assertBits(court.distance(a: h0, b: actor(court, "O0")), 0x42c80000, "distance 100")
        assertBits(court.distanceToHoop(a: h0), 0x43480000, "distanceToHoop 200")
        // 6b21d6b: two Mayas, so the defender's hand gets to the release like the shooter's (BlockRules reach), x 1.0063.
        assertBits(court.contest01(shooter: h0), 0x3f251efe, "contest01 (0.64500415, 6b21d6b)")
        // fea74ed: 6.8 m straight out, 2.0 m past the painted line (4.80 m): a three with 1.5 m * 7 heave points.
        assertBits(court.aiShotQuality(actor: h0), 0x3f1aa2f1, "aiShotQuality contested (0.6040488, 6b21d6b)")
        place(court, "O0", 1300, 300)
        assertBits(court.contest01(shooter: h0), 0x00000000, "contest01 open")
        assertBits(court.aiShotQuality(actor: h0), 0x3f47381d, "aiShotQuality open (0.7782, fea74ed)")
        place(court, "H0", 834, 404)
        assertBits(court.aiShotQuality(actor: h0), 0x3f6adab9, "aiShotQuality 3.4 m: mid-range (0.91739994, 6b21d6b)")
        place(court, "H0", 834, 704)
        assertBits(court.aiShotQuality(actor: h0), 0x3e9ab9f4, "aiShotQuality 13.6 m: a heave (0.30219996, fea74ed)")

        place(court, "H0", 834, 600); place(court, "H1", 600, 450); place(court, "O0", 700, 540); place(court, "O1", 1300, 800)
        assertBits(court.passLaneSafety(from: h0, to: actor(court, "H1")), 0x3e2555c5, "passLaneSafety (0.16146, 6b21d6b)")
        assertBits(court.aiPassScore(from: h0, to: actor(court, "H1")), 0x3ed35d93, "aiPassScore (0.4128233, 6b21d6b)")
        assertBits(court.distancePointToSegment(p: APointF(700, 540), a: APointF(834, 600), b: APointF(600, 450)),
                   0x41ae6b9f, "distancePointToSegment")
        assertBits(court.distancePointToSegment(p: APointF(10, 10), a: APointF(3, 4), b: APointF(3.01, 4)),
                   0x41138341, "degenerate segment = distance to a")
    }

    // MARK: - Legacy virtual camera (spec 12 §4.12, §7.8)

    private struct CameraGolden {
        let scale: UInt32, offsetX: UInt32, offsetY: UInt32, viewX: UInt32, viewY: UInt32, backX: UInt32, backY: UInt32
    }

    private let portraitCamera: [Int: CameraGolden] = [
        1: CameraGolden(scale: 0x3ff9803b, offsetX: 0xc4b2b3e8, offsetY: 0xc42ac702, viewX: 0x43440840, viewY: 0x43e87e04,
                        backX: 0x44442eec, backY: 0x43e2873d),
        2: CameraGolden(scale: 0x4079803b, offsetX: 0xc532b3e8, offsetY: 0xc4aac702, viewX: 0x43c40840, viewY: 0x44687e04,
                        backX: 0x443dc53e, backY: 0x43c8e087),
        3: CameraGolden(scale: 0x40bb202c, offsetX: 0xc58606ee, offsetY: 0xc5001541, viewX: 0x44130630, viewY: 0x44ae5e84,
                        backX: 0x443ba205, backY: 0x43c0539f),
    ]

    private let landscapeCamera: [Int: CameraGolden] = [
        1: CameraGolden(scale: 0x3fbdf9df, offsetX: 0xc44b30d0, offsetY: 0xc4162092, viewX: 0x43d48668, viewY: 0x4388d6c2,
                        backX: 0x4419bf72, backY: 0x4406d6ec),
        2: CameraGolden(scale: 0x403df9df, offsetX: 0xc4cb30d0, offsetY: 0xc4962092, viewX: 0x44548668, viewY: 0x4408d6c2,
                        backX: 0x44115362, backY: 0x43ebfd9a),
        3: CameraGolden(scale: 0x408e7b66, offsetX: 0xc518649a, offsetY: 0xc4e130d8, viewX: 0x449f64ce, viewY: 0x444d4224,
                        backX: 0x440e84b2, backY: 0x43e0c2da),
    ]

    /// HUMAN ball at (834, 589), O0 guarding H0 from (834, 400), no live ball (spec 12 §7.8 camera paragraph).
    private func runCameraScenario(portrait: Bool) {
        setOrientation(portrait: portrait)
        let court = portrait ? makeCourt([MAYA, MAYA], [MAYA, MAYA])
            : makeCourt([MAYA, MAYA], [MAYA, MAYA], widthDp: 852, heightDp: 393)
        let table = portrait ? portraitCamera : landscapeCamera
        guard let golden = table[Int(density)] else {
            XCTFail("no golden for density \(density)")
            return
        }
        let now = court.gameTime()
        court.possession = .HUMAN
        let h0 = actor(court, "H0")
        h0.hasBall = true
        place(court, "H0", 834, 589); place(court, "H1", 500, 650); place(court, "O0", 834, 400); place(court, "O1", 1200, 700)
        court.ballVisible = true
        court.updateCamera(force: true)
        if portrait {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x44508f5c, 0x440e4000, "portrait target (834.24, 569)")
            assertBits(court.cameraZoom, 0x4009c82a, "portrait zoom 2.152842")
        } else {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x4450a8f6, 0x44064000, "landscape target (834.64, 537)")
            assertBits(court.cameraZoom, 0x403a688e, "landscape zoom 2.9126315")
        }
        let t = court.transform()
        assertBits(t.scaleX, golden.scale, "transform scale")
        assertBits(t.scaleY, golden.scale, "transform scaleY")
        assertPoint(t.offsetX, t.offsetY, golden.offsetX, golden.offsetY, "transform offset")
        let view = court.sourceToView(x: 834, y: 589)
        assertPoint(view.x, view.y, golden.viewX, golden.viewY, "sourceToView")
        let back = court.viewToSource(x: 100, y: 200)
        assertPoint(back.x, back.y, golden.backX, golden.backY, "viewToSource (100, 200) px")

        // Man on-ball cushion: dp(gap) / transform().scaleX, toward the protected hoop.
        h0.possessionReceivedAt = now
        h0.lastMeaningfulMovementAt = now
        let o0 = actor(court, "O0")
        court.updateAiDefender(defender: o0, assigned: h0, handler: h0, helping: false, now: now)
        if portrait {
            assertPoint(o0.targetX, o0.targetY, 0x44508000, 0x440d227f, "on-ball target (834, 589 - 24.460995)")
        } else {
            assertPoint(o0.targetX, o0.targetY, 0x44508000, 0x440b37fb, "on-ball target (834, 589 - 32.125313)")
        }
        // f5bc7f9: the urgency 1.22 (view distance > 150 dp) is capped at full speed (TOUGH urgencyScale 1).
        assertBits(o0.travelScale, 0x3f800000, "urgency 1.22 capped at 1")
        XCTAssertEqual(o0.motion, Motion.IDLE, "out of steal reach: no reach")

        // One eased update after the handler moves.
        place(court, "H0", 900, 640)
        court.updateCamera()
        if portrait {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x445297c2, 0x441008f6, "portrait eased centre")
            assertBits(court.cameraZoom, 0x400a8d30, "portrait eased zoom")
        } else {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x44523b16, 0x440808f6, "landscape eased centre")
            assertBits(court.cameraZoom, 0x403b8204, "landscape eased zoom")
        }

        // Far-hoop framing (HUMAN handler above y = 540.5, no live ball).
        place(court, "H0", 834, 420)
        court.updateCamera(force: true)
        if portrait {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x44508f5c, 0x43a78000, "portrait far-hoop (834.24, 335)")
            assertBits(court.cameraZoom, 0x3feba8bc, "portrait far-hoop zoom 1.8410869")
        } else {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x4450a8f6, 0x439a9ec4, "landscape far-hoop y 309.24036")
            assertBits(court.cameraZoom, 0x402e147b, "landscape far-hoop zoom 2.72")
        }

        // Live ball framing follows the ball focus.
        court.ballInFlight = true
        court.ballCameraFocusX = 900
        court.ballCameraFocusY = 300
        court.updateCamera(force: true)
        if portrait {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x445f147b, 0x438c0000, "portrait live ball")
            assertBits(court.cameraZoom, 0x406201fd, "portrait live ball zoom")
        } else {
            assertPoint(court.cameraCenterX, court.cameraCenterY, 0x445be148, 0x43780000, "landscape live ball")
            assertBits(court.cameraZoom, 0x40a3dc30, "landscape live ball zoom")
        }
    }

    func testPortraitCameraTransformAndOnBallGap() {
        runCameraScenario(portrait: true)
    }

    func testLandscapeCameraTransformAndOnBallGap() {
        runCameraScenario(portrait: false)
    }

    func testTransformWithoutSizeIsIdentity() {
        let court = Court()
        let t = court.transform()
        XCTAssertEqual(t, Court.Transform(scaleX: 1, scaleY: 1, offsetX: 0, offsetY: 0))
    }

    // MARK: - Loose ball (spec 12 §4.8, §7.8)

    func testAKnockedLooseBallFollowsTheReboundPhysicsPathFromWhereItIsDrawn() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        place(court, "H0", 309, 255); place(court, "H1", 309, 400); place(court, "O0", 1359, 255); place(court, "O1", 1359, 330)
        court.possession = .HUMAN
        court.premiumFlightBall = CourtPoint(x: 0.5, y: 1.0, z: 0.4)   // where the ball is drawn (no scene yet)
        court.startLooseBallSource(sourceX: 884, sourceY: 226, vxSource: 50, vySource: 40)
        XCTAssertTrue(court.looseBall)
        XCTAssertTrue(court.ballVisible)
        XCTAssertFalse(court.ballInFlight)
        XCTAssertEqual(court.looseStartedAt, court.gameTime())
        XCTAssertEqual(court.looseContactsPlayed, 0)
        // The same path, computed here: pushed by the old source speeds in metres, popping up 1.2 m/s.
        let start = ReboundPhysics.Vec3(x: 0.5, y: 1.0, z: 0.4)
        let push = ReboundPhysics.Vec3(x: 50 * TeamCourtMetres.METRES_PER_SOURCE_X, y: Court.KNOCKED_BALL_POP_MPS,
                                       z: 40 * TeamCourtMetres.METRES_PER_SOURCE_X)
        let expected = ReboundPhysics.reboundFrom(basket: court.nearestReboundBasket(z: 0.4), at: start, incoming: push).path
        XCTAssertEqual(court.ballSourceX, TripleShotWorldCoordinates.teamSourceX(x: 0.5))
        XCTAssertEqual(court.ballSourceY, TripleShotWorldCoordinates.teamSourceY(z: 0.4))
        for step in 1...6 {
            AndroidKitTestLoop.advance(millis: 100)
            court.updateLooseBall(now: court.gameTime())
            XCTAssertTrue(court.looseBall, "nobody near: still loose after step \(step)")
            let t = court.looseElapsedS(now: court.gameTime())
            let p = expected.position(timeS: t)
            XCTAssertEqual(court.ballSourceX, TripleShotWorldCoordinates.teamSourceX(x: p.x), "step \(step)")
            XCTAssertEqual(court.ballSourceY, TripleShotWorldCoordinates.teamSourceY(z: p.z), "step \(step)")
            let drawn = court.looseBallWorld(now: court.gameTime())
            XCTAssertEqual(drawn?.y ?? -1, p.y, accuracy: 0.0001, "height included, step \(step)")
        }
        // Every floor contact passed so far was played (and counted once).
        let t = court.looseElapsedS(now: court.gameTime())
        XCTAssertEqual(court.looseContactsPlayed, expected.contacts.filter { $0.timeS <= t }.count)
        // The world point is drawn spinning (rolled distance over the radius) and on the rebound path.
        XCTAssertNotEqual(court.looseSpinDegrees(), 0)
    }

    func testALooseBallThatBouncesBeyondTheCourtIsADeadBall() throws {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        let listener = DeadBallListener()
        court.setListener(listener: listener)
        place(court, "H0", 1359, 805); place(court, "H1", 1359, 700); place(court, "O0", 1300, 805); place(court, "O1", 1300, 700)
        court.possession = .HUMAN
        court.premiumFlightBall = CourtPoint(x: 0, y: 1.0, z: 0)
        court.startLooseBallSource(sourceX: 60, sourceY: 500, vxSource: -1500, vySource: 0)   // 21 m/s to the left
        var steps = 0
        while court.looseBall && steps < 40 {
            AndroidKitTestLoop.advance(millis: 50)
            court.updateLooseBall(now: court.gameTime())
            steps += 1
        }
        XCTAssertLessThan(steps, 40)
        XCTAssertFalse(court.looseBall)
        XCTAssertFalse(court.ballVisible)
        XCTAssertNil(court.loosePath)
        XCTAssertEqual(listener.deadBalls, [.OPPONENT], "the other team's ball")
        // Android 26e145b (review 7.2): the ball rolls on out of bounds along the same path and stays in the picture
        // until it is fetched for the inbound; the shot clock stops.
        let dead = try XCTUnwrap(court.deadBall)
        XCTAssertEqual(dead.startedAt, court.looseStartedAt)
        XCTAssertEqual(court.possessionStartedAt, 0)
        XCTAssertNotNil(court.deadBallWorld())
    }

    func testTheNearestPlayerWhoseHandsReachTheLooseBallTakesItAsARebound() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        place(court, "H0", 309, 255); place(court, "H1", 309, 400); place(court, "O0", 900, 470); place(court, "O1", 1359, 330)
        court.premiumFlightBall = TripleShotWorldCoordinates.team(sourceX: 900, sourceY: 450, lift: 1.0)
        court.startLooseBallSource(sourceX: 900, sourceY: 450, vxSource: 0, vySource: 0)
        court.updateLooseBall(now: court.gameTime())          // 1 m up, 0.68 m away: within the hands' reach
        XCTAssertFalse(court.looseBall)
        XCTAssertNil(court.loosePath)
        XCTAssertEqual(court.currentBallHandler()?.id, "O0")
        XCTAssertEqual(court.possession, .OPPONENT)
        XCTAssertEqual(actor(court, "O0").lastReboundClaimAt, court.gameTime())
        XCTAssertEqual(court.possessionStartedAt, court.gameTime(), "a rebound always restarts the possession clock")
        XCTAssertEqual(actor(court, "O0").motion, Motion.DRIBBLE)
        XCTAssertEqual(actor(court, "O0").facing, Facing.FRONT, "opponents face their attacking (bottom) hoop")
    }

    func testAMissedShotTouchesTheBasketAndReboundsWithItsOwnRandomNumbers() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        let hoop = court.attackingHoop(team: .HUMAN)
        let from = TripleShotWorldCoordinates.team(sourceX: 834, sourceY: 560, lift: 2.4)
        court.random = KotlinRandom(seed: 3)
        let plan = court.planMissRebound(hoop: hoop, from: from, flightMs: 1100, finish: .JUMP_SHOT)
        XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: 3, draws: 0), "the rebound never draws from the shot rolls")
        // The planned touch is on the basket the shot was aimed at.
        let basket = court.reboundBasket(hoop: hoop)
        XCTAssertLessThan(abs(plan.contact.z - basket.rim.z), 1.5)
        XCTAssertEqual(basket.rim.y, TripleShotWorldCoordinates.RIM_HEIGHT)
        XCTAssertEqual(basket.towardCourtZ, basket.rim.z > 0 ? -1 : 1)
        // startMissRebound with the plan makes it the loose ball's path.
        court.startMissRebound(plan: plan, hoop: hoop, flightMs: 1100, gravityArc: true)
        XCTAssertTrue(court.looseBall)
        XCTAssertTrue(court.loosePath === plan.path)
    }

    // MARK: - Defense (spec 12 §4.6)

    func testHelpDefenderScoreUsesTheKotlinParseOfTheIfElse() {
        // Kotlin: `assignmentThreat * if (stat) 54f else 44f - distance * 0.035f` multiplies the threat by
        // (44 - distance * 0.035): H2 wins (6b21d6b: about 22.61 against H1's 16.60).
        let court = makeCourt([MAYA, MAYA, MAYA], [MAYA, MAYA, MAYA])
        court.possession = .OPPONENT
        actor(court, "O0").hasBall = true
        place(court, "O0", 834, 600); place(court, "O1", 434, 700); place(court, "O2", 1234, 700)
        place(court, "H0", 834, 500); place(court, "H1", 834, 640); place(court, "H2", 834, 300)
        court.defensiveAssignments["H0"] = "O0"
        court.defensiveAssignments["H1"] = "O1"
        court.defensiveAssignments["H2"] = "O2"
        // fea74ed: both 5.94 m out, inside the painted line on either side (6.04 m left, 6.57 m right): mid-range.
        assertBits(court.aiShotQuality(actor: actor(court, "O1")), 0x3f6adab9, "threat O1 (0.91739994, 6b21d6b)")
        assertBits(court.aiShotQuality(actor: actor(court, "O2")), 0x3f6adab9, "threat O2 (0.91739994, 6b21d6b)")
        let helper = court.chooseHelpDefender(assignments: court.assignmentActors(), handler: actor(court, "O0"),
                                              now: court.gameTime())
        XCTAssertEqual(helper, "H2")
    }

    func testStationaryHumanHandlerDrawsTheFirstBestDoubleTeam() {
        let court = makeCourt([MAYA, MAYA, MAYA], [MAYA, MAYA, MAYA])
        let now = court.gameTime()
        court.possession = .HUMAN
        let h0 = actor(court, "H0")
        h0.hasBall = true
        h0.possessionReceivedAt = now - 5000
        h0.lastMeaningfulMovementAt = now - 5000
        place(court, "H0", 834, 600); place(court, "H1", 434, 700); place(court, "H2", 1234, 700)
        place(court, "O0", 834, 560); place(court, "O1", 834, 650); place(court, "O2", 834, 900)
        court.defensiveAssignments["O0"] = "H0"
        court.defensiveAssignments["O1"] = "H1"
        court.defensiveAssignments["O2"] = "H2"
        XCTAssertEqual(court.handlerIdleMs(handler: h0, now: now), 5000)
        // No distance term for a stationary double team; fea74ed: H1 (left) is a slightly smaller threat than H2
        // (0.24490 against 0.25070, both far past the painted line), so O1 wins.
        XCTAssertEqual(court.chooseHelpDefender(assignments: court.assignmentActors(), handler: h0, now: now), "O1")
        XCTAssertNil(court.chooseHelpDefender(assignments: court.assignmentActors(), handler: nil, now: now))
    }

    func testZoneAnchorsOnBallAndShellTargets() {
        let court = makeCourt([MAYA, MAYA, MAYA], [MAYA, MAYA, MAYA])
        actor(court, "H0").role = .POINT_GUARD; actor(court, "H1").role = .WING; actor(court, "H2").role = .INTERIOR
        actor(court, "O0").role = .POINT_GUARD; actor(court, "O1").role = .WING; actor(court, "O2").role = .INTERIOR
        let anchors: [(String, UInt32, UInt32)] = [
            ("H0", 0x441d4000, 0x44068000),  // (629, 538)
            ("H1", 0x4479c000, 0x44150000),  // (999, 596)
            ("H2", 0x44508000, 0x44258000),  // (834, 662)
            ("O0", 0x4481e000, 0x44030000),  // (1039, 524)
            ("O1", 0x44274000, 0x43e90000),  // (669, 466)
            ("O2", 0x44508000, 0x43c80000),  // (834, 400)
        ]
        for (id, ex, ey) in anchors {
            let anchor = court.zoneBaseAnchor(defender: actor(court, id))
            assertPoint(anchor.x, anchor.y, ex, ey, "zoneBaseAnchor \(id)")
        }
        place(court, "H0", 700, 560); place(court, "H1", 1000, 600); place(court, "H2", 834, 660)
        place(court, "O0", 900, 450); place(court, "O1", 1100, 520); place(court, "O2", 700, 420)
        actor(court, "O0").hasBall = true
        XCTAssertEqual(court.zoneOnBallDefenderId(handler: actor(court, "O0")), "H1")
        XCTAssertEqual(court.zoneSecondPressureDefenderId(handler: actor(court, "O0"), onBallId: "H0"), "H1")
        let t1 = court.zoneDefenseTarget(defender: actor(court, "H1"), assigned: actor(court, "O1"), handler: actor(court, "O0"))
        assertPoint(t1.x, t1.y, 0x44746000, 0x440b1eb8, "zone target H1")
        let t2 = court.zoneDefenseTarget(defender: actor(court, "H2"), assigned: actor(court, "O2"), handler: actor(court, "O0"))
        assertPoint(t2.x, t2.y, 0x445670a4, 0x441de666, "zone target H2")
        let t3 = court.zoneDefenseTarget(defender: actor(court, "H2"), assigned: actor(court, "O2"), handler: nil)
        assertPoint(t3.x, t3.y, 0x44508000, 0x44258000, "zone target H2 without a live handler = anchor")
    }

    // MARK: - Spacing, collisions, movement (spec 12 §4.7, §4.11)

    func testTeammateSpacingClampAndCollisions() {
        let court = makeCourt([MAYA, MAYA, MAYA], [MAYA, MAYA, MAYA])
        place(court, "H1", 700, 500); place(court, "H0", 760, 520); place(court, "H2", 650, 560)
        let offense = court.applyTeammateSpacing(actor: actor(court, "H1"), target: APointF(720, 480))
        assertPoint(offense.x, offense.y, 0x443193cd, 0x43dfedb6, "offense spacing")
        let defense = court.applyTeammateSpacing(actor: actor(court, "H1"), target: APointF(720, 480), defenseSpacing: true)
        assertPoint(defense.x, defense.y, 0x4431d2c2, 0x43e3033d, "defense spacing")
        let clamped = court.clampPointToPlayable(point: APointF(100, 900))
        assertPoint(clamped.x, clamped.y, 0x439a8000, 0x44494000, "clamp to (309, 805)")

        place(court, "H0", 800, 500); place(court, "O0", 820, 510); place(court, "H1", 790, 490); place(court, "H2", 300, 255)
        place(court, "O1", 1359, 805); place(court, "O2", 1300, 805)
        court.resolveActorCollisions(moved: actor(court, "H0"))
        assertPoint(actor(court, "H0").x, actor(court, "H0").y, 0x444492fe, 0x4404f639, "pushed out of two bodies")
        XCTAssertEqual(actor(court, "O0").x, 820, "only the moved actor is pushed")

        // Zero distance: String order of the ids decides the side ("O0" > "H0").
        place(court, "O0", 600, 600); place(court, "H0", 600, 600); place(court, "H1", 300, 255)
        court.resolveActorCollisions(moved: actor(court, "O0"))
        assertPoint(actor(court, "O0").x, actor(court, "O0").y, 0x44064925, 0x44160000, "tie O0 goes left")
        place(court, "O0", 600, 600); place(court, "H0", 600, 600)
        court.resolveActorCollisions(moved: actor(court, "H0"))
        assertPoint(actor(court, "H0").x, actor(court, "H0").y, 0x4425b6db, 0x44160000, "tie H0 goes right")
        assertBits(court.floorDistance(a: actor(court, "H0"), b: actor(court, "O0")), 0x3f6147a8, "floor gap 0.88 m")
    }

    func testPlannedMovementIntegratesTargetsWithTheTickDt() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        let now = court.gameTime()
        place(court, "H0", 400, 700); place(court, "H1", 600, 500); place(court, "O0", 1000, 400); place(court, "O1", 1200, 300)
        let h1 = actor(court, "H1")
        let o1 = actor(court, "O1")
        court.moveAiToward(actor: h1, tx: 700, ty: 400, speedScale: 0.9)
        court.moveAiToward(actor: o1, tx: 1100, ty: 320, speedScale: 1.5)
        assertBits(o1.travelScale, 0x3f800000, "travelScale clamped to full speed (1.0, f5bc7f9)")
        court.movementAt = 0
        court.advancePlannedMovement(now: now)   // first call: dt = TEAM_FRAME_MS / 1000
        XCTAssertEqual(court.movementAt, now)
        assertPoint(h1.x, h1.y, 0x4416fa98, 0x43f80ad1, "H1 after dt 0.032")
        assertPoint(h1.vx, h1.vy, 0x407a9800, 0xc07a9780, "H1 step")
        XCTAssertEqual(h1.motion, Motion.WALK)
        // fea74ed (SpriteFacing): the step is 56 degrees right of "away from the camera" as the camera sees it, inside
        // the 45 + 14 degree hysteresis of the BACK view H1 already shows.
        XCTAssertEqual(h1.facing, Facing.BACK)
        XCTAssertFalse(h1.mirror)
        XCTAssertEqual(h1.lastMeaningfulMovementAt, now)
        assertPoint(o1.x, o1.y, 0x4494b71a, 0x4397071e, "O1 after dt 0.032 (f5bc7f9)")
        // fea74ed (SpriteFacing): 277 degrees, far out of the BACK quarter: the side view mirrored for the left.
        XCTAssertEqual(o1.facing, Facing.SIDE)
        XCTAssertTrue(o1.mirror, "a step to the screen's left mirrors the side view")
        XCTAssertEqual(actor(court, "H0").x, 400, "the controlled human is never moved by the AI")
        court.advancePlannedMovement(now: now + 40)   // dt = 0.04
        assertPoint(h1.x, h1.y, 0x441833d5, 0x43f59856, "H1 after dt 0.04")
        assertPoint(h1.vx, h1.vy, 0x409c9e80, 0xc09c9ec0, "H1 second step")
        assertPoint(o1.x, o1.y, 0x44931bfb, 0x43985004, "O1 after dt 0.04 (f5bc7f9)")
        XCTAssertGreaterThan(o1.recentMaxMps, 0, "the run is logged for the speed rule")
    }

    // MARK: - Rebounds (spec 12 §4.8)

    func testShotReboundAnticipationCrashersAndOutlets() {
        let court = makeCourt([MAYA, MAYA, MAYA], [MAYA, MAYA, MAYA])
        actor(court, "H0").role = .POINT_GUARD; actor(court, "H1").role = .WING; actor(court, "H2").role = .INTERIOR
        actor(court, "O0").role = .POINT_GUARD; actor(court, "O1").role = .WING; actor(court, "O2").role = .INTERIOR
        court.possession = .HUMAN
        court.ballSourceY = 500
        place(court, "H0", 834, 600); place(court, "H1", 600, 450); place(court, "H2", 950, 380)
        place(court, "O0", 834, 520); place(court, "O1", 700, 400); place(court, "O2", 900, 340)
        // Android 26e145b (game/ReboundJumpRules, review 7.4): the players who do not crash wait at the spot the rules
        // choose, once per shot: the shooting team gets open for the kick-out (H1: Maya's spot-up or elbow spot, away
        // from H0 and H2), the defence spreads for the outlet (O0, straight up the middle: the outlet on the right, clear
        // of O1 and O2). Nobody had a spot yet, so the spots are computed here from the same rule and positions.
        let ratings = actor(court, "H1").profile.ratings
        let fromH1 = court.hoopLocalM(team: .HUMAN, x: 600, y: 450)
        let h1Spot = ReboundJumpRules.waitSpotM(shootingTeam: true, fromLateralM: fromH1[0], fromTowardM: fromH1[1],
                                                threePoint: ratings.threePoint, midRange: ratings.midRange,
                                                courtId: court.currentCourtStyleId,
                                                avoid: [court.hoopLocalM(team: .HUMAN, x: 834, y: 600),
                                                        court.hoopLocalM(team: .HUMAN, x: 950, y: 380)])
        let o0Spot: [Float] = [ReboundJumpRules.OUTLET_LATERAL_M, ReboundJumpRules.OUTLET_TOWARD_M]
        court.updateShotReboundAnticipation(now: court.gameTime())
        // The crashers (each within ReboundJumpRules.CRASH_RADIUS_M of the ring: H2 3.05 m, O1 3.77 m, O2 1.53 m).
        let expected: [(String, UInt32, UInt32, UInt32)] = [
            ("H2", 0x44440000, 0x43b30000, 0x3f800000),  // crash rank 0 (784, 358); 1.0417 capped at 1 (f5bc7f9)
            ("O1", 0x44640000, 0x43bf0000, 0x3f800000),  // crash rank 1 (912, 382)
            ("O2", 0x44440000, 0x43b30000, 0x3f800000),  // crash rank 0 (784, 358)
        ]
        for (id, tx, ty, travel) in expected {
            let a = actor(court, id)
            assertPoint(a.targetX, a.targetY, tx, ty, "rebound target \(id)")
            assertBits(a.travelScale, travel, "rebound speed \(id)")
            XCTAssertEqual(a.facing, Facing.BACK, "\(id) faces the rim")
            XCTAssertEqual(a.motion, Motion.IDLE, "\(id) does not jump while the ball is far from the rim")
            XCTAssertNil(court.reboundWaitSpots[id], "a crasher has no waiting spot (\(id))")
        }
        for (id, spot) in [("H1", h1Spot), ("O0", o0Spot)] {
            let a = actor(court, id)
            XCTAssertEqual(court.reboundWaitSpots[id], spot, "\(id) keeps its waiting spot for the shot")
            let target = court.sourceFromHoopM(team: .HUMAN, lateralM: spot[0], towardM: spot[1])
            XCTAssertEqual(a.targetX, target.x.coerceIn(Court.SOURCE_PLAY_MIN_X, Court.SOURCE_PLAY_MAX_X), "wait target \(id)")
            XCTAssertEqual(a.targetY, target.y.coerceIn(Court.SOURCE_PLAY_MIN_Y, Court.SOURCE_PLAY_MAX_Y), "wait target \(id)")
            assertBits(a.travelScale, 0x3f1eb852, "wait speed \(id) (0.62)")
            XCTAssertEqual(a.facing, Facing.BACK, "\(id) faces the rim")
            XCTAssertEqual(a.motion, Motion.IDLE, "\(id) does not jump")
        }
        // A second frame keeps the spot (it is chosen once per shot), even after the player moved.
        actor(court, "O0").x = 700
        court.updateShotReboundAnticipation(now: court.gameTime())
        XCTAssertEqual(court.reboundWaitSpots["O0"], o0Spot)
    }

    func testLooseBallChaseChasersAndOutlets() throws {
        let court = makeCourt([MAYA, MAYA, MAYA], [MAYA, MAYA, MAYA])
        actor(court, "H0").role = .POINT_GUARD; actor(court, "H1").role = .WING; actor(court, "H2").role = .INTERIOR
        actor(court, "O0").role = .POINT_GUARD; actor(court, "O1").role = .WING; actor(court, "O2").role = .INTERIOR
        court.possession = .OPPONENT
        court.ballVisible = true
        court.ballSourceX = 900
        court.ballSourceY = 650
        place(court, "H0", 834, 300); place(court, "H1", 600, 640); place(court, "H2", 1000, 700)
        place(court, "O0", 834, 500); place(court, "O1", 700, 690); place(court, "O2", 980, 620)
        // 69f01a4: no rebound path, no chase.
        court.updateAiLooseBallChase(now: court.gameTime())
        XCTAssertEqual(actor(court, "H1").travelScale, 0)
        // A ball lying at (900, 650): every chaser runs to it.
        let lying = TripleShotWorldCoordinates.team(sourceX: 900, sourceY: 650, lift: ReboundPhysics.BALL_RADIUS)
        court.loosePath = ReboundPhysics.simulate(start: ReboundPhysics.Vec3(x: lying.x, y: lying.y, z: lying.z),
                                                  velocity: ReboundPhysics.Vec3(x: 0, y: 0, z: 0), basket: nil)
        court.looseStartedAt = court.gameTime()
        // Android 26e145b (game/ReboundJumpRules, review 7.4): the outlets wait at the same spots as while a shot is up;
        // here the shooting team's (the possession's) two outlets get open in their rank order, the second keeping away
        // from the first's spot. Computed from the same rule and positions (nobody had a spot yet).
        let ranked = ["O0", "O1", "O2"].map { actor(court, $0) }.kSortedBy {
            court.reboundRankScore(actor: $0, targetX: 900, targetY: 650)
        }
        XCTAssertEqual(ranked.first?.id, "O2", "the chaser")
        var expectedSpots: [String: [Float]] = [:]
        for outlet in ranked.dropFirst(1) {
            let from = court.hoopLocalM(team: .OPPONENT, x: outlet.x, y: outlet.y)
            let mates = court.actors.filter { $0.team == .OPPONENT && $0.id != outlet.id }
            let avoid = mates.map { court.hoopLocalM(team: .OPPONENT, x: $0.x, y: $0.y) } + mates.compactMap { expectedSpots[$0.id] }
            expectedSpots[outlet.id] = ReboundJumpRules.waitSpotM(shootingTeam: true, fromLateralM: from[0], fromTowardM: from[1],
                                                                  threePoint: outlet.profile.ratings.threePoint,
                                                                  midRange: outlet.profile.ratings.midRange,
                                                                  courtId: court.currentCourtStyleId, avoid: avoid)
        }
        court.updateAiLooseBallChase(now: court.gameTime())
        for id in ["H1", "H2", "O2"] {
            let a = actor(court, id)
            XCTAssertEqual(a.targetX, 900, accuracy: 0.05, "loose target \(id)")
            XCTAssertEqual(a.targetY, 650, accuracy: 0.05, "loose target \(id)")
            assertBits(a.travelScale, 0x3f800000, "loose speed \(id): 1.18 capped at 1 (f5bc7f9)")
            XCTAssertEqual(a.jumpUntil, 0, "a ball on the floor is not jumped for (\(id))")
        }
        for id in ["O0", "O1"] {
            let a = actor(court, id)
            let spot = try XCTUnwrap(expectedSpots[id])
            XCTAssertEqual(court.reboundWaitSpots[id], spot, "\(id) waits at its spot")
            let target = court.sourceFromHoopM(team: .OPPONENT, lateralM: spot[0], towardM: spot[1])
            XCTAssertEqual(a.targetX, target.x.coerceIn(Court.SOURCE_PLAY_MIN_X, Court.SOURCE_PLAY_MAX_X), "loose target \(id)")
            XCTAssertEqual(a.targetY, target.y.coerceIn(Court.SOURCE_PLAY_MIN_Y, Court.SOURCE_PLAY_MAX_Y), "loose target \(id)")
            assertBits(a.travelScale, 0x3f147ae1, "loose speed \(id) (0.58)")
        }
        XCTAssertNotEqual(expectedSpots["O0"], expectedSpots["O1"], "two outlets, two spots")
    }

    // MARK: - Off-ball offense (spec 12 §4.7)

    func testOffBallSpacingAndCutTargets() {
        let court = makeCourt([MAYA, MAYA, MAYA], [MAYA, MAYA, MAYA])
        actor(court, "H1").role = .POINT_GUARD
        actor(court, "H2").role = .INTERIOR
        place(court, "H0", 900, 300); place(court, "H1", 500, 700); place(court, "H2", 1300, 800)
        let right = court.offBallSpacingTarget(actor: actor(court, "H1"), handler: actor(court, "H0"))
        assertPoint(right.x, right.y, 0x4416c000, 0x44134000, "PG spot with the handler right of centre (603, 589)")
        place(court, "H0", 700, 300)
        let left = court.offBallSpacingTarget(actor: actor(court, "H1"), handler: actor(court, "H0"))
        assertPoint(left.x, left.y, 0x443e2000, 0x44134000, "PG spot otherwise (760.5, 589)")
        let interior = court.offBallSpacingTarget(actor: actor(court, "H2"), handler: actor(court, "H0"))
        // Android 6b21d6b (d01feaf): the seal's step-in reads Maya's size rating (1.74 m -> 68) instead of her old height
        // rating 70: (78 + 68 + 62) / 300 -> stepIn 32.946667 (was 33.1), so the spot moves from (987.415, 390.9) to
        // (987.4687, 391.05334) (home (999, 424); float32 bits of the Kotlin statements).
        assertPoint(interior.x, interior.y, 0x4476ddff, 0x43c386d4, "INTERIOR seal (always toward -y)")

        actor(court, "H1").role = .WING
        place(court, "H0", 1300, 805); place(court, "H1", 600, 600); place(court, "H2", 1100, 300)
        let now = court.gameTime()
        actor(court, "H1").cutUntil = now + 1000
        actor(court, "H2").cutUntil = now + 1000
        court.updateOffBallOffense(actor: actor(court, "H1"), handler: actor(court, "H0"), now: now)
        court.updateOffBallOffense(actor: actor(court, "H2"), handler: actor(court, "H0"), now: now)
        assertPoint(actor(court, "H1").targetX, actor(court, "H1").targetY, 0x443e8000, 0x43bf0000, "WING cut (762, 382)")
        assertBits(actor(court, "H1").travelScale, 0x3f800000, "cut speed 1.02 capped at 1 (f5bc7f9)")
        assertPoint(actor(court, "H2").targetX, actor(court, "H2").targetY, 0x44628000, 0x43b30000, "INTERIOR cut (906, 358)")

        let opponents = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        place(opponents, "O1", 600, 450); place(opponents, "O0", 1300, 300)
        actor(opponents, "O1").cutUntil = opponents.gameTime() + 1000
        opponents.updateOffBallOffense(actor: actor(opponents, "O1"), handler: actor(opponents, "O0"), now: opponents.gameTime())
        assertPoint(actor(opponents, "O1").targetX, actor(opponents, "O1").targetY, 0x443e8000, 0x442a0000, "OPPONENT cut (762, 680)")

        let cutter = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        place(cutter, "H1", 600, 600)
        let start = cutter.gameTime()
        actor(cutter, "H1").screenTargetId = "H0"
        actor(cutter, "H1").screenHoldUntil = start + 99
        cutter.beginCut(actor: actor(cutter, "H1"), now: start)
        XCTAssertEqual(actor(cutter, "H1").cutUntil - start, 2000)
        XCTAssertNil(actor(cutter, "H1").screenTargetId)
        XCTAssertEqual(actor(cutter, "H1").screenHoldUntil, 0)
    }

    /// Android 6c38131 (938db79): the screen defender is the nearest opponent; after the 180 ms plant the screener
    /// holds 650 ms and a `screenChance(defense)` draw decides the screen: a success freezes the defender for
    /// 1100 + nextInt(501) ms (and may switch assignments), a failure frees nobody. The handler then takes the roll
    /// draw; a roll cuts 650 ms later on the game clock. Expected draws were computed on the JVM with the 6c38131
    /// BasketballMoves and roster (woman_dark defense 66 -> chance 0.884; coach_67 roll probability 0.58174, 0.582964
    /// with the 6b21d6b Jumping 75: the same outcomes, the roll draws are 0.911 / 0.514 / 0.476):
    /// seed 2 = success, freeze 117, no roll; seed 6 = success, freeze 260, roll; seed 10 = failed screen, roll.
    func testScreenPlantsForTheFullDelayThenDrawsTheScreenAndTheRoll() {
        // seed, screen succeeded, freeze draw, roll cut started, cutUntil - t0 after the delayed cut, the roll goes
        // up for an alley-oop (69f01a4: its draw below the 0.34 teammate chance)
        let cases: [(Int64, Bool, Int64, Bool, Int64, Bool)] = [(2, true, 117, false, 0, false),
                                                                (6, true, 260, true, 2141, true),
                                                                (10, false, 0, true, 2141, false)]
        for (seed, success, freeze, rolled, cut, alley) in cases {
            let court = makeCourt([MAYA, "coach_67", MAYA], [MAYA, MAYA, MAYA])
            court.random = KotlinRandom(seed: seed)
            court.possession = .HUMAN
            let h0 = actor(court, "H0")
            h0.hasBall = true
            place(court, "H0", 834, 560); place(court, "H1", 834, 500); place(court, "H2", 1300, 300)
            place(court, "O0", 834, 500); place(court, "O1", 400, 300); place(court, "O2", 1300, 805)
            court.defensiveAssignments["O0"] = "H0"
            let h1 = actor(court, "H1")
            h1.screenTargetId = "H0"
            let t0 = court.gameTime()
            court.updateOffBallOffense(actor: h1, handler: h0, now: t0)
            XCTAssertEqual(h1.screenPlantedAt, t0, "contact plants the screen")
            XCTAssertEqual(h1.travelScale, 0)
            XCTAssertEqual(h1.motion, Motion.IDLE)
            // 111205e: the spot beside the guard (834 - 0.85 m, 500 + 0.15 m); the bodies already touch on the floor.
            XCTAssertEqual(h1.targetX, 834 - 0.85 / 0.014, accuracy: 0.01)
            XCTAssertEqual(h1.targetY, 500 + 0.15 / 0.034, accuracy: 0.01)
            court.updateOffBallOffense(actor: h1, handler: h0, now: t0 + 179)
            XCTAssertEqual(h1.screenTargetId, "H0", "not fired before 180 ms")
            court.updateOffBallOffense(actor: h1, handler: h0, now: t0 + 180)
            XCTAssertNil(h1.screenTargetId)
            XCTAssertEqual(h1.screenPlantedAt, 0)
            if success {
                XCTAssertEqual(actor(court, "O0").screenedUntil - t0, 180 + 1100 + freeze, "seed \(seed): defender frozen")
            } else {
                XCTAssertEqual(actor(court, "O0").screenedUntil, 0, "seed \(seed): a failed screen frees nobody")
            }
            XCTAssertEqual(h1.screenCooldownUntil - t0, 2380)
            XCTAssertEqual(h1.screenHoldUntil - t0, 830, "screener holds 650 ms")
            XCTAssertEqual(h1.screenOverAt - t0, 180 + TeamOffBallRules.SCREEN_HOLD_MS + TeamOffBallRules.SCREEN_CLEAR_MS,
                           "a teammate's next screen waits for the hold and the step out of the way")
            XCTAssertEqual(h1.cutUntil, 0, "seed \(seed): a roll waits 650 ms")
            XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: seed, draws: success ? 3 : 2),
                           "seed \(seed): screen, freeze (on success) and roll draws")
            AndroidKitTestLoop.advance(millis: 650)
            if rolled {
                XCTAssertEqual(h1.screenHoldUntil, 0, "beginCut clears the hold")
                if alley {
                    // The cutter goes up: its run to the rim and the jump keep the cut on until the landing.
                    XCTAssertEqual(court.alleyRunId, "H1", "seed \(seed)")
                    let run = h1.shot
                    XCTAssertEqual(run?.alleyOop, true)
                    XCTAssertEqual(h1.cutUntil, max(t0 + cut, run?.landAt ?? 0), "seed \(seed): the run ends at the landing")
                    XCTAssertEqual(h1.travelScale, 0)
                } else {
                    XCTAssertNil(court.alleyRunId, "seed \(seed)")
                    XCTAssertNil(h1.shot)
                    XCTAssertEqual(h1.cutUntil - t0, cut, "seed \(seed): the screener rolls")
                }
            } else {
                XCTAssertEqual(h1.cutUntil, 0, "seed \(seed): no roll")
                XCTAssertEqual(h1.screenHoldUntil - t0, 830)
            }
        }
    }

    /// Android 111205e (a268ead): of two teammates on the way to a screen the later one gives way (his screen plan is
    /// dropped); the one who keeps it runs flat out to the spot beside the guard from far away (cf2dcd8). A catch ends
    /// the catcher's own screen run, and a change of possession ends every screen.
    func testTheLaterOfTwoScreenersGivesWayAndTheFirstRunsFlatOut() {
        let court = makeCourt([MAYA, "coach_67", MAYA], [MAYA, MAYA, MAYA])
        court.possession = .HUMAN
        let h0 = actor(court, "H0")
        h0.hasBall = true
        place(court, "H0", 834, 560); place(court, "H1", 500, 700); place(court, "H2", 1200, 700)
        place(court, "O0", 834, 500); place(court, "O1", 400, 300); place(court, "O2", 1300, 805)
        let h1 = actor(court, "H1"), h2 = actor(court, "H2")
        let t = court.gameTime()
        h1.screenTargetId = "H0"; h1.screenStartedAt = t - 500
        h2.screenTargetId = "H0"; h2.screenStartedAt = t - 200
        let h2Plan = Court.OffBallPlan(move: .SCREEN, possessionAt: court.possessionStartedAt, until: t + 3800,
                                       x: 1200, y: 700)
        court.offBallPlans["H2"] = h2Plan
        let h2Target = (h2.targetX, h2.targetY)
        court.updateOffBallOffense(actor: h2, handler: h0, now: t)
        XCTAssertNil(h2.screenTargetId, "the later screener gives way")
        XCTAssertNil(court.offBallPlans["H2"], "and decides another move next")
        XCTAssertEqual(h2.targetX, h2Target.0)
        XCTAssertEqual(h2.targetY, h2Target.1)

        court.updateOffBallOffense(actor: h1, handler: h0, now: t)
        XCTAssertEqual(h1.screenTargetId, "H0", "the first one keeps his screen")
        // The guard O0 stands between H0 and the basket; H1 comes from the left of that line, so he plants on its
        // left: (834 - 0.85 m, 500 + 0.15 m), 7.7 m away: flat out.
        XCTAssertEqual(h1.targetX, 834 - 0.85 / 0.014, accuracy: 0.01)
        XCTAssertEqual(h1.targetY, 500 + 0.15 / 0.034, accuracy: 0.01)
        XCTAssertEqual(h1.travelScale, 1)
        XCTAssertEqual(h1.screenPlantedAt, 0, "8 m from the guard: no contact yet")

        // A catch ends the catcher's own screen run (a teammate's run goes on).
        h2.screenTargetId = "H0"
        h1.screenOverAt = t + 1000
        court.giveBall(actor: h1, switchControl: false)
        XCTAssertNil(h1.screenTargetId)
        XCTAssertEqual(h2.screenTargetId, "H0")
        XCTAssertEqual(h1.screenOverAt, t + 1000)
        // The other team's ball: every screen of the last possession ends.
        court.giveBall(actor: actor(court, "O1"))
        XCTAssertNil(h2.screenTargetId)
        XCTAssertEqual(h1.screenOverAt, 0)
        XCTAssertEqual(h2.screenPlantedAt, 0)
    }

    // MARK: - Jumps (spec 12 §4.14)

    func testJumpHeightsDurationsAndDefensiveReset() {
        // f5bc7f9 (82eb337): the height follows one gravity for the air time (g * T^2 / 8 at the top), in metres
        // (liftM); jumpPx is the old 2D height of the same lift (liftM / 0.012 m per dp). Boost no longer changes it.
        // 6b21d6b (PlayerBody): a jump goes as high as the Jumping rating lets the player go, 0.75 of it for a hop, and
        // lasts as long as that height takes under the same gravity (TeamShotPlanner.airMsForHeight): Maya (Jumping 85)
        // 829 ms, her hop 718 ms, Gaya's hop (kyra, 95) 818 ms, Comet (zephyr, 95) 945 ms; the old 650 / 560 ms and
        // the 760 ms of Gaya and Comet are gone. (liftM at 325 / 100 / 200 ms of Maya's 829 ms jump, then jumpPx at
        // each for densities 1, 2, 3), 6b21d6b.
        let lifts: [UInt32] = [0x3f4d7881, 0x3eb6e43a, 0x3f1dcdb3]   // 0.80262 / 0.35720998 / 0.61642 m
        let golden: [Int: [UInt32]] = [
            1: [0x4285c51f, 0x41ee23d6, 0x424d792c],
            2: [0x4305c51f, 0x426e23d6, 0x42cd792c],
            3: [0x4348a7ae, 0x42b29ae0, 0x431a1ae1],
        ]
        guard let g = golden[Int(density)] else {
            XCTFail("no golden for density \(density)")
            return
        }
        let court = makeCourt([MAYA, "kyra"], ["zephyr", MAYA])
        let now = court.gameTime()
        let h0 = actor(court, "H0")
        court.beginActorJump(actor: h0, contested: true)
        XCTAssertEqual(h0.jumpStarted, now)
        XCTAssertEqual(h0.jumpUntil - h0.jumpStarted, 829)
        XCTAssertEqual(h0.jumpAirMs, 829)
        XCTAssertEqual(h0.jumpPx, 0, "the height comes from updateJump")
        let o1 = actor(court, "O1")
        court.beginActorJump(actor: o1, contested: false)
        XCTAssertEqual(o1.jumpUntil - o1.jumpStarted, 718)
        court.beginActorJump(actor: actor(court, "H1"), contested: false)
        XCTAssertEqual(actor(court, "H1").jumpUntil - actor(court, "H1").jumpStarted, 818, "kyra")
        court.beginActorJump(actor: actor(court, "O0"), contested: true)
        XCTAssertEqual(actor(court, "O0").jumpUntil - actor(court, "O0").jumpStarted, 945, "zephyr")
        court.updateJump(actor: h0, now: h0.jumpStarted + 325)
        assertBits(h0.liftM, lifts[0], "at 325 ms (liftM)")
        assertBits(h0.jumpPx, g[0], "at 325 ms (jumpPx)")
        court.updateJump(actor: h0, now: h0.jumpStarted + 100)
        assertBits(h0.liftM, lifts[1], "at 100 ms (liftM)")
        assertBits(h0.jumpPx, g[1], "at 100 ms (jumpPx)")
        h0.boost01 = 0.35
        court.updateJump(actor: h0, now: h0.jumpStarted + 200)
        assertBits(h0.liftM, lifts[2], "at 200 ms, boost ignored (liftM)")
        assertBits(h0.jumpPx, g[2], "at 200 ms (jumpPx)")
        court.updateJump(actor: h0, now: h0.jumpUntil)
        XCTAssertEqual(h0.jumpPx, 0)
        XCTAssertEqual(h0.liftM, 0)

        // Defensive jump: pose, lock = jumpUntil, reset posted at jumpUntil - started + 20 on the game clock.
        court.beginDefensiveJump(actor: o1, motion: .BLOCK)
        XCTAssertEqual(o1.motion, Motion.BLOCK)
        XCTAssertEqual(o1.actionLockUntil, o1.jumpUntil)
        XCTAssertEqual(o1.jumpUntil - o1.jumpStarted, 829)
        AndroidKitTestLoop.advance(millis: 848)
        XCTAssertEqual(o1.motion, Motion.BLOCK)
        AndroidKitTestLoop.advance(millis: 1)
        XCTAssertEqual(o1.motion, Motion.IDLE)
        XCTAssertEqual(o1.actionLockUntil, 0)
    }

    // MARK: - Random draw order (spec 12 §4.5, §4.6, §8.4)

    func testPumpFakeDrawsExactlyOnceAndResetsAfter430Ms() {
        let cases: [(Int64, Bool)] = [(3, false), (11, true), (99, false)]
        for (seed, bites) in cases {
            let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
            court.random = KotlinRandom(seed: seed)
            let now = court.gameTime()
            let o0 = actor(court, "O0")
            o0.hasBall = true
            let h1 = actor(court, "H1")
            court.startAiPumpFake(handler: o0, defender: h1, now: now)
            XCTAssertEqual(o0.motion, Motion.SHOT_LOW)
            XCTAssertEqual(o0.actionLockUntil, now + 520)
            XCTAssertEqual(h1.motion, bites ? Motion.BLOCK : Motion.IDLE, "seed \(seed)")
            XCTAssertEqual(h1.screenedUntil, bites ? now + 420 : 0, "seed \(seed)")
            XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: seed, draws: 1), "seed \(seed): one draw")
            AndroidKitTestLoop.advance(millis: 429)
            XCTAssertEqual(o0.motion, Motion.SHOT_LOW)
            AndroidKitTestLoop.advance(millis: 1)
            // Android 2ba5512 (feed623): the fake ends the dribble, so after 430 ms the picture stays the two-hand
            // hold (PICKED_UP_HOLD_MOTION) instead of going back to a dribble.
            XCTAssertEqual(o0.motion, Motion.SHOT_LOW, "seed \(seed): the fake ended the dribble")
            XCTAssertEqual(court.dribbleHold.pickedUpBy, "O0", "seed \(seed)")
        }
        let noBall = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        noBall.random = KotlinRandom(seed: 3)
        noBall.startAiPumpFake(handler: actor(noBall, "O0"), defender: actor(noBall, "H1"), now: noBall.gameTime())
        XCTAssertEqual(noBall.random.nextInt(), nextIntAfter(seed: 3, draws: 0), "no ball: no draw")
        XCTAssertEqual(actor(noBall, "O0").motion, Motion.IDLE)
    }

    /// Android 2ba5512 (feed623): a computer pump fake ends the dribble. The faker stops where it stands and keeps the
    /// two-hand hold, and the next catch gives a fresh dribble.
    func testAPumpFakeEndsTheDribbleUntilTheNextCatch() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        court.random = KotlinRandom(seed: 3)
        let o0 = actor(court, "O0")
        court.giveBall(actor: o0)
        XCTAssertNil(court.dribbleHold.pickedUpBy)
        XCTAssertEqual(court.withBallMotion(actor: o0), Motion.DRIBBLE)
        o0.travelScale = 1; o0.targetX = o0.x + 200; o0.targetY = o0.y
        let now = court.gameTime()
        court.startAiPumpFake(handler: o0, defender: actor(court, "H1"), now: now)
        XCTAssertEqual(court.dribbleHold.pickedUpBy, "O0")
        XCTAssertEqual(court.dribbleHold.pickedUpAt, now)
        XCTAssertEqual(o0.travelScale, 0)
        XCTAssertEqual(o0.targetX, o0.x)
        XCTAssertEqual(o0.targetY, o0.y)
        XCTAssertEqual(court.withBallMotion(actor: o0), Motion.SHOT_LOW, "the two-hand hold")
        XCTAssertEqual(court.withBallMotion(actor: actor(court, "O1")), Motion.DRIBBLE, "only the faker")
        // The next catch gives a fresh dribble.
        court.giveBall(actor: actor(court, "O1"))
        XCTAssertNil(court.dribbleHold.pickedUpBy)
        XCTAssertEqual(court.withBallMotion(actor: o0), Motion.DRIBBLE)
    }

    /// Android 2ba5512 (feed623): the person's crossover with a ball whose dribble was ended is a double dribble, a
    /// turnover; with a live dribble it is a crossover.
    func testThePersonsCrossoverAfterEndingTheDribbleIsADoubleDribble() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        let listener = DeadBallListener()
        court.setListener(listener: listener)
        let h0 = actor(court, "H0")
        court.giveBall(actor: h0)
        XCTAssertFalse(court.personDoubleDribbled(actor: h0))
        let hand = h0.dribbleHandSign
        court.crossHands(actor: h0, now: court.gameTime())
        XCTAssertEqual(h0.dribbleHandSign, -hand, "a live dribble crosses over")
        XCTAssertTrue(listener.deadBalls.isEmpty)
        court.dribbleHold.pickUp(holderId: "H0", now: court.gameTime())
        court.crossHands(actor: h0, now: court.gameTime())
        XCTAssertEqual(h0.dribbleHandSign, -hand, "no second crossover")
        XCTAssertEqual(listener.deadBalls, [.OPPONENT], "the other team's ball")
    }

    func testPumpFakeResetKeepsItsGuard() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        court.random = KotlinRandom(seed: 3)
        let o0 = actor(court, "O0")
        o0.hasBall = true
        court.startAiPumpFake(handler: o0, defender: actor(court, "H1"), now: court.gameTime())
        o0.hasBall = false
        AndroidKitTestLoop.advance(millis: 500)
        XCTAssertEqual(o0.motion, Motion.SHOT_LOW, "the 430 ms reset only runs while the handler still has the ball")
    }

    func testAiStealRetryGateReachAndSingleDraw() {
        // (aggression, ms since the last attempt, commits): retry = max(560, (980 - a * 360).toLong()).
        let cases: [(Float, Int64, Bool)] = [
            (0, 979, false), (0, 980, true), (0.45, 817, false), (0.45, 818, true),
            (0.55, 781, false), (0.55, 782, true), (1, 619, false), (1, 620, true),
        ]
        for (aggression, back, commits) in cases {
            let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
            court.random = KotlinRandom(seed: 7)
            let now = court.gameTime()
            let h0 = actor(court, "H0")
            h0.hasBall = true
            h0.possessionReceivedAt = now - 5000
            h0.lastMeaningfulMovementAt = now - 5000
            place(court, "H0", 800, 500); place(court, "O0", 860, 520)
            let o0 = actor(court, "O0")
            o0.lastStealAttempt = now - back
            assertBits(court.floorDistance(a: o0, b: h0), 0x3f8a55b5, "gap 1.0807406 m")
            court.maybeAttemptAiSteal(defender: o0, handler: h0, now: now, aggression01: aggression)
            let label = "aggression \(aggression) after \(back) ms"
            XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: 7, draws: commits ? 1 : 0), label)
            XCTAssertEqual(o0.motion, commits ? Motion.STEAL : Motion.IDLE, label)
            XCTAssertEqual(o0.lastStealAttempt, commits ? now : now - back, label)
            if commits {
                XCTAssertEqual(o0.actionLockUntil, now + 390, label)
                XCTAssertEqual(o0.facing, Facing.SIDE, label)
                XCTAssertEqual(h0.actionLockUntil, 0, "seed 7 fails the roll: no transfer lock")
                AndroidKitTestLoop.advance(millis: 390)
                XCTAssertEqual(o0.motion, Motion.IDLE, "failed steal pose resets after 390 ms")
                XCTAssertTrue(h0.hasBall)
            }
        }
        // A moving human handler (idle < 900 ms) is only reached within 0.9 m.
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        court.random = KotlinRandom(seed: 7)
        let now = court.gameTime()
        let h0 = actor(court, "H0")
        h0.hasBall = true
        h0.possessionReceivedAt = now - 100
        h0.lastMeaningfulMovementAt = now - 100
        place(court, "H0", 800, 500); place(court, "O0", 860, 520)
        court.maybeAttemptAiSteal(defender: actor(court, "O0"), handler: h0, now: now)
        XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: 7, draws: 0))
        XCTAssertEqual(actor(court, "O0").motion, Motion.IDLE)
    }

    func testNoComputerStealInTheFirstSecondsOfAHumanPossessionOrOnAShooter() {
        // f5bc7f9: DefenseTuning.CHECK_BALL_GRACE_MS (1.2 s) after a human possession starts nobody reaches in, at any
        // level; a shooter already in the air is never stripped. Same reach and retry as the retry-gate test above.
        for (sinceStart, commits) in [(Int64(1199), false), (1200, true)] {
            let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
            court.random = KotlinRandom(seed: 7)
            let now = court.gameTime()
            court.possessionStartedAt = now - sinceStart
            let h0 = actor(court, "H0")
            h0.hasBall = true
            h0.possessionReceivedAt = now - 5000
            h0.lastMeaningfulMovementAt = now - 5000
            place(court, "H0", 800, 500); place(court, "O0", 860, 520)
            let o0 = actor(court, "O0")
            o0.lastStealAttempt = now - 980
            court.maybeAttemptAiSteal(defender: o0, handler: h0, now: now)
            XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: 7, draws: commits ? 1 : 0), "\(sinceStart) ms")
            XCTAssertEqual(o0.motion, commits ? Motion.STEAL : Motion.IDLE, "\(sinceStart) ms")
        }
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        court.random = KotlinRandom(seed: 7)
        let now = court.gameTime()
        let h0 = actor(court, "H0")
        h0.hasBall = true
        h0.possessionReceivedAt = now - 5000
        h0.lastMeaningfulMovementAt = now - 5000
        place(court, "H0", 800, 500); place(court, "O0", 860, 520)
        actor(court, "O0").lastStealAttempt = now - 980
        h0.shot = Court.ShotMotion(plan: TeamShotPlanner.Plan(finish: .JUMP_SHOT), startedAt: now, startX: 800,
                                   startY: 500, takeOffX: 800, takeOffY: 500, landX: 800, landY: 500, approachMs: 0,
                                   gatherMs: 120, airMs: 600, timed: true, basePercent: -1, zoneRating: 83)
        court.maybeAttemptAiSteal(defender: actor(court, "O0"), handler: h0, now: now)
        XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: 7, draws: 0), "a shooter in the air: no reach")
        XCTAssertEqual(actor(court, "O0").motion, Motion.IDLE)
    }

    /// fea74ed (TeamOffBallRules): one decision draws the move (TeamOffBallRules.choose on the rule's shares), then a
    /// drift draws its length and a V-cut its reverse roll; a screen goes for the handler at once. The expected move
    /// is computed here with the same rule and the same Kotlin XorWowRandom draws.
    func testOffBallDecisionDrawsTheMoveThenItsOwnRoll() {
        for seed: Int64 in [5, 8, 13, 21, 34, 55, 89] {
            let court = makeCourt([MAYA, "coach_67", MAYA], [MAYA, MAYA, MAYA])
            court.random = KotlinRandom(seed: seed)
            let now = court.gameTime()
            court.possession = .HUMAN
            court.possessionStartedAt = now - 5000
            court.trackedHandlerSince = now - 2000
            actor(court, "H1").role = .INTERIOR
            let h0 = actor(court, "H0")
            h0.hasBall = true
            place(court, "H0", 834, 560); place(court, "H1", 700, 520); place(court, "H2", 1100, 600)
            place(court, "O0", 834, 500); place(court, "O1", 700, 430); place(court, "O2", 1100, 450)
            court.defensiveAssignments["O0"] = "H0"
            court.defensiveAssignments["O1"] = "H1"
            court.defensiveAssignments["O2"] = "H2"
            let h1 = actor(court, "H1")
            let handlerGuard = court.primaryDefenderFor(offense: h0) ?? court.nearestDefender(actor: h0, maxSource: 1000)
            let pressured = handlerGuard.map { court.floorDistance(a: h0, b: $0) < TeamOffBallRules.PRESSURED_M } == true
            let guardRatings = (court.primaryDefenderFor(offense: h1) ?? court.nearestDefender(actor: h1, maxSource: 1000))!
                .profile.ratings
            let shares = TeamOffBallRules.shares(r: h1.profile.ratings,
                                                 guard: TeamOffBallRules.Guard(height: guardRatings.sizeRating,
                                                                               agility: guardRatings.agility),
                                                 canScreen: true, handlerPressured: pressured, excluded: [],
                                                 threeOnThree: true)
            let reference = KotlinRandom(seed: seed)
            let expected = TeamOffBallRules.choose(shares: shares, random01: reference.nextFloat())
            let plan = court.decideOffBallMove(actor: h1, handler: h0, now: now)
            XCTAssertEqual(plan.move, expected, "seed \(seed)")
            XCTAssertTrue(court.offBallPlans["H1"] === plan, "seed \(seed)")
            XCTAssertEqual(plan.possessionAt, court.possessionStartedAt, "seed \(seed)")
            if expected == .DRIFT || expected == .V_CUT { _ = reference.nextFloat() }
            XCTAssertEqual(court.random.nextInt(), reference.nextInt(), "seed \(seed): the move's draws only")
            if expected == .SCREEN {
                XCTAssertEqual(h1.screenTargetId, "H0", "seed \(seed)")
                XCTAssertEqual(h1.screenStartedAt, now, "seed \(seed)")
                XCTAssertEqual(h1.actionLockUntil, now + 950, "seed \(seed)")
                // 111205e (cf2dcd8): time for the run (2.3 m here: still the 3.8 s minimum).
                XCTAssertEqual(plan.until, now + TeamOffBallRules.screenReachMs(court.floorDistance(a: h1, b: h0)),
                               "seed \(seed)")
                XCTAssertEqual(plan.until, now + TeamOffBallRules.SCREEN_REACH_MS, "seed \(seed)")
            } else {
                XCTAssertNil(h1.screenTargetId, "seed \(seed)")
            }
            // The plan is kept for the rest of this possession: a second look the same moment draws nothing.
            XCTAssertTrue(court.livePlan(actor: h1, now: now) === plan, "seed \(seed)")
        }
    }

    /// fea74ed: no set plays while the ball is still far up the floor (more than 10.5 m from the basket): spacing only.
    func testNoOffBallDecisionWhileTheBallIsBroughtUp() {
        let court = makeCourt([MAYA, "coach_67", MAYA], [MAYA, MAYA, MAYA])
        court.random = KotlinRandom(seed: 5)
        let now = court.gameTime()
        court.possession = .HUMAN
        court.possessionStartedAt = now - 5000
        let h0 = actor(court, "H0")
        h0.hasBall = true
        place(court, "H0", 834, 700)                          // 13.6 m from the top basket
        let h1 = actor(court, "H1")
        court.runOffBallPlan(actor: h1, handler: h0, now: now)
        XCTAssertNil(court.offBallPlans["H1"])
        XCTAssertEqual(h1.travelScale, 0.54)
        XCTAssertEqual(court.random.nextInt(), nextIntAfter(seed: 5, draws: 0))
    }

    // MARK: - Facing (spec 12 §4.13)

    func testFacingRules() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        // fea74ed (game/SpriteFacing): the nearest of the four views of the run as the camera sees it (0 = away from
        // the camera, 90 = to the screen's right), kept until the run is 45 + 14 degrees from the view shown.
        let runner = actor(court, "H1")
        func face(_ facing: Facing, _ mirror: Bool, _ dx: Float, _ dy: Float) -> (Facing, Bool) {
            runner.facing = facing
            runner.mirror = mirror
            let result = court.facingForVelocity(actor: runner, dx: dx, dy: dy)
            return (result, runner.mirror)
        }
        var r = face(.BACK, false, 0, -3)        // 33 degrees: still the back view
        XCTAssertEqual(r.0, Facing.BACK); XCTAssertFalse(r.1)
        r = face(.BACK, false, 60, -16)          // 90 degrees: the side view, not mirrored
        XCTAssertEqual(r.0, Facing.SIDE); XCTAssertFalse(r.1)
        r = face(.SIDE, false, 68, 8)            // 139 degrees: 49 from the right view, kept
        XCTAssertEqual(r.0, Facing.SIDE); XCTAssertFalse(r.1)
        r = face(.SIDE, false, 57, 18)           // 161 degrees: clearly toward the camera now
        XCTAssertEqual(r.0, Facing.FRONT); XCTAssertFalse(r.1)
        r = face(.FRONT, false, -60, 16)         // 270 degrees: the side view mirrored for the left
        XCTAssertEqual(r.0, Facing.SIDE); XCTAssertTrue(r.1)
        r = face(.SIDE, true, -3, 0)             // 303 degrees: 33 from the left view, kept
        XCTAssertEqual(r.0, Facing.SIDE); XCTAssertTrue(r.1)
        runner.mirror = false
        let h1 = actor(court, "H1")
        place(court, "H1", 500, 500)
        XCTAssertEqual(court.facingTowardPoint(actor: h1, targetX: 600, targetY: 400), Facing.SIDE)
        XCTAssertEqual(court.facingTowardPoint(actor: h1, targetX: 591, targetY: 400), Facing.BACK)
        XCTAssertEqual(court.facingTowardPoint(actor: h1, targetX: 591, targetY: 600), Facing.FRONT)
        h1.facing = .SIDE
        XCTAssertEqual(court.stableIdleFacingTowardPoint(actor: h1, targetX: 900, targetY: 510), Facing.BACK)
        h1.facing = .FRONT
        XCTAssertEqual(court.stableIdleFacingTowardPoint(actor: h1, targetX: 900, targetY: 482), Facing.FRONT, "18 px dead band")
        XCTAssertEqual(court.stableIdleFacingTowardPoint(actor: h1, targetX: 900, targetY: 481), Facing.BACK)
        let o1 = actor(court, "O1")
        o1.facing = .SIDE
        place(court, "O1", 500, 500)
        XCTAssertEqual(court.stableIdleFacingTowardPoint(actor: o1, targetX: 100, targetY: 518), Facing.FRONT)
        XCTAssertEqual(court.facingTowardAttackingHoop(actor: h1), Facing.BACK)
        XCTAssertEqual(court.facingTowardAttackingHoop(actor: o1), Facing.FRONT)
        // A ball holder always faces the attacking hoop; a defender reads the opposing handler.
        let o0 = actor(court, "O0")
        o0.hasBall = true
        XCTAssertEqual(court.basketballFacing(actor: o0, moveDx: 5, moveDy: 0), Facing.FRONT)
        place(court, "O0", 500, 300)
        h1.facing = .FRONT
        XCTAssertEqual(court.basketballFacing(actor: h1, moveDx: 5, moveDy: 0), Facing.BACK, "defender faces the handler")
    }

    // MARK: - Ball flight animator (spec 12 §4.9)

    func testBallArcAnimatorSyncStartEndAndCancel() {
        let court = makeCourt([MAYA, MAYA], [MAYA, MAYA])
        court.ballVisible = true
        court.ballInFlight = true
        court.ballFlightKind = .PASS
        var ended = 0
        var frames: [Float] = []
        court.animateBallArcSource(start: APointF(600, 500), end: APointF(800, 400), durationMs: 300, apexSource: 38,
                                   cameraArcFollow01: 0.04, onFrame: { t, _ in frames.append(t) }) { ended += 1 }
        XCTAssertEqual(frames, [0], "start() delivers the t = 0 update synchronously")
        XCTAssertEqual(court.ballSourceX, 600)
        XCTAssertEqual(court.ballSourceY, 500)
        XCTAssertNotNil(court.ballAnimator)
        AndroidKitTestLoop.advance(millis: 400)
        XCTAssertEqual(ended, 1)
        XCTAssertNil(court.ballAnimator)
        XCTAssertEqual(frames.last, 1)
        XCTAssertEqual(court.ballSourceX, 800)
        XCTAssertEqual(court.ballSourceY, 400)

        // cancel(): no onEnd, the animator is dropped.
        court.animateBallArcSource(start: APointF(600, 500), end: APointF(800, 400), durationMs: 300,
                                   apexSource: 38) { ended += 1 }
        AndroidKitTestLoop.advance(millis: 100)
        court.cancelBallAnimator()
        XCTAssertNil(court.ballAnimator)
        AndroidKitTestLoop.advance(millis: 400)
        XCTAssertEqual(ended, 1, "a cancelled flight never runs onEnd")

        // A new flight replaces the running one without its onEnd, and onEnd may start the next flight.
        var chained = 0
        court.animateBallArcSource(start: APointF(600, 500), end: APointF(700, 450), durationMs: 110, apexSource: 0) {
            court.animateBallArcSource(start: APointF(700, 450), end: APointF(800, 400), durationMs: 245,
                                       apexSource: 38) { chained += 1 }
            XCTAssertNotNil(court.ballAnimator, "the nested flight is running")
        }
        AndroidKitTestLoop.advance(millis: 600)
        XCTAssertEqual(chained, 1)
        XCTAssertNil(court.ballAnimator)
        XCTAssertEqual(court.ballSourceX, 800)
        XCTAssertEqual(court.ballSourceY, 400)
    }

    // MARK: - Companion object (spec 12 §7.1)

    func testCompanionConstantsKeepTheKotlinValues() {
        XCTAssertEqual(Court.FULL_COURT_CENTER_X, 836)
        XCTAssertEqual(Court.FULL_COURT_CENTER_Y, 470.5)
        XCTAssertEqual(Court.SUNSET_GEOMETRY.top.rimY, 210)
        XCTAssertEqual(Court.SUNSET_GEOMETRY.top.footY, 304)
        XCTAssertEqual(Court.SUNSET_GEOMETRY.bottom.rimY, 620)
        XCTAssertEqual(Court.SUNSET_GEOMETRY.bottom.footY, 758)
        XCTAssertEqual(Court.SOURCE_PLAY_MIN_X, 309)
        XCTAssertEqual(Court.SOURCE_PLAY_MAX_Y, 805)
        XCTAssertEqual(Court.TEAM_FRAME_MS, 32)
        // 6b21d6b: TEAM_DRIBBLE_PERIOD_MS is gone (the bounce follows the running speed, game/DribbleClock).
        XCTAssertEqual(Court.STEAL_TRANSFER_DELAY_MS, 150)
        // fea74ed: the team courts are the catalog's (TEAM_FULL_COURT_STYLE_IDS and NEON_FALLS_GEOMETRY are gone).
        XCTAssertEqual(Court.FULL_COURT_STYLE_ID, "sunset_pulse")
        XCTAssertEqual(Court.FULL_COURT_STYLE_ID, TripleShotCourtCatalog.TEAM_DEFAULT_ID)
        // f5bc7f9
        XCTAssertEqual(Court.SHOT_HOLD_DELAY_MS, 170)
        XCTAssertEqual(Court.SHOT_CLOCK_MS, 24_000)
        XCTAssertEqual(Court.WORLD_METRES_PER_DP, 0.012)
        XCTAssertEqual(Court.AI_CLOSE_FINISH_M, 2.6)
        XCTAssertEqual(Court.AI_OUT_OF_RANGE_DRIVE_MS, 5000)
        // fea74ed (game/DunkPath): the whole ball over the rim, out in front of its middle.
        XCTAssertEqual(Court.DUNK_HAND_IN_FRONT_M, DunkPath.HAND_IN_FRONT_M)
        XCTAssertEqual(Court.DUNK_HAND_ABOVE_RIM_M, DunkPath.HAND_ABOVE_RIM_M)
        XCTAssertEqual(Court.DUNK_MIN_LIFT_M, 0.55)
        XCTAssertEqual(Court.DUNK_MAX_LIFT_M, 1.25)
        XCTAssertEqual(Court.ALLEY_OOP_GLIDE_M, 1.0)
        // 69f01a4 (ALLEY_OOP_MIN_MS / ALLEY_OOP_MAX_MS and SOURCE_BALL_GRAVITY are gone)
        XCTAssertEqual(Court.KNOCKED_BALL_POP_MPS, 1.2)
        XCTAssertEqual(Court.REBOUND_SEED_SALT, 0x5EB0D0)
        // 6b21d6b: REBOUND_JUMP_MS is gone (a jump lasts as long as the Jumping rating's height takes: jumpAirMs).
        // fea74ed (game/PlayerSize): the drawn body is 10 % bigger.
        XCTAssertEqual(Court.BODY_HEIGHT_M, 1.85 * PlayerSize.WORLD_SCALE)
        XCTAssertEqual(Court.BODY_HALF_WIDTH_M, 0.30 * PlayerSize.WORLD_SCALE)
        XCTAssertEqual(Court.HUMAN_LOB_GATHER_MS, 60)
        XCTAssertEqual(Court.MISSED_PASS_CARRY_MPS, 3.5)
        XCTAssertEqual(Court.HUMAN_CUT_LOB_MAX_M, 5.2)
        XCTAssertEqual(Court.HUMAN_LOB_REACTION_MS, 250)
        // fea74ed
        XCTAssertEqual(Court.SHOT_FACING_MIN_M, 0.6)
        XCTAssertEqual(Court.OFF_BALL_FRONT_COURT_M, 10.5)
        XCTAssertEqual(Court.CATCH_SHOT_SETTLE_MS, 300)
        XCTAssertEqual(Court.CATCH_SHOT_WINDOW_MS, 1600)
        XCTAssertEqual(Court.CATCH_SHOT_TAKE_CHANCE, 0.85)
        XCTAssertEqual(Court.LOB_FLOOR_CATCH_M, 1.6)
        XCTAssertEqual(Court.PERSON_PASS_LEAD_SHARE, 0.5)
        XCTAssertEqual(Court.PERSON_PASS_MAX_LEAD_M, 1.0)
        XCTAssertEqual(Court.GIVE_AND_GO_SAFE_LANE_M, 1.5)
    }
}
