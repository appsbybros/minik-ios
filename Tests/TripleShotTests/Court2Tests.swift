import XCTest
@testable import MinikTripleShot

// Area w-court2: TripleShotCourtView+Part2.swift (Kotlin TripleShotCourtView.kt 2743-5722 at Android f5bc7f9,
// spec 09-court2). The floor-metre 1-on-1 additions of f5bc7f9 (shot plans, layups, dunks, the painted 3-point line,
// the defender levels) are covered at the end of this file.
//
// Golden vectors were produced on the JVM (kotlin-stdlib 2.3.21) by a harness that copies the Kotlin formulas of
// this range verbatim (work/w-court2/harness/Court2Golden.kt, Timings.kt). Every Float is compared bit for bit.
// Values that go through dp() exist for densities 1, 2 and 3 (index 0, 1, 2); other densities skip those tests.
// The court is used unattached and unlaid-out (width = height = 0) unless stated: none of the functions under test
// needs a layout, and AndroidKitTestLoop's fake clock makes every System.nanoTime() deadline exact.
// Android 26e145b (0a6af6d): the 1-on-1 dead ball (game/OneOnOneTakeBack) is covered after resolveOneOnOneDeadBall.
final class Court2Tests: XCTestCase {
    private let T0: Int64 = 1_000_000_000_000

    override func setUp() {
        super.setUp()
        AndroidKitTestLoop.frameIntervalNanos = 16_666_667
        AndroidKitTestLoop.install(startNanos: T0)
    }

    override func tearDown() {
        AndroidKitTestLoop.uninstall()
        super.tearDown()
    }

    // MARK: - Helpers

    private func densityIndex(_ court: TripleShotCourtView) throws -> Int {
        switch court.density {
        case 1: return 0
        case 2: return 1
        case 3: return 2
        default: throw XCTSkip("golden vectors exist for densities 1, 2 and 3, not \(court.density)")
        }
    }

    private func f(_ bits: UInt32) -> Float { return Float(bitPattern: bits) }

    private func makeShotState(x: Float, y: Float, vx: Float, vy: Float) -> TripleShotPhysics.ShotState {
        return TripleShotPhysics.ShotState(
            x: x, y: y, vx: vx, vy: vy,
            startX: x, startY: y, targetX: 610, targetY: 520,
            initialVx: vx, initialVy: vy, gravity: 2000, expectedFlightSeconds: 1,
            pathMode: .NORMAL, initialCurveAccelerationX: 0
        )
    }

    // MARK: - Steal knock (Kotlin startOneOnOneStealDeflection, Android fea74ed 524804f): the seeded Random(Int) of the
    // wrapping Long seed, three draws (side, bucket, speed roll) and the knock in court metres from game/StealKnock

    private struct DeflectionCase {
        let serial0: Int64
        let ballX: UInt32, ballY: UInt32, stealerX: UInt32, stealerY: UInt32
    }

    /// The seeds and screen positions of the 8720cf8 golden cases; the comments name their buckets and the old
    /// screen-pixel speed bands (StealKnock: below 0.68 toward the stealer, below 0.83 wider, then sideways).
    private static let deflectionCases: [DeflectionCase] = [
        // bucket 0.402 (second speed band)
        DeflectionCase(serial0: 0, ballX: 0x4407_2000, ballY: 0x4497_4800, stealerX: 0x4416_0000, stealerY: 0x44A2_8000),
        // bucket 0.783 (third band)
        DeflectionCase(serial0: 1, ballX: 0x439C_6000, ballY: 0x44BA_0400, stealerX: 0x4382_0000, stealerY: 0x44C3_2000),
        // bucket 0.757 (third band), inexact decimal inputs
        DeflectionCase(serial0: 2, ballX: 0x4448_551F, ballY: 0x44A6_B666, stealerX: 0x4461_999A, stealerY: 0x44AF_5CCD),
        // bucket 0.097 (first band)
        DeflectionCase(serial0: 5, ballX: 0x43E3_8000, ballY: 0x44C8_0000, stealerX: 0x43BE_0000, stealerY: 0x44CB_C000),
        // bucket 0.691 (third band, just above 0.68)
        DeflectionCase(serial0: 9, ballX: 0x447A_0800, ballY: 0x449C_5000, stealerX: 0x446B_0000, stealerY: 0x44A1_E000),
        // bucket 0.638 (second band)
        DeflectionCase(serial0: 41, ballX: 0x42F6_E979, ballY: 0x44DE_2000, stealerX: 0x435E_0000, stealerY: 0x44E1_0000),
        // stealer on top of the ball (len clamps to 1)
        DeflectionCase(serial0: 1000, ballX: 0x4420_0000, ballY: 0x44AF_0000, stealerX: 0x4420_0000, stealerY: 0x44AF_0000),
        // bucket 0.895 and 0.954 (fourth band); ball (720.25, 1350.5), stealer (640, 1420)
        DeflectionCase(serial0: 4, ballX: 0x4434_1000, ballY: 0x44A8_D000, stealerX: 0x4420_0000, stealerY: 0x44B1_8000),
        DeflectionCase(serial0: 7, ballX: 0x4434_1000, ballY: 0x44A8_D000, stealerX: 0x4420_0000, stealerY: 0x44B1_8000)
    ]

    func testAStealKnocksTheBallFromTheDribblersHandTowardTheStealer() {
        let court = TripleShotCourtView()
        for c in Self.deflectionCases {
            for stealerHuman in [true, false] {
                court.oneOnOneEnabled = true
                court.oneOnOneLooseEventSerial = c.serial0
                court.sharedHorseBallOwner = stealerHuman ? .BOT : .HUMAN
                if stealerHuman {
                    court.playerX = f(c.stealerX)
                    court.playerFootY = f(c.stealerY)
                } else {
                    court.botX = f(c.stealerX)
                    court.botFootY = f(c.stealerY)
                }
                var states: [TripleShotCourtView.OneOnOneBallState] = []
                court.oneOnOneAutomaticBallStateListener = { states.append($0) }
                // The loose ball starts in the dribbler's hand and is knocked toward the stealer's side
                // (StealKnock.knock of the same three draws as Kotlin from the same seed).
                let start = stealerHuman ? court.botShotPresentation.held : court.humanShotPresentation.held
                let handlerFeet = court.oneOnOneFeetWorld(human: !stealerHuman)
                let stealerFeet = court.oneOnOneFeetWorld(human: stealerHuman)
                let seedBits: Int64 = (c.serial0 + 1) &* 1103515245 &+ Int64(f(c.ballX).toBits()) &* 31 &+ Int64(f(c.ballY).toBits())
                let random = KotlinRandom(seed: seedBits.toInt())
                let side: Float = random.nextBoolean() ? 1 : -1
                let bucket = random.nextFloat()
                let speedRoll = random.nextFloat()
                let knock = StealKnock.knock(ballX: start.x, ballZ: start.z, handlerX: handlerFeet.x, handlerZ: handlerFeet.z,
                                             stealerX: stealerFeet.x, stealerZ: stealerFeet.z, bucket: bucket,
                                             speedRoll: speedRoll, side: side)

                court.startOneOnOneStealDeflection(liveBall: APointF(f(c.ballX), f(c.ballY)), stealerHuman: stealerHuman)

                let label = "serial0=\(c.serial0) stealerHuman=\(stealerHuman)"
                XCTAssertEqual(court.oneOnOneLooseEventSerial, c.serial0 + 1, label)
                XCTAssertEqual(court.oneOnOneLooseBallVx, 0, label)
                XCTAssertEqual(court.oneOnOneLooseBallVy, 0, label)
                XCTAssertEqual(court.worldLooseBall?.position, start, label)
                XCTAssertEqual(court.worldLooseBall?.velocity, CourtPoint(x: knock.vx, y: knock.vy, z: knock.vz), label)
                XCTAssertEqual(court.oneOnOneLooseBallStealerHuman, stealerHuman, label)
                XCTAssertEqual(court.oneOnOneLastLooseBallStealerHuman(), stealerHuman, label)
                XCTAssertEqual(states, [.LOOSE], label)
                XCTAssertTrue(court.oneOnOneLooseBallActive, label)
                XCTAssertNil(court.sharedHorseBallOwner, label)
                XCTAssertEqual(court.oneOnOneLooseBallLastOwnerHuman, !stealerHuman, label)
                XCTAssertEqual(court.oneOnOneLooseBallClaimDelaySeconds, StealKnock.STEALER_CLAIM_DELAY_S, label)
                XCTAssertEqual(court.oneOnOneLooseBallClaimDelaySeconds, Float(0.28), label)
                XCTAssertEqual(court.oneOnOneLooseBallAgeSeconds, 0, label)
                XCTAssertEqual(court.ballX.bitPattern, c.ballX, label)
                XCTAssertEqual(court.ballY.bitPattern, c.ballY, label)
                XCTAssertTrue(court.ballVisible, label)
                XCTAssertFalse(court.botBallVisible, label)

                court.oneOnOneAutomaticBallStateListener = nil
                court.stopOneOnOneLooseBall()
            }
        }
        // A rebound (no steal) forgets the stealer.
        court.oneOnOneEnabled = true
        court.sharedHorseBallOwner = .HUMAN
        court.startOneOnOneLooseBall(x: 300, y: 1200, vx: 40, vy: -90)
        XCTAssertNil(court.oneOnOneLooseBallStealerHuman)
        XCTAssertNil(court.oneOnOneLastLooseBallStealerHuman())
        court.stopOneOnOneLooseBall()
        court.oneOnOneEnabled = false
        XCTAssertNil(court.oneOnOneLastLooseBallStealerHuman())
    }

