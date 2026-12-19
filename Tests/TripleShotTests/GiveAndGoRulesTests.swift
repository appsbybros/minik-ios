import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/GiveAndGoRulesTest.kt (Android fea74ed): the same cases,
// numbers and tolerances. The helper `read(...)` keeps the Kotlin defaults; Kotlin's `sinceGiveMs: Long = heldMs`
// (a default that reads another parameter) is a Swift `Int64?` that falls back to `heldMs`. A data-class `copy(...)`
// is `GiveAndGoRules.Receiver.copy(...)`; `Long` is `Int64`.

final class GiveAndGoRulesTest: XCTestCase {

    private let covered = GiveAndGoRules.Receiver(openM: 0.9, laneSafety: 0.2)
    private let openStanding = GiveAndGoRules.Receiver(openM: 3.0, laneSafety: 0.8, speedMps: 0.3)

    private func read(
        _ person: GiveAndGoRules.Receiver,
        mate: GiveAndGoRules.Receiver? = nil,
        heldMs: Int64 = 1200,
        sinceGiveMs: Int64? = nil,
        ownShot: GiveAndGoRules.OwnShot = GiveAndGoRules.OwnShot.NONE,
        clock: Float? = 14,
        canLob: Bool = true,
        fromMate: Bool = false
    ) -> GiveAndGoRules.Read {
        return GiveAndGoRules.Read(person, mate, heldMs, sinceGiveMs ?? heldMs, ownShot, clock, canLob, fromMate)
    }

    func testTheOwnersChoiceIsThatThePersonKeepsTheirOwnPlayer() {
        XCTAssertTrue(GiveAndGoRules.PERSON_KEEPS_OWN_PLAYER)
    }

    func testACutToTheBasketAheadOfTheGuardGetsTheLob() {
        let cutter = GiveAndGoRules.Receiver(openM: 1.4, laneSafety: 0.3, speedMps: 4.5, cuttingToRim: true,
                                             rimOpen: true)
        XCTAssertEqual(GiveAndGoRules.Action.LOB_TO_PERSON, GiveAndGoRules.decide(read(cutter), 0.9))
        // Not twice while one is in the air or was just tried.
        XCTAssertNotEqual(GiveAndGoRules.Action.LOB_TO_PERSON, GiveAndGoRules.decide(read(cutter, canLob: false), 0.9))
    }

    func testTheLobGoesOverAGuardAtTheCuttersSideButNotThroughOneInFront() {
        // Guard level with the cutter or trailing: the lob is on.
        XCTAssertTrue(GiveAndGoRules.lobOpen(rimFree: false, guardToRimM: 3.0, cutterToRimM: 3.0))
        XCTAssertTrue(GiveAndGoRules.lobOpen(rimFree: false, guardToRimM: 3.6, cutterToRimM: 3.0))
        // Guard right on the cutter and between him and the rim: no lob.
        XCTAssertTrue(!GiveAndGoRules.lobOpen(rimFree: false, guardToRimM: 2.2, cutterToRimM: 3.0, guardGapM: 0.85))
        // A step away from the cutter, the lob goes over him.
        XCTAssertTrue(GiveAndGoRules.lobOpen(rimFree: false, guardToRimM: 2.2, cutterToRimM: 3.0, guardGapM: 1.1))
        // ... unless he is too far away to bother it.
        XCTAssertTrue(GiveAndGoRules.lobOpen(rimFree: true, guardToRimM: 2.2, cutterToRimM: 3.0))
    }

    func testAPassToThePersonOnTheMoveStillArrives() {
        XCTAssertEqual(0, GiveAndGoRules.personMissM(0.5), accuracy: 0.0001)
        XCTAssertEqual(0.4, GiveAndGoRules.personMissM(1.0), accuracy: 0.0001)
        // A ball far off line is still out of reach.
        XCTAssertTrue(TeamPassRules.catchChance(GiveAndGoRules.personMissM(2.5), 1) == 0)
    }

    func testACutIntoADefenderGetsNoLobAndNoPass() {
        let blocked = GiveAndGoRules.Receiver(openM: 0.7, laneSafety: 0.2, speedMps: 4.5, cuttingToRim: true,
                                              rimOpen: false)
        XCTAssertEqual(GiveAndGoRules.Action.HOLD, GiveAndGoRules.decide(read(blocked), 0.1))
    }

