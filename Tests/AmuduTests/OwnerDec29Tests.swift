import XCTest
@testable import MinikAmudu

/// Port of Android `OwnerDec29Test.kt` (Spud 0.40): the owner's remarks of 2026-12-29: the ↑ pad for the throw up, and
/// Aim (a light on the field) with Throw.
final class OwnerDec29Tests: XCTestCase {
    override func tearDown() {
        AppText.configure("en")
        super.tearDown()
    }

    private func game(_ mode: ThrowMode) throws -> AmuduEngine {
        let members = [Member("me", "miniko", "Me"), Member("near", "mia", "Near", bot: true), Member("far", "kyra", "Far", bot: true)]
        let config = try GameConfig(participants: 3, width: 28.0, depth: 18.0, throwMode: mode, wind: .none, actionSeconds: 0)
        let e = try AmuduEngine(members: members, config: config, seed: 29)
        e.phase = .aim
        e.thrower = "me"
        e.called = "me"
        e.frozen = true
        e.actor("me")!.position = V(6.0, 9.0)
        e.actor("near")!.position = V(10.0, 9.0)
        e.actor("far")!.position = V(18.0, 12.0)
        e.ball = Ball(V(6.0, 9.0), 1.2, V(0.0, 0.0), 0.0, "me")
        for a in e.actors { a.nextThink = 1000.0 }
        return e
    }

    func testTheLightStartsOnTheNearestOtherPlayer() throws {
        let e = try game(.easy)
        XCTAssertEqual(V(10.0, 9.0), AimLight.start(e, "me"))
        // Not on a player who is out.
        e.actor("near")!.spectator = .inactive
        XCTAssertEqual(V(18.0, 12.0), AimLight.start(e, "me"))
    }

    func testEasyCatchesAPlayerFromFurtherAwayThanTheOtherModes() throws {
        let e = try game(.easy)
        XCTAssertEqual("near", AimLight.locked(e, "me", V(11.5, 9.5)))
        XCTAssertEqual(V(10.0, 9.0), AimLight.throwPoint(e, "me", V(11.5, 9.5)), "Easy throws at the player itself")
        XCTAssertNil(AimLight.locked(e, "me", V(6.2, 9.0)), "never the thrower")
        for mode in [ThrowMode.target, ThrowMode.standard] {
            let o = try game(mode)
            XCTAssertNil(AimLight.locked(o, "me", V(11.5, 9.5)), mode.rawValue)
            XCTAssertEqual("near", AimLight.locked(o, "me", V(10.6, 9.4)), mode.rawValue)
            XCTAssertEqual(V(10.6, 9.4), AimLight.throwPoint(o, "me", V(10.6, 9.4)), "only Easy aims at the player itself")
        }
    }

    func testTheLightStaysOnTheFieldAndNearThePlayers() throws {
        let e = try game(.easy)
        // The players are between x 6..18 and y 9..12: the light goes at most 2 m past them.
        XCTAssertEqual(V(20.0, 14.0), AimLight.clamp(V(40.0, 40.0), e, "me"))
        XCTAssertEqual(V(4.0, 7.0), AimLight.clamp(V(-5.0, -5.0), e, "me"))
        // Never off the field, even with a player at its edge.
        e.actor("far")!.position = V(27.9, 17.9)
        let edge = AimLight.clamp(V(40.0, 40.0), e, "me")
        XCTAssertEqual(27.7, edge.x, accuracy: 1e-9)
        XCTAssertEqual(17.7, edge.y, accuracy: 1e-9)
    }