    func testLooseBallKeepsPreviousLastOwnerWhenNobodyOwnsTheBall() {
        let court = TripleShotCourtView()
        court.oneOnOneEnabled = true
        court.sharedHorseBallOwner = .HUMAN
        court.startOneOnOneLooseBall(x: 300, y: 1200, vx: 40, vy: -90)
        XCTAssertNotNil(court.worldLooseBall, "6c38131: the rebound also lives in world metres")
        XCTAssertEqual(court.oneOnOneLooseBallLastOwnerHuman, true)
        XCTAssertEqual(court.oneOnOneLooseBallClaimDelaySeconds, Float(0.18))
        XCTAssertEqual(court.oneOnOneLooseBallVx, 40)
        XCTAssertEqual(court.oneOnOneLooseBallVy, -90)
        // Owner is now null: a second loose start keeps the last known owner (Kotlin `null -> lastOwnerHuman`).
        court.startOneOnOneLooseBall(x: 310, y: 1210, vx: 1, vy: 2, claimDelaySeconds: -1, gravityPxPerSec2: 777)
        XCTAssertEqual(court.oneOnOneLooseBallLastOwnerHuman, true)
        XCTAssertEqual(court.oneOnOneLooseBallClaimDelaySeconds, 0)
        XCTAssertEqual(court.oneOnOneLooseBallGravityPxPerSec2, 777)
        // A non-positive gravity falls back to height * 1.52 (0 for this unlaid-out view).
        court.startOneOnOneLooseBall(x: 310, y: 1210, vx: 1, vy: 2, gravityPxPerSec2: 0)
        XCTAssertEqual(court.oneOnOneLooseBallGravityPxPerSec2, Float(court.height) * 1.52)

        let start = CourtPoint(x: 1, y: 2, z: 3)
        court.startOneOnOneLooseBall(x: 310, y: 1210, vx: 1, vy: 2, worldStart: start, worldVelocity: CourtPoint(x: 0, y: 0, z: 0))
        XCTAssertEqual(court.worldLooseBall?.position, start, "an explicit world start is used as it is")

        court.stopOneOnOneLooseBall()
        XCTAssertNil(court.worldLooseBall)
        XCTAssertFalse(court.oneOnOneLooseBallActive)
        XCTAssertEqual(court.oneOnOneLooseBallVx, 0)
        XCTAssertEqual(court.oneOnOneLooseBallGravityPxPerSec2, 0)
        XCTAssertEqual(court.oneOnOneLooseBallClaimDelaySeconds, Float(0.18))
        XCTAssertEqual(court.oneOnOneLooseBallLastOwnerHuman, true)

        // Disabled 1v1: nothing happens at all.
        court.oneOnOneEnabled = false
        court.startOneOnOneLooseBall(x: 1, y: 1, vx: 1, vy: 1)
        XCTAssertFalse(court.oneOnOneLooseBallActive)
    }

    // MARK: - Hand reflection and block kick (Kotlin 4857-4901)

    private struct ReflectionCase {
        let x: Float, y: Float, vx: Float, vy: Float, handX: Float, handY: Float
        /// The collision radius is the sum of dp() of these values, added in order (Kotlin `dp(a) + dp(b)`).
        let radiusDps: [Float]
        let hit: [Bool]
        let outVx: [UInt32], outVy: [UInt32]
        let kickVx: [UInt32], kickVy: [UInt32]
    }

    private static let reflectionCases: [ReflectionCase] = [
        ReflectionCase(x: 500, y: 900, vx: 120, vy: -1400, handX: 505, handY: 930,
                       radiusDps: [12.5, 4 + 6 * 0.5],
                       hit: [false, true, true],
                       outVx: [0x42F0_0000, 0xC27A_F3A0, 0xC2A2_AEA3], outVy: [0xC4AF_0000, 0xC510_8A53, 0xC511_C5F8],
                       kickVx: [0, 0xC2BB_F055, 0xC300_3036], kickVy: [0, 0xC50C_0C13, 0xC50B_0898]),
        ReflectionCase(x: 500, y: 900, vx: -60, vy: -900, handX: 470, handY: 880,
                       radiusDps: [40],
                       hit: [true, true, true],
                       outVx: [0x4425_ABA7, 0x442E_FEB0, 0x4438_51B8], outVy: [0xC3D7_FDD1, 0xC3D2_71C8, 0xC3CC_E5C0],
                       kickVx: [0x4421_C43F, 0x4427_2FDF, 0x442C_9B7F], kickVy: [0xC3C6_04D2, 0xC3AE_7FC9, 0xC396_FAC2]),
        // Ball exactly on the hand: dist clamps to 0.5 and the normal is (0, 0).
        ReflectionCase(x: 700, y: 600, vx: 0, vy: 0, handX: 700, handY: 600,
                       radiusDps: [20],
                       hit: [true, true, true],
                       outVx: [0x4160_0000, 0x41E0_0000, 0x4228_0000], outVy: [0, 0, 0],
                       kickVx: [0x425F_E5E5, 0x42DF_E5E5, 0x4327_EC6C], kickVy: [0x419A_7C44, 0x421A_7C44, 0x4267_BA66]),
        // Ball moving away from the hand (dot >= -1): the fallback impact -0.42 * |v| is used.
        ReflectionCase(x: 700, y: 600, vx: 300, vy: 200, handX: 690, handY: 610,
                       radiusDps: [20],
                       hit: [true, true, true],
                       outVx: [0x43F7_3583, 0x4404_0DE4, 0x440C_8107], outVy: [0x41C9_E900, 0x4131_8BD0, 0xC042_E980],
                       kickVx: [0x4406_1920, 0x4419_0AA1, 0x442B_FC22], kickVy: [0x4232_32A2, 0x4246_DF38, 0x425B_8BCE])
    ]

    func testHandReflectionAndBlockKickMatchKotlin() throws {
        let court = TripleShotCourtView()
        let d = try densityIndex(court)
        let geometry = TripleShotPhysics.Geometry(
            gravityPxPerSec2: 2000, hoopCenterX: 610, hoopY: 520, leftRimX: 560, rightRimX: 660,
            rimColliderRadius: 5, backboardX: 700, backboardTopY: 400, backboardBottomY: 600, netBottomY: 640,
            netBottomLeftX: 580, netBottomRightX: 640, ballRadius: 25
        )
        for (i, c) in Self.reflectionCases.enumerated() {
            let state = makeShotState(x: c.x, y: c.y, vx: c.vx, vy: c.vy)
            state.previousX = -1
            state.previousY = -1
            var radius: Float = 0
            for (n, v) in c.radiusDps.enumerated() { radius = n == 0 ? court.dp(v: v) : radius + court.dp(v: v) }
            let hit = court.reflectBallFromDefenderHand(
                state: state, handX: c.handX, handY: c.handY, collisionRadius: radius
            )
            XCTAssertEqual(hit, c.hit[d], "case \(i)")
            XCTAssertEqual(state.vx.bitPattern, c.outVx[d], "case \(i)")
            XCTAssertEqual(state.vy.bitPattern, c.outVy[d], "case \(i)")
            if hit {
                // previousX/Y are reset so the same sub-step cannot report a false plane crossing.
                XCTAssertEqual(state.previousX, c.x, "case \(i)")
                XCTAssertEqual(state.previousY, c.y, "case \(i)")
                court.kickBlockedBallAwayFromHoop(state: state, geometry: geometry, strength: 0.72)
                XCTAssertEqual(state.vx.bitPattern, c.kickVx[d], "case \(i)")
                XCTAssertEqual(state.vy.bitPattern, c.kickVy[d], "case \(i)")
            } else {
                XCTAssertEqual(state.previousX, -1, "case \(i)")
            }
        }
    }

    // MARK: - Jump model, rating scale, body radius (Kotlin 4106-4112, 4721-4739)

    func testJumpProfileRatingScaleAndBodyRadiusMatchKotlin() throws {
        let court = TripleShotCourtView()
        let d = try densityIndex(court)
        let started: Int64 = 1_000_000_000
        let until = started + 470_000_000
        let offsets: [(Int64, [UInt32])] = [
            (0, [0, 0, 0]),
            (117_500_000, [0x4198_BC2D, 0x4218_BC2D, 0x4265_1A44]),
            (235_000_000, [0x41D8_0000, 0x4258_0000, 0x42A2_0000]),
            (352_500_000, [0x4198_BC2D, 0x4218_BC2D, 0x4265_1A44]),
            (469_999_999, [0x276E_4304, 0x27EE_4304, 0x2832_B243]),
            (470_000_000, [0, 0, 0])
        ]
        for (k, expected) in offsets {
            XCTAssertEqual(
                court.oneOnOneJumpOffsetPx(now: started + k, started: started, until: until).bitPattern,
                expected[d],
                "now = started + \(k)"
            )
        }
        XCTAssertEqual(court.oneOnOneJumpOffsetPx(now: started, started: 0, until: until), 0)       // never started
        XCTAssertEqual(court.oneOnOneJumpOffsetPx(now: started, started: until, until: until), 0)   // empty window
        XCTAssertEqual(court.oneOnOneJumpOffsetPx(now: until + 1, started: started, until: until), 0)

        // Android 6b21d6b (d01feaf): the rating scale is PlayerBody.jumpScale, the Jumping rating's real vertical jump against
        // a Jumping-75 jump (bits printed by the 6b21d6b Kotlin of game/PlayerBody on the JVM).
        let scales: [(Int, UInt32)] = [
            (-10, 0x3F03_DC79), (0, 0x3F03_DC79), (25, 0x3F03_DC79), (40, 0x3F03_DC79), (49, 0x3F0C_11D0),
            (50, 0x3F0D_FEB8), (51, 0x3F10_1F83), (65, 0x3F43_3284), (75, 0x3F80_0000), (80, 0x3F93_0037),
            (95, 0x3FDB_343A), (100, 0x3FF8_56B0), (140, 0x3FF8_56B0)
        ]
        for (rating, expected) in scales {
            XCTAssertEqual(court.oneOnOneJumpRatingScale(rating: rating).bitPattern, expected, "rating \(rating)")
        }

        // The physical jump composes profile * multiplier * rating scale (Kotlin 4721-4727).
        court.oneOnOneHumanJumpStartedAtNanos = started
        court.oneOnOneHumanJumpUntilNanos = until
        court.oneOnOneHumanJumpHeightMultiplier = 2.34
        court.oneOnOneHumanJumpRating = 75
        XCTAssertEqual(
            court.oneOnOneHumanJumpOffsetPx(now: started + 117_500_000).bitPattern,
            (court.oneOnOneJumpOffsetPx(now: started + 117_500_000, started: started, until: until) * Float(2.34) *
                court.oneOnOneJumpRatingScale(rating: 75)).bitPattern
        )
        court.oneOnOneBotJumpStartedAtNanos = started
        court.oneOnOneBotJumpUntilNanos = until
        court.oneOnOneBotJumpHeightMultiplier = 5.20
        court.oneOnOneBotJumpRating = 0
        XCTAssertEqual(
            court.oneOnOneBotJumpOffsetPx(now: started + 235_000_000).bitPattern,
            (court.oneOnOneJumpOffsetPx(now: started + 235_000_000, started: started, until: until) * Float(5.20) *
                court.oneOnOneJumpRatingScale(rating: 0)).bitPattern
        )

        let radii: [(Int, Int, Int, UInt32)] = [
            (50, 50, 50, 0x41D2_0000), (0, 0, 0, 0x41B0_0000), (100, 100, 100, 0x41F4_0000),
            (90, 70, 85, 0x41E9_52F2), (30, 60, 20, 0x41C6_2B02)
        ]
        for (height, strength, weight, expected) in radii {
            court.oneOnOneHumanHeightRating = height
            court.oneOnOneHumanStrengthRating = strength
            court.oneOnOneHumanWeightRating = weight
            court.oneOnOneBotHeightRating = height
            court.oneOnOneBotStrengthRating = strength
            court.oneOnOneBotWeightRating = weight
            XCTAssertEqual(court.oneOnOneBodyRadiusDp(human: true).bitPattern, expected, "human \(height)/\(strength)/\(weight)")
            XCTAssertEqual(court.oneOnOneBodyRadiusDp(human: false).bitPattern, expected, "bot \(height)/\(strength)/\(weight)")
        }
    }

