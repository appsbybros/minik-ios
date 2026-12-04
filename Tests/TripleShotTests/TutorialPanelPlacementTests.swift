import XCTest
@testable import MinikTripleShot

// Port of the Android unit test ui/TutorialPanelPlacementTest.kt (Android b0a04a9; 357bf6f adds the bottom panel's
// height and the court above it): the same cases and numbers.

final class TutorialPanelPlacementTests: XCTestCase {
    private typealias Box = TutorialPanelPlacement.Box
    private typealias Edge = TutorialPanelPlacement.Edge

    // Portrait phone, 1080 x 2400 with bars: safe area under the HUD down to above the navigation bar.
    private let portraitSafe = Box(0, 192, 1080, 2253)
    // Where the court drew the player, basket (with arc head-room) and answer spots on the device screenshots.
    private let portraitAction = Box(60, 700, 1040, 1600)

    private func choose(
        safe: Box? = nil,
        action: Box?? = nil,
        wide: Bool = false,
        current: Edge? = nil,
        needed: Int = 543
    ) -> TutorialPanelPlacement.Dock {
        // `action: Box? = portraitAction`: the double optional tells "not given" from an explicit nil.
        let actionBox: Box? = action ?? portraitAction
        return TutorialPanelPlacement.choose(
            safe: safe ?? portraitSafe, action: actionBox, gap: 26, wide: wide, minSideWidth: 578, current: current
        ) { _ in needed }
    }

    private func assertClear(_ dock: TutorialPanelPlacement.Dock, _ action: Box, file: StaticString = #filePath, line: UInt = #line) {
        let b = dock.band
        let overlaps = b.left < action.right && action.left < b.right && b.top < action.bottom && action.top < b.bottom
        XCTAssertTrue(!overlaps, "band \(b) overlaps the action \(action)", file: file, line: line)
    }

    func testPortraitDocksUnderTheActionWhereTheFloorIsEmpty() {
        let dock = choose()
        XCTAssertEqual(Edge.BOTTOM, dock.edge)
        XCTAssertEqual(1626, dock.band.top)
        XCTAssertEqual(2253, dock.band.bottom)
        assertClear(dock, portraitAction)
    }

    func testPortraitUsesTheTopWhenOnlyTheTopHasRoom() {
        let action = Box(60, 900, 1040, 1900)
        let dock = choose(action: action, needed: 600)
        XCTAssertEqual(Edge.TOP, dock.edge)
        XCTAssertEqual(874, dock.band.bottom)
        assertClear(dock, action)
    }

    func testWhenNothingFitsTheLargerShareWinsAndTheTextScrolls() {
        let action = Box(60, 600, 1040, 1950)
        let dock = choose(action: action, needed: 600)
        // Top band 192..574 (382 px) beats bottom band 1976..2253 (277 px).
        XCTAssertEqual(Edge.TOP, dock.edge)
        assertClear(dock, action)
    }

    func testKeepsItsEdgeWhileThePanelStillFits() {
        let action = Box(60, 1100, 1040, 1500)
        XCTAssertEqual(Edge.BOTTOM, choose(action: action).edge)
        XCTAssertEqual(Edge.TOP, choose(action: action, current: Edge.TOP).edge)
    }

    func testWideScreenUsesTheFreeSideBesideTheAction() {
        let safe = Box(0, 140, 2400, 1000)
        let action = Box(700, 160, 1600, 990)
        let dock = TutorialPanelPlacement.choose(safe: safe, action: action, gap: 26, wide: true, minSideWidth: 578,
                                                 current: nil) { _ in 500 }
        XCTAssertEqual(Edge.RIGHT, dock.edge)
        XCTAssertTrue(dock.band.left >= action.right)
        assertClear(dock, action)
    }

    func testNarrowSidesAreNeverUsed() {
        let safe = Box(0, 140, 2400, 1000)
        let action = Box(300, 160, 2100, 990)
        let dock = TutorialPanelPlacement.choose(safe: safe, action: action, gap: 26, wide: true, minSideWidth: 578,
                                                 current: nil) { _ in 500 }
        XCTAssertTrue(dock.edge == Edge.TOP || dock.edge == Edge.BOTTOM)
    }

    func testBeforeTheCourtIsFramedThePanelWaitsAtTheBottom() {
        let dock = choose(action: .some(nil))
        XCTAssertEqual(Edge.BOTTOM, dock.edge)
        XCTAssertEqual(portraitSafe, dock.band)
    }

    func testOnATallScreenThePanelStandsAtTheBottomAndLeavesTheCourtItsRoom() {
        // Under the question card (bottom 1032) down to above the exit button (2112).
        let free = Box(0, 1032, 1080, 2112)
        // A short page keeps its height.
        XCTAssertEqual(TutorialPanelPlacement.bottomPanelHeight(free: free, natural: 450, minimum: 360, minCourt: 600), 450)
        // A long page leaves the court 600 px; its text scrolls.
        XCTAssertEqual(TutorialPanelPlacement.bottomPanelHeight(free: free, natural: 900, minimum: 360, minCourt: 600), 480)
        // Never below the title, two lines and the buttons.
        XCTAssertEqual(TutorialPanelPlacement.bottomPanelHeight(free: Box(0, 1500, 1080, 2112), natural: 900, minimum: 360,
                                                                minCourt: 600), 360)
        // ...unless the whole space is smaller.
        XCTAssertEqual(TutorialPanelPlacement.bottomPanelHeight(free: Box(0, 1912, 1080, 2112), natural: 900, minimum: 360,
                                                                minCourt: 600), 200)
        let court = TutorialPanelPlacement.courtAbove(free: free, panelHeight: 480, gap: 20)
        XCTAssertEqual(court, Box(0, 1032, 1080, 1612))
    }
}
