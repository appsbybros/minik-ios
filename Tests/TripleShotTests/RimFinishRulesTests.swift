import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/RimFinishRulesTest.kt (Android fea74ed): the same cases,
// numbers and tolerances (RimFinishRules and OpenShotRules). Kotlin `x in a..b` on Float is `a <= x && x <= b`; a
// Kotlin call with named arguments uses the labelled Swift form.

final class RimFinishRulesTest: XCTestCase {

    private let average = RimFinishRules.finishing01(inside: 80, dunking: 80)

    private func contested(gap: Float, defToRim: Float, finToRim: Float, blocking: Int, height: Int,
                           finisherHeight: Int = 75) -> Float {
        return RimFinishRules.contestedPercent(
            90, RimFinishRules.defenderContest01(gap, defToRim, finToRim, blocking, height, finisherHeight), average)
    }

    func testAFreeFinishStaysExactlyAsItIs() {
        XCTAssertEqual(90, RimFinishRules.contestedPercent(90, 0, average), accuracy: 0)
        // A defender out of reach does not count.
        XCTAssertEqual(0, RimFinishRules.defenderContest01(2.6, 0.5, 2, 95, 95, 60), accuracy: 0)
        XCTAssertEqual(90, contested(gap: 3, defToRim: 1, finToRim: 2, blocking: 90, height: 90), accuracy: 0)
    }

    func testALightContestCostsAboutAQuarter() {
        // Beside the finisher, 1.6 m away, an average defender.
        let p = contested(gap: 1.6, defToRim: 2.0, finToRim: 2.1, blocking: 60, height: 75)
        XCTAssertTrue(58 <= p && p <= 72, "\(p)")
    }

    func testATallShotBlockerRightInFrontHalvesIt() {
        let p = contested(gap: 0.8, defToRim: 1.0, finToRim: 1.9, blocking: 90, height: 90)
        XCTAssertTrue(38 <= p && p <= 50, "\(p)")
    }

    func testWhereTheDefenderStandsAndWhoHeIsMatter() {
        let inFront = contested(gap: 1.0, defToRim: 1.0, finToRim: 2.2, blocking: 70, height: 80)
        let beaten = contested(gap: 1.0, defToRim: 3.0, finToRim: 2.2, blocking: 70, height: 80)
        XCTAssertTrue(beaten > inFront + 10)
        let smallDefender = contested(gap: 1.0, defToRim: 1.0, finToRim: 2.2, blocking: 40, height: 40)
        XCTAssertTrue(smallDefender > inFront + 5)
        // A strong finisher keeps more of the chance against the same contest.
        let c = RimFinishRules.defenderContest01(1.0, 1.0, 2.2, 70, 80, 75)
        let strong = RimFinishRules.contestedPercent(90, c, RimFinishRules.finishing01(95, 95))
        let weak = RimFinishRules.contestedPercent(90, c, RimFinishRules.finishing01(55, 45))
        XCTAssertTrue(strong > weak + 3)
    }

    func testAGoodShooterTakesAnOpenCatchEarlyAnInsidePlayerHardlyEver() {
        // Open three just behind the line.
        let shooter = OpenShotRules.earlyShotChance(distM: 5.0, lineM: 4.6, nearestDefenderM: 2.0, threePoint: 88,
                                                    midRange: 86)
        let inside = OpenShotRules.earlyShotChance(distM: 5.0, lineM: 4.6, nearestDefenderM: 2.0, threePoint: 58,
                                                   midRange: 72)
        XCTAssertTrue(shooter > 0.5)
        XCTAssertEqual(0, inside, accuracy: 0)
        // Mid-range: by the mid-range rating.
        let mid = OpenShotRules.earlyShotChance(distM: 3.3, lineM: 4.4, nearestDefenderM: 2.0, threePoint: 58,
                                                midRange: 82)
        XCTAssertTrue(0.3 <= mid && mid <= 0.6)
        // Covered, out of range or right at the rim: no early jumper.
        XCTAssertEqual(0, OpenShotRules.earlyShotChance(5.0, 4.6, 1.2, 88, 86), accuracy: 0)
        XCTAssertEqual(0, OpenShotRules.earlyShotChance(7.5, 4.6, 3.0, 88, 86), accuracy: 0)
        XCTAssertEqual(0, OpenShotRules.earlyShotChance(1.5, 4.6, 3.0, 88, 86), accuracy: 0)
    }
}