    // MARK: - Rebound candidates (Kotlin 4587-4639); unlaid-out view, so oneOnOneBoxOutOwner() == null

    /// Android 6c38131 (1ddda77): the candidate is the world loose ball against the feet's world point: no candidate
    /// above 1.45 m (2.1 m + the jump while jumping), beyond 0.85 m horizontally or younger than 0.12 s; the score is
    /// horizontal / 0.85 minus 0.04 while jumping. The cases put the ball exactly on the feet (horizontal 0), so the
    /// scores are exact, or clearly inside / outside the limits. Android 6b21d6b (d01feaf): both reaches are for a
    /// 1.73 m player and grow or shrink with the real height (PlayerBody.forHeight): 1.45 m * 1.28 / 1.73 = 1.07 m.
    func testReboundCandidateUsesTheWorldBallAndFeet() {
        let court = TripleShotCourtView()
        court.layout(0, 0, 1080, 2400)
        court.oneOnOneEnabled = true
        court.oneOnOneLooseBallActive = true
        XCTAssertNil(court.oneOnOneBoxOutOwner())
        let now: Int64 = 1_000_000_000_000
        for human in [true, false] {
            if human { court.playerX = 500; court.playerFootY = 1500 } else { court.botX = 500; court.botFootY = 1500 }
            court.oneOnOneHumanJumpUntilNanos = 0
            court.oneOnOneBotJumpUntilNanos = 0
            let foot = court.worldGround(x: 500, y: 1500)
            func place(_ dx: Float, _ y: Float, age: Float) {
                court.worldLooseBall = TripleShotLooseBall(start: CourtPoint(x: foot.x + dx, y: y, z: foot.z),
                                                           velocity: CourtPoint(x: 0, y: 0, z: 0))
                court.oneOnOneLooseBallAgeSeconds = age
            }
            let label = "human=\(human)"
            court.worldLooseBall = nil
            XCTAssertNil(court.oneOnOneReboundCandidate(human: human, now: now), "no world ball: \(label)")
            place(0, TripleShotLooseBall.RADIUS, age: 0.5)
            let onFeet = court.oneOnOneReboundCandidate(human: human, now: now)
            XCTAssertEqual(onFeet?.score, 0, label)
            XCTAssertEqual(onFeet?.human, human, label)
            place(0, TripleShotLooseBall.RADIUS, age: 0.10)
            XCTAssertNil(court.oneOnOneReboundCandidate(human: human, now: now), "younger than 0.12 s: \(label)")
            place(0.9, TripleShotLooseBall.RADIUS, age: 0.5)
            XCTAssertNil(court.oneOnOneReboundCandidate(human: human, now: now), "0.9 m away: \(label)")
            place(0.425, TripleShotLooseBall.RADIUS, age: 0.5)
            XCTAssertEqual(court.oneOnOneReboundCandidate(human: human, now: now)?.score ?? -1, 0.5, accuracy: 0.0005, label)
            place(0, 1.6, age: 0.5)
            XCTAssertNil(court.oneOnOneReboundCandidate(human: human, now: now), "1.6 m without a jump: \(label)")
            // Jumping: the reach rises to 2.1 m (+ the jump) and the score drops by 0.04.
            if human {
                court.oneOnOneHumanJumpStartedAtNanos = now - 100_000_000
                court.oneOnOneHumanJumpUntilNanos = now + 300_000_000
            } else {
                court.oneOnOneBotJumpStartedAtNanos = now - 100_000_000
                court.oneOnOneBotJumpUntilNanos = now + 300_000_000
            }
            XCTAssertEqual(court.oneOnOneReboundCandidate(human: human, now: now)?.score, -Float(0.04), label)
            // Standing, a 1.28 m player reaches 1.07 m; a 1.73 m one 1.45 m (game/PlayerBody.forHeight).
            court.oneOnOneHumanJumpUntilNanos = 0
            court.oneOnOneBotJumpUntilNanos = 0
            place(0, 1.3, age: 0.5)
            XCTAssertEqual(court.oneOnOneReboundCandidate(human: human, now: now)?.score, 0, "1.3 m, 1.73 m tall: \(label)")
            if human { court.oneOnOneHumanHeightM = 1.28 } else { court.oneOnOneBotHeightM = 1.28 }
            XCTAssertNil(court.oneOnOneReboundCandidate(human: human, now: now), "1.3 m, 1.28 m tall: \(label)")
            place(0, 1.0, age: 0.5)
            XCTAssertEqual(court.oneOnOneReboundCandidate(human: human, now: now)?.score, 0, "1.0 m, 1.28 m tall: \(label)")
            court.oneOnOneHumanHeightM = PlayerBody.REFERENCE_HEIGHT_M
            court.oneOnOneBotHeightM = PlayerBody.REFERENCE_HEIGHT_M
        }
        court.oneOnOneHumanJumpUntilNanos = 0
        court.oneOnOneBotJumpUntilNanos = 0
    }

    /// Android fea74ed (524804f): after a steal knock the player who lost the dribble may take the ball only after
    /// StealKnock.STRIPPED_CLAIM_DELAY_S; the stealer after STEALER_CLAIM_DELAY_S; a rebound has no such wait.
    func testAfterAStealTheDribblerWhoLostTheBallReactsLater() {
        let court = TripleShotCourtView()
        court.layout(0, 0, 1080, 2400)
        court.oneOnOneEnabled = true
        court.oneOnOneLooseBallActive = true
        let now: Int64 = 1_000_000_000_000
        court.oneOnOneHumanJumpUntilNanos = 0
        court.oneOnOneBotJumpUntilNanos = 0
        court.playerX = 500; court.playerFootY = 1500
        court.botX = 500; court.botFootY = 1500
        let foot = court.worldGround(x: 500, y: 1500)
        court.worldLooseBall = TripleShotLooseBall(start: CourtPoint(x: foot.x, y: TripleShotLooseBall.RADIUS, z: foot.z),
                                                   velocity: CourtPoint(x: 0, y: 0, z: 0))
        // The bot knocked it out of the person's dribble.
        court.oneOnOneLooseBallStealerHuman = false
        court.oneOnOneLooseBallAgeSeconds = 0.3
        XCTAssertNotNil(court.oneOnOneReboundCandidate(human: false, now: now), "the stealer may take it after 0.28 s")
        XCTAssertNil(court.oneOnOneReboundCandidate(human: true, now: now), "the stripped dribbler waits 0.6 s")
        court.oneOnOneLooseBallAgeSeconds = 0.6
        XCTAssertNotNil(court.oneOnOneReboundCandidate(human: true, now: now))
        // The person knocked it out of the bot's dribble.
        court.oneOnOneLooseBallStealerHuman = true
        court.oneOnOneLooseBallAgeSeconds = 0.3
        XCTAssertNotNil(court.oneOnOneReboundCandidate(human: true, now: now))
        XCTAssertNil(court.oneOnOneReboundCandidate(human: false, now: now))
        // A rebound: both may take it.
        court.oneOnOneLooseBallStealerHuman = nil
        XCTAssertNotNil(court.oneOnOneReboundCandidate(human: true, now: now))
        XCTAssertNotNil(court.oneOnOneReboundCandidate(human: false, now: now))
        // The grab radius is StealKnock's 0.85 m.
        XCTAssertEqual(StealKnock.GRAB_RADIUS_M, 0.85)
    }

    // MARK: - Rebound race, dead ball (Kotlin 4505-4585)

    func testReboundRaceTieGoesToTheHumanAndBotWinsWhenOnlyItReaches() {
        let court = TripleShotCourtView()
        // 6c38131: candidates come from the world loose ball, so the court needs its background transform.
        court.layout(0, 0, 1080, 2400)
        court.oneOnOneEnabled = true
        court.botEnabled = true
        var states: [TripleShotCourtView.OneOnOneBallState] = []
        court.oneOnOneAutomaticBallStateListener = { states.append($0) }

        func makeLoose(age: Float) {
            court.sharedHorseBallOwner = nil
            court.oneOnOneLooseBallActive = true
            court.oneOnOneLooseBallAgeSeconds = age
            court.oneOnOneLooseBallClaimDelaySeconds = 0.18
            court.ballX = 520
            court.ballY = 1470
            // The world ball lies on the floor at the (500, 1500) feet.
            let foot = court.worldGround(x: 500, y: 1500)
            court.worldLooseBall = TripleShotLooseBall(start: CourtPoint(x: foot.x, y: TripleShotLooseBall.RADIUS, z: foot.z),
                                                       velocity: CourtPoint(x: 0, y: 0, z: 0))
        }

        // Before the claim delay nobody may pick the ball up.
        court.playerX = 500
        court.playerFootY = 1500
        court.botX = 500
        court.botFootY = 1500
        makeLoose(age: 0.10)
        court.resolveOneOnOneLooseBallPossession(now: ASystem.nanoTime())
        XCTAssertTrue(court.oneOnOneLooseBallActive)
        XCTAssertEqual(states, [])

        // Identical feet, identical ratings: equal scores, the human wins the tie (`human.score <= bot.score`).
        makeLoose(age: 0.5)
        court.resolveOneOnOneLooseBallPossession(now: ASystem.nanoTime())
        XCTAssertFalse(court.oneOnOneLooseBallActive)
        XCTAssertEqual(court.sharedHorseBallOwner, .HUMAN)
        XCTAssertEqual(states, [.HUMAN])
        XCTAssertEqual(
            court.oneOnOneHumanStealProtectedUntilNanos,
            ASystem.nanoTime() + TripleShotCourtView.ONE_ON_ONE_STEAL_AFTER_PICKUP_PROTECTION_MS * 1_000_000
        )
        XCTAssertEqual(court.oneOnOneHumanLastMoveNanos, ASystem.nanoTime())

        // Only the bot reaches.
        states.removeAll()
        court.playerX = 100
        court.playerFootY = 1500
        court.botX = 500
        court.botFootY = 1500
        makeLoose(age: 0.5)
        court.resolveOneOnOneLooseBallPossession(now: ASystem.nanoTime())
        XCTAssertFalse(court.oneOnOneLooseBallActive)
        XCTAssertEqual(court.sharedHorseBallOwner, .BOT)
        XCTAssertEqual(states, [.BOT])
        XCTAssertEqual(
            court.oneOnOneBotStealProtectedUntilNanos,
            ASystem.nanoTime() + TripleShotCourtView.ONE_ON_ONE_STEAL_AFTER_PICKUP_PROTECTION_MS * 1_000_000
        )

        // Nobody reaches: the ball stays live, no teleport.
        states.removeAll()
        court.playerX = 100
        court.botX = 1000
        makeLoose(age: 0.5)
        court.resolveOneOnOneLooseBallPossession(now: ASystem.nanoTime())
        XCTAssertTrue(court.oneOnOneLooseBallActive)
        XCTAssertEqual(states, [])
    }

