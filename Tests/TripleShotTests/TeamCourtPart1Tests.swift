import XCTest
@testable import MinikTripleShot

// Area w-team1: TripleShotTeamCourtView part 1 (Kotlin view/TripleShotTeamCourtView.kt L1-2327, spec 11-team1).
// Everything here runs without a GPU frame: the court is created and laid out but never attached, so the 32 ms AI
// tick and View.postDelayed runnables stay in the view's run queue, while postAction (a main-looper Handler) and the
// ball animator run on AndroidKitTestLoop's fake clock. gpuWorld.project/actorBounds/screenGround return nil before
// the first Metal frame, exactly like Android before the first GL frame, so the Kotlin fallbacks are exercised.
//
// Golden values marked "JVM" were printed by work/w-team1/golden/src/TeamGolden.kt, which holds the Kotlin functions
// copied verbatim from the Android file (role scores, assignTeamRoles, roleHomeSpot, rebuildDefensiveAssignments,
// the 6c38131 shotChance formula, since removed, and updateDribbleRhythm) compiled with kotlinc 2.3.21 against model/TripleShotCharacters.kt.
// The acceptance invariants come from the Android device tests listed in spec 11 section 8.4.
//
// Android f5bc7f9 replaced the hold-for-a-better-shot gather (shotChance / shoot) with the jump that starts on the press
// (ShotMotion, TeamShotPlanner, ShotRelease), a real alley-oop catch and defender levels: those tests were rewritten for
// the f5bc7f9 behaviour; their expected base percentages come from a float32 emulation of the Kotlin formula.
// Android 69f01a4 (team feedback of 2026-12-01): a far tap on the ball runs the defender to it (the steal tests reach
// through the run), passes are aimed by the press (a clean human pass in the pass test), the double-tap alley-oop gave
// way to cuts that go up for a timed lob and the person's jump at the rim, and a loose ball follows the rebound physics
// (the runtime-state test saves its world point). The random draws named below were checked with a Python copy of
// Kotlin's XorWowRandom (seed 7: 0.9576, 0.0028, 0.5480, ...; seed 4: 0.0331, ...).
// Android fea74ed: the person's computer teammates defend at Normal (TeamDefenseLevels), every team court has the same
// baskets and the four magical courts are team courts (TripleShotCourtCatalog.teamCourtIds), the painted 3-point line
// is 4.80 m straight on at sunset_pulse (TeamShotMechanics), and dunks and layups take the contest off with
// RimFinishRules (zero here: nobody is within 2.4 m).
// Android 6b21d6b: real heights (BasketballRatings.heightM; the role and matchup scores weigh its 0..100 sizeRating) and
// the owner's new ratings changed the role scores (roster 1's Flare is now the INTERIOR), Maya's mid-range (85) and
// the matchups; a dunk needs a hand that clears the rim (game/DunkReach: Maya, 1.74 m and Jumping 85, finishes with
// one hand); the bounce follows the dribbler's running speed (game/DribbleClock); a steal is Stealing against Ball
// handling (StealOdds) and its reach picture stays up StealReach.POSE_MS (520 ms); the alley-oop call isolates the
// name (PlayerNameText). Those goldens were printed by a JVM harness over the 6b21d6b Kotlin (the role, matchup,
// zone, shot-percent, plan and dribble functions copied verbatim with the 6b21d6b model and game files); the same
// harness over the fea74ed Kotlin reproduced every previous golden of this file.
// Android 111205e (a268ead, one screen at a time per team): the person's long press on a teammate takes over from a
// computer teammate on his way to a screen and is refused with R.string.minik_swish_team_screen_wait while a teammate's
// screen is set and not over (commandScreen); every actor keeps screenStartedAt / screenOverAt in the runtime state.
// Android 26e145b (owner's review 2026-12-09, items 7.2-7.5): in a match every restart after a dead ball is a real
// inbound (game/InboundRules; the baseline formation is the practice drills' restart now), a whistle leaves the ball on
// the floor, the clocks wait for the catch, both survive the runtime state, and a shooter keeps facing the basket
// 0.5 s after landing (game/ShotFollowThrough). Those tests use the rules' own functions for the expected spots.
// Android 01d5c69 (4366215, owner 2026-12-10): the throw-in can be stolen (stealInbound: the defending team's ball at
// once with "Pass intercepted!") and the defence guards its men meanwhile (game/InboundDefense: inboundJob,
// inboundDefenderSpot); the expected spots again come from the rules' own functions.

private typealias Court = TripleShotTeamCourtView
private typealias Team = TripleShotTeamCourtView.Team
private typealias Role = TripleShotTeamCourtView.TeamRole

private final class RecordingTeamListener: TripleShotTeamCourtView.Listener {
    var baskets: [(Team, Int)] = []
    var possessions: [Team] = []
    var statuses: [(String, Team?)] = []
    var shotQualities: [(Int, Bool)] = []
    var deadBalls: [Team] = []
    var guidances: [TripleShotTeamCourtView.HumanGuidance] = []
    var shotClocks: [Int] = []
    var liveTimes: [Int64] = []
    var meters: [(Float, Float, Float, Bool)] = []
    var releases: [(Int, ShotRelease.Timing?, TeamShotPlanner.Finish)] = []
    var feedbackCleared = 0

    func onTeamBasket(team: Team, points: Int) { baskets.append((team, points)) }
    func onShotMeter(progress01: Float, perfectStart01: Float, perfectEnd01: Float, visible: Bool) {
        meters.append((progress01, perfectStart01, perfectEnd01, visible))
    }
    func onShotReleased(percent: Int, timing: ShotRelease.Timing?, finish: TeamShotPlanner.Finish) {
        releases.append((percent, timing, finish))
    }
    func onShotFeedbackCleared() { feedbackCleared += 1 }
    func onPossessionChanged(team: Team) { possessions.append(team) }
    func onStatus(message: String, team: Team?) { statuses.append((message, team)) }
    func onShotQuality(percent: Int, visible: Bool) { shotQualities.append((percent, visible)) }
    func onDeadBall(defaultNextTeam: Team) { deadBalls.append(defaultNextTeam) }
    func onHumanGuidanceChanged(guidance: TripleShotTeamCourtView.HumanGuidance) { guidances.append(guidance) }
    func onShotClock(seconds: Int) { shotClocks.append(seconds) }
    func onLiveTime(milliseconds: Int64) { liveTimes.append(milliseconds) }
}

/// A listener that relies on the protocol-extension defaults of the three optional callbacks.
private final class MinimalTeamListener: TripleShotTeamCourtView.Listener {
    var statuses: [String] = []
    func onTeamBasket(team: Team, points: Int) {}
    func onPossessionChanged(team: Team) {}
    func onStatus(message: String, team: Team?) { statuses.append(message) }
    func onShotQuality(percent: Int, visible: Bool) {}
    func onDeadBall(defaultNextTeam: Team) {}
}

final class TeamCourtPart1Tests: XCTestCase {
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

    private func makeCourt(teamSize: Int, humans: [String], opponents: [String], seed: Int64 = 7,
                           court courtId: String = "sunset_pulse", width: Int = 2000, height: Int = 1000,
                           layout: Bool = true) -> Court {
        let court = Court()
        court.setCourtStyle(style: TripleShotCourtCatalog.find(id: courtId))
        if layout {
            court.measure(AMeasureSpec.makeMeasureSpec(width, AMeasureSpec.EXACTLY),
                          AMeasureSpec.makeMeasureSpec(height, AMeasureSpec.EXACTLY))
            court.layout(0, 0, width, height)
        }
        court.configure(teamSize: teamSize, humanCharacterId: humans[0], teammateCharacterIds: Array(humans.dropFirst()),
                        opponentCharacterIds: opponents, seed: seed)
        return court
    }

    private func roster1(seed: Int64 = 7) -> Court {
        return makeCourt(teamSize: 2, humans: ["woman_dark", "coach_67"], opponents: ["nova", "flare"], seed: seed)
    }

    private func roster2(seed: Int64 = 7) -> Court {
        return makeCourt(teamSize: 3, humans: ["woman_dark", "coach_67", "zephyr"],
                         opponents: ["nova", "flare", "woman_dark"], seed: seed)
    }

    private func actor(_ court: Court, _ id: String) -> Court.Actor {
        return court.actors.first(where: { $0.id == id })!
    }

    private func floorMetres(_ dx: Float, _ dy: Float) -> Float {
        return khypot(dx * 0.014, dy * 0.034)
    }

    /// A single-pointer Android event at the current fake time (pointer id 0).
    private func touch(_ action: Int, _ downTime: Int64, _ x: Float, _ y: Float) -> AMotionEvent {
        return AMotionEvent.obtain(downTime, AndroidKitTestLoop.nowMillis, action, x, y, 0)
    }

    /// A multi-pointer Android event (ids in index order) at the current fake time.
    private func touches(_ action: Int, actionIndex: Int, _ downTime: Int64, ids: [Int], xs: [Float], ys: [Float])
        -> AMotionEvent {
        return AMotionEvent.obtainTouch(downTime: downTime, eventTimeNanos: AndroidKitTestLoop.nowNanos,
                                        action: action | (actionIndex << AMotionEvent.ACTION_POINTER_INDEX_SHIFT),
                                        pointerIds: ids, xs: xs, ys: ys, rawXs: xs, rawYs: ys)
    }

    private let hebrewOutOfBounds = "\u{05DE}\u{05D7}\u{05D5}\u{05E5} \u{05DC}\u{05DE}\u{05D2}\u{05E8}\u{05E9}"
    private let hebrewShotClock = "24 \u{05E9}\u{05E0}\u{05D9}\u{05D5}\u{05EA} \u{2014} \u{05D4}\u{05DB}\u{05D3}\u{05D5}\u{05E8} " +
        "\u{05DC}\u{05E7}\u{05D1}\u{05D5}\u{05E6}\u{05D4} \u{05D4}\u{05E9}\u{05E0}\u{05D9}\u{05D9}\u{05D4}"

    // MARK: - Types and enums

    func testEnumsKeepKotlinOrdinalsAndNames() {
        XCTAssertEqual(Team.allCases.map { $0.name }, ["HUMAN", "OPPONENT"])
        XCTAssertEqual(Role.allCases.map { $0.name }, ["POINT_GUARD", "WING", "INTERIOR"])
        XCTAssertEqual(Court.DefenseScheme.allCases.map { $0.name }, ["MAN_TO_MAN", "ZONE"])
        XCTAssertEqual(Court.BallFlightKind.allCases.map { $0.name }, ["NONE", "PASS", "SHOT", "ALLEY_OOP"])
        XCTAssertEqual(Team.named("OPPONENT"), .OPPONENT)
        XCTAssertNil(Team.named("opponent"))
    }

    func testActorDefaultsMatchTheKotlinConstructor() {
        let a = Court.Actor(id: "H0", team: .HUMAN, characterId: "woman_dark",
                            profile: TripleShotCharacterRoster.womanDark, x: 12, y: 34)
        XCTAssertEqual(a.targetX, 12)
        XCTAssertEqual(a.targetY, 34)
        XCTAssertEqual(a.facing, .BACK)
        XCTAssertEqual(a.motion, .IDLE)
        XCTAssertEqual(a.role, .WING)
        XCTAssertEqual(a.dribbleHandSign, 1)
        XCTAssertFalse(a.hasBall)
        XCTAssertFalse(a.controlled)
        XCTAssertNil(a.screenTargetId)
        // 111205e (a268ead): not on the way to a screen, no screen set.
        XCTAssertEqual(a.screenStartedAt, 0)
        XCTAssertEqual(a.screenOverAt, 0)
        XCTAssertNil(a.returnPassId)
        XCTAssertEqual(a.boost01, 0)
        // f5bc7f9 fields: feet on the floor, no shot, no dunk frame chosen.
        XCTAssertEqual(a.jumpAirMs, 0)
        XCTAssertEqual(a.liftM, 0)
        XCTAssertNil(a.shot)
        XCTAssertEqual(a.dunkFrameIndex, -1)
        XCTAssertEqual(a.recentMaxMps, 0)
        XCTAssertEqual(a.trail.velocity(now: 1000).first, 0)
        // Identity semantics (Kotlin shares one mutable instance everywhere).
        let b = Court.Actor(id: "H0", team: .HUMAN, characterId: "woman_dark",
                            profile: TripleShotCharacterRoster.womanDark, x: 12, y: 34)
        XCTAssertNotEqual(a, b)
        XCTAssertEqual(a, a)
    }

    func testListenerDefaultsAreNoOpsAndOnStatusDefaultsTheTeamToNull() {
        let listener = MinimalTeamListener()
        listener.onShotClock(seconds: 3)
        listener.onLiveTime(milliseconds: 16)
        listener.onHumanGuidanceChanged(guidance: Court.HumanGuidance(role: .WING, matchupName: nil,
                                                                      defenseScheme: .ZONE))
        listener.onShotMeter(progress01: 0.5, perfectStart01: 0.4, perfectEnd01: 0.6, visible: true)
        listener.onShotReleased(percent: 50, timing: nil, finish: .LAYUP)
        listener.onShotFeedbackCleared()
        listener.onStatus(message: "x")
        XCTAssertEqual(listener.statuses, ["x"])
        // 69f01a4: a screen without a queue treats an action status as an ordinary status (Kotlin default body).
        listener.onActionStatus(message: "y")
        listener.onActionStatus(message: "z", team: .HUMAN)
        XCTAssertEqual(listener.statuses, ["x", "y", "z"])
    }

    // MARK: - Defender levels (151bb6a)

