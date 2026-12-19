import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/DoubleDribbleTest.kt (Android 2ba5512, new in feed623): the
// same cases and numbers. Kotlin `0L..2000L step 100L` is `stride(from: 0, through: 2000, by: 100)`; `values()` is
// `allCases`.

final class DoubleDribbleTest: XCTestCase {
    func testAFreshHolderMayDribble() {
        let hold = DribbleHold()
        XCTAssertTrue(hold.mayDribble("O0"))
        XCTAssertFalse(DoubleDribbleRules.isViolation("O0", hold))
    }

    func testAfterAPumpFakeTheSamePlayerMayNotDribbleAgain() {
        let hold = DribbleHold()
        hold.pickUp("O0", 1000)
        XCTAssertFalse(hold.mayDribble("O0"))
        XCTAssertTrue(DoubleDribbleRules.isViolation("O0", hold))
        XCTAssertEqual(1000, hold.pickedUpAt)
        // Another player is not affected.
        XCTAssertTrue(hold.mayDribble("O1"))
    }

    func testCatchingTheBallGivesAFreshDribble() {
        let hold = DribbleHold()
        hold.pickUp("O0", 1000)
        hold.ballCaught() // passed to a teammate, who later passes back
        XCTAssertTrue(hold.mayDribble("O0"))
    }

    func testComputerNeverDribblesAgainItPassesOrShoots() {
        // Looks around first.
        XCTAssertEqual(DoubleDribbleRules.Choice.HOLD, DoubleDribbleRules.choice(100, 0.9, 0.9, 0.4))
        // Open lane and a pass as good as the shot: pass.
        XCTAssertEqual(DoubleDribbleRules.Choice.PASS, DoubleDribbleRules.choice(400, 0.6, 0.55, 0.6))
        // Covered lane, decent shot: shoot.
        XCTAssertEqual(DoubleDribbleRules.Choice.SHOOT, DoubleDribbleRules.choice(400, 0.1, 0.5, 0.6))
        // Poor shot and no lane yet: keep pivoting for a moment...
        XCTAssertEqual(DoubleDribbleRules.Choice.HOLD, DoubleDribbleRules.choice(600, 0.25, 0.4, 0.4))
        // ...but never past the limit: a risky pass if there is any lane, otherwise a shot.
        XCTAssertEqual(DoubleDribbleRules.Choice.PASS, DoubleDribbleRules.choice(DoubleDribbleRules.MAX_HOLD_MS, 0.25, 0.4, 0.4))
        XCTAssertEqual(DoubleDribbleRules.Choice.SHOOT, DoubleDribbleRules.choice(DoubleDribbleRules.MAX_HOLD_MS, nil, 0, 0.3))
    }

    func testTheChoiceIsNeverADribble() {
        let lanes: [Float?] = [nil, 0, 0.3, 0.9]
        let qualities: [Float] = [0.2, 0.6, 0.9]
        for held in stride(from: Int64(0), through: Int64(2000), by: 100) {
            for lane in lanes {
                for q in qualities {
                    let c = DoubleDribbleRules.choice(held, lane, 0.5, q)
                    XCTAssertTrue(DoubleDribbleRules.Choice.allCases.contains(c))
                    if held >= DoubleDribbleRules.MAX_HOLD_MS { XCTAssertTrue(c != DoubleDribbleRules.Choice.HOLD) }
                }
            }
        }
    }
}
