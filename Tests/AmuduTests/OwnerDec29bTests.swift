import XCTest
@testable import MinikAmudu

/// Port of Android `OwnerDec29bTest.kt` (Spud 0.41): the owner's second list of 2026-12-29.
final class OwnerDec29bTests: XCTestCase {
    override func tearDown() {
        AppText.configure("en")
        super.tearDown()
    }

    // 2.1: a finger that rests on Throw before the flick threw weakly; the speed is the speed at the release.
    func testTheFlickIsMeasuredAtTheRelease() {
        let rest = (0...20).map { FlickSpeed.Sample(at: Int64($0 * 10), x: 0.0, y: 0.0) }
        let flick = (1...6).map { FlickSpeed.Sample(at: 200 + Int64($0 * 10), x: 0.0, y: -Double($0) * 70.0 / 6) }
        let speed = FlickSpeed.speed(rest + flick)
        let fromTheStart = 70.0 / (260 / 1000.0)
        XCTAssertGreaterThan(speed, 900.0)
        XCTAssertGreaterThan(speed, 3 * fromTheStart)
        XCTAssertGreaterThan(AimLight.flickPower(speed), 0.45)
        XCTAssertEqual(speed, FlickSpeed.speed([FlickSpeed.Sample(at: 200, x: 0.0, y: 0.0)] + flick), accuracy: 1.0)
        let slow = (0...12).map { FlickSpeed.Sample(at: Int64($0 * 10), x: 0.0, y: -Double($0) * 2.5) }
        XCTAssertLessThan(AimLight.flickPower(FlickSpeed.speed(slow)), 0.15)
    }

    // 2.2: Andromeda's high name call comes down slower to a person; going up and to a bot nothing changes.
    func testAHighCallComesDownSlowerToAPerson() {
        let scene = ArenaScene.andromeda
        XCTAssertEqual(CallLob.timeWarp(scene, 20.0), CallLob.timeWarp(scene, 20.0, 6.0, true), accuracy: 1e-12)
        XCTAssertEqual(1.0, CallLob.timeWarp(.park, 3.0, -15.0, true), accuracy: 1e-12)
        func fall(_ from: Double, _ slow: Bool) -> (Double, Double) {
            var b = Ball(V(5.0, 5.0), from, V(0.0, 0.0), 0.0, nil, bounces: 0, flightId: "f", launchAt: 0.0)
            var t = 0.0
            var shown = 0.0
            while b.height > 1.5 {
                let k = CallLob.timeWarp(scene, b.height, b.vz, slow)
                BallFlight.advance(&b, k / 120, scene.gravity, V(0.0, 0.0))
                t += 1.0 / 120
                shown = -b.vz * k
            }
            return (t, shown)
        }
        let (fast, fastSpeed) = fall(36.0, false)
        let (slow, slowSpeed) = fall(36.0, true)
        XCTAssertGreaterThan(fastSpeed, 17.0, "bot")
        XCTAssertLessThanOrEqual(slowSpeed, CallLob.SLOW_CATCH + 0.2, "person")
        XCTAssertTrue(slow > fast && slow < fast + 0.6, "\(fast) -> \(slow) s")
        XCTAssertEqual(fall(12.0, false).0, fall(12.0, true).0, accuracy: 1e-9)
        XCTAssertEqual(slow, CallLob.secondsDown(scene, 36.0, 0.0, true, 1.5)!, accuracy: 0.02)
        XCTAssertEqual(fast, CallLob.secondsDown(scene, 36.0, 0.0, false, 1.5)!, accuracy: 0.02)
    }

    func testTheEngineSlowsOnlyAPersonsCatch() throws {
        func e(_ bot: Bool) throws -> AmuduEngine {
            let x = try AmuduEngine(members: [Member("a", "minik", "A"), Member("b", "mia", "B", bot: bot)],
                                    config: GameConfig(scene: .andromeda, participants: 2, wind: .none), seed: 17)
            x.phase = .air
            x.called = "b"
            x.thrower = "a"
            x.ball = Ball(V(7.0, 7.0), 30.0, V(0.0, 0.0), 0.0, nil, bounces: 0, flightId: "call", launchAt: 0.0)
            return x
        }
        XCTAssertTrue(try e(false).slowCatch())
        XCTAssertFalse(try e(true).slowCatch())
        let bounced = try e(false)
        bounced.ball.bounces = 1
        XCTAssertFalse(bounced.slowCatch())
    }