    func testDefenderLevelTunesOnlyTheOpponentsDefenders() {
        let court = roster1()
        XCTAssertEqual(court.defenseLevel, DefenseLevel.TOUGH, "a view that is never given a level stays TOUGH")
        XCTAssertEqual(court.opponentDefense.level, DefenseLevel.TOUGH)
        court.defenseLevel = .EASY
        XCTAssertEqual(court.opponentDefense.level, DefenseLevel.EASY)
        // fea74ed (cd8882f): the human's AI teammates defend at TeamDefenseLevels.PERSONS_TEAMMATES_LEVEL (Normal).
        XCTAssertEqual(court.personsTeamDefense.level, DefenseLevel.NORMAL)
        // The computer's defenders use the chosen level; the human's AI teammates always defend at Normal.
        XCTAssertEqual(court.defenseFor(defender: actor(court, "O0")).level, DefenseLevel.EASY)
        XCTAssertEqual(court.defenseFor(defender: actor(court, "H1")).level, DefenseLevel.NORMAL)
        XCTAssertEqual(court.defenseAgainst(attacker: actor(court, "H0")).level, DefenseLevel.EASY)
        XCTAssertEqual(court.defenseAgainst(attacker: actor(court, "O0")).level, DefenseLevel.NORMAL)
        court.defenseLevel = .TOUGH
        XCTAssertEqual(court.defenseFor(defender: actor(court, "O0")).level, DefenseLevel.TOUGH)
        XCTAssertEqual(court.defenseFor(defender: actor(court, "H1")).level, DefenseLevel.NORMAL)
        court.defenseLevel = .EASY
        // configure (a rematch) keeps the level.
        court.configure(teamSize: 2, humanCharacterId: "woman_dark", teammateCharacterIds: ["coach_67"],
                        opponentCharacterIds: ["nova", "flare"], seed: 9)
        XCTAssertEqual(court.defenseLevel, DefenseLevel.EASY)
    }

    // MARK: - Court style, hoops and role homes (spec 11 section 4.8)

    func testCourtStyleAcceptsOnlyFullCourtTeamPhotos() {
        let court = Court()
        // fea74ed (1dd9986): every team court has the same baskets (Fairy Falls' are even now).
        court.setCourtStyle(style: TripleShotCourtCatalog.find(id: "neon_falls"))
        XCTAssertEqual(court.currentCourtStyleId, "neon_falls")
        XCTAssertEqual(court.topHoop(), Court.HoopGeometry(rimX: 834, rimY: 210, footX: 834, footY: 304))
        XCTAssertEqual(court.bottomHoop(), Court.HoopGeometry(rimX: 834, rimY: 620, footX: 834, footY: 758))
        court.setCourtStyle(style: TripleShotCourtCatalog.find(id: "neon_tide"))
        XCTAssertEqual(court.currentCourtStyleId, "neon_tide")
        XCTAssertEqual(court.topHoop(), Court.HoopGeometry(rimX: 834, rimY: 210, footX: 834, footY: 304))
        // fea74ed (77106e2): the four magical courts are team courts too, with their own weather.
        court.setCourtStyle(style: TripleShotCourtCatalog.find(id: "frostline"))
        XCTAssertEqual(court.currentCourtStyleId, "frostline")
        XCTAssertEqual(court.courtAtmosphere, .LIGHT_SNOW)
        XCTAssertEqual(court.topHoop(), Court.HoopGeometry(rimX: 834, rimY: 210, footX: 834, footY: 304))
        // Any other court falls back to the default team court.
        court.setCourtStyle(style: TripleShotCourtCatalog.find(id: "enchanted_forest"))
        XCTAssertEqual(court.currentCourtStyleId, "sunset_pulse")
        XCTAssertEqual(court.courtAtmosphere, .COLORED_LIGHTS)
        XCTAssertEqual(court.attackingHoop(team: .HUMAN), court.topHoop())
        XCTAssertEqual(court.attackingHoop(team: .OPPONENT), court.bottomHoop())
        XCTAssertEqual(court.defendingHoop(team: .HUMAN), court.bottomHoop())
        XCTAssertEqual(court.towardCenterSign(hoop: court.topHoop()), 1)
        XCTAssertEqual(court.towardCenterSign(hoop: court.bottomHoop()), -1)
    }

    func testRoleHomeSpotsMatchTheSpecTablesForBothCalibrations() {
        let court = Court()
        func check(_ team: Team, _ attacking: Bool, _ expected: [(Float, Float)], file: StaticString = #filePath,
                   line: UInt = #line) {
            for (index, role) in Role.allCases.enumerated() {
                let p = court.roleHomeSpot(team: team, role: role, attacking: attacking)
                XCTAssertEqual(p.x, expected[index].0, "\(team) \(role) x", file: file, line: line)
                XCTAssertEqual(p.y, expected[index].1, "\(team) \(role) y", file: file, line: line)
            }
        }
        court.setCourtStyle(style: TripleShotCourtCatalog.find(id: "sunset_pulse"))
        check(.HUMAN, true, [(834, 589), (629, 509), (999, 424)])
        check(.OPPONENT, false, [(834, 524), (1039, 469), (669, 402)])
        check(.OPPONENT, true, [(834, 473), (1039, 553), (669, 638)])
        check(.HUMAN, false, [(834, 538), (629, 593), (999, 660)])
        // fea74ed (1dd9986): Fairy Falls has the same baskets, so the same role homes.
        court.setCourtStyle(style: TripleShotCourtCatalog.find(id: "neon_falls"))
        check(.HUMAN, true, [(834, 589), (629, 509), (999, 424)])
        check(.OPPONENT, false, [(834, 524), (1039, 469), (669, 402)])
        check(.OPPONENT, true, [(834, 473), (1039, 553), (669, 638)])
        check(.HUMAN, false, [(834, 538), (629, 593), (999, 660)])
    }

    // MARK: - configure: roles, scores and formation (JVM goldens)

    private struct ActorGolden {
        let id: String
        let role: Role
        let x: Float
        let y: Float
        let pg: UInt32
        let wing: UInt32
        let interior: UInt32
        let rebound: UInt32
        let threat: UInt32
        let pass: UInt32
    }

    private func checkGoldens(_ court: Court, _ goldens: [ActorGolden], file: StaticString = #filePath,
                              line: UInt = #line) {
        XCTAssertEqual(court.actors.map { $0.id }, goldens.map { $0.id }, file: file, line: line)
        for g in goldens {
            let a = actor(court, g.id)
            XCTAssertEqual(a.role, g.role, "\(g.id) role", file: file, line: line)
            XCTAssertEqual(a.x, g.x, "\(g.id) x", file: file, line: line)
            XCTAssertEqual(a.y, g.y, "\(g.id) y", file: file, line: line)
            XCTAssertEqual(court.pointGuardRoleScore(actor: a).bitPattern, g.pg, "\(g.id) pg", file: file, line: line)
            XCTAssertEqual(court.wingRoleScore(actor: a).bitPattern, g.wing, "\(g.id) wing", file: file, line: line)
            XCTAssertEqual(court.interiorRoleScore(actor: a).bitPattern, g.interior, "\(g.id) int", file: file, line: line)
            XCTAssertEqual(court.reboundSkillProxy(actor: a).bitPattern, g.rebound, "\(g.id) reb", file: file, line: line)
            XCTAssertEqual(court.interiorThreatScore(actor: a).bitPattern, g.threat, "\(g.id) threat", file: file, line: line)
            XCTAssertEqual(court.passingSkillProxy(actor: a).bitPattern, g.pass, "\(g.id) pass", file: file, line: line)
        }
    }

    func testConfigureTwoOnTwoRolesScoresAndFormation() {
        let court = roster1()
        checkGoldens(court, [
            // 6b21d6b: Flare (1.90 m) scores INTERIOR 88.74 against WING 84.28, more than the margin of 4.
            ActorGolden(id: "H0", role: .POINT_GUARD, x: 834, y: 589, pg: 0x42ad9f3d, wing: 0x42a975c3,
                        interior: 0x428bc28f, rebound: 0x3f3ebee0, threat: 0x3f3d70a5, pass: 0x3f65a1ca),
            ActorGolden(id: "H1", role: .INTERIOR, x: 999, y: 424, pg: 0x426ad07d, wing: 0x428423d7,
                        interior: 0x42a9cccd, rebound: 0x3f4fbe77, threat: 0x3f55c91c, pass: 0x3f221965),
            ActorGolden(id: "O0", role: .POINT_GUARD, x: 834, y: 524, pg: 0x42ae0fc5, wing: 0x42b0b334,
                        interior: 0x42a151ec, rebound: 0x3f4db22d, threat: 0x3f528f5c, pass: 0x3f63bcd4),
            ActorGolden(id: "O1", role: .INTERIOR, x: 669, y: 402, pg: 0x42a35dcd, wing: 0x42a88f5b,
                        interior: 0x42b17ae2, rebound: 0x3f614121, threat: 0x3f6594af, pass: 0x3f5930bd),
        ])
        XCTAssertTrue(actor(court, "H0").controlled)
        XCTAssertFalse(actor(court, "H1").controlled)
        XCTAssertEqual(court.activeHumanActorId, "H0")
        XCTAssertNil(court.possession)
        XCTAssertFalse(court.ballVisible)
        XCTAssertEqual(court.teamSize, 2)
        XCTAssertEqual(court.currentBallSkinResId, R.drawable.basketball)
    }

    func testConfigureThreeOnThreeRolesScoresAndFormation() {
        let court = makeCourt(teamSize: 3, humans: ["bob", "rooza", "unicorn_32"],
                              opponents: ["kyra", "ace_23", "buddy_23"])
        checkGoldens(court, [
            ActorGolden(id: "H0", role: .WING, x: 629, y: 509, pg: 0x427ab368, wing: 0x4271ae14,
                        interior: 0x4256f5c3, rebound: 0x3f0fe5c9, threat: 0x3f0a71de, pass: 0x3f21e4f8),
            ActorGolden(id: "H1", role: .POINT_GUARD, x: 834, y: 589, pg: 0x42b9bac6, wing: 0x42a1999a,
                        interior: 0x4269ae14, rebound: 0x3f26c8b3, threat: 0x3f25fd8a, pass: 0x3f70068d),
            ActorGolden(id: "H2", role: .INTERIOR, x: 999, y: 424, pg: 0x426cf93e, wing: 0x427eccce,
                        interior: 0x429e3d70, rebound: 0x3f39a6b6, threat: 0x3f493dda, pass: 0x3f20346e),
            ActorGolden(id: "O0", role: .INTERIOR, x: 669, y: 402, pg: 0x42a7d3f8, wing: 0x42a6570a,
                        interior: 0x42a77ae1, rebound: 0x3f59a6b6, threat: 0x3f57a0fa, pass: 0x3f5ba5e4),
            ActorGolden(id: "O1", role: .WING, x: 1039, y: 469, pg: 0x42b3f070, wing: 0x42aeccce,
                        interior: 0x4293ae14, rebound: 0x3f49a026, threat: 0x3f4a29c8, pass: 0x3f6cd9e8),
            ActorGolden(id: "O2", role: .POINT_GUARD, x: 834, y: 524, pg: 0x42ba1893, wing: 0x429cb334,
                        interior: 0x4240e147, rebound: 0x3f0703af, threat: 0x3f0ce703, pass: 0x3f6f9db2),
        ])
    }

    func testRoleTiesKeepTheFirstMaximumAndTheWingInteriorMarginOfFour() {
        // Two Gayas (kyra) share every rating: the first one (H0) becomes the PG, the other one is a WING because its
        // interior score (0x42a77ae1, 83.74) is above wing (0x42a6570a, 83.17) but not by 4 (6b21d6b: zephyr and kyra
        // no longer share their ratings).
        let court = makeCourt(teamSize: 2, humans: ["kyra", "kyra"], opponents: ["ace_23", "bob"])
        XCTAssertEqual(court.actors.map { $0.role }, [.POINT_GUARD, .WING, .POINT_GUARD, .WING])
        XCTAssertEqual(court.actors.map { $0.x }, [834, 629, 834, 1039])
        XCTAssertEqual(court.actors.map { $0.y }, [589, 509, 524, 469])
    }

    func testConfigurePadsAndTruncatesTheRostersWithWomanDark() {
        let short = makeCourt(teamSize: 3, humans: ["nova"], opponents: ["flare"])
        XCTAssertEqual(short.actors.map { $0.id }, ["H0", "H1", "H2", "O0", "O1", "O2"])
        XCTAssertEqual(short.actors.map { $0.characterId },
                       ["nova", "woman_dark", "woman_dark", "flare", "woman_dark", "woman_dark"])
        let long = makeCourt(teamSize: 7, humans: ["nova", "flare", "kyra", "bob"], opponents: ["ace_23", "zephyr", "bob"])
        XCTAssertEqual(long.teamSize, 3)
        XCTAssertEqual(long.actors.map { $0.characterId }, ["nova", "flare", "kyra", "ace_23", "zephyr", "bob"])
        let unknown = makeCourt(teamSize: 1, humans: ["nobody"], opponents: [])
        XCTAssertEqual(unknown.teamSize, 2)
        XCTAssertEqual(unknown.actors.count, 4)
        XCTAssertEqual(unknown.actors[0].characterId, "nobody")
        XCTAssertEqual(unknown.actors[0].profile, TripleShotCharacterRoster.womanDark)
    }

    // MARK: - Defensive planning (spec 11 section 4.9)

