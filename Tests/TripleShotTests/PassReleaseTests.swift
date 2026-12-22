import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../game/PassReleaseTest.kt (Android 2ba5512, new in feed623): the same
// cases and numbers. Kotlin named arguments are the Swift labels.

final class PassReleaseTest: XCTestCase {
    func testAPassWhereThePictureFacesIsNotANoLookPass() {
        XCTAssertFalse(PassRelease.isNoLook(PassLookRules.Look.RIGHT, 3, 0.5))
        XCTAssertFalse(PassRelease.isNoLook(PassLookRules.Look.AWAY_FROM_CAMERA, 0.2, -4))
    }

    func testFacingTheRunWhileThePassGoesBackIsANoLookPass() {
        // The owner's case: running and facing right, the receiver up and to the left.
        let look = PassLookRules.look(passDx: -1.8, passDy: -0.5, runVxMps: 1.8, runVzMps: 0.3, inOwnBackHalf: false)
        XCTAssertEqual(PassLookRules.Look.RIGHT, look)
        XCTAssertTrue(PassRelease.isNoLook(look, -1.8, -0.5))
        // In the passer's own half the passer faces the pass, so it is never a no-look pass there.
        let ownHalf = PassLookRules.look(passDx: -1.8, passDy: -0.5, runVxMps: 1.8, runVzMps: 0.3, inOwnBackHalf: true)
        XCTAssertFalse(PassRelease.isNoLook(ownHalf, -1.8, -0.5))
    }

    func testTheHandOnTheReceiversSideThrows() {
        XCTAssertEqual(-1, PassRelease.throwingHandSign(-1.8), accuracy: 0)
        XCTAssertEqual(1, PassRelease.throwingHandSign(2), accuracy: 0)
    }
}