    // Online: the guest's ball comes down exactly as the host's.
    func testTheGuestSeesTheSameSlowDescent() throws {
        let e = try AmuduEngine(members: [Member("a", "minik", "A"), Member("b", "mia", "B")],
                                config: GameConfig(scene: .andromeda, participants: 2, wind: .none), seed: 17)
        e.phase = .air
        e.called = "b"
        e.thrower = "a"
        e.ball = Ball(V(7.0, 7.0), 30.0, V(0.4, 0.2), 0.0, nil, bounces: 0, flightId: "call", launchAt: 0.0)
        XCTAssertTrue(MotionState.slowCatch(AmuduCodec.shared(e)))
        let pub = MotionPublication()
        let anchor = pub.encode(e, AmuduCodec.shared(e), true)
        let b0 = anchor["ball"]
        let guest = try AmuduCodec.create(anchor)
        let p = SnapshotPlayback()
        p.accept(guest, anchor, 1000, 0.0)
        var i = 0
        while e.ball.height > 1.0 {
            i += 1
            e.time += 1.0 / 120
            BallFlight.advance(&e.ball, 1.0 / 120 * CallLob.timeWarp(e.config.scene, e.ball.height, e.ball.vz, e.slowCatch()), e.config.scene.gravity, e.windVector)
            XCTAssertTrue(NodeEquality.same(b0, pub.encode(e, AmuduCodec.shared(e), true)["ball"]), "the path stays one anchor")
            p.render(guest, 1000 + Int64((Double(i) * 1000.0 / 120).rounded()))
            XCTAssertEqual(e.ball.height, guest.ball.height, accuracy: 0.012)
            XCTAssertEqual(e.ball.position.x, guest.ball.position.x, accuracy: 0.003)
        }
        XCTAssertGreaterThan(i, 300)
    }

    // 2.3: 80 seconds, and no waiting for the bots once every person has voted or left.
    private func huddle() throws -> AmuduEngine {
        let members = [Member("p0", "minik", "P0"), Member("p1", "mia", "P1"), Member("p2", "kyra", "P2", bot: true), Member("p3", "miniko", "P3", bot: true)]
        let e = try AmuduEngine(members: members, config: GameConfig(participants: 4), seed: 3)
        e.phase = .aim
        e.thrower = "p0"
        e.called = "p0"
        e.actor("p0")!.position = V(4.0, 8.0)
        e.actor("p1")!.position = V(6.0, 8.0)
        e.actor("p2")!.position = V(14.0, 14.0)
        e.actor("p3")!.position = V(14.0, 2.0)
        e.ball.holder = "p0"
        e.actor("p0")!.direction = V(1.0, 0.0)
        e.actor("p1")!.penalties = 2
        e.command("p0", "t", .throwBall(power: 0.5))
        var guardCount = 0
        while e.phase != .huddle && guardCount < 1200 {
            guardCount += 1
            e.tick(1.0 / 120)
        }
        XCTAssertEqual(.huddle, e.phase)
        return e
    }

    private func run(_ e: AmuduEngine, _ seconds: Double) {
        for _ in 0..<Int(seconds * 120) where e.phase == .huddle { e.tick(1.0 / 120) }
    }

    func testTheNicknameVoteLasts80Seconds() throws {
        XCTAssertEqual(80.0, try GameConfig().huddleSeconds)
        XCTAssertEqual(80.0, try AmuduCodec.readConfig([:]).huddleSeconds)
        let e = try huddle()
        run(e, 20.0)
        XCTAssertEqual(.huddle, e.phase, "the person has not voted: the vote goes on")
    }

    func testWhenThePeopleLeaveTheBotsDoNotHoldTheGame() throws {
        let e = try huddle()
        let start = e.time
        XCTAssertFalse(e.leaveHuddle("p1"), "the one being named cannot leave the vote")
        XCTAssertFalse(e.leaveHuddle("p2"), "bots do not leave")
        XCTAssertTrue(e.leaveHuddle("p0"))
        run(e, 20.0)
        XCTAssertNotEqual(.huddle, e.phase)
        XCTAssertLessThan(e.time - start, 15.0)
    }

    // 2.5: no winners when nobody scored.
    func testNoWinnersWhenNobodyScored() throws {
        let members = (0..<4).map { Member("p\($0)", AmuduCharacters.all[$0].id, "P\($0)") }
        let e = try AmuduEngine(members: members, config: GameConfig(participants: 4))
        e.finish()
        XCTAssertEqual([], e.result!.winners)
        let f = try AmuduEngine(members: members, config: GameConfig(participants: 4))
        f.actor("p1")!.penalties = 1
        f.finish()
        XCTAssertEqual(["p0", "p2", "p3"], f.result!.winners)
    }