    func testDefensiveAssignmentsAreGreedyAndInsertionOrdered() {
        let court = makeCourt(teamSize: 3, humans: ["bob", "rooza", "unicorn_32"],
                              opponents: ["kyra", "ace_23", "buddy_23"])
        court.rebuildDefensiveAssignments(offenseTeam: .OPPONENT)
        XCTAssertEqual(court.defensiveAssignments.keys, ["H0", "H2", "H1"])           // JVM: H0>O1,H2>O0,H1>O2
        XCTAssertEqual(court.defensiveAssignments.values, ["O1", "O0", "O2"])
        court.rebuildDefensiveAssignments(offenseTeam: .HUMAN)
        XCTAssertEqual(court.defensiveAssignments.keys, ["O0", "O1", "O2"])           // JVM: O0>H2,O1>H0,O2>H1
        XCTAssertEqual(court.defensiveAssignments.values, ["H2", "H0", "H1"])
        let pairs = court.assignmentActors()
        XCTAssertEqual(pairs.keys, ["O0", "O1", "O2"])
        XCTAssertEqual(pairs.values.map { $0.id }, ["H2", "H0", "H1"])

        let three = roster2()
        three.rebuildDefensiveAssignments(offenseTeam: .OPPONENT)
        XCTAssertEqual(three.defensiveAssignments.keys, ["H0", "H2", "H1"])           // JVM: H0>O0,H2>O2,H1>O1
        XCTAssertEqual(three.defensiveAssignments.values, ["O0", "O2", "O1"])
    }

    func testTwoOnTwoAlwaysPlaysManWithoutConsumingARandomDraw() {
        let court = roster1(seed: 12345)
        XCTAssertEqual(court.chooseDefenseScheme(defenseTeam: .OPPONENT, offenseTeam: .HUMAN), .MAN_TO_MAN)
        XCTAssertEqual(court.random.nextInt(), KotlinRandom(seed: Int64(12345)).nextInt())
    }

    func testThreeOnThreeZoneRollUsesTheThreatCounts() {
        // Roster 2: the human offense has paint threats and two shooters -> zoneChance 0.24 (JVM ZONE line; 6b21d6b:
        // three paint threats, two shooters); bob/rooza/unicorn_32 have two paint threats and at most one shooter -> 0.42.
        var sawZone = false
        var sawMan = false
        for seed in Int64(1)...Int64(40) {
            let court = roster2(seed: seed)
            let expectedRoll = KotlinRandom(seed: seed).nextFloat()
            let scheme = court.chooseDefenseScheme(defenseTeam: .OPPONENT, offenseTeam: .HUMAN)
            XCTAssertEqual(scheme, expectedRoll < 0.24 ? .ZONE : .MAN_TO_MAN, "seed \(seed)")
            if scheme == .ZONE { sawZone = true } else { sawMan = true }
            let other = makeCourt(teamSize: 3, humans: ["bob", "rooza", "unicorn_32"],
                                  opponents: ["kyra", "ace_23", "buddy_23"], seed: seed)
            XCTAssertEqual(other.chooseDefenseScheme(defenseTeam: .OPPONENT, offenseTeam: .HUMAN),
                           expectedRoll < 0.42 ? .ZONE : .MAN_TO_MAN, "seed \(seed)")
        }
        XCTAssertTrue(sawZone)
        XCTAssertTrue(sawMan)
    }

    func testHumanGuidanceAlwaysReadsTheH0Assignment() {
        let seed: Int64 = 3
        let court = roster2(seed: seed)
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .OPPONENT)
        let expectedScheme: Court.DefenseScheme = KotlinRandom(seed: seed).nextFloat() < 0.24 ? .ZONE : .MAN_TO_MAN
        XCTAssertEqual(court.defendingTeam, .HUMAN)
        XCTAssertEqual(court.activeDefenseScheme, expectedScheme)
        XCTAssertEqual(court.defensiveAssignments["H0"], "O0")
        let nova = actor(court, "O0").profile.displayName
        XCTAssertEqual(court.humanGuidance(),
                       Court.HumanGuidance(role: .POINT_GUARD, matchupName: nova, defenseScheme: expectedScheme))
        XCTAssertEqual(listener.guidances.last, court.humanGuidance())