    func testOpenInTheCornerGetsANormalPassNotALob() {
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_PERSON, GiveAndGoRules.decide(read(openStanding), 0.1))
    }

    func testAPersonStillSprintingToTheirSpotGetsTheBallOnArrival() {
        let running = openStanding.copy(speedMps: 4.2)
        XCTAssertEqual(GiveAndGoRules.Action.HOLD, GiveAndGoRules.decide(read(running), 0.1))
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_PERSON,
                       GiveAndGoRules.decide(read(running.copy(speedMps: 1.0)), 0.1))
    }

    func testNeverABlindPassIntoADefender() {
        for held: Int64 in [400, 1500, 4000, 9000] {
            for r: Float in [0, 0.5, 0.99] {
                let a = GiveAndGoRules.decide(read(covered, heldMs: held), r)
                XCTAssertNotEqual(GiveAndGoRules.Action.PASS_TO_PERSON, a)
                XCTAssertNotEqual(GiveAndGoRules.Action.LOB_TO_PERSON, a)
            }
        }
        // Open but a defender in the passing lane is not open either.
        let laneBlocked = GiveAndGoRules.Receiver(openM: 3, laneSafety: 0.2)
        XCTAssertEqual(GiveAndGoRules.Action.HOLD, GiveAndGoRules.decide(read(laneBlocked), 0.1))
    }

    func testCoveredEverywhereTheHolderWaitsOrTakesAGoodShot() {
        XCTAssertEqual(GiveAndGoRules.Action.HOLD, GiveAndGoRules.decide(read(covered), 0.1))
        XCTAssertEqual(GiveAndGoRules.Action.SHOOT,
                       GiveAndGoRules.decide(read(covered, ownShot: GiveAndGoRules.OwnShot.RIM), 0.1))
        // A jumper only after the person had time to get open.
        XCTAssertEqual(GiveAndGoRules.Action.HOLD,
                       GiveAndGoRules.decide(read(covered, heldMs: 900, ownShot: GiveAndGoRules.OwnShot.JUMPER), 0.1))
        XCTAssertEqual(GiveAndGoRules.Action.SHOOT,
                       GiveAndGoRules.decide(read(covered, heldMs: 900, sinceGiveMs: 2500,
                                                  ownShot: GiveAndGoRules.OwnShot.JUMPER), 0.1))
    }

    func testTheHolderLooksForThePersonFirst() {
        // Even with a good shot of his own, an open person gets the ball.
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_PERSON,
                       GiveAndGoRules.decide(read(openStanding, ownShot: GiveAndGoRules.OwnShot.JUMPER), 0.1))
        // A third teammate who is only a little more open does not change that.
        let mate = GiveAndGoRules.Receiver(openM: 3.5, laneSafety: 0.8)
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_PERSON, GiveAndGoRules.decide(read(openStanding, mate: mate), 0.1))
    }

    func testInThreeOnThreeAClearlyMoreOpenThirdTeammateMayGetIt() {
        let mate = GiveAndGoRules.Receiver(openM: 4.5, laneSafety: 0.8)
        let personOpen = openStanding.copy(openM: 2.2)
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_MATE, GiveAndGoRules.decide(read(personOpen, mate: mate), 0.2))
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_PERSON, GiveAndGoRules.decide(read(personOpen, mate: mate), 0.8))
        // The person covered: the open third teammate gets it.
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_MATE, GiveAndGoRules.decide(read(covered, mate: mate), 0.9))
        // Straight after the person's pass ...
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_MATE,
                       GiveAndGoRules.decide(read(covered, mate: mate, heldMs: 500), 0.9))
        // ... but not straight back after a catch from the other computer player (no ping-pong).
        XCTAssertEqual(GiveAndGoRules.Action.HOLD,
                       GiveAndGoRules.decide(read(covered, mate: mate, heldMs: 500, fromMate: true), 0.9))
        XCTAssertEqual(GiveAndGoRules.Action.PASS_TO_MATE,
                       GiveAndGoRules.decide(read(covered, mate: mate, heldMs: 900, fromMate: true), 0.9))
        // A covered third teammate never gets it.
        XCTAssertEqual(GiveAndGoRules.Action.HOLD, GiveAndGoRules.decide(read(covered, mate: covered), 0.1))
    }

    func testTheClockAndTheCatchComeFirst() {
        XCTAssertEqual(GiveAndGoRules.Action.SHOOT, GiveAndGoRules.decide(read(openStanding, clock: 2), 0.1))
        XCTAssertEqual(GiveAndGoRules.Action.HOLD, GiveAndGoRules.decide(read(openStanding, heldMs: 200), 0.1))
    }
}