    // 2.6: the new explanations exist in every language, with the call in each language's own word.
    func testTheNewExplanationsAreInEveryLanguage() {
        let keys = ["Or first tap Stop! to stop the runners.", "Tap the starred partner, then swipe up from your ball or on ↑",
                    "Tap the spot to hit, or move the light with Aim and tap Throw.",
                    "Tap Throw when the moving dot is where you want to hit. Aim moves the light it goes round.",
                    "Swipe from your ball toward the target, or move the light with Aim and flick up on Throw. Faster is stronger."]
        let calls = ["es": "¡Pies quietos!", "ar": "ستوب!", "hi": "STOP!", "nl": "Stop!"]
        for (language, call) in calls {
            AppText.configure(language)
            for k in keys { XCTAssertNotEqual(k, GameText.t(k, k, hebrew: false), "\(language): \(k)") }
            XCTAssertTrue(GameText.t(keys[0], keys[0], hebrew: false).contains(call), language)
        }
        // Android's table and the iOS one are the same rows.
        XCTAssertEqual(Set(keys), Set(SpudDec29bText.copy.keys))
        for language in ["en", "he", "es", "ar", "hi", "nl"] {
            AppText.configure(language)
            for key in ["body_controls", "body_calls", "body_stop_rule"] { XCTAssertFalse(LearningCopy.get(key).isEmpty, "\(key) \(language)") }
        }
        AppText.configure("en")
        XCTAssertTrue(LearningCopy.get("body_calls").contains("↑"))
        XCTAssertTrue(LearningCopy.get("body_controls").contains("Aim"))
    }

    // Tablets (2026-12-30): in portrait the hint box fits its text with a phone's padding x1.3; a phone keeps its box.
    func testATabletsPortraitHintBoxFitsItsText() {
        // An iPhone (ui 1): to 21.5% of the height whatever its text (or the text, if taller), never past the field.
        for text: CGFloat in [20, 60, 90] {
            XCTAssertEqual(844 * 0.215 - 72, ArenaView.portraitHintHeight(height: 844, text: text, need: text + 8, most: 200, ui: 1), accuracy: 0.01)
        }
        XCTAssertEqual(150, ArenaView.portraitHintHeight(height: 844, text: 142, need: 150, most: 200, ui: 1), accuracy: 0.01)
        // An iPad in portrait (1194 points tall, ui 1.3): three lines of 20.8 points (about 74) and 18.2 above and below.
        let fitted = ArenaView.portraitHintHeight(height: 1194, text: 74, need: 82, most: 400, ui: 1.3)
        XCTAssertEqual(74 + 2 * ArenaView.TABLET_HINT_PADDING * 1.3, fitted, accuracy: 0.01)
        XCTAssertLessThan(fitted, 1194 * 0.215 - 72 - 50)
        // One line is a smaller box; a very long text is never taller than the old box.
        XCTAssertLessThan(ArenaView.portraitHintHeight(height: 1194, text: 25, need: 33, most: 400, ui: 1.3), fitted)
        XCTAssertEqual(1194 * 0.215 - 72, ArenaView.portraitHintHeight(height: 1194, text: 160, need: 168, most: 400, ui: 1.3), accuracy: 0.01)
    }

    // iPads in landscape (2026-12-30): the side column is 1.3x like its text, so it wraps as on an iPhone.
    func testATabletsSideColumnIsWiderAndNoLineStartsWithAMark() {
        XCTAssertEqual(210, ArenaView.sideColumnWidth(932, ui: 1), accuracy: 0.01)
        XCTAssertEqual(844 * 0.23, ArenaView.sideColumnWidth(844, ui: 1), accuracy: 0.01)
        XCTAssertEqual(158, ArenaView.sideColumnWidth(568, ui: 1), accuracy: 0.01)
        XCTAssertEqual(273, ArenaView.sideColumnWidth(1194, ui: 1.3), accuracy: 0.01)
        XCTAssertEqual("מהר יותר\u{00A0}= חזק יותר.", ArenaView.keepMarksWithWords("מהר יותר = חזק יותר."))
        XCTAssertEqual("Easy\u{00A0}· tap to throw\u{00A0}· Soft foam", ArenaView.keepMarksWithWords("Easy · tap to throw · Soft foam"))
        XCTAssertEqual("Tap a player to throw at them.", ArenaView.keepMarksWithWords("Tap a player to throw at them."))
    }
}
