import XCTest
import UIKit
@testable import MinikTripleShot

// ui/GameSystemBars (Android 01d5c69, new in f443b0e) on AndroidKit: during a match (1-on-1 and the team games)
// Android's navigation is hidden, which on iOS is the auto-hidden home indicator with the bottom edge's gesture
// deferred (a first swipe only shows it); the status bar stays; leaving the match brings the navigation back. The team
// game's restore no longer sits behind an isAdded check, so a fragment being removed (no longer "added", its activity
// still there) gives the menus their navigation back.

final class GameSystemBarsTests: XCTestCase {

    func testPlayHidesTheNavigationAndTheMenusGetItBack() {
        let activity = AActivity()
        let window = activity.window
        XCTAssertFalse(window.isNavigationBarsHidden)

        GameSystemBars.hideForPlay(window)
        XCTAssertTrue(window.isNavigationBarsHidden)
        XCTAssertFalse(window.isStatusBarsHidden)
        XCTAssertEqual(window.systemBarsBehavior, AWindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE)
        XCTAssertFalse(window.appearanceLightStatusBars)
        XCTAssertFalse(window.appearanceLightNavigationBars)
        XCTAssertFalse(window.isNavigationBarContrastEnforced)
        XCTAssertTrue(activity.prefersHomeIndicatorAutoHidden)
        XCTAssertEqual(window.deferredSystemGestureEdges, UIRectEdge.bottom)

        GameSystemBars.restore(window: window)
        XCTAssertFalse(window.isNavigationBarsHidden)
        XCTAssertFalse(window.isStatusBarsHidden)
        XCTAssertFalse(window.appearanceLightStatusBars)
        XCTAssertFalse(activity.prefersHomeIndicatorAutoHidden)
        XCTAssertEqual(window.deferredSystemGestureEdges, UIRectEdge())
    }

    /// f443b0e: the team game's onDestroyView restores the bars through the activity's window even though a fragment
    /// being removed is no longer "added" (the old isAdded check skipped it and the menus had no navigation).
    func testATeamGameBeingRemovedGivesTheMenusTheirNavigationBack() {
        let activity = AActivity()
        GameSystemBars.hideForPlay(window: activity.window)
        XCTAssertTrue(activity.window.isNavigationBarsHidden)
        let fragment = TripleShotTeamMatchFragment()
        fragment.mHost = activity
        fragment.mAdded = false
        XCTAssertFalse(fragment.isAdded)
        fragment.onDestroyView()
        XCTAssertFalse(activity.window.isNavigationBarsHidden)
        XCTAssertFalse(activity.prefersHomeIndicatorAutoHidden)
        fragment.mHost = nil
    }
}
