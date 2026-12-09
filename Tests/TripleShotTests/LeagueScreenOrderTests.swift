import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/LeagueScreenOrderTest.kt (Android 26e145b, new in aada212): every case.

/** The league table before the players once a league match was played (owner 2026-12-09, item 6.2). */
final class LeagueScreenOrderTests: XCTestCase {
    private typealias Section = LeagueScreenOrder.Section

    func testBeforeTheFirstMatchTheOrderStaysAsItWas() {
        XCTAssertEqual([Section.OWN_ROSTER, Section.NEXT_MATCH, Section.TABLE], LeagueScreenOrder.sections(0))
    }

    func testAfterAMatchTheTableComesFirst() {
        for played in [1, 2, 13, 14] {
            XCTAssertEqual([Section.TABLE, Section.OWN_ROSTER, Section.NEXT_MATCH], LeagueScreenOrder.sections(played),
                           "played \(played)")
        }
    }
}