    func testDeadBallGoesToTheTeamThatDidNotTouchItLast() {
        let court = TripleShotCourtView()
        court.oneOnOneEnabled = true
        var states: [TripleShotCourtView.OneOnOneBallState] = []
        court.oneOnOneAutomaticBallStateListener = { states.append($0) }
        for (lastOwnerHuman, expected) in [(true, TripleShotCourtView.OneOnOneBallState.DEAD_BOT),
                                           (false, .DEAD_HUMAN)] as [(Bool?, TripleShotCourtView.OneOnOneBallState)] {
            states.removeAll()
            court.oneOnOneLooseBallActive = true
            court.oneOnOneLooseBallLastOwnerHuman = lastOwnerHuman
            court.ballVisible = true
            court.botBallVisible = true
            court.resolveOneOnOneDeadBall()
            XCTAssertEqual(states, [expected])
            XCTAssertFalse(court.oneOnOneLooseBallActive)
            XCTAssertNil(court.sharedHorseBallOwner)
            XCTAssertFalse(court.ballVisible)
            XCTAssertFalse(court.botBallVisible)
            XCTAssertEqual(court.oneOnOneLooseBallLastOwnerHuman, lastOwnerHuman)
        }
        // An unknown last owner also restarts with the human (Kotlin `null -> DEAD_HUMAN`).
        states.removeAll()
        court.oneOnOneLooseBallActive = true
        court.oneOnOneLooseBallLastOwnerHuman = nil
        court.resolveOneOnOneDeadBall()
        XCTAssertEqual(states, [.DEAD_HUMAN])
        // Not loose: no event.
        states.removeAll()
        court.resolveOneOnOneDeadBall()
        XCTAssertEqual(states, [])
    }

    /// Android 26e145b (0a6af6d, game/OneOnOneTakeBack): the ball that went out rolls on as the dead ball and stays
    /// drawn until a player takes it back; a hand-off clears it, and outside 1-on-1 there is none.
    func testAnOutOfBoundsBallRollsOnAsTheDeadBall() {
        let court = TripleShotCourtView()
        court.layout(0, 0, 1080, 2340)
        court.setOneOnOneEnabled(enabled: true)
        let loose = TripleShotLooseBall(start: CourtPoint(x: 8, y: TripleShotLooseBall.RADIUS, z: 2),
                                        velocity: CourtPoint(x: 1.5, y: 0, z: 0))
        court.oneOnOneLooseBallActive = true
        court.oneOnOneLooseBallLastOwnerHuman = true
        court.worldLooseBall = loose
        court.resolveOneOnOneDeadBall()
        XCTAssertFalse(court.oneOnOneLooseBallActive)
        XCTAssertNil(court.worldLooseBall)
        XCTAssertTrue(court.oneOnOneDeadBall === loose, "the same ball rolls on")
        XCTAssertFalse(court.oneOnOneDeadBallRestLogged)
        XCTAssertEqual(court.oneOnOneDeadBallAgeS, 0)
        XCTAssertFalse(court.ballVisible)
        XCTAssertFalse(court.botBallVisible)
        // Whoever gets the ball has it in his hands: the dead ball is gone.
        court.oneOnOneGiveBallToHuman()
        XCTAssertNil(court.oneOnOneDeadBall)
        // Not from a point that is not a number; a speed that is not a number falls straight down; never below the floor.
        court.startOneOnOneDeadBall(start: CourtPoint(x: Float.nan, y: 1, z: 0), velocity: CourtPoint(x: 0, y: 0, z: 0),
                                    reason: "test")
        XCTAssertNil(court.oneOnOneDeadBall)
        court.startOneOnOneDeadBall(start: CourtPoint(x: 0, y: 0.01, z: 0), velocity: CourtPoint(x: Float.infinity, y: 0, z: 0),
                                    reason: "test")
        XCTAssertEqual(court.oneOnOneDeadBall?.velocity, CourtPoint(x: 0, y: -1, z: 0))
        XCTAssertEqual(court.oneOnOneDeadBall?.position.y, ReboundPhysics.BALL_RADIUS)
        court.clearOneOnOneDeadBall()
        XCTAssertNil(court.oneOnOneDeadBall)
        // Outside 1-on-1 there is no dead ball.
        court.oneOnOneEnabled = false
        court.startOneOnOneDeadBall(start: CourtPoint(x: 0, y: 1, z: 0), velocity: CourtPoint(x: 0, y: 0, z: 0), reason: "test")
        XCTAssertNil(court.oneOnOneDeadBall)
    }

    /// Android 26e145b (0a6af6d, game/OneOnOneTakeBack): after a basket the ball stays on the floor; at the check the
    /// player who gets the ball walks to it, picks it up and dribbles it out to his check spot, and the check goes on
    /// once both players are there.
    func testTheDeadBallIsTakenBackBeforeTheCheck() {
        let court = TripleShotCourtView()
        court.layout(0, 0, 1080, 2340)
        court.setOneOnOneEnabled(enabled: true)
        let hoop = court.worldHoop()
        court.startOneOnOneDeadBall(start: CourtPoint(x: hoop.x + 1.5, y: ReboundPhysics.BALL_RADIUS, z: hoop.z + 1.2),
                                    velocity: CourtPoint(x: 0, y: 0, z: 0), reason: "test")
        XCTAssertNotNil(court.oneOnOneDeadBall)
        var ended = 0
        court.resetOneOnOneCheckPositions(humanOffense: true, animate: true, onEnd: { ended += 1 })
        XCTAssertEqual(ended, 0, "the players walk first")
        XCTAssertNotNil(court.oneOnOneDeadBall, "still on the floor until he gets there")
        AndroidKitTestLoop.advance(millis: 15_000)
        XCTAssertEqual(ended, 1)
        XCTAssertNil(court.oneOnOneDeadBall, "picked up")
        XCTAssertEqual(court.sharedHorseBallOwner, TripleShotCourtView.SharedBallOwner.HUMAN)
        let check = court.sourcePointToView(sourceX: 430, sourceY: 1240)
        XCTAssertEqual(court.playerX, check.x, accuracy: 0.01)
        XCTAssertEqual(court.playerFootY, check.y, accuracy: 0.01)
    }

    // MARK: - Move timings (Kotlin 3457-3563, 3680-3759): exact ms from the JVM

    private struct TimingSet {
        let humanBallHandling: Int, humanOffense: Int, botAgility: Int, botDefense: Int
        let crossoverWindowMs: Int64, crossoverStunMs: Int64, hesitationMs: Int64
        let spinWindowMs: Int64, spinStunMs: Int64, escapeDelayMs: Int64
    }

    private static let timingSets: [TimingSet] = [
        TimingSet(humanBallHandling: 50, humanOffense: 50, botAgility: 50, botDefense: 50,
                  crossoverWindowMs: 415, crossoverStunMs: 425, hesitationMs: 315,
                  spinWindowMs: 520, spinStunMs: 610, escapeDelayMs: 260),
        TimingSet(humanBallHandling: 92, humanOffense: 80, botAgility: 40, botDefense: 35,
                  crossoverWindowMs: 535, crossoverStunMs: 659, hesitationMs: 420,
                  spinWindowMs: 578, spinStunMs: 717, escapeDelayMs: 348),
        TimingSet(humanBallHandling: 20, humanOffense: 30, botAgility: 95, botDefense: 90,
                  crossoverWindowMs: 306, crossoverStunMs: 198, hesitationMs: 240,
                  spinWindowMs: 442, spinStunMs: 467, escapeDelayMs: 140),
        TimingSet(humanBallHandling: 100, humanOffense: 100, botAgility: 0, botDefense: 0,
                  crossoverWindowMs: 560, crossoverStunMs: 720, hesitationMs: 440,
                  spinWindowMs: 598, spinStunMs: 753, escapeDelayMs: 383)
    ]