        court.setControlled(id: "H1")
        // The role follows the controlled player; the matchup is still H0's (Android quirk, spec 11 section 8.1 #18).
        XCTAssertEqual(court.humanGuidance(),
                       Court.HumanGuidance(role: .INTERIOR, matchupName: nova, defenseScheme: expectedScheme))
        XCTAssertEqual(listener.guidances.last?.role, .INTERIOR)   // forced notification on a defensive switch
        XCTAssertTrue(actor(court, "H1").controlled)
        XCTAssertFalse(actor(court, "H0").controlled)
    }

    func testHumanGuidancePreviewsTheSameRoleBeforeAnyPlan() {
        let court = roster2()
        let guidance = court.humanGuidance()
        XCTAssertEqual(guidance.role, .POINT_GUARD)
        XCTAssertEqual(guidance.matchupName, actor(court, "O0").profile.displayName)   // first opponent PG
        XCTAssertEqual(guidance.defenseScheme, .MAN_TO_MAN)
    }

    // MARK: - Possessions (spec 11 section 4.1)

    func testHumanPossessionAlwaysStartsWithH0() {
        let court = roster2()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.setControlled(id: "H2")
        court.startPossession(team: .HUMAN)
        XCTAssertTrue(actor(court, "H0").hasBall)
        XCTAssertEqual(court.actors.filter { $0.hasBall }.count, 1)
        XCTAssertEqual(court.activeHumanActorId, "H0")
        XCTAssertEqual(court.actors.filter { $0.controlled }.map { $0.id }, ["H0"])
        XCTAssertEqual(actor(court, "H0").facing, .BACK)
        XCTAssertEqual(court.possession, .HUMAN)
        XCTAssertEqual(court.defendingTeam, .OPPONENT)
        XCTAssertEqual(court.trackedHandlerId, "H0")
        XCTAssertEqual(court.possessionStartedAt, court.gameTime())
        XCTAssertTrue(court.ballVisible)
        XCTAssertEqual(listener.possessions, [.HUMAN])
        // Every defender can reach at once (lastStealAttempt pre-armed TEAM_STEAL_RETRY_MS ago).
        for defender in court.actors.filter({ $0.team == .OPPONENT }) {
            XCTAssertEqual(defender.lastStealAttempt, court.gameTime() - 980)
            XCTAssertEqual(defender.screenedUntil, 0)
        }

        court.startPossession(team: .OPPONENT)
        XCTAssertTrue(actor(court, "O0").hasBall)   // nova is the opponent POINT_GUARD
        XCTAssertFalse(actor(court, "H0").hasBall)
        XCTAssertEqual(actor(court, "O0").facing, .FRONT)
        XCTAssertEqual(listener.possessions, [.HUMAN, .OPPONENT])
    }

    func testDeadBallRestartFormationAfterAMadeBasket() {
        let court = roster2()
        // Android 26e145b: this formation is the practice drills' restart; a match restarts with an inbound (below).
        court.practiceAction = { _, _ in }
        court.startPossession(team: .HUMAN, restartFromOwnBaseline: true)
        XCTAssertEqual([actor(court, "H0").x, actor(court, "H0").y], [834, 686])
        XCTAssertEqual([actor(court, "H1").x, actor(court, "H1").y], [679, 608])
        XCTAssertEqual([actor(court, "H2").x, actor(court, "H2").y], [1033, 550])
        XCTAssertEqual(actor(court, "H1").facing, .FRONT)
        XCTAssertEqual(actor(court, "H2").facing, .FRONT)
        XCTAssertEqual(actor(court, "H1").motion, .IDLE)
        // The defense resets to its defending shell at the top basket.
        XCTAssertEqual([actor(court, "O0").x, actor(court, "O0").y], [834, 524])
        XCTAssertEqual([actor(court, "O1").x, actor(court, "O1").y], [669, 402])
        XCTAssertEqual([actor(court, "O2").x, actor(court, "O2").y], [1039, 469])

        court.startPossession(team: .OPPONENT, restartFromOwnBaseline: true)
        XCTAssertEqual([actor(court, "O0").x, actor(court, "O0").y], [834, 376])
        XCTAssertEqual([actor(court, "O1").x, actor(court, "O1").y], [679, 454])
        XCTAssertEqual([actor(court, "O2").x, actor(court, "O2").y], [1033, 512])
        XCTAssertEqual(actor(court, "O1").facing, .BACK)
        XCTAssertEqual(actor(court, "O0").motion, .DRIBBLE)
        XCTAssertNil(court.inbound)
    }

    /// Android 26e145b (review 7.3): after a basket in a match a computer teammate throws the ball in from behind the end
    /// line of the person's own basket to the person's player; the clocks wait for the catch. (Since Android 01d5c69 the
    /// throw-in can be stolen like any pass; practiceQuiet keeps every defender off the ball here, so the person's
    /// player is open and catches it.)
    func testAMatchRestartAfterABasketIsAThrowInFromBehindTheEndLine() throws {
        let court = roster2()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN, restartFromOwnBaseline: true)
        let ib = try XCTUnwrap(court.inbound)
        XCTAssertNil(court.possession, "the clocks wait for the catch")
        XCTAssertEqual(court.possessionStartedAt, 0)
        XCTAssertEqual(ib.team, .HUMAN)
        XCTAssertTrue(ib.afterBasket)
        XCTAssertEqual(ib.receiverId, "H0", "the person's own player catches")
        XCTAssertNotEqual(ib.inbounderId, "H0")
        XCTAssertEqual(ib.phase, .READY, "no ball on the floor: he starts at the spot with the ball")
        let inbounder = actor(court, ib.inbounderId)
        XCTAssertTrue(inbounder.hasBall)
        XCTAssertEqual(court.actors.filter { $0.hasBall }.count, 1)
        XCTAssertTrue(court.ballVisible)
        XCTAssertNil(court.deadBall)
        XCTAssertTrue(actor(court, "H0").controlled)
        XCTAssertEqual(listener.shotClocks.last, 24)
        XCTAssertTrue(listener.possessions.isEmpty)
        // Out of bounds behind the end line of his own basket.
        let feet = court.feetWorld(actor: inbounder)
        XCTAssertEqual(feet.x, ib.spot.inbounder.x, accuracy: 0.001)
        XCTAssertEqual(feet.z, ib.spot.inbounder.z, accuracy: 0.001)
        XCTAssertTrue(InboundRules.outside(x: feet.x, z: feet.z))
        XCTAssertTrue(abs(feet.z) > TeamCourtFloor.END_LINE_M)
        let ownHoop = court.defendingHoop(team: .HUMAN)
        let ownRing = TripleShotWorldCoordinates.team(sourceX: ownHoop.footX, sourceY: ownHoop.footY)
        XCTAssertEqual(feet.z.ksign, ownRing.z.ksign, "behind his own basket")
        // The pass after the beat at the spot (at the latest after the longest wait for the receiver).
        AndroidKitTestLoop.advance(millis: InboundRules.MAX_RECEIVER_WAIT_MS)
        court.updateInbound(now: court.gameTime())
        XCTAssertEqual(ib.phase, .PASS)
        XCTAssertTrue(court.ballInFlight)
        XCTAssertEqual(court.ballFlightKind, .PASS)
        XCTAssertFalse(inbounder.hasBall)
        AndroidKitTestLoop.advance(millis: 500)
        // The catch starts the possession and the shot clock; the inbounder may step back in from outside.
        XCTAssertNil(court.inbound)
        XCTAssertTrue(actor(court, "H0").hasBall)
        XCTAssertEqual(court.possession, .HUMAN)
        XCTAssertGreaterThan(court.possessionStartedAt, 0)
        XCTAssertEqual(court.returningInbounderId, ib.inbounderId)
        XCTAssertEqual(listener.possessions, [.HUMAN])
    }

    /// Android 01d5c69 (4366215, owner 2026-12-10: "a throw-in can be stolen"): a stolen or deflected throw-in is the
    /// defending team's ball at once with the usual "Pass intercepted!" (no whistle); the possession and the shot clock
    /// start at that touch, and the inbounder may step back in from outside.
    func testAStolenThrowInIsTheDefendingTeamsBallAtOnce() throws {
        let court = roster2()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN, restartFromOwnBaseline: true)
        let ib = try XCTUnwrap(court.inbound)
        XCTAssertNil(court.possession)
        let thief = actor(court, "O1")
        court.stealInbound(catcher: thief)
        XCTAssertNil(court.inbound)
        XCTAssertTrue(thief.hasBall)
        XCTAssertEqual(court.actors.filter { $0.hasBall }.count, 1)
        XCTAssertEqual(court.possession, .OPPONENT)
        XCTAssertEqual(court.possessionStartedAt, court.gameTime(), "the clocks start at the touch")
        XCTAssertEqual(court.returningInbounderId, ib.inbounderId)
        XCTAssertEqual(listener.possessions, [.OPPONENT])
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_pass_intercepted))
        XCTAssertEqual(listener.statuses.last?.1, .OPPONENT)
    }

    /// Android 01d5c69 (4366215, game/InboundDefense): during a throw-in each defender guards his own man. After a
    /// whistle the receiver's defender denies him, the inbounder's defender stands inside the line and the others mark
    /// their men; after a basket only the presser denies and the rest run back (no spot).
    func testTheDefenceGuardsItsMenDuringAThrowIn() throws {
        let court = roster2()
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN, restartFromOwnBaseline: true)
        let ib = try XCTUnwrap(court.inbound)
        let receiver = actor(court, ib.receiverId)
        let defenders = court.actors.filter { $0.team == .OPPONENT }
        XCTAssertEqual(court.defensiveAssignments.count, defenders.count, "each defender has his man")
        for d in defenders {
            let expected: InboundDefense.Job = d.id == ib.presserId ? .DENY : .RETREAT
            XCTAssertEqual(court.inboundJob(defender: d, ib: ib), expected)
            if expected == .RETREAT {
                XCTAssertNil(court.inboundDefenderSpot(defender: d, ib: ib, receiver: receiver, placing: true))
            }
        }
        // The same throw-in after a whistle.
        let whistle = Court.Inbound(team: .HUMAN, inbounderId: ib.inbounderId, receiverId: ib.receiverId, spot: ib.spot,
                                    afterBasket: false, phase: .READY, phaseAt: court.gameTime(), presserId: nil)
        let feet = court.feetWorld(actor: receiver)
        for d in defenders {
            let man = court.defensiveAssignments[d.id]
            let job = court.inboundJob(defender: d, ib: whistle)
            let spot = try XCTUnwrap(court.inboundDefenderSpot(defender: d, ib: whistle, receiver: receiver, placing: true))
            XCTAssertTrue(InboundDefense.inside(spot))
            if man == ib.receiverId {
                XCTAssertEqual(job, .DENY)
                XCTAssertEqual(spot, InboundDefense.denySpot(InboundRules.Point(feet.x, feet.z), ib.spot.inbounder))
            } else if man == ib.inbounderId {
                XCTAssertEqual(job, .GUARD_INBOUNDER)
            } else {
                XCTAssertEqual(job, .MARK)
            }
        }
    }

    func testSizeChangeRestoresTheInitialFormationOnlyWithoutPossession() {
        let court = roster1()
        actor(court, "H0").x = 400
        actor(court, "O1").y = 700
        court.layout(0, 0, 1000, 2000)                       // e.g. a rotation during a question
        XCTAssertEqual([actor(court, "H0").x, actor(court, "H0").y], [834, 589])
        XCTAssertEqual([actor(court, "O1").x, actor(court, "O1").y], [669, 402])   // 6b21d6b: Flare is the INTERIOR
        court.startPossession(team: .HUMAN)
        actor(court, "H1").x = 2000
        actor(court, "O0").x = 500
        court.layout(0, 0, 2000, 1000)                       // live possession: actors are only clamped
        XCTAssertEqual(actor(court, "H1").x, 1359)
        XCTAssertEqual(actor(court, "O0").x, 500)
    }

    func testClearForQuestionStopsPlayAndInitialisesAnUnsetCamera() {
        let court = makeCourt(teamSize: 2, humans: ["woman_dark"], opponents: ["nova"], layout: false)
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.startPossession(team: .HUMAN)
        XCTAssertFalse(court.cameraInitialized)   // no size yet: updateCamera is a no-op
        court.clearForQuestion()
        XCTAssertNil(court.possession)
        XCTAssertEqual(court.possessionStartedAt, 0)
        XCTAssertFalse(court.ballVisible)
        XCTAssertTrue(court.actors.allSatisfy { !$0.hasBall && $0.motion == .IDLE })
        XCTAssertTrue(court.cameraInitialized)
        XCTAssertEqual(court.cameraZoom, 2.15)
        XCTAssertEqual(court.cameraCenterX, 836)
        XCTAssertEqual(court.cameraCenterY, 470.5)
        XCTAssertEqual(listener.shotQualities.last?.0, 0)
        XCTAssertEqual(listener.shotQualities.last?.1, false)
    }

    func testSetActorBoostClampsAndSnapshotsFollowActorOrder() {
        let court = roster1()
        court.setActorBoost(actorId: "H0", boost01: 0.9)
        court.setActorBoost(actorId: "O1", boost01: -1)
        court.setActorBoost(actorId: "missing", boost01: 0.2)
        let snapshots = court.actorSnapshots()
        XCTAssertEqual(snapshots.map { $0.id }, ["H0", "H1", "O0", "O1"])
        XCTAssertEqual(snapshots[0], Court.ActorSnapshot(id: "H0", team: .HUMAN, characterId: "woman_dark", sourceX: 834,
                                                         sourceY: 589, hasBall: false, controlled: true, boost01: 0.35))
        XCTAssertEqual(snapshots[3].boost01, 0)
        XCTAssertEqual(court.humanActorIds(), ["H0", "H1"])
        XCTAssertEqual(court.opponentActorIds(), ["O0", "O1"])
    }

    func testPracticeEventsAreDroppedWithoutPossession() {
        let court = roster1()
        var events: [(BasketballSkill, Double)] = []
        court.practiceAction = { skill, amount in events.append((skill, amount)) }
        court.practiceEvent(skill: .PASS)
        XCTAssertTrue(events.isEmpty)
        court.startPossession(team: .HUMAN)
        court.practiceEvent(skill: .PASS)
        court.practiceEvent(skill: .MOVE, amount: 0.25)
        XCTAssertEqual(events.map { $0.0 }, [.PASS, .MOVE])
        XCTAssertEqual(events.map { $0.1 }, [1.0, 0.25])
    }

    // MARK: - Clocks (spec 11 sections 4.1, 4.2, 4.11)

    func testPauseFreezesGameTimeAndResumeContinuesFromTheFrozenValue() {
        let court = roster1()
        let before = court.gameTime()
        court.setMatchPaused(paused: true)
        let frozen = court.gameTime()
        AndroidKitTestLoop.advance(millis: 1200)
        XCTAssertEqual(court.gameTime(), frozen)
        court.setMatchPaused(paused: true)                 // pausing twice keeps the first pause time
        XCTAssertEqual(court.gameTime(), frozen)
        court.setMatchPaused(paused: false)
        XCTAssertLessThan(court.gameTime() - frozen, 100)
        XCTAssertEqual(court.gameTime(), before)           // the fake clock did not move outside the pause
        XCTAssertEqual(court.pausedDuration, 1200)
        XCTAssertEqual(court.lastLiveTick, 0)
        AndroidKitTestLoop.advance(millis: 40)
        XCTAssertEqual(court.gameTime(), before + 40)
    }

    func testPostActionRunsOnTheGameClockAndWaitsOutPauses() {
        let court = roster1()
        var ran = 0
        court.postAction(action: { ran += 1 }, delay: 100)
        AndroidKitTestLoop.advance(millis: 50)
        court.setMatchPaused(paused: true)
        AndroidKitTestLoop.advance(millis: 1000)            // paused: re-checked every 100 ms, never run
        XCTAssertEqual(ran, 0)
        court.setMatchPaused(paused: false)                 // 50 ms of game time remain
        AndroidKitTestLoop.advance(millis: 49)
        XCTAssertEqual(ran, 0)
        AndroidKitTestLoop.advance(millis: 1)
        XCTAssertEqual(ran, 1)
        AndroidKitTestLoop.advance(millis: 500)
        XCTAssertEqual(ran, 1)
    }

    func testShotClockCountsDownReportsLiveTimeAndExpiresIntoATurnover() {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true                          // freezes the AI defenders: nobody steals
        court.startPossession(team: .HUMAN)
        court.updateActors(now: court.gameTime())
        AndroidKitTestLoop.advance(millis: 1000)
        court.updateActors(now: court.gameTime())
        AndroidKitTestLoop.advance(millis: 22_001)
        court.updateActors(now: court.gameTime())
        XCTAssertEqual(listener.shotClocks, [24, 23, 1])
        XCTAssertEqual(listener.liveTimes, [0, 80, 80])
        XCTAssertEqual(court.possession, .HUMAN)
        AndroidKitTestLoop.advance(millis: 999)
        court.updateActors(now: court.gameTime())
        XCTAssertEqual(listener.shotClocks, [24, 23, 1, 0])
        XCTAssertNil(court.possession)
        XCTAssertEqual(listener.deadBalls, [.OPPONENT])
        let last = listener.statuses.last
        XCTAssertTrue(last?.0 == "24 seconds \u{2014} other team's ball" || last?.0 == hebrewShotClock)
        XCTAssertEqual(last?.1, .HUMAN)
        // Android 26e145b (review 7.2 / 7.3): the whistle leaves the ball where it dropped from the hands (a dead ball),
        // and the next possession starts with an inbound: the shot clock shows 24 at once and both clocks stay stopped
        // until the throw-in is caught.
        XCTAssertNotNil(court.deadBall)
        court.startPossession(team: .OPPONENT)
        XCTAssertNotNil(court.inbound)
        XCTAssertNil(court.possession)
        XCTAssertEqual(listener.shotClocks.last, 24)
        let liveTimesBefore = listener.liveTimes.count
        court.updateActors(now: court.gameTime())
        XCTAssertEqual(listener.liveTimes.count, liveTimesBefore, "no live time before the catch")
        XCTAssertEqual(court.lastLiveTick, 0)                // clearForQuestion and the inbound reset the live tick
    }

    func testPracticeModeHasNoShotClockAndNoLiveTime() {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.practiceAction = { _, _ in }
        court.startPossession(team: .HUMAN)
        court.updateActors(now: court.gameTime())
        AndroidKitTestLoop.advance(millis: 30_000)
        court.updateActors(now: court.gameTime())
        XCTAssertTrue(listener.shotClocks.isEmpty)
        XCTAssertTrue(listener.liveTimes.isEmpty)
        XCTAssertEqual(court.possession, .HUMAN)
    }

    func testDribbleRhythmFollowsTheRunningSpeedFromTheCatch() {
        // Android 6b21d6b (30884dd, game/DribbleClock): the bounce starts in the hand when the ball is caught
        // (possessionReceivedAt) and its rhythm follows the dribbler's own running speed, the computer's players too
        // (the java hashCode offsets and the fixed 740 ms period are gone). (dribblePhase bits, dribbleBounce bits)
        // every 32 ms from the catch at 1000 ms, standing and then running 12 source px (0.17 m) per frame, printed on
        // the JVM by the 6b21d6b updateDribbleRhythm with game/DribbleClock.
        let court = Court()
        let standing: [(UInt32, UInt32)] = [
            (0x00000000, 0x00000000), (0x3d5a740e, 0x40f57bce), (0x3dda740e, 0x41720bbe), (0x3e23d70a, 0x41b1490e),
            (0x3e5a740e, 0x41e49518), (0x3e888889, 0x4208bd19), (0x3ea3d70b, 0x421b5b39), (0x3ebf258d, 0x42299f72),
            (0x3eda740f, 0x42332376), (0x3ef5c291, 0x4237a30d),
        ]
        let running: [(UInt32, UInt32)] = [
            (0x00000000, 0x00000000), (0x3d65043a, 0x41009dff), (0x3de9b53e, 0x41811f13), (0x3e32828d, 0x41bf9d62),
            (0x3e71f282, 0x41f8c21d), (0x3e9974c9, 0x4214c37e), (0x3eba9694, 0x42278ff7), (0x3edc44b0, 0x42339867),
            (0x3efe687c, 0x4237fdc1), (0x3f10773d, 0x423441a1),
        ]
        for (label, rows, step) in [("standing", standing, Float(0)), ("running", running, Float(12))] {
            let a = Court.Actor(id: "H0", team: .HUMAN, characterId: "woman_dark",
                                profile: TripleShotCharacterRoster.womanDark, x: 834, y: 600, hasBall: true)
            a.possessionReceivedAt = 1000
            var now: Int64 = 1000
            for (i, (phase, bounce)) in rows.enumerated() {
                court.updateDribbleRhythm(actor: a, now: now)
                XCTAssertEqual(a.dribblePhase.bitPattern, phase, "\(label) \(i) phase")
                XCTAssertEqual(a.dribbleBounce.bitPattern, bounce, "\(label) \(i) bounce")
                XCTAssertEqual(a.dribbleHandSign, 1)
                now += 32
                a.x += step
            }
            XCTAssertEqual(a.dribbleClock.speedMps > 4, step > 0, label)
        }
        // Android 6c38131 (938db79): the hand is kept until a deliberate crossover; mirroring no longer sets it.
        let mirrored = Court.Actor(id: "H0", team: .HUMAN, characterId: "woman_dark",
                                   profile: TripleShotCharacterRoster.womanDark, x: 0, y: 0, hasBall: true, mirror: true)
        court.updateDribbleRhythm(actor: mirrored, now: 310)
        XCTAssertEqual(mirrored.dribbleHandSign, 1)
        let leftHand = Court.Actor(id: "H0", team: .HUMAN, characterId: "woman_dark",
                                   profile: TripleShotCharacterRoster.womanDark, x: 0, y: 0, hasBall: true)
        leftHand.dribbleHandSign = -1
        court.updateDribbleRhythm(actor: leftHand, now: 310)
        XCTAssertEqual(leftHand.dribbleHandSign, -1)
        let empty = Court.Actor(id: "H0", team: .HUMAN, characterId: "woman_dark",
                                profile: TripleShotCharacterRoster.womanDark, x: 0, y: 0, dribblePhase: 0.25,
                                dribbleBounce: 12)
        court.updateDribbleRhythm(actor: empty, now: 310)
        XCTAssertEqual(empty.dribbleBounce, 0)
        XCTAssertEqual(empty.dribblePhase, 0.25)
    }

    func testHandlerTrackingRestartsTheHandlerClock() {
        let court = roster1()
        court.startPossession(team: .HUMAN)
        let start = court.gameTime()
        AndroidKitTestLoop.advance(millis: 500)
        court.updateHandlerTracking(now: court.gameTime())
        XCTAssertEqual(court.trackedHandlerSince, start)      // same handler: unchanged
        actor(court, "H0").hasBall = false
        actor(court, "H1").hasBall = true
        court.updateHandlerTracking(now: court.gameTime())
        XCTAssertEqual(court.trackedHandlerId, "H1")
        XCTAssertEqual(court.trackedHandlerSince, start + 500)
        XCTAssertEqual(actor(court, "H1").possessionReceivedAt, start + 500)
        actor(court, "H1").hasBall = false
        court.updateHandlerTracking(now: court.gameTime())
        XCTAssertNil(court.trackedHandlerId)
        XCTAssertEqual(court.trackedHandlerSince, 0)
    }

    // MARK: - Shooting (spec 11 section 4.7)

    func testHumanBasePercentUsesTheZoneOfThePaintedLineInMetres() {
        // f5bc7f9 (82eb337, 04b5e70): zones are measured in floor metres from the basket, the 3-point line is the
        // painted one (fea74ed: 4.80 m straight on at sunset_pulse), and there is no "hold longer for a better shot"
        // any more. Expected values: a float32 emulation of the Kotlin humanBasePercent (25 + zone * 0.67 - contest +
        // boost - beyond-the-line penalty + finish bonus; fea74ed: a layup is the free 25 + zone * 0.67 + boost -
        // beyond + 6 and a dunk the free 72 + dunking * 0.25 + boost, both then through RimFinishRules, no contest here).
        let court = roster1()
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")   // woman_dark: inside 78, midRange 85 (6b21d6b), threePoint 86, dunking 72
        actor(court, "O0").x = 1350; actor(court, "O0").y = 260
        actor(court, "O1").x = 320; actor(court, "O1").y = 260
        // (y below the top hoop foot 304, metres, zone rating, JUMP_SHOT with boost 0 / 0.35)
        let cases: [(Float, Float, Int, Float, Float)] = [
            (354, 1.7, 78, 77.26, 80.06),     // inside 2.2 m: the inside rating
            (404, 3.4, 85, 81.95, 84.75),     // inside the painted line: mid-range (6b21d6b: midRange 85)
            (454, 5.1, 86, 82.62, 85.42),     // 0.30 m past the line: three, no heave penalty (fea74ed line 4.80)
        ]
        for (y, metres, zone, plain, boosted) in cases {
            h0.x = 834; h0.y = y
            XCTAssertEqual(court.contest01(shooter: h0), 0)
            XCTAssertEqual(court.metresToHoop(actor: h0), metres, accuracy: 0.0001)
            XCTAssertEqual(court.threeLineM(actor: h0), 4.80, accuracy: 0.0001)
            XCTAssertEqual(court.zoneRating(actor: h0), zone)
            court.setActorBoost(actorId: "H0", boost01: 0)
            XCTAssertEqual(court.humanBasePercent(actor: h0, finish: .JUMP_SHOT), plain, accuracy: 0.001, "y \(y)")
            XCTAssertEqual(court.humanBasePercent(actor: h0, finish: .LAYUP), plain + 6, accuracy: 0.001, "y \(y)")
            XCTAssertEqual(court.humanBasePercent(actor: h0, finish: .FADEAWAY), plain - 6, accuracy: 0.001, "y \(y)")
            XCTAssertEqual(court.humanBasePercent(actor: h0, finish: .DRIFT), plain - 4, accuracy: 0.001, "y \(y)")
            XCTAssertEqual(court.humanBasePercent(actor: h0, finish: .DUNK), 90, accuracy: 0.001, "y \(y)")
            court.setActorBoost(actorId: "H0", boost01: 0.35)
            XCTAssertEqual(court.humanBasePercent(actor: h0, finish: .JUMP_SHOT), boosted, accuracy: 0.001, "y \(y)")
            XCTAssertEqual(court.humanBasePercent(actor: h0, finish: .DUNK), 92.8, accuracy: 0.001, "y \(y)")
        }
    }

    func testSecondFingerStartsTheJumpAndLiftingItThrowsAtOnce() throws {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        let down = AndroidKitTestLoop.nowMillis
        XCTAssertTrue(court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, down, 100, 120)))
        XCTAssertTrue(court.onTouchEvent(touches(AMotionEvent.ACTION_POINTER_DOWN, actionIndex: 1, down,
                                                 ids: [0, 1], xs: [100, 400], ys: [120, 300])))
        // The press starts the shot at once: a standing shooter jumps in place, released by the finger.
        XCTAssertTrue(court.shotHoldActive)
        XCTAssertEqual(court.shotPointerId, 1)
        XCTAssertEqual(court.pendingShotActor, "H0")
        let shot = try XCTUnwrap(h0.shot)
        XCTAssertEqual(shot.plan.finish, .JUMP_SHOT)
        XCTAssertTrue(shot.timed)
        XCTAssertEqual(shot.basePercent, -1)
        XCTAssertEqual(shot.gatherMs, ShotRelease.GATHER_MS)
        XCTAssertEqual(shot.airMs, ShotRelease.airMs(jumping: h0.profile.ratings.jumping))
        XCTAssertEqual(h0.motion, .SHOT_LOW)                    // knees bend first
        XCTAssertTrue(h0.hasBall)
        XCTAssertEqual(listener.meters.last?.0, 0)              // the release meter starts empty ...
        XCTAssertEqual(listener.meters.last?.3, true)
        XCTAssertEqual(listener.shotQualities.last?.0, 0)       // ... and no chance is shown before the throw
        XCTAssertEqual(listener.shotQualities.last?.1, true)

        // At the top of the jump.
        AndroidKitTestLoop.advance(millis: shot.apexAt - shot.startedAt)
        court.updateActors(now: court.gameTime())
        XCTAssertEqual(h0.motion, .SHOT_SET)
        XCTAssertGreaterThan(h0.liftM, 0)
        XCTAssertGreaterThan(h0.jumpPx, 0)
        XCTAssertTrue(h0.hasBall)
        XCTAssertFalse(court.ballInFlight)

        // Letting go throws the ball at once, with the timing of this moment (the top: perfect).
        XCTAssertTrue(court.onTouchEvent(touches(AMotionEvent.ACTION_POINTER_UP, actionIndex: 1, down,
                                                 ids: [0, 1], xs: [100, 400], ys: [120, 300])))
        XCTAssertFalse(court.shotHoldActive)
        XCTAssertNil(court.pendingShotActor)
        XCTAssertTrue(court.ballInFlight)
        XCTAssertEqual(court.ballFlightKind, .SHOT)
        XCTAssertFalse(h0.hasBall)
        XCTAssertEqual(court.possession, .HUMAN)
        XCTAssertEqual(h0.motion, .RELEASE)
        XCTAssertTrue(shot.released)
        let release = try XCTUnwrap(listener.releases.last)
        XCTAssertEqual(release.1, .PERFECT)
        XCTAssertEqual(release.2, .JUMP_SHOT)
        XCTAssertEqual(release.0, court.humanBasePercent(actor: h0, finish: .JUMP_SHOT).toInt().coerceIn(5, 95))
        XCTAssertEqual(listener.meters.last?.3, false)          // the meter hides when the ball leaves

        // The body lands after the jump; the ball is still flying (a jump shot flies 1-1.35 s).
        AndroidKitTestLoop.advance(millis: shot.landAt - court.gameTime())
        court.updateActors(now: court.gameTime())
        XCTAssertNil(h0.shot)
        XCTAssertEqual(h0.liftM, 0)
        XCTAssertEqual(h0.jumpPx, 0)
        XCTAssertEqual(h0.motion, .IDLE)
        XCTAssertTrue(court.ballInFlight)
    }

    func testStartShotRequiresTheBallAndOneShotAtATime() throws {
        let court = roster1()
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        let h1 = actor(court, "H1")
        let jumper = TeamShotPlanner.Plan(finish: .JUMP_SHOT)
        XCTAssertFalse(court.startShot(actor: h1, plan: jumper, aiPercent: 50))   // no ball: ignored
        XCTAssertNil(court.pendingShotActor)
        XCTAssertTrue(court.startShot(actor: h0, plan: jumper, aiPercent: 50))
        XCTAssertEqual(court.pendingShotActor, "H0")
        XCTAssertEqual(h0.motion, .SHOT_LOW)
        let shot = try XCTUnwrap(h0.shot)
        XCTAssertFalse(shot.timed, "a computer percentage releases at the top by itself")
        XCTAssertEqual(shot.basePercent, 50)
        XCTAssertEqual(h0.actionLockUntil, shot.landAt + 120)
        h1.hasBall = true
        XCTAssertFalse(court.startShot(actor: h1, plan: jumper, aiPercent: 50))   // another shot is on: ignored
        XCTAssertEqual(court.pendingShotActor, "H0")
        h1.hasBall = false
        // Possession lost on the way up: at the top the ball is not released; the body just lands.
        court.possession = .OPPONENT
        AndroidKitTestLoop.advance(millis: shot.apexAt - shot.startedAt)
        court.updateShotMotion(actor: h0, now: court.gameTime())
        XCTAssertTrue(shot.released)
        XCTAssertNil(court.pendingShotActor)
        XCTAssertFalse(court.ballInFlight)
        XCTAssertTrue(h0.hasBall)
    }

    func testAShotOnItsWayUpBeatsTheShotClock() throws {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        court.updateActors(now: court.gameTime())
        XCTAssertTrue(court.startShot(actor: actor(court, "H0"), plan: TeamShotPlanner.Plan(finish: .JUMP_SHOT),
                                      aiPercent: 40))
        let shot = try XCTUnwrap(actor(court, "H0").shot)
        court.possessionStartedAt = court.gameTime() - 24_000         // the clock runs out now
        AndroidKitTestLoop.advance(millis: 30)
        XCTAssertLessThan(court.gameTime(), shot.apexAt, "still on the way up")
        court.updateActors(now: court.gameTime())
        XCTAssertEqual(court.shotClockLeftMs, 0)
        XCTAssertEqual(listener.shotClocks.last, 0)
        XCTAssertEqual(court.possession, .HUMAN, "no 24-second turnover while the shot is on its way up")
        XCTAssertTrue(listener.deadBalls.isEmpty)
    }

    func testHumanBlockAttemptOnAnOpponentShotJumpsIntoBlock() throws {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .OPPONENT)
        let shooter = actor(court, "O0")
        let defender = actor(court, "H0")
        defender.x = shooter.x + 20
        defender.y = shooter.y - 20
        XCTAssertTrue(court.startShot(actor: shooter, plan: TeamShotPlanner.Plan(finish: .JUMP_SHOT), aiPercent: 60))
        let shot = try XCTUnwrap(shooter.shot)
        AndroidKitTestLoop.advance(millis: shot.apexAt - shot.startedAt)
        court.updateShotMotion(actor: shooter, now: court.gameTime())   // the computer releases at the top
        XCTAssertTrue(court.ballInFlight)
        court.attemptHumanDefensiveAction()
        XCTAssertEqual(defender.motion, .BLOCK)
        XCTAssertGreaterThan(defender.jumpUntil, court.gameTime())
        XCTAssertEqual(defender.lastStealAttempt, court.gameTime())
        XCTAssertEqual(defender.actionLockUntil, defender.jumpUntil)
    }

    func testAShooterOnTheWayUpCanOnlyBeBlockedNeverStripped() throws {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .OPPONENT)
        let shooter = actor(court, "O0")
        let defender = actor(court, "H0")
        defender.x = shooter.x + 20
        defender.y = shooter.y - 20                               // 0.73 m: inside the 1.3 m block reach
        XCTAssertTrue(court.startShot(actor: shooter, plan: TeamShotPlanner.Plan(finish: .JUMP_SHOT), aiPercent: 60))
        let shot = try XCTUnwrap(shooter.shot)
        court.attemptHumanDefensiveAction()
        XCTAssertEqual(defender.motion, .BLOCK, "a jump to block, not a steal reach")
        XCTAssertEqual(defender.lastStealAttempt, court.gameTime())
        XCTAssertEqual(defender.actionLockUntil, defender.jumpUntil)
        XCTAssertFalse(court.ballInFlight)
        // Either the block roll knocked the ball loose (the shot then never leaves the hand) or the shooter goes on.
        XCTAssertEqual(court.looseBall, shot.released)
        XCTAssertEqual(shooter.hasBall, !shot.released)
    }
    /// The steal roll is the first random draw after configure in 2v2 (no zone roll): seed 4 draws 0.033 and seed 7
    /// draws 0.958. 6b21d6b (StealOdds): the chance is Maya's Stealing 74 against Nova's Ball handling 88, 0.29 times
    /// the reach share; b0a04a9 (780eaf2): the share is the Defender level's (StealOdds.personReachShare: 0.85 Easy, 0.65
    /// Normal, 0.45 Tough), at most 0.85 x 0.29 = 0.2465, so seed 4 succeeds and seed 7 fails at every level.
    /// 69f01a4 (e62a875): a tap from too far starts the run to the ball; the reach comes when the run is in range.
    private func stealScenario(seed: Int64) -> (Court, RecordingTeamListener, Court.Actor, Court.Actor) {
        let court = roster1(seed: seed)
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .OPPONENT)
        let handler = actor(court, "O0")
        let defender = actor(court, "H0")
        defender.x = handler.x
        defender.y = handler.y - 100                         // 3.4 m away: out of reach, no cooldown
        let cooldownBefore = defender.lastStealAttempt
        court.attemptHumanDefensiveAction()
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_steal_chase))
        XCTAssertEqual(listener.statuses.last?.1, .HUMAN)
        XCTAssertEqual(defender.lastStealAttempt, cooldownBefore)
        XCTAssertEqual(court.stealChaseTargetId, "O0", "the run to the ball starts")
        XCTAssertNotEqual(defender.motion, .STEAL)
        defender.y = handler.y - 20                          // 0.68 m: the run is in range
        court.updateHumanStealChase(now: court.gameTime())
        XCTAssertNil(court.stealChaseTargetId, "the reach ends the run")
        XCTAssertNil(court.stealLungeActorId, "0.68 m is inside the body gap: no lunge")
        XCTAssertEqual(defender.motion, .STEAL)
        XCTAssertEqual(defender.lastStealAttempt, court.gameTime())
        XCTAssertEqual(defender.actionLockUntil, court.gameTime() + 360)
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_steal_attempt))
        return (court, listener, handler, defender)
    }

    func testSuccessfulHumanStealTransfersTheBallAfterTheReach() {
        let (court, listener, handler, defender) = stealScenario(seed: 4)
        XCTAssertGreaterThanOrEqual(handler.actionLockUntil, court.gameTime() + 190)
        AndroidKitTestLoop.advance(millis: 149)
        XCTAssertTrue(handler.hasBall)                        // the reach frame shows first
        AndroidKitTestLoop.advance(millis: 1)
        XCTAssertFalse(handler.hasBall)
        XCTAssertTrue(defender.hasBall)
        XCTAssertEqual(court.possession, .HUMAN)
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_steal_success))
        XCTAssertEqual(listener.statuses.last?.1, .HUMAN)
        AndroidKitTestLoop.advance(millis: 370)
        XCTAssertEqual(defender.motion, .DRIBBLE)             // giveBall's pose: the 520 ms reset does not apply
    }

    func testFailedHumanStealResetsThePoseAfterTheReachPicture() {
        // 6b21d6b (game/StealReach): the reach picture stays up StealReach.POSE_MS (520 ms); the miss is still said at
        // 380 ms.
        let (court, listener, handler, defender) = stealScenario(seed: 7)
        XCTAssertEqual(StealReach.POSE_MS, 520)
        AndroidKitTestLoop.advance(millis: 519)
        XCTAssertEqual(defender.motion, .STEAL)
        AndroidKitTestLoop.advance(millis: 1)
        XCTAssertEqual(defender.motion, .IDLE)
        XCTAssertEqual(defender.actionLockUntil, 0)
        XCTAssertTrue(handler.hasBall)
        XCTAssertEqual(court.possession, .OPPONENT)
        // 69f01a4: the miss is said at once, in the computer team's tone.
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_steal_miss))
        XCTAssertEqual(listener.statuses.last?.1, .OPPONENT)
        court.attemptHumanDefensiveAction()                   // 650 ms cooldown since the attempt (520 ms ago)
        XCTAssertEqual(defender.motion, .IDLE)
        XCTAssertNil(court.stealChaseTargetId)
        // b0a04a9 (7bcead3): the tap is not lost; the reach comes as soon as the arm is back (130 ms later).
        XCTAssertTrue(court.defensiveTapQueued)
        court.attemptHumanDefensiveAction()                   // a second early tap queues nothing more
        XCTAssertTrue(court.defensiveTapQueued)
        AndroidKitTestLoop.advance(millis: 130)
        XCTAssertFalse(court.defensiveTapQueued)
        XCTAssertEqual(defender.motion, .STEAL)
        XCTAssertEqual(defender.lastStealAttempt, court.gameTime())
    }

    /// b0a04a9 (66bd3b9): on defense a tap on the ball or on the dribbler's drawn body steals even where a computer
    /// teammate's body is in front; any other tap on a computer teammate switches to him; nothing on offense.
    func testADefensiveTapOnTheDribblerStealsThroughATeammate() {
        let court = roster1()
        court.startPossession(team: .OPPONENT)
        let event = touch(AMotionEvent.ACTION_UP, 777, 50, 50)
        func pick(_ actorId: String?, ball: Bool, onHandler: Bool) {
            court.touchPicks[777] = Court.TouchPick(actorId: actorId, ball: ball, team: court.possession,
                                                     possessionAt: court.possessionStartedAt, onHandler: onHandler)
        }
        pick("H1", ball: false, onHandler: false)
        XCTAssertFalse(court.isDefensiveTap(e: event), "a computer teammate: switch to him")
        pick("H1", ball: false, onHandler: true)
        XCTAssertTrue(court.isDefensiveTap(e: event), "on the dribbler behind the teammate")
        pick("H1", ball: true, onHandler: false)
        XCTAssertTrue(court.isDefensiveTap(e: event), "on the ball behind the teammate")
        pick("H0", ball: false, onHandler: false)
        XCTAssertTrue(court.isDefensiveTap(e: event), "on the person's own player")
        pick(nil, ball: false, onHandler: false)
        XCTAssertTrue(court.isDefensiveTap(e: event), "on court space")
        pick("O1", ball: false, onHandler: false)
        XCTAssertTrue(court.isDefensiveTap(e: event), "on an opponent")
        court.startPossession(team: .HUMAN)
        pick(nil, ball: true, onHandler: true)
        XCTAssertFalse(court.isDefensiveTap(e: event), "not on defense")
        court.touchPicks.remove(777)
        XCTAssertFalse(court.isDefensiveTap(e: event), "no pick from the press")
    }

    func testAFarTapRunsTheDefenderToTheBallAndTheRunGivesUpInTime() {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .OPPONENT)
        let handler = actor(court, "O0")
        let defender = actor(court, "H0")
        defender.x = handler.x
        defender.y = handler.y - 150                         // 5.1 m away
        court.attemptHumanDefensiveAction()
        XCTAssertEqual(court.stealChaseTargetId, "O0")
        let startGap = court.floorDistance(a: defender, b: handler)
        AndroidKitTestLoop.advance(millis: 40)
        court.updateHumanStealChase(now: court.gameTime())
        XCTAssertLessThan(court.floorDistance(a: defender, b: handler), startGap, "the defender runs at the ball")
        XCTAssertEqual(defender.motion, .WALK)
        XCTAssertEqual(court.stealChaseTargetId, "O0")
        // A second tap while running keeps the run going (its clock restarts), it is not a reach from afar.
        AndroidKitTestLoop.advance(millis: 100)
        court.attemptHumanDefensiveAction()
        XCTAssertEqual(court.stealChaseStartedAt, court.gameTime())
        XCTAssertNotEqual(defender.motion, .STEAL)
        // A handler who keeps away is not chased forever.
        handler.y = defender.y + 200
        court.stealChaseStartedAt = court.gameTime() - TeamStealRules.CHASE_MAX_MS
        court.updateHumanStealChase(now: court.gameTime())
        XCTAssertNil(court.stealChaseTargetId)
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_steal_gave_up))
        XCTAssertEqual(listener.statuses.last?.1, .HUMAN)
        // Switching the controlled player ends a run.
        court.attemptHumanDefensiveAction()
        XCTAssertEqual(court.stealChaseTargetId, "O0")
        court.setControlled(id: "H1")
        XCTAssertNil(court.stealChaseTargetId)
    }

    func testAReachFromAlmostInRangeLungesTowardTheBallButNotIntoTheHandler() {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .OPPONENT)
        let handler = actor(court, "O0")
        let defender = actor(court, "H0")
        defender.x = handler.x
        defender.y = handler.y - 35                          // 1.19 m: in reach, outside the body gap
        let gap = court.floorDistance(a: defender, b: handler)
        court.attemptHumanDefensiveAction()
        XCTAssertEqual(defender.motion, .STEAL)
        XCTAssertEqual(court.stealLungeActorId, "H0")
        let lunge = TeamStealRules.lungeM(distanceM: gap)
        XCTAssertGreaterThan(lunge, 0)
        XCTAssertEqual(khypot((court.stealLungeToX - court.stealLungeFromX) * 0.014,
                              (court.stealLungeToY - court.stealLungeFromY) * 0.034), lunge, accuracy: 0.001)
        XCTAssertGreaterThan(court.stealLungeToY, court.stealLungeFromY, "toward the handler")
        AndroidKitTestLoop.advance(millis: TeamStealRules.LUNGE_MS)
        court.updateStealLunge(now: court.gameTime())
        XCTAssertNil(court.stealLungeActorId)
        XCTAssertGreaterThanOrEqual(court.floorDistance(a: defender, b: handler), TeamStealRules.BODY_GAP_M - 0.001)
    }

    // MARK: - Touch (spec 11 section 4.5) and movement (section 4.6)

    func testFiftyMovesWithOneTimestampDoNotMoveButRealTimeMovesDo() {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        let startX = h0.x, startY = h0.y
        let down = AndroidKitTestLoop.nowMillis
        _ = court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, down, 600, 500))
        for i in 1...50 {
            _ = court.onTouchEvent(touch(AMotionEvent.ACTION_MOVE, down, 600 + Float(i) * 8, 500))
        }
        XCTAssertTrue(court.dragMoved)
        XCTAssertLessThan(floorMetres(h0.x - startX, h0.y - startY), 0.35)
        _ = court.onTouchEvent(touch(AMotionEvent.ACTION_UP, down, 1000, 500))

        let x0 = h0.x, y0 = h0.y
        let down2 = AndroidKitTestLoop.nowMillis
        _ = court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, down2, 600, 500))
        for i in 1...10 {
            AndroidKitTestLoop.advance(millis: 35)
            _ = court.onTouchEvent(touch(AMotionEvent.ACTION_MOVE, down2, 600 + Float(i) * 40, 500))   // 20% of 2000 px
        }
        let moved = floorMetres(h0.x - x0, h0.y - y0)
        XCTAssertGreaterThan(moved, 0.15)
        XCTAssertLessThan(moved, 3)
        XCTAssertEqual(h0.motion, .DRIBBLE)
        XCTAssertEqual(court.possession, .HUMAN)
        _ = court.onTouchEvent(touch(AMotionEvent.ACTION_UP, down2, 1000, 500))
        XCTAssertEqual(h0.vx, 0)
        XCTAssertEqual(h0.vy, 0)
        XCTAssertEqual(court.dragPointerId, -1)
    }

    func testDribblingAcrossTheSidelineIsATurnover() {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        h0.x = 1358
        let down = AndroidKitTestLoop.nowMillis
        _ = court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, down, 600, 500))
        for i in 1...30 where court.possession != nil {
            AndroidKitTestLoop.advance(millis: 35)
            _ = court.onTouchEvent(touch(AMotionEvent.ACTION_MOVE, down, 600 + Float(i) * 40, 500))
        }
        XCTAssertLessThanOrEqual(AndroidKitTestLoop.nowMillis - down, 1200)
        XCTAssertNil(court.possession)
        XCTAssertEqual(h0.x, 1359)                           // clamped to the play rectangle
        XCTAssertFalse(h0.hasBall)
        XCTAssertEqual(listener.deadBalls, [.OPPONENT])
        let status = listener.statuses.last
        XCTAssertTrue(status?.0 == "Out of bounds" || status?.0 == hebrewOutOfBounds)
        XCTAssertEqual(status?.1, .HUMAN)                    // the offending team's tone
    }

    func testTouchIsIgnoredWhilePausedAndDuringADeadBall() {
        let court = roster1()
        court.setMatchPaused(paused: true)
        XCTAssertTrue(court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, AndroidKitTestLoop.nowMillis, 10, 10)))
        XCTAssertTrue(court.touchPicks.isEmpty)               // paused: not even the gesture detector runs
        court.setMatchPaused(paused: false)
        let down = AndroidKitTestLoop.nowMillis
        XCTAssertTrue(court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, down, 10, 10)))
        XCTAssertEqual(court.touchPicks.count, 1)             // the detector ran (onDown)
        XCTAssertEqual(court.dragPointerId, -1)               // possession == nil: no raw handling
    }

    func testTouchPicksKeepTheFourMostRecentGestures() {
        let court = roster1()
        var downs: [Int64] = []
        for _ in 0..<5 {
            let down = AndroidKitTestLoop.nowMillis
            downs.append(down)
            _ = court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, down, 50, 50))
            AndroidKitTestLoop.advance(millis: 50)
            _ = court.onTouchEvent(touch(AMotionEvent.ACTION_UP, down, 50, 50))
            AndroidKitTestLoop.advance(millis: 400)
        }
        XCTAssertEqual(court.touchPicks.keys, Array(downs.dropFirst()))
        let pick = court.touchPicks[downs[4]]!
        XCTAssertNil(pick.actorId)
        XCTAssertNil(pick.team)
        XCTAssertEqual(pick.possessionAt, 0)
        XCTAssertFalse(pick.onHandler, "b0a04a9: only a press on the other team's dribbler")
        // A pick is valid only for the possession it was taken in.
        let event = touch(AMotionEvent.ACTION_UP, downs[4], 50, 50)
        XCTAssertNotNil(court.touchPick(e: event))
        court.startPossession(team: .HUMAN)
        XCTAssertNil(court.touchPick(e: event))
    }

    // MARK: - Ball actions

    /// Android 111205e (a268ead, one screen at a time): the person's long press takes over from a computer teammate
    /// still on his way to a screen (he gives way), and while a teammate's screen is set and not over it is refused with
    /// R.string.minik_swish_team_screen_wait.
    func testCommandScreenAllowsOneScreenerOnTheHandler() {
        let court = roster2()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0"), h1 = actor(court, "H1"), h2 = actor(court, "H2")
        let now = court.gameTime()
        // A computer teammate on his way gives way to the one the person asked for.
        h1.screenTargetId = "H0"
        h1.screenStartedAt = now - 100
        court.commandScreen(screener: h2, ballHandler: h0)
        XCTAssertNil(h1.screenTargetId)
        XCTAssertEqual(h2.screenTargetId, "H0")
        XCTAssertEqual(h2.screenStartedAt, now)
        XCTAssertEqual(h2.screenPlantedAt, 0)
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_screen_set))
        XCTAssertEqual(listener.statuses.last?.1, .HUMAN)
        // A teammate's screen that is set and not over: the person is told to ask again in a moment.
        h2.screenTargetId = nil
        h1.screenOverAt = TeamOffBallRules.screenOverAt(now)
        court.requestedPracticeScreens.add("H2")
        let statusCount = listener.statuses.count
        court.commandScreen(screener: h2, ballHandler: h0)
        XCTAssertNil(h2.screenTargetId)
        XCTAssertFalse(court.requestedPracticeScreens.contains("H2"))
        XCTAssertEqual(listener.statuses.count, statusCount + 1)
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_screen_wait))
        XCTAssertEqual(listener.statuses.last?.1, .HUMAN)
        // Once that screen is over, the long press works again.
        h1.screenOverAt = now
        court.commandScreen(screener: h2, ballHandler: h0)
        XCTAssertEqual(h2.screenTargetId, "H0")
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_screen_set))
        court.commandScreen(screener: h0, ballHandler: h0)   // the handler cannot screen for itself
        XCTAssertNil(h0.screenTargetId)
    }

    func testPassFreezesTheReceiverAndLocksThePasser() {
        let court = roster1()
        court.practiceQuiet = true                            // no pass interceptions
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0"), h1 = actor(court, "H1")
        // 69f01a4: a press on the receiver's body is a clean pass (no aim error). Draws: the off-line direction
        // (seed 7: 0.9576), then the catch roll 0.0028 < 0.99.
        court.passBall(from: h0, to: h1, humanAim: Court.PassIntent(pointerId: 0, teammateId: "H1", offsetDp: 0,
                                                                     dirX: 0, dirY: 0))
        XCTAssertEqual(court.passFromId, "H0")
        XCTAssertFalse(court.passReceiverRuns, "a ball on the hands needs no run")
        XCTAssertFalse(h0.hasBall)
        XCTAssertEqual(h0.motion, .SHOT_MID)
        XCTAssertEqual(h0.actionLockUntil, court.gameTime() + 600)
        XCTAssertEqual(court.passReceiverId, "H1")
        XCTAssertTrue(court.ballInFlight)
        XCTAssertEqual(court.ballFlightKind, .PASS)
        AndroidKitTestLoop.advance(millis: 110 + 430 + 100)   // gather leg + the longest flight + frame slack
        XCTAssertFalse(court.ballInFlight)
        XCTAssertTrue(h1.hasBall)
        XCTAssertNil(court.passReceiverId)
        XCTAssertEqual(court.activeHumanActorId, "H1")         // control follows the ball
        XCTAssertTrue(h1.controlled)
        XCTAssertEqual(court.possession, .HUMAN)
    }

    func testAWidePassMissesTheHandsAndGoesOnIntoTheReboundPhysics() {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0"), h1 = actor(court, "H1")
        // A press far from the receiver: the ball goes the 3 m maximum off line, beyond any reach (catch chance 0).
        court.passBall(from: h0, to: h1, humanAim: Court.PassIntent(pointerId: 0, teammateId: "H1", offsetDp: 300,
                                                                     dirX: 1, dirY: 0))
        XCTAssertEqual(court.ballFlightKind, .PASS)
        XCTAssertTrue(court.passReceiverRuns, "the receiver runs for an off-line ball")
        XCTAssertEqual(court.passReactAt, court.gameTime() + 110 + TeamPassRules.RECEIVER_REACT_MS)
        AndroidKitTestLoop.advance(millis: 110 + 430 + 100)
        XCTAssertFalse(court.ballInFlight)
        XCTAssertFalse(h1.hasBall)
        XCTAssertNil(court.passReceiverId)
        XCTAssertFalse(court.passReceiverRuns)
        XCTAssertTrue(court.looseBall)
        XCTAssertNotNil(court.loosePath)
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_ball_loose))
        XCTAssertEqual(listener.statuses.dropLast().last?.0, getString(R.string.minik_swish_team_pass_out))
        XCTAssertNil(listener.statuses.dropLast().last?.1)
    }

    func testATapOnTheTeammateWithTheBallAsksForItAndATapOnAFreeTeammateDoesNotPassTwice() {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0"), h1 = actor(court, "H1")
        // Passes are made when the finger lifts (PassIntent): a confirmed tap on a teammate no longer passes.
        court.handleActorTap(actor: h1)
        XCTAssertFalse(court.ballInFlight)
        XCTAssertTrue(h0.hasBall)
        // Pass and cut: the teammate holds the ball while the person keeps the passer.
        court.giveBall(actor: h1, switchControl: false)
        XCTAssertTrue(h1.hasBall)
        XCTAssertEqual(court.activeHumanActorId, "H0")
        XCTAssertTrue(court.canHumanJumpOffBall(), "off the ball while a teammate has it, a press is a jump")
        // A tap on that teammate asks for the ball back.
        court.handleActorTap(actor: h1)
        XCTAssertTrue(court.ballInFlight)
        XCTAssertEqual(court.ballFlightKind, .PASS)
        XCTAssertEqual(court.passReceiverId, "H0")
        XCTAssertEqual(court.passFromId, "H1")
    }

    func testThePasserLooksAtThePassInItsOwnHalf() {
        let court = roster1()
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        h0.x = 834; h0.y = 700                                // the human team's own (back) half: y > 470.5
        h0.facing = .BACK; h0.mirror = false
        // A target to the left on the court is to the left on the screen (RIGHT_X = 0.835, RIGHT_Z = -0.55).
        // Android 2ba5512 (feed623): facing the pass is never a no-look pass.
        XCTAssertFalse(court.facePass(from: h0, targetX: 634, targetY: 700, now: court.gameTime()))
        XCTAssertEqual(h0.facing, .SIDE)
        XCTAssertTrue(h0.mirror)
        court.facePass(from: h0, targetX: 1034, targetY: 700, now: court.gameTime())
        XCTAssertEqual(h0.facing, .SIDE)
        XCTAssertFalse(h0.mirror)
        // Straight up the court: away from the camera.
        court.facePass(from: h0, targetX: 834, targetY: 300, now: court.gameTime())
        XCTAssertEqual(h0.facing, .BACK)
    }

    func testAFreePlayerUnderTheRimDunksAndAGuardedOneDoesNot() {
        // 6b21d6b (game/DunkReach, PlayerBody): Maya (1.74 m, Jumping 85) reaches 3.08 m, short of the 3.20 m a dunk
        // needs, so her free standing press under the rim is a one-hand finish (LAYUP); Comet (zephyr: 1.84 m,
        // Jumping 95) reaches 3.44 m and dunks. Plans printed by the JVM harness over the 6b21d6b planShot.
        let maya = roster1()
        maya.practiceQuiet = true
        maya.startPossession(team: .HUMAN)
        let mayaHoop = maya.attackingHoop(team: .HUMAN)
        for opponent in maya.actors.filter({ $0.team == .OPPONENT }) { opponent.x = 1350; opponent.y = 800 }
        let m0 = actor(maya, "H0")
        m0.x = mayaHoop.footX; m0.y = mayaHoop.footY + 35
        XCTAssertEqual(maya.rimContest01(attacker: m0), 0)
        XCTAssertEqual(maya.planShot(actor: m0, now: maya.gameTime()).finish, .LAYUP,
                       "free and able (woman_dark 72/85), but her hand does not clear the rim: one hand near the basket")

        let court = makeCourt(teamSize: 2, humans: ["zephyr", "coach_67"], opponents: ["nova", "flare"])
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        let hoop = court.attackingHoop(team: .HUMAN)
        for opponent in court.actors.filter({ $0.team == .OPPONENT }) { opponent.x = 1350; opponent.y = 800 }
        h0.x = hoop.footX; h0.y = hoop.footY + 35             // 1.19 m from the rim, standing still
        XCTAssertEqual(court.rimContest01(attacker: h0), 0)
        XCTAssertEqual(court.planShot(actor: h0, now: court.gameTime()).finish, .DUNK,
                       "free, able (zephyr 91/95), this close and tall enough: a standing dunk")
        // A defender between the shooter and the rim, close: not free, so a standing press is a jump shot.
        let o0 = actor(court, "O0")
        o0.x = hoop.footX; o0.y = hoop.footY + 20
        XCTAssertGreaterThanOrEqual(court.rimContest01(attacker: h0), TeamDunkRules.FREE_MAX_CONTEST)
        XCTAssertEqual(court.planShot(actor: h0, now: court.gameTime()).finish, .JUMP_SHOT)
        // The same defender beaten and trailing (further from the rim than the shooter) counts only a third.
        o0.y = hoop.footY + 55
        let trailing = court.rimContest01(attacker: h0)
        let expected = TeamDunkRules.rimContest01(gapM: court.floorDistance(a: h0, b: o0),
                                                  defenderToRimM: TeamCourtMetres.distance(sourceDx: 0, sourceDy: -55),
                                                  attackerToRimM: court.metresToHoop(actor: h0),
                                                  defense: o0.profile.ratings.defense)
        XCTAssertEqual(trailing, expected, accuracy: 0.0001)
        XCTAssertLessThan(trailing, TeamDunkRules.FREE_MAX_CONTEST)
    }

    func testAFreeComputerHandlerUnderTheRimGoesUpForADunkAtOnce() {
        let court = roster1()
        court.startPossession(team: .OPPONENT)
        let o0 = actor(court, "O0")
        let hoop = court.attackingHoop(team: .OPPONENT)
        for human in court.actors.filter({ $0.team == .HUMAN }) { human.x = 400; human.y = 300 }
        o0.x = hoop.footX; o0.y = hoop.footY - 30             // about 1 m from the bottom rim
        XCTAssertTrue(court.aiWantsDunk(handler: o0, now: court.gameTime()), "nova 88/80 free under the rim")
        o0.y = hoop.footY - 200                               // 6.8 m out: not very close
        XCTAssertFalse(court.aiWantsDunk(handler: o0, now: court.gameTime()))
    }

    func testACutGoesUpForAnAlleyOopAndALobOnTimeIsCaughtAndSlammed() throws {
        // 69f01a4 (7509fd9): a cutter goes up (practice focus: always), the call shows while a pass would still
        // reach the hands, and a lob from the person timed for the top of the jump is caught and slammed.
        // Draws (seed 7): the go-up roll 0.9576 < 1, the dunk frame, the catch roll 0.5480 < the on-time chance.
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.practiceAlleyFocus = { true }
        court.startPossession(team: .HUMAN)
        for opponent in court.actors.filter({ $0.team == .OPPONENT }) {   // nobody near the lob or the rim
            opponent.x = 1350
            opponent.y = 800
        }
        let h0 = actor(court, "H0")
        let h1 = actor(court, "H1")
        h1.x = 834
        h1.y = 520                                            // 7.3 m from the rim
        court.maybeStartAlleyRun(cutter: h1, now: court.gameTime())
        XCTAssertEqual(court.alleyRunId, "H1")
        let run = try XCTUnwrap(h1.shot)
        XCTAssertTrue(run.alleyOop)
        XCTAssertEqual(run.plan.finish, .DUNK)
        XCTAssertEqual(run.basePercent, -1)
        XCTAssertEqual(run.gatherMs, 0)
        XCTAssertEqual(h1.travelScale, 0)
        XCTAssertFalse(run.caught)
        XCTAssertEqual(run.finishPercent, -1)
        // A second cutter cannot start another run while this one is on.
        court.maybeStartAlleyRun(cutter: h1, now: court.gameTime())
        XCTAssertTrue(h1.shot === run)

        // The pass that reaches the hands exactly at the top of the jump.
        let flightMs = AlleyOopRules.lobFlightMs(
            distanceM: TeamCourtMetres.distance(sourceDx: run.landX - h0.x, sourceDy: run.landY - h0.y))
        let passAt = run.apexAt - flightMs
        XCTAssertGreaterThan(passAt, court.gameTime(), "the run leaves the passer time to see the call")
        AndroidKitTestLoop.advance(millis: passAt - court.gameTime())
        court.updateAlleyOops(now: court.gameTime())
        XCTAssertTrue(court.alleyCueOn)
        // 6b21d6b (cbbbcf9): the name keeps its place in the sentence (PlayerNameText.isolate).
        XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_alley_call,
                                                            PlayerNameText.isolate(name: h1.profile.displayName)))
        let markers = court.alleyMarkers(worldActors: court.actors.map { court.worldActor(actor: $0) })
        XCTAssertEqual(markers.count, 1)
        XCTAssertEqual(markers.first?.text, getString(R.string.minik_swish_team_alley_marker))
        XCTAssertEqual(markers.first?.position.y ?? 0, h1.liftM + 2.75, accuracy: 0.0001)

        court.passBall(from: h0, to: h1, humanAim: Court.PassIntent(pointerId: 0, teammateId: "H1", offsetDp: 0,
                                                                     dirX: 0, dirY: 0))
        XCTAssertTrue(court.alleyLobThrown)
        XCTAssertEqual(court.ballFlightKind, .ALLEY_OOP)
        XCTAssertFalse(h0.hasBall)
        AndroidKitTestLoop.advance(millis: flightMs + 40)
        XCTAssertTrue(run.caught, "on time and on line: caught in the air")
        XCTAssertTrue(h1.hasBall)
        XCTAssertEqual(court.possession, .HUMAN)
        XCTAssertEqual(run.finishPercent, AlleyOopRules.finishPercent(dunking: h1.profile.ratings.dunking,
                                                                      jumping: h1.profile.ratings.jumping,
                                                                      rimContest01: 0))
        XCTAssertTrue(listener.statuses.contains { $0.0 == getString(R.string.minik_swish_team_alley_oop) })
        // The computer catcher slams at the top by itself (already past it here).
        court.updateShotMotion(actor: h1, now: court.gameTime())
        XCTAssertTrue(run.released)
        XCTAssertFalse(h1.hasBall)
        XCTAssertEqual(court.ballFlightKind, .SHOT)
        AndroidKitTestLoop.advance(millis: 170 + 100)
        XCTAssertFalse(court.ballInFlight)
        XCTAssertTrue(listener.baskets.count == 1 || court.looseBall, "made (2 points) or off the rim")
    }

    func testThePersonJumpsAtTheRimAndThrowsACaughtLobDown() throws {
        let court = roster1()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        for opponent in court.actors.filter({ $0.team == .OPPONENT }) { opponent.x = 1350; opponent.y = 800 }
        let h0 = actor(court, "H0")
        let h1 = actor(court, "H1")
        court.giveBall(actor: h1, switchControl: false)       // pass and cut: the teammate holds the ball
        let hoop = court.attackingHoop(team: .HUMAN)
        h0.x = hoop.footX; h0.y = hoop.footY + 50             // 1.7 m from the rim, inside the 2.6 m lob jump range
        court.startHumanLobJump()
        let jump = try XCTUnwrap(h0.shot)
        XCTAssertTrue(jump.alleyOop)
        XCTAssertEqual(jump.plan.finish, .DUNK)
        XCTAssertEqual(jump.approachMs, 0)
        XCTAssertEqual(jump.gatherMs, Court.HUMAN_LOB_GATHER_MS)
        XCTAssertEqual(h0.actionLockUntil, jump.landAt + 120)
        // Hands up in the air until the lob is caught (the rebound picture), never released by itself.
        AndroidKitTestLoop.advance(millis: jump.apexAt - court.gameTime())
        court.updateShotMotion(actor: h0, now: court.gameTime())
        XCTAssertEqual(h0.motion, .REBOUND)
        XCTAssertFalse(jump.released)
        // The lob is caught (as throwLobToHuman does on a good catch); lifting the finger throws it down.
        jump.caught = true
        h1.hasBall = false
        h0.hasBall = true
        let down = AndroidKitTestLoop.nowMillis
        XCTAssertTrue(court.onTouchEvent(touch(AMotionEvent.ACTION_DOWN, down, 1000, 400)))
        XCTAssertTrue(court.onTouchEvent(touch(AMotionEvent.ACTION_UP, down, 1000, 400)))
        XCTAssertTrue(jump.released)
        XCTAssertFalse(h0.hasBall)
        XCTAssertEqual(court.ballFlightKind, .SHOT)
        if AlleyOopRules.airThrowIsAlleyOop(distanceToRimM: court.metresToHoop(actor: h0)) {
            // At the rim: the alley-oop dunk.
            XCTAssertEqual(h0.motion, .DUNK)
            XCTAssertEqual(listener.statuses.last?.0, getString(R.string.minik_swish_team_alley_oop))
        } else {
            // Too far to throw it down: a shot from the air; the body finishes its jump.
            XCTAssertNil(h0.shot)
            XCTAssertEqual(h0.jumpUntil, jump.landAt)
        }
    }

    func testPersonsJumpFarFromTheRimIsAnOrdinaryJump() {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        let h1 = actor(court, "H1")
        court.giveBall(actor: h1, switchControl: false)
        h0.x = 834; h0.y = 700                                // far from the rim
        court.startHumanLobJump()
        XCTAssertNil(h0.shot)
        XCTAssertEqual(h0.motion, .REBOUND)
        XCTAssertGreaterThan(h0.jumpUntil, court.gameTime())
        XCTAssertFalse(court.canHumanJumpOffBall(), "already in the air")
    }

    // MARK: - Opponent ball-handler AI (spec 11 section 4.10)

    func testOpponentHandlerKeepsTheShapeEarlyWithoutRandomDraws() {
        let seed: Int64 = 99
        let court = roster1(seed: seed)
        court.startPossession(team: .OPPONENT)
        let handler = actor(court, "O0")
        let now = court.gameTime()
        court.updateOpponentOffense(now: now)
        XCTAssertEqual(handler.lastAiDecision, now)
        XCTAssertEqual(handler.travelScale, 0.66)
        // Rule 13: the PG home at the bottom basket (834, 473), probe sideways by 18 + agility * 0.12, up 8.
        let offset: Float = 18 + handler.profile.ratings.agility.toFloat() * 0.12
        XCTAssertEqual(handler.targetY, 465)
        XCTAssertTrue(handler.targetX == 834 - offset || handler.targetX == 834 + offset, "\(handler.targetX)")
        XCTAssertEqual(court.random.nextInt(), KotlinRandom(seed: seed).nextInt())   // no roll consumed
        // At most one decision every 360 ms.
        handler.travelScale = 0
        court.updateOpponentOffense(now: now + 359)
        XCTAssertEqual(handler.travelScale, 0)
        XCTAssertEqual(handler.lastAiDecision, now)
    }

    func testPracticeQuietDisablesTheOpponentHandler() {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .OPPONENT)
        let handler = actor(court, "O0")
        court.updateOpponentOffense(now: court.gameTime())
        XCTAssertEqual(handler.lastAiDecision, 0)
        XCTAssertEqual(handler.travelScale, 0)
    }

    // MARK: - Runtime state (spec 11 section 4.13)

    func testRuntimeStateRoundTripTurnsAnInFlightBallIntoALooseBall() throws {
        let court = roster2()
        let listener = RecordingTeamListener()
        court.setListener(listener: listener)
        court.startPossession(team: .OPPONENT)
        let o1 = actor(court, "O1")
        o1.x = 700; o1.y = 500; o1.boost01 = 0.2; o1.screenTargetId = "O0"; o1.motion = .WALK
        o1.screenStartedAt = 4321; o1.screenOverAt = 8765      // 111205e (a268ead): saved with the game
        court.setControlled(id: "H2")
        court.ballInFlight = true
        court.premiumFlightBall = CourtPoint(x: 1.5, y: 2.0, z: -3.0)
        let saved = court.saveRuntimeState()
        // 69f01a4: the ball in the air is saved where it is, with no speed.
        XCTAssertEqual(saved.getFloatArray("looseWorld"), [1.5, 2.0, -3.0, 0, 0, 0])
        XCTAssertEqual(saved.getInt("actorCount", -1), 6)
        XCTAssertEqual(saved.getString("possession"), "OPPONENT")
        XCTAssertEqual(saved.getStringArrayList("assignmentKeys"), court.defensiveAssignments.keys)

        o1.x = 1000; o1.y = 300; o1.boost01 = 0; o1.screenTargetId = nil; o1.motion = .IDLE
        o1.screenStartedAt = 0; o1.screenOverAt = 0
        court.possession = .HUMAN
        court.defensiveAssignments.clear()
        XCTAssertTrue(court.restoreRuntimeState(state: saved))
        XCTAssertEqual(o1.x, 700)
        XCTAssertEqual(o1.y, 500)
        XCTAssertEqual(o1.boost01, 0.2)
        XCTAssertEqual(o1.screenTargetId, "O0")
        XCTAssertEqual(o1.screenStartedAt, 4321)
        XCTAssertEqual(o1.screenOverAt, 8765)
        XCTAssertEqual(o1.motion, .WALK)
        XCTAssertEqual(court.possession, .OPPONENT)
        XCTAssertEqual(court.activeHumanActorId, "H2")
        XCTAssertEqual(court.actors.filter { $0.controlled }.map { $0.id }, ["H2"])
        XCTAssertEqual(court.defensiveAssignments.keys, saved.getStringArrayList("assignmentKeys"))
        XCTAssertFalse(court.ballInFlight)
        XCTAssertTrue(court.looseBall)
        // It continues as a loose ball from that point on the rebound physics path.
        let path = try XCTUnwrap(court.loosePath)
        let start = path.position(timeS: 0)
        XCTAssertEqual(start.x, 1.5, accuracy: 0.0001)
        XCTAssertEqual(start.y, 2.0, accuracy: 0.0001)
        XCTAssertEqual(start.z, -3.0, accuracy: 0.0001)
        XCTAssertEqual(court.looseStartedAt, court.gameTime())
        XCTAssertEqual(court.looseContactsPlayed, 0)
        XCTAssertEqual(listener.possessions.last, .OPPONENT)

        let small = roster1()
        XCTAssertFalse(small.restoreRuntimeState(state: saved))   // actorCount differs
        XCTAssertFalse(Court().restoreRuntimeState(state: saved))  // no actors yet
    }

    /// Android 26e145b (review 7.2): a dead ball lying on the floor and the inbound that fetches it survive recreation:
    /// the ball lies where it was and the inbound starts again.
    func testADeadBallAndAnInboundSurviveTheRuntimeState() throws {
        let court = roster2()
        court.practiceQuiet = true
        court.deadBall = Court.DeadBall(path: ReboundPhysics.simulate(start: ReboundPhysics.Vec3(x: 2, y: ReboundPhysics.BALL_RADIUS, z: 3),
                                                                      velocity: ReboundPhysics.Vec3(x: 0, y: 0, z: 0), basket: nil),
                                        startedAt: court.gameTime())
        court.startPossession(team: .HUMAN)
        let ib = try XCTUnwrap(court.inbound)
        XCTAssertNil(court.possession)
        XCTAssertFalse(ib.afterBasket)
        XCTAssertEqual(ib.receiverId, "H0")
        XCTAssertEqual(ib.phase, .FETCH, "the court is in view: the inbounder walks to the ball")
        XCTAssertNotNil(court.deadBall)
        XCTAssertFalse(court.ballVisible)
        XCTAssertTrue(court.actors.allSatisfy { !$0.hasBall })
        let rest = try XCTUnwrap(court.deadBallRest())
        XCTAssertEqual(ib.spot, InboundRules.afterWhistle(ballX: rest.x, ballZ: rest.z), "the nearer sideline")

        let saved = court.saveRuntimeState()
        XCTAssertEqual(saved.getString("inboundTeam"), "HUMAN")
        XCTAssertFalse(saved.getBoolean("inboundAfterBasket", true))
        let ball = try XCTUnwrap(saved.getFloatArray("deadBall"))
        XCTAssertEqual(ball.count, 6)
        let lying = try XCTUnwrap(court.deadBallWorld())
        XCTAssertEqual(ball[0], lying.x, accuracy: 0.0001)
        XCTAssertEqual(ball[1], lying.y, accuracy: 0.0001)
        XCTAssertEqual(ball[2], lying.z, accuracy: 0.0001)

        court.inbound = nil
        court.deadBall = nil
        XCTAssertTrue(court.restoreRuntimeState(state: saved))
        let restored = try XCTUnwrap(court.inbound)
        XCTAssertEqual(restored.team, .HUMAN)
        XCTAssertFalse(restored.afterBasket)
        XCTAssertEqual(restored.phase, .FETCH)
        XCTAssertEqual(restored.spot, ib.spot)
        let path = try XCTUnwrap(court.deadBall).path
        XCTAssertEqual(path.position(timeS: 0).x, ball[0], accuracy: 0.0001)
        XCTAssertEqual(path.position(timeS: 0).z, ball[2], accuracy: 0.0001)
        XCTAssertNil(court.possession)
        XCTAssertFalse(court.ballVisible)
        XCTAssertFalse(court.looseBall)
    }

    /// Android 26e145b (review 7.5, game/ShotFollowThrough): the shooter keeps facing the basket he shot at for half a
    /// second after landing, and does not run off meanwhile.
    func testTheShooterHoldsHisFollowThroughHalfASecondAfterLanding() throws {
        let court = roster1()
        court.practiceQuiet = true
        court.startPossession(team: .HUMAN)
        let h0 = actor(court, "H0")
        // No defender goes up to block (each is in a jump already): the shot is released and lands as planned.
        for o in court.actors where o.team == .OPPONENT { o.jumpUntil = court.gameTime() + 60_000 }
        XCTAssertTrue(court.startShot(actor: h0, plan: TeamShotPlanner.Plan(finish: .JUMP_SHOT), aiPercent: 50))
        let shot = try XCTUnwrap(h0.shot)
        XCTAssertNotNil(court.shotStartFacing["H0"], "the facing toward the basket as the shot began")
        XCTAssertEqual(court.facingLogUntil["H0"], Int64.max)
        AndroidKitTestLoop.advance(millis: shot.landAt - court.gameTime())
        court.updateShotMotion(actor: h0, now: court.gameTime())
        XCTAssertNil(h0.shot)
        XCTAssertFalse(h0.hasBall)
        let holdUntil = shot.landAt + ShotFollowThrough.HOLD_AFTER_LANDING_MS
        XCTAssertEqual(court.followThroughUntil["H0"], holdUntil)
        XCTAssertEqual(court.facingLogUntil["H0"], holdUntil + 900)
        XCTAssertGreaterThanOrEqual(h0.actionLockUntil, holdUntil)
        XCTAssertEqual(h0.vx, 0)
        XCTAssertEqual(h0.vy, 0)
        XCTAssertTrue(court.followingThrough(actor: h0, now: court.gameTime()))
        XCTAssertTrue(court.followingThrough(actor: h0, now: holdUntil - 1))
        XCTAssertFalse(court.followingThrough(actor: h0, now: holdUntil))
        // A computer teammate in his follow-through stays where he landed even with a target to run to.
        let h1 = actor(court, "H1")
        court.followThroughUntil["H1"] = court.gameTime() + 400
        let before = (h1.x, h1.y)
        for other in court.actors where other.id != "H1" { other.travelScale = 0 }   // nobody else moves into him
        court.moveAiToward(actor: h1, tx: h1.x + 200, ty: h1.y, speedScale: 1)
        court.advancePlannedMovement(now: court.gameTime())
        XCTAssertEqual(h1.x, before.0)
        XCTAssertEqual(h1.y, before.1)
        XCTAssertEqual(h1.vx, 0)
    }
}