    func testTheStickMovesTheLightAtItsSpeedWhateverTheFrameRate() throws {
        let e = try game(.standard)
        var spot = V(12.0, 13.0)
        for _ in 0..<30 { spot = AimLight.move(spot, V(1.0, 0.0), 1.0, 1 / 60.0, e, "me") }
        XCTAssertEqual(12.0 + AimLight.SPEED * 0.5, spot.x, accuracy: 1e-9)
        // A gentle push is much slower (fine aiming); a long frame (a hitch) moves it at most 0.05 s worth.
        XCTAssertEqual(12.0 + AimLight.SPEED * pow(0.5, AimLight.RESPONSE) * 0.05, AimLight.move(V(12.0, 13.0), V(3.0, 0.0), 0.5, 0.5, e, "me").x,
                       accuracy: 1e-9)
        // Easy: slower while on a player, so it stops there; as fast as the others elsewhere.
        let easy = try game(.easy)
        XCTAssertEqual(AimLight.SPEED * AimLight.EASY_ON_PLAYER, AimLight.speed(1.0, easy, "me", V(10.5, 9.0)), accuracy: 1e-9)
        XCTAssertEqual(AimLight.SPEED, AimLight.speed(1.0, easy, "me", V(12.0, 13.0)), accuracy: 1e-9)
        XCTAssertEqual(AimLight.SPEED, AimLight.speed(1.0, e, "me", V(10.5, 9.0)), accuracy: 1e-9)
        XCTAssertEqual(V(12.0, 13.0), AimLight.move(V(12.0, 13.0), V(0.0, 0.0), 1.0, 0.02, e, "me"))
        XCTAssertEqual(V(12.0, 13.0), AimLight.move(V(12.0, 13.0), V(Double.nan, 0.0), 1.0, 0.02, e, "me"))
    }

    func testThrowOnTheLightHitsThePlayerItIsOn() throws {
        let e = try game(.easy)
        let near = e.actor("near")!
        let spot = V(11.2, 9.8)
        XCTAssertTrue(e.command("me", "throw", .pointThrow(point: AimLight.throwPoint(e, "me", spot), height: AimLight.HEIGHT)))
        for a in e.actors { a.nextThink = 1000.0 }
        near.facing = V(-1.0, 0.0)
        near.catchReadyAt = 0.0
        near.catchUntil = 0.0
        near.duckUntil = 0.0
        near.catchRoll = 0.0
        near.catchProbability = 0.0
        for _ in 0..<300 { e.tick(0.01) }
        XCTAssertEqual(1, near.penalties, "the player the light was on is hit")
        XCTAssertEqual(0, e.actor("me")!.penalties)
    }

    func testProFlicksAsHardFromThrowAsFromTheBall() throws {
        // The same numbers as the flick from the ball before 0.40.
        for speed in [0.0, 100.0, 450.0, 950.0, 1800.0, 5000.0] {
            XCTAssertEqual(Kotlin.clamp((speed - 100) / 1700, 0.0, 1.0), AimLight.flickPower(speed), accuracy: 1e-12)
        }
        XCTAssertEqual(0.0, AimLight.flickPower(Double.nan))
        // Pro: Aim toward the light, then Throw, are the commands the engine already takes.
        let e = try game(.standard)
        XCTAssertTrue(e.command("me", "aim", .aim(V(10.0, 9.0) - V(6.0, 9.0))))
        XCTAssertTrue(e.command("me", "throw", .throwBall(power: AimLight.flickPower(1200.0))))
        XCTAssertEqual(Phase.flight, e.phase)
    }

    func testTheNewWordsAreInEveryLanguage() throws {
        let keys = ["Throw up", "Aim", "Throw", "Swipe up from your ball or on ↑.\nFaster swipe → higher throw!",
                    "Tap a player to throw at them,\nor move the light with Aim and tap Throw.",
                    "Move the light with Aim.\nTap Throw when the dot is where you want to hit.",
                    "Move the light with Aim, or tap a player.\nFlick up on Throw: faster is stronger."]
        for key in keys {
            let rows = try XCTUnwrap(SpudDec29Text.copy[key], key)
            XCTAssertEqual(6, rows.count, key)
            XCTAssertEqual(key, rows[0])
            XCTAssertTrue(rows.allSatisfy { !Kotlin.isBlank($0) }, key)
            XCTAssertEqual(rows.count, Set(rows).count, key)
        }
        // A sentence names the buttons by their own labels, in each language.
        let labels = ["Aim", "Throw"].map { SpudDec29Text.copy[$0]! }
        for key in keys.dropFirst(4) {
            for i in 0..<6 {
                for label in labels {
                    XCTAssertTrue(SpudDec29Text.copy[key]![i].contains(label[i]), "\(key) [\(i)] \(label[i])")
                }
            }
        }
        let languages = ["en", "he", "es", "ar", "hi", "nl"]
        for language in ["he", "es", "ar", "hi", "nl"] {
            AppText.configure(language)
            XCTAssertEqual(SpudDec29Text.copy["Throw"]![languages.firstIndex(of: language)!], GameText.t("Throw", "זריקה", hebrew: language == "he"))
        }
    }
}