    func testCrossoverHesitationSpinAndEscapeTimingsMatchKotlin() {
        for set in Self.timingSets {
            let court = TripleShotCourtView()
            court.oneOnOneEnabled = true
            court.botEnabled = true
            court.sharedHorseBallOwner = .HUMAN
            court.shotGuidesVisible = false
            court.oneOnOneHumanBallHandlingRating = set.humanBallHandling
            court.oneOnOneHumanAgilityRating = set.humanBallHandling
            court.oneOnOneHumanOffenseRating = set.humanOffense
            court.oneOnOneBotAgilityRating = set.botAgility
            court.oneOnOneBotDefenseRating = set.botDefense
            let label = "ratings \(set.humanBallHandling)/\(set.humanOffense)/\(set.botAgility)/\(set.botDefense)"
            let now = ASystem.nanoTime()

            court.oneOnOneHumanCrossover(directionSign: -1)
            XCTAssertEqual(court.oneOnOneHumanCrossoverUntilNanos, now + set.crossoverWindowMs * 1_000_000, label)
            XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, now + set.crossoverStunMs * 1_000_000, label)
            XCTAssertEqual(court.humanCrossAt, now, label)
            XCTAssertEqual(court.humanCrossFrom, 1, label)
            XCTAssertEqual(court.humanDribbleHandSign, -1, label)
            XCTAssertEqual(court.humanWalkingDribbleHandSign, -1, label)
            XCTAssertFalse(court.humanCrossBehind, "the first crossover is in front: \(label)")
            XCTAssertTrue(court.humanWalkingBallPassInFront, label)
            // Android 2ba5512 (856864a): the world ball goes from the old hand through the floor, starting now.
            XCTAssertEqual(court.humanVisualCrossAtMs, now / 1_000_000, label)
            XCTAssertEqual(court.humanVisualCrossFrom, 1, label)
            XCTAssertFalse(court.humanVisualCrossBehind, label)

            // Hesitation merges with max(); crossover overwrites (a shorter stun can shorten a longer one).
            court.oneOnOneBotReactionLockedUntilNanos = 0
            court.oneOnOneHumanHesitation()
            XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, now + set.hesitationMs * 1_000_000, label)
            court.oneOnOneBotReactionLockedUntilNanos = now + 10_000_000_000
            court.oneOnOneHumanHesitation()
            XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, now + 10_000_000_000, label)
            court.oneOnOneHumanCrossover(directionSign: 1)
            XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, now + set.crossoverStunMs * 1_000_000, label)
            XCTAssertEqual(court.humanCrossFrom, -1, label)
            XCTAssertEqual(court.humanDribbleHandSign, 1, label)
            XCTAssertTrue(court.humanCrossBehind, "a repeat within 2.2 s goes behind the back: \(label)")
            XCTAssertFalse(court.humanWalkingBallPassInFront, label)
            XCTAssertEqual(court.humanVisualCrossFrom, -1, label)
            XCTAssertTrue(court.humanVisualCrossBehind, "the behind-the-back switch passes behind the body: \(label)")
            let lockBeforeSpin = court.oneOnOneBotReactionLockedUntilNanos

            // Contact spin (bodies touching).
            court.oneOnOneHumanCrossoverUntilNanos = 0
            court.playerX = 500
            court.playerFootY = 1500
            // Android b0a04a9 (c7c30ae): the bodies touch at their contact distance on the floor, in world metres.
            let feet = court.oneOnOneFeetWorld(human: true)
            court.setOneOnOneFeetWorld(human: false, x: feet.x + court.oneOnOneContactDistanceM(), z: feet.z)
            XCTAssertTrue(court.isOneOnOneHumanInBodyContact(), label)
            XCTAssertTrue(court.oneOnOneHumanSpin(directionSign: -1), label)
            // 6c38131: the spin is a BasketballMoves.SpinSeries draw (Random.Default). A success opens the spin window
            // and locks the defender for 1000-2000 ms; a failure opens no window and leaves the lock as it was.
            // (spinStunMs is the dd722e5 stun, no longer used.)
            if court.oneOnOneHumanCrossoverUntilNanos == now {
                XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, lockBeforeSpin, label)
            } else {
                XCTAssertEqual(court.oneOnOneHumanCrossoverUntilNanos, now + set.spinWindowMs * 1_000_000, label)
                XCTAssertGreaterThanOrEqual(court.oneOnOneBotReactionLockedUntilNanos, now + 1000 * 1_000_000, label)
                XCTAssertLessThanOrEqual(court.oneOnOneBotReactionLockedUntilNanos, now + 2000 * 1_000_000, label)
            }
            XCTAssertEqual(court.humanSpinAt, now, label)
            XCTAssertEqual(court.humanCrossAt, now, label)
            XCTAssertEqual(court.humanDribbleHandSign, -1, label)
            // 2ba5512: the spin pulls the ball round in front of the body (a switch that is not behind the back).
            XCTAssertEqual(court.humanVisualCrossFrom, 1, label)
            XCTAssertFalse(court.humanVisualCrossBehind, label)
            court.playerMoveAnimator?.cancel()

            // Shot escape while aiming (side step: 1.34 jump over 430 ms).
            court.shotGuidesVisible = true
            court.oneOnOneBotContestActive = true
            court.botPullBack = 0.62
            XCTAssertTrue(court.oneOnOneHumanShotEscape(move: .SIDE_LEFT), label)
            XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, now + set.escapeDelayMs * 1_000_000, label)
            XCTAssertEqual(court.oneOnOneHumanJumpStartedAtNanos, now, label)
            XCTAssertEqual(court.oneOnOneHumanJumpUntilNanos, now + 430 * 1_000_000, label)
            XCTAssertEqual(court.oneOnOneHumanJumpHeightMultiplier, Float(1.34), label)
            XCTAssertFalse(court.oneOnOneBotContestActive, label)
            XCTAssertEqual(court.botPullBack, 0, label)
            XCTAssertEqual(court.horseHumanStation?.id, "ONE_ON_ONE_ESCAPE", label)
            XCTAssertEqual(court.horseHumanStation?.zone, "one_on_one", label)
        }
    }

    /// RefinementTest.humanDriveFinishesAndSpinHaveRealMotion (spin half): the spin starts at the current feet
    /// (the synchronous fraction-0 update does not move the body) and has moved the body after 230 ms.
    /// Android 2ba5512 (856864a): the 1-on-1 world ball bounces from the hand, counted from when the player got the ball
    /// or from the end of the last hand switch, and standing with a live dribble is a stationary dribble. Android
    /// 6b21d6b (30884dd): the bounce runs on the player's own DribbleClock (600 ms standing, faster when running),
    /// advanced every frame; a frame gap of more than 250 ms holds the phase (DribbleClock.MAX_GAP_MS), so the test
    /// steps the clock in 100 ms frames.
    func testOneOnOneWorldBallStartsEachBounceInTheHand() {
        let court = TripleShotCourtView()
        court.layout(0, 0, 1080, 2400)
        court.oneOnOneEnabled = true
        court.botEnabled = true
        court.shotGuidesVisible = false
        court.sharedHorseBallOwner = .BOT
        court.giveSharedHorseBallToHuman()
        let gotBallMs = T0 / 1_000_000
        XCTAssertEqual(court.humanBallSinceMs, gotBallMs)
        court.cancelHumanIdleDribble()
        XCTAssertEqual(court.currentHumanMotion(), .DRIBBLE, "standing with a live 1-on-1 dribble")
        var state = court.stableSoloState(raw: court.humanRendererState(), human: true)
        XCTAssertEqual(state.dribblePhase01, 0, "in the hand when the ball arrives")
        XCTAssertEqual(state.dribbleSpeedMps, 0, "standing")
        XCTAssertEqual(state.crossoverProgress, 1, "no hand switch on its way")
        for _ in 0..<3 {
            AndroidKitTestLoop.advance(millis: 100)
            state = court.stableSoloState(raw: court.humanRendererState(), human: true)
        }
        // JVM (6b21d6b DribbleClock): 0.16666667, 0.33333334, 0.5 after three 100 ms frames standing.
        XCTAssertEqual(state.dribblePhase01, 0.5, accuracy: 1e-6, "on the floor half a bounce later")
        // Getting the ball again while holding it does not restart the bounce.
        court.giveSharedHorseBallToHuman()
        XCTAssertEqual(court.humanBallSinceMs, gotBallMs)
        court.cancelHumanIdleDribble()
        // A hand switch: the next bounce starts in the other hand when the switch ends (420 ms later).
        court.humanSwitchHands(from: 1, behind: false)
        let switchMs = ASystem.nanoTime() / 1_000_000
        XCTAssertEqual(court.humanVisualCrossAtMs, switchMs)
        state = court.stableSoloState(raw: court.humanRendererState(), human: true)
        XCTAssertEqual(state.crossoverProgress, 0)
        XCTAssertEqual(state.crossoverFrom, 1)
        AndroidKitTestLoop.advance(millis: 420)
        state = court.stableSoloState(raw: court.humanRendererState(), human: true)
        XCTAssertEqual(state.crossoverProgress, 1)
        XCTAssertEqual(state.dribblePhase01, 0, "back in the hand at the end of the switch")
        // Outside 1-on-1 the renderer keeps its own phase and the old 420 ms crossover clock.
        court.oneOnOneEnabled = false
        XCTAssertEqual(court.currentHumanMotion(), .IDLE)
    }

    func testSpinStartsInPlaceAndMovesTheBodyWithin230Ms() {
        let court = TripleShotCourtView()
        court.oneOnOneEnabled = true
        court.botEnabled = true
        court.sharedHorseBallOwner = .HUMAN
        court.shotGuidesVisible = false
        court.playerX = 500
        court.playerFootY = 1500
        // Android b0a04a9 (c7c30ae): in contact at the bodies' contact distance on the floor (world metres).
        let feet = court.oneOnOneFeetWorld(human: true)
        court.setOneOnOneFeetWorld(human: false, x: feet.x + court.oneOnOneContactDistanceM(), z: feet.z)
        let startX = court.playerX
        let startY = court.playerFootY

        XCTAssertTrue(court.oneOnOneHumanSpin(directionSign: -1))
        XCTAssertEqual(court.playerX, startX, accuracy: 0.1)
        XCTAssertEqual(court.playerFootY, startY, accuracy: 0.1)
        XCTAssertTrue(court.playerMoveAnimator?.isRunning == true)

        AndroidKitTestLoop.advance(millis: 230)
        XCTAssertGreaterThan(abs(court.playerX - startX) + abs(court.playerFootY - startY), 1)

        AndroidKitTestLoop.advance(millis: 400)
        XCTAssertFalse(court.playerMoveAnimator?.isRunning == true)
    }

    /// Android b0a04a9 (c7c30ae): 1-on-1 bodies are judged on the floor in world metres by real height and build
    /// (game/PlayerBody.contactRadiusM); in contact up to 1.04 of the contact distance; the push keeps the feet that far
    /// apart, the person moving his share of the overlap.
    func testOneOnOneBodyContactIsInFloorMetres() {
        let court = TripleShotCourtView()
        court.oneOnOneEnabled = true
        court.botEnabled = true
        court.oneOnOneHumanHeightM = 1.28
        court.oneOnOneBotHeightM = 1.84
        court.oneOnOneHumanStrengthRating = 40
        court.oneOnOneHumanWeightRating = 30
        court.oneOnOneBotStrengthRating = 80
        court.oneOnOneBotWeightRating = 90
        let contact = PlayerBody.contactRadiusM(heightM: 1.28, strength: 40, weight: 30) +
            PlayerBody.contactRadiusM(heightM: 1.84, strength: 80, weight: 90)
        XCTAssertEqual(court.oneOnOneContactDistanceM(), contact)
        // The person 4 m in front of the basket, well inside the 1-on-1 floor (no clamp moves the feet).
        let hoop = court.worldHoop()
        court.setOneOnOneFeetWorld(human: true, x: hoop.x, z: hoop.z + 4)
        let feet = court.oneOnOneFeetWorld(human: true)
        court.setOneOnOneFeetWorld(human: false, x: feet.x + contact * 1.03, z: feet.z)
        XCTAssertTrue(court.isOneOnOneHumanInBodyContact())
        court.setOneOnOneFeetWorld(human: false, x: feet.x + contact * 1.05, z: feet.z)
        XCTAssertFalse(court.isOneOnOneHumanInBodyContact())
        // Overlapping feet are pushed apart to the contact distance, the person moving 0.3 of the overlap.
        court.setOneOnOneFeetWorld(human: false, x: feet.x + contact * 0.5, z: feet.z)
        court.separateOneOnOneBodies(minDistanceM: contact, humanShare: 0.3, fallbackX: -1)
        let me = court.oneOnOneFeetWorld(human: true)
        let bot = court.oneOnOneFeetWorld(human: false)
        XCTAssertEqual(khypot(me.x - bot.x, me.z - bot.z), contact, accuracy: 0.002)
        XCTAssertEqual(me.x, feet.x - contact * 0.5 * 0.3, accuracy: 0.002)
    }

    func testSpinNeedsBodyContactAndNoAim() {
        let court = TripleShotCourtView()
        court.oneOnOneEnabled = true
        court.botEnabled = true
        court.sharedHorseBallOwner = .HUMAN
        court.playerX = 500
        court.playerFootY = 1500
        court.botX = 900
        court.botFootY = 1500
        XCTAssertFalse(court.oneOnOneHumanSpin(directionSign: 1))
        XCTAssertNil(court.playerMoveAnimator)
        court.botX = 510
        court.shotGuidesVisible = true
        XCTAssertFalse(court.oneOnOneHumanSpin(directionSign: 1))
        XCTAssertNil(court.playerMoveAnimator)
    }

    // MARK: - Pump fake, contest permission, held motion (Kotlin 2829-2866, 3436-3452)

    func testPumpFakeCycleStunsABitingDefender() {
        let court = TripleShotCourtView()
        court.oneOnOneEnabled = true
        court.sharedHorseBallOwner = .HUMAN
        court.shotGuidesVisible = true
        court.pullBack = 0.7
        court.oneOnOneBotContestActive = true
        court.botPullBack = 0.62
        let now = ASystem.nanoTime()
        court.oneOnOnePumpFakeCycle()
        XCTAssertEqual(court.pullBack, Float(0.02))
        XCTAssertFalse(court.oneOnOneBotContestActive)
        XCTAssertEqual(court.botPullBack, 0)
        XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, now + 620 * 1_000_000)
        XCTAssertEqual(court.oneOnOneBotContestRecoveryUntilNanos, court.oneOnOneBotReactionLockedUntilNanos)

        // Not biting: only the pose drops, no stun.
        court.oneOnOneBotReactionLockedUntilNanos = 0
        court.oneOnOneBotContestRecoveryUntilNanos = 0
        court.pullBack = 0.7
        court.oneOnOnePumpFakeCycle()
        XCTAssertEqual(court.pullBack, Float(0.02))
        XCTAssertEqual(court.oneOnOneBotReactionLockedUntilNanos, 0)

        // Guides hidden: nothing.
        court.shotGuidesVisible = false
        court.pullBack = 0.7
        court.oneOnOnePumpFakeCycle()
        XCTAssertEqual(court.pullBack, Float(0.7))
    }

    func testContestPermissionAndHeldMotionOverride() {
        let court = TripleShotCourtView()
        court.oneOnOneBotContestActive = true
        court.botPullBack = 0.62
        court.shotFrameRunning = true
        court.setOneOnOneBotContestAllowed(allowed: false)
        // A human shot in flight keeps the contest (Kotlin `!allowed && !shotFrameRunning`).
        XCTAssertFalse(court.oneOnOneBotContestAllowed)
        XCTAssertTrue(court.oneOnOneBotContestActive)
        XCTAssertEqual(court.botPullBack, Float(0.62))
        court.shotFrameRunning = false
        court.setOneOnOneBotContestAllowed(allowed: false)
        XCTAssertFalse(court.oneOnOneBotContestActive)
        XCTAssertEqual(court.botPullBack, 0)
        court.setOneOnOneBotContestAllowed(allowed: true)
        XCTAssertTrue(court.oneOnOneBotContestAllowed)

        court.setOneOnOneHumanHeldMotion(high: true)
        XCTAssertEqual(court.oneOnOneHumanHeldMotionOverride, .SHOT_MID)
        court.setOneOnOneHumanHeldMotion(high: false)
        XCTAssertEqual(court.oneOnOneHumanHeldMotionOverride, .SHOT_LOW)
        court.setOneOnOneHumanHeldMotion(high: nil)
        XCTAssertNil(court.oneOnOneHumanHeldMotionOverride)
    }

    // MARK: - Steal attempt gating (Kotlin 3944-3991)

    func testHumanStealAttemptStartsAVisibleReachOnlyWhenAllowed() {
        let court = TripleShotCourtView()
        court.oneOnOneEnabled = true
        court.sharedHorseBallOwner = .BOT
        let now = ASystem.nanoTime()

        // 6c38131: a protected ball no longer refuses the tap; the delayed contact checks the protection.
        court.oneOnOneBotStealProtectedUntilNanos = now + 1
        XCTAssertTrue(court.oneOnOneHumanStealAttempt())
        court.oneOnOneBotStealProtectedUntilNanos = 0
        court.oneOnOneHumanStealResolvePosted = false
        court.oneOnOneHumanStealCooldownUntilNanos = 0

        XCTAssertTrue(court.oneOnOneHumanStealAttempt())
        XCTAssertEqual(court.oneOnOneHumanStealCooldownUntilNanos, now + 820 * 1_000_000)
        XCTAssertEqual(court.oneOnOneHumanStealStartedAtNanos, now)
        XCTAssertEqual(court.oneOnOneHumanStealUntilNanos, now + 310 * 1_000_000)
        // Android 6b21d6b (2720e9a): the reach picture and the lunge stay up for StealReach.POSE_MS (520 ms).
        XCTAssertEqual(court.oneOnOneHumanStealPoseUntilNanos, now + 520 * 1_000_000)
        XCTAssertTrue(court.oneOnOneHumanStealResolvePosted)
        // The contact is still pending, and the cooldown runs: a second tap is refused.
        XCTAssertFalse(court.oneOnOneHumanStealAttempt())

        court.oneOnOneHumanStealResolvePosted = false
        XCTAssertFalse(court.oneOnOneHumanStealAttempt())   // cooldown

        // Wrong owner / loose ball / bot shot in flight.
        court.oneOnOneHumanStealCooldownUntilNanos = 0
        court.sharedHorseBallOwner = .HUMAN
        XCTAssertFalse(court.oneOnOneHumanStealAttempt())
        court.sharedHorseBallOwner = .BOT
        court.botShotFrameRunning = true
        XCTAssertFalse(court.oneOnOneHumanStealAttempt())
        court.botShotFrameRunning = false
        court.oneOnOneLooseBallActive = true
        XCTAssertFalse(court.oneOnOneHumanStealAttempt())
    }

    // MARK: - Zones, ball side, dunk lottery (Kotlin 3070-3113, 4316-4326, 4914-5029)

    func testZonesAndDifficultyBands() {
        let court = TripleShotCourtView()
        XCTAssertEqual(court.zoneForDifficulty(difficulty: 0.0), .INSIDE)
        XCTAssertEqual(court.zoneForDifficulty(difficulty: 0.3399), .INSIDE)
        XCTAssertEqual(court.zoneForDifficulty(difficulty: 0.34), .MID_RANGE)
        XCTAssertEqual(court.zoneForDifficulty(difficulty: 0.6799), .MID_RANGE)
        XCTAssertEqual(court.zoneForDifficulty(difficulty: 0.68), .THREE_POINT)

        // Not laid out: the bot zone comes from its station difficulty (0.50 without a station) ...
        XCTAssertEqual(court.currentBotShotZone(), .MID_RANGE)
        court.botCurrentStation = TripleShotCourtView.Station(id: "t", sourceX: 0, sourceY: 0, distanceDifficulty: 0.2)
        XCTAssertEqual(court.currentBotShotZone(), .INSIDE)
        court.botCurrentStation = TripleShotCourtView.Station(id: "t", sourceX: 0, sourceY: 0, distanceDifficulty: 0.9)
        XCTAssertEqual(court.currentBotShotZone(), .THREE_POINT)
        // ... and the human source position is (0, 0), about 1209 source px from the hoop depth point.
        XCTAssertEqual(court.currentHumanShotZone(), .THREE_POINT)

        // Not laid out: no contest pressure at all.
        court.oneOnOneEnabled = true
        court.botEnabled = true
        XCTAssertEqual(court.oneOnOneHumanShotContest01(), 0)
        XCTAssertEqual(court.oneOnOneBotShotContest01(), 0)
    }

    func testBallOnDefenderSide() {
        let court = TripleShotCourtView()
        let two = court.dp(v: 2)
        let four = court.dp(v: 4)
        // Defender straight in front of the handler (|dD| < 2 dp) or ball centred (|dB| < 4 dp): exposed.
        XCTAssertTrue(court.oneOnOneBallOnDefenderSide(defenderX: 500 + two * 0.5, handlerX: 500, ballX: 400))
        XCTAssertTrue(court.oneOnOneBallOnDefenderSide(defenderX: 300, handlerX: 500, ballX: 500 + four * 0.5))
        XCTAssertTrue(court.oneOnOneBallOnDefenderSide(defenderX: 300, handlerX: 500, ballX: 450))
        XCTAssertTrue(court.oneOnOneBallOnDefenderSide(defenderX: 700, handlerX: 500, ballX: 550))
        XCTAssertFalse(court.oneOnOneBallOnDefenderSide(defenderX: 300, handlerX: 500, ballX: 560))
        XCTAssertFalse(court.oneOnOneBallOnDefenderSide(defenderX: 700, handlerX: 500, ballX: 440))
    }

    /// Android aa30d9b: one dunk pose for the whole jump, facing the basket from the take-off spot; the computer
    /// avoids repeating its last dunk when another frame with that facing exists.
    func testDunkFrameFacesTheBasketAndAvoidsTheLastOne() {
        let court = TripleShotCourtView()
        let id = TripleShotCharacterRoster.ID_WOMAN_DARK
        let dunks = TripleShotCharacterVisualCatalog.find(characterId: id)?.dunks ?? []
        XCTAssertFalse(dunks.isEmpty)
        for facing in TripleShotPlayerRenderer.Facing.allCases {
            let matching = dunks.indices.filter { dunks[$0].facing == facing }
            let pool = matching.isEmpty ? Array(dunks.indices) : matching
            for avoid in -1..<dunks.count {
                AndroidKitTestLoop.advance(millis: 7)   // the choice is seeded from nanoTime()
                let index = court.chooseOneOnOneDunkFrame(characterId: id, facing: facing, avoid: avoid)
                XCTAssertTrue(pool.contains(index), "\(facing) avoid \(avoid): \(index)")
                if pool.count > 1 { XCTAssertNotEqual(index, avoid, "\(facing)") }
            }
        }
        XCTAssertEqual(court.chooseOneOnOneDunkFrame(characterId: "no_such_character", facing: .BACK, avoid: -1), -1)
    }

    // MARK: - Silent no-callback guards and bot teardown (spec 09 §8.2)

    func testGuardedLaunchersNeverCallBackInInvalidStates() {
        let court = TripleShotCourtView()
        var calls = 0
        let skill = ShotSkill(aimError: 0, powerError: 0, arcError: 0, rawPeakGyro: 0, rawReleasePitchDeg: 0)

        court.botEnabled = false
        court.animateBotShot(skill: skill, pullBackAtRelease: 0.7, hot: false) { _ in calls += 1 }
        XCTAssertNil(court.botShotOnEnd)
        XCTAssertNil(court.botAimAnimator)

        court.oneOnOneEnabled = false
        court.animateOneOnOneHumanShot(skill: skill, pullBackAtRelease: 0.7) { _ in calls += 1 }
        court.animateOneOnOneBotDunk { _ in calls += 1 }
        XCTAssertFalse(court.oneOnOneBotDunkActive)

        var moved = 0
        court.moveBotToAnswerStation(index: 1, answerCount: 3) { moved += 1 }
        XCTAssertEqual(moved, 1)   // no bot: onEnd runs at once

        AndroidKitTestLoop.advance(millis: 1_000)
        XCTAssertEqual(calls, 0)
    }

    func testBotOpponentDisableTearsDownTheBot() {
        let court = TripleShotCourtView()
        court.botEnabled = true
        court.sharedHorseBallOwner = .BOT
        court.botBallVisible = true
        court.botHotHand = true
        court.recentBotSpotIds = ["a", "b"]
        court.botCurrentStation = TripleShotCourtView.Station(id: "s", sourceX: 1, sourceY: 2, distanceDifficulty: 0.5)
        let label = court.botLabel

        court.setBotOpponentEnabled(enabled: false)
        XCTAssertFalse(court.botEnabled)
        XCTAssertNil(court.sharedHorseBallOwner)
        XCTAssertFalse(court.botBallVisible)
        XCTAssertFalse(court.botHotHand)
        XCTAssertEqual(court.recentBotSpotIds, [])
        XCTAssertNil(court.botCurrentStation)
        XCTAssertNil(court.botMoveAnimator)
        XCTAssertEqual(court.botLabel, label)

        court.setBotHotHand(active: true)
        XCTAssertTrue(court.botHotHand)

        // Enabling before layout stores the label and defers the placement (Kotlin `post { ... }`).
        court.setBotOpponentEnabled(enabled: true, seed: 7, label: "MAYA")
        XCTAssertTrue(court.botEnabled)
        XCTAssertEqual(court.botLabel, "MAYA")
        XCTAssertNil(court.botCurrentStation)
    }

    // MARK: - 1-on-1 in floor metres (Android f5bc7f9: ec090ea, aa30d9b, 5a5a854, 151bb6a, f5bc7f9)

    /// A laid-out 1v1 court (not attached: posted runnables stay queued) with both players placed in floor metres.
    private func floorCourt() -> TripleShotCourtView {
        let court = TripleShotCourtView()
        court.layout(0, 0, 1080, 2340)
        court.oneOnOneEnabled = true
        court.botEnabled = true
        return court
    }

    /// Places a player `dx` m right of and `dz` m in front of (toward the camera) the middle of the basket.
    private func place(_ court: TripleShotCourtView, human: Bool, dx: Float, dz: Float) {
        let hoop = court.worldHoop()
        court.setOneOnOneFeetWorld(human: human, x: hoop.x + dx, z: hoop.z + dz)
    }

    func testFeetInFloorMetresAndThePaintedLine() {
        let court = floorCourt()
        place(court, human: true, dx: 0, dz: 5)
        XCTAssertEqual(court.oneOnOneDistanceToBasketM(human: true), 5, accuracy: 0.002)
        let feet = court.oneOnOneFeetWorld(human: true)
        let hoop = court.worldHoop()
        XCTAssertEqual(court.oneOnOneThreeLineM(human: true),
                       OneOnOneCourtLines.threeLineM(courtId: court.premiumCourtId, dx: feet.x - hoop.x, dz: feet.z - hoop.z))
        XCTAssertEqual(court.currentHumanShotZone(), .MID_RANGE)
        place(court, human: true, dx: 0, dz: 3)
        XCTAssertEqual(court.currentHumanShotZone(), .INSIDE)
        let line = court.oneOnOneThreeLineM(human: true)
        place(court, human: true, dx: 0, dz: line + 0.1)
        XCTAssertEqual(court.currentHumanShotZone(), .THREE_POINT)
        // The bot's zone uses the same painted line once the court is laid out.
        place(court, human: false, dx: 0, dz: line + 0.1)
        XCTAssertEqual(court.currentBotShotZone(), .THREE_POINT)
        // Not a 1v1 court or not laid out: the documented fallbacks.
        XCTAssertEqual(TripleShotCourtView().oneOnOneDistanceToBasketM(human: true), 6)
        XCTAssertEqual(TripleShotCourtView().oneOnOneThreeLineM(human: false), 7)
        // A world move is clamped to the 1v1 floor (x within 7.8 m of the hoop, z from 1.8 m behind it).
        court.moveOneOnOneFeetWorldBy(human: true, dx: -40, dz: -40)
        let clamped = court.oneOnOneFeetWorld(human: true)
        XCTAssertGreaterThanOrEqual(clamped.x, hoop.x - 7.8 - 0.01)
        XCTAssertGreaterThanOrEqual(clamped.z, hoop.z - 1.8 - 0.01)
    }

    func testComputerFinishByFloorMetresLaneAndContest() {
        let court = floorCourt()
        court.sharedHorseBallOwner = .BOT
        // Android 6b21d6b (30884dd): a dunk also needs the hand over the rim from the take-off (game/DunkReach): Comet
        // (1.84 m, Jumping 95) gets 0.39 m over it and from up to 2.04 m out (JVM: aboveRimM 0.39463067,
        // maxTakeOffM 2.043754), Flare (1.90 m, Jumping 90) only from 1.95 m (1.9533197), a 1.73 m Jumping-50 player
        // never (-0.42604446).
        court.oneOnOneBotHeightM = 1.84
        court.oneOnOneBotJumpRating = 95
        // The defender far behind the shooter: an open lane and (almost) no contest.
        place(court, human: true, dx: 0, dz: 9.5)
        place(court, human: false, dx: 0, dz: 2.0)
        XCTAssertTrue(court.oneOnOneBotIsAtFinishRange())
        XCTAssertLessThanOrEqual(court.oneOnOneBotShotContest01(), OneOnOneShotPlan.DUNK_MAX_CONTEST)
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 0.82, dunkAbility: 80), .DUNK)
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 0.82, dunkAbility: 50), .LAYUP)
        court.oneOnOneBotHeightM = 1.90
        court.oneOnOneBotJumpRating = 90
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 0.82, dunkAbility: 80), .LAYUP, "too far for Flare's jump")
        court.oneOnOneBotHeightM = PlayerBody.REFERENCE_HEIGHT_M
        court.oneOnOneBotJumpRating = 50
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 0.82, dunkAbility: 99), .LAYUP, "no reach over the rim")
        court.oneOnOneBotHeightM = 1.84
        court.oneOnOneBotJumpRating = 95
        place(court, human: false, dx: 0, dz: 3.5)
        XCTAssertFalse(court.oneOnOneBotIsAtFinishRange())
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 0.82, dunkAbility: 80), .LAYUP)
        place(court, human: false, dx: 0, dz: 6.0)
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 0.82, dunkAbility: 80), .JUMPER)
        // A defender standing in the lane: no dunk, and from 3.5 m no layup either.
        place(court, human: false, dx: 0, dz: 3.5)
        place(court, human: true, dx: 0, dz: 2.0)
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 0.82, dunkAbility: 99), .JUMPER)
        // Without the ball (or not laid out) it is always a jumper.
        court.sharedHorseBallOwner = .HUMAN
        XCTAssertEqual(court.chooseOneOnOneBotDriveFinish(movementIntensity01: 1, dunkAbility: 99), .JUMPER)
    }

    func testHumanShotPlanFollowsTheRecentRun() {
        let court = floorCourt()
        court.sharedHorseBallOwner = .HUMAN
        place(court, human: false, dx: 0, dz: 9.5)
        place(court, human: true, dx: 0, dz: 3.2)
        // Standing: a jump shot in place.
        XCTAssertEqual(court.planOneOnOneHumanShot(dunkAbility: 99).kind, .STILL_JUMPER)
        // Running at the rim at 90% of top speed from 3.2 m, free: a dunk with a good dunker, else a layup.
        let cap = OneOnOneShotPlan.runSpeedCapMps(speedRating: court.oneOnOneHumanSpeedRating)
        court.oneOnOneHumanRunVelX = 0
        court.oneOnOneHumanRunVelZ = -0.9 * cap
        court.oneOnOneHumanRunAtNanos = ASystem.nanoTime()
        // Android 6b21d6b (30884dd): the planned dunk takes off 1.9 m from the rim (JVM: two steps of 1.3 m from 3.2 m);
        // only a player whose hand gets over the rim from there dunks (game/DunkReach): Comet (1.84 m, Jumping 95) does,
        // a 1.73 m Jumping-50 player finishes with one hand (the plan without the dunk).
        court.oneOnOneHumanHeightM = 1.84
        court.oneOnOneHumanJumpRating = 95
        XCTAssertEqual(court.planOneOnOneHumanShot(dunkAbility: 99).kind, .DUNK)
        XCTAssertEqual(court.planOneOnOneHumanShot(dunkAbility: 40).kind, .LAYUP)
        court.oneOnOneHumanHeightM = PlayerBody.REFERENCE_HEIGHT_M
        court.oneOnOneHumanJumpRating = 50
        XCTAssertEqual(court.planOneOnOneHumanShot(dunkAbility: 99).kind, .LAYUP)
        // The run is kept for 350 ms, then fades out by 700 ms.
        AndroidKitTestLoop.advance(millis: 340)
        XCTAssertEqual(court.oneOnOneHumanRecentRun().y, -0.9 * cap)
        AndroidKitTestLoop.advance(millis: 400)
        XCTAssertEqual(court.oneOnOneHumanRecentRun().y, 0)
        XCTAssertEqual(court.planOneOnOneHumanShot(dunkAbility: 99).kind, .STILL_JUMPER)
        // A finger-jitter sample (under 0.5 m/s) never erases the run; a real one replaces a stale run.
        court.sampleOneOnOneHumanRunVelocity(from: CourtPoint(x: 0, y: 0, z: 0), to: CourtPoint(x: 0.001, y: 0, z: 0), dt: 0.016)
        XCTAssertEqual(court.oneOnOneHumanRecentRun().x, 0)
        court.sampleOneOnOneHumanRunVelocity(from: CourtPoint(x: 0, y: 0, z: 0), to: CourtPoint(x: 0.064, y: 0, z: 0), dt: 0.016)
        XCTAssertEqual(court.oneOnOneHumanRecentRun().x, 4, accuracy: 0.001)
        // Not the human's ball: no plan beyond a standing jumper.
        court.sharedHorseBallOwner = .BOT
        XCTAssertEqual(court.planOneOnOneHumanShot(dunkAbility: 99).kind, .STILL_JUMPER)
    }

    /// The jump shot jumps after the 120 ms gather and lands at ShotRelease.landMs; the layup takes two quick steps.
    func testHumanShotMotionTimesFromShotRelease() {
        let court = floorCourt()
        court.sharedHorseBallOwner = .HUMAN
        place(court, human: false, dx: 0, dz: 9.5)
        place(court, human: true, dx: 0, dz: 5)
        let now = ASystem.nanoTime()
        let still = OneOnOneShotPlan.Plan(.STILL_JUMPER, 0, 0, 0, 0, 0)
        XCTAssertEqual(court.beginOneOnOneHumanShotMotion(plan: still), ShotRelease.landMs(jumping: court.oneOnOneHumanJumpRating))
        XCTAssertEqual(court.oneOnOneHumanJumpStartedAtNanos, now + ShotRelease.GATHER_MS * 1_000_000)
        XCTAssertEqual(court.oneOnOneHumanJumpUntilNanos - court.oneOnOneHumanJumpStartedAtNanos,
                       ShotRelease.airMs(jumping: court.oneOnOneHumanJumpRating) * 1_000_000)
        XCTAssertEqual(court.oneOnOneHumanJumpHeightMultiplier, TripleShotCourtView.ONE_ON_ONE_JUMPER_LIFT_MULTIPLIER)
        XCTAssertEqual(court.oneOnOneHumanActiveFinish, .JUMPER)
        XCTAssertNotNil(court.oneOnOneHumanShotFacingLock)

        let layup = OneOnOneShotPlan.plan(dx: 0, dz: 3.5, vx: 0,
                                          vz: -0.9 * OneOnOneShotPlan.runSpeedCapMps(speedRating: court.oneOnOneHumanSpeedRating),
                                          speedCapMps: OneOnOneShotPlan.runSpeedCapMps(speedRating: court.oneOnOneHumanSpeedRating),
                                          dunkAbility: 40, laneOpen: true, contest01: 0)
        XCTAssertEqual(layup.kind, .LAYUP)
        let releaseIn = court.beginOneOnOneHumanShotMotion(plan: layup)
        XCTAssertEqual(releaseIn, 2 * OneOnOneShotPlan.LAYUP_STEP_MS + OneOnOneShotPlan.LAYUP_AIR_MS / 2)
        XCTAssertEqual(court.oneOnOneHumanActiveFinish, .LAYUP)
        XCTAssertEqual(court.oneOnOneHumanJumpHeightMultiplier, TripleShotCourtView.ONE_ON_ONE_LAYUP_LIFT_MULTIPLIER)
        // The two steps carry the feet toward the rim.
        let before = court.oneOnOneDistanceToBasketM(human: true)
        AndroidKitTestLoop.advance(millis: 2 * OneOnOneShotPlan.LAYUP_STEP_MS + 20)
        XCTAssertLessThan(court.oneOnOneDistanceToBasketM(human: true), before - 1)
    }

    /// Owner item 5: the computer's drive moves in floor metres at the human's top speed for the same Speed rating,
    /// and its dribble stops 1.45 m from the basket.
    func testComputerDriveStepIsCappedLikeAHuman() {
        let court = floorCourt()
        court.sharedHorseBallOwner = .BOT
        place(court, human: true, dx: 6, dz: 9)
        place(court, human: false, dx: 0, dz: 6)
        let before = court.oneOnOneDistanceToBasketM(human: false)
        court.moveOneOnOneBotAttackStep(forwardDp: 3.85, lateralDp: 0)
        let step = before - court.oneOnOneDistanceToBasketM(human: false)
        let expected = OneOnOneShotPlan.runSpeedCapMps(speedRating: court.oneOnOneBotSpeedRating) *
            TripleShotCourtView.ONE_ON_ONE_BOT_ATTACK_TICK_SECONDS
        XCTAssertEqual(step, expected, accuracy: 0.002)
        place(court, human: false, dx: 0, dz: 1.5)
        AndroidKitTestLoop.advance(millis: 200)   // a stale step uses the 48 ms tick again
        court.moveOneOnOneBotAttackStep(forwardDp: 3.85, lateralDp: 0)
        XCTAssertGreaterThanOrEqual(court.oneOnOneDistanceToBasketM(human: false), TripleShotCourtView.ONE_ON_ONE_BOT_RIM_STOP_M - 0.002)
        // During a dunk the drive step does nothing.
        court.oneOnOneBotDunkActive = true
        let frozen = court.oneOnOneFeetWorld(human: false)
        AndroidKitTestLoop.advance(millis: 48)
        court.moveOneOnOneBotAttackStep(forwardDp: 3.85, lateralDp: 3.85)
        XCTAssertEqual(court.oneOnOneFeetWorld(human: false), frozen)
    }

    /// Android ec090ea/aa30d9b: a 1v1 shot lives in the vertical plane hand -> basket, so its x starts several
    /// metres left of the hoop. The old phone-width test ended every shot from beyond about 4.5 m on its first frame.
    func testRadialShotOutsideIsMeasuredInMetres() {
        let court = floorCourt()
        let geometry = court.buildPhysicsGeometry()
        let metresPerPx = court.worldVerticalScale()
        let start = geometry.hoopCenterX - 7 / metresPerPx
        let launch = makeShotState(x: start, y: geometry.hoopY + 0.4 / metresPerPx, vx: 0, vy: 0)
        XCTAssertLessThan(start, -Float(court.width) * 0.35, "the old rule would have ended this 7 m shot at once")
        XCTAssertFalse(court.oneOnOneRadialShotOutside(state: launch, geometry: geometry))
        let underFloor = makeShotState(x: geometry.hoopCenterX,
                                       y: geometry.hoopY + (TripleShotWorldCoordinates.RIM_HEIGHT + 0.35) / metresPerPx, vx: 0, vy: 0)
        XCTAssertTrue(court.oneOnOneRadialShotOutside(state: underFloor, geometry: geometry))
        let pastBasket = makeShotState(x: geometry.hoopCenterX + 9.2 / metresPerPx, y: geometry.hoopY, vx: 0, vy: 0)
        XCTAssertTrue(court.oneOnOneRadialShotOutside(state: pastBasket, geometry: geometry))
        let behindStart = TripleShotPhysics.ShotState(
            x: start - 9.2 / metresPerPx, y: geometry.hoopY, vx: 0, vy: 0,
            startX: start, startY: geometry.hoopY, targetX: geometry.hoopCenterX, targetY: geometry.hoopY,
            initialVx: 0, initialVy: 0, gravity: geometry.gravityPxPerSec2, expectedFlightSeconds: 1,
            pathMode: .NORMAL, initialCurveAccelerationX: 0
        )
        XCTAssertTrue(court.oneOnOneRadialShotOutside(state: behindStart, geometry: geometry))
    }

    /// Android 151bb6a + f5bc7f9: the court keeps the chosen defender level (TOUGH when none is given) and the
    /// computer never reaches for the ball in the first 1.2 s of a human possession.
    func testDefenderLevelAndPossessionGrace() {
        let court = TripleShotCourtView()
        XCTAssertEqual(court.oneOnOneDefense, DefenseTuning.oneOnOne(level: .TOUGH))
        court.setOneOnOneEnabled(enabled: true, defenseLevel: .EASY)
        XCTAssertEqual(court.oneOnOneDefense, DefenseTuning.oneOnOne(level: .EASY))
        court.setOneOnOneEnabled(enabled: false)
        XCTAssertEqual(court.oneOnOneDefense, DefenseTuning.oneOnOne(level: .TOUGH))

        let laidOut = TripleShotCourtView()
        laidOut.layout(0, 0, 1080, 2340)
        laidOut.setOneOnOneEnabled(enabled: true, defenseLevel: .NORMAL)
        let now = ASystem.nanoTime()
        laidOut.oneOnOneGiveBallToHuman()
        XCTAssertEqual(laidOut.oneOnOneHumanStealProtectedUntilNanos,
                       now + DefenseTuning.humanPossessionGraceMs(levelProtectionMs: 504) * 1_000_000)
        XCTAssertEqual(laidOut.oneOnOneHumanStealProtectedUntilNanos, now + 1_200 * 1_000_000)
    }
}
