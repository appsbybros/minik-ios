import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/TeamDefenseLevelsTest.kt (Android fea74ed): the same cases,
// numbers and tolerances. `DefenseLevel.entries` is `DefenseLevel.allCases`; a Kotlin call with named arguments uses
// the labelled Swift form.

final class TeamDefenseLevelsTest: XCTestCase {

    func testTheComputerTeamDefendsAtTheChosenLevel() {
        for level in DefenseLevel.allCases {
            XCTAssertEqual(level, TeamDefenseLevels.levelFor(defenderOnPersonsTeam: false, chosen: level))
        }
    }

    func testOnlyComputerAgainstComputerStealsAreSofter() {
        let soft = TeamDefenseLevels.COMPUTER_ON_COMPUTER_STEAL_SCALE
        XCTAssertEqual(soft, TeamDefenseLevels.stealScale(defenderIsComputer: true, ballIsComputers: true), accuracy: 0)
        // What the person faces, and the person's own reach, stay as they were.
        XCTAssertEqual(1, TeamDefenseLevels.stealScale(defenderIsComputer: true, ballIsComputers: false), accuracy: 0)
        XCTAssertEqual(1, TeamDefenseLevels.stealScale(defenderIsComputer: false, ballIsComputers: true), accuracy: 0)
        XCTAssertTrue(soft > 0 && soft < 1)
    }

    func testAComputerDriveToTheRimMeetsAHelper() {
        XCTAssertTrue(TeamDefenseLevels.needsRimHelp(handlerIsComputer: true, handlerToRimM: 2.5))
        XCTAssertTrue(!TeamDefenseLevels.needsRimHelp(handlerIsComputer: true, handlerToRimM: 5))
        // Never against the person.
        XCTAssertTrue(!TeamDefenseLevels.needsRimHelp(handlerIsComputer: false, handlerToRimM: 1))
        // The helper stands between the rim and the handler.
        let spot = TeamDefenseLevels.rimHelpSpot(3, 0)
        XCTAssertEqual(TeamDefenseLevels.RIM_HELP_SPOT_M, spot[0], accuracy: 0.001)
        XCTAssertEqual(0, spot[1], accuracy: 0.001)
        // ... and never past him when he is already right at the rim.
        let close = TeamDefenseLevels.rimHelpSpot(0, 1)
        XCTAssertEqual(0.6, close[1], accuracy: 0.001)
    }

    func testThePersonsTeammatesAlwaysDefendAtNormal() {
        XCTAssertEqual(DefenseLevel.NORMAL, TeamDefenseLevels.PERSONS_TEAMMATES_LEVEL)
        for level in DefenseLevel.allCases {
            XCTAssertEqual(DefenseLevel.NORMAL, TeamDefenseLevels.levelFor(defenderOnPersonsTeam: true, chosen: level))
        }
    }
}
