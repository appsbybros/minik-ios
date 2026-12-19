import XCTest
@testable import MinikMultiPingPong

// Android cross/CrossStanceFramingTest.kt (MinikCrossPong 5d4719b, landscape strip).

/// The landscape camera keeps room for the user's backhand only where a backhand can meet a ball (v36 duel framing).
final class CrossStanceFramingTests: XCTestCase {
    func testBackhandMeetsBallOnlyWithTheBodyInsideTheStrikeZone() {
        // The body stands `hand` left of the anchor; a backhand ball is left of the body and inside the strike zone.
        XCTAssertTrue(CrossStance.backhandMeetsBall(CrossStance.backhandLeft))
        XCTAssertTrue(CrossStance.backhandMeetsBall(0.0))
        XCTAssertTrue(CrossStance.backhandMeetsBall(CrossStance.anchorRight))
        XCTAssertFalse(CrossStance.backhandMeetsBall(CrossStance.anchorLeft))
        XCTAssertFalse(CrossStance.backhandMeetsBall(CrossStance.backhandLeft - 0.01))
    }

    func testEveryBackhandTheEngineCanPlayIsDrawn() {
        // A backhand return: the ball inside the strike zone, left of the body, within the racket's reach.
        let tolerance = 0.2
        var ball = -CrossGeometry.strikeHalf
        while ball <= CrossGeometry.strikeHalf {
            var anchor = CrossStance.anchorLeft
            while anchor <= CrossStance.anchorRight {
                let body = CrossStance.body(anchor)
                if CrossStance.backhand(body, ball) && CrossStance.reaches(body, ball, tolerance) {
                    XCTAssertTrue(CrossStance.backhandMeetsBall(anchor), "anchor \(anchor) ball \(ball)")
                }
                anchor += 0.005
            }
            ball += 0.005
        }
    }
}
