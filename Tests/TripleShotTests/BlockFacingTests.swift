import XCTest
@testable import MinikTripleShot

// Port of the Android unit test BlockFacingTest.kt (Android 35474fa, new in 521cb6c, app/src/test/.../game): the same
// cases and numbers. `SpriteFacing.View.values()` is `View.allCases`; `Math.toRadians` / `Math.sin` / `Math.cos` are
// `mathToRadians` and Foundation `sin` / `cos` on Double; Kotlin named arguments are the labelled call forms;
// `for (t in 1_000L until 1_800L step 50L)` is `stride(from: 1000, to: 1800, by: 50)`.

/** A blocker faces the shooter from take-off to landing (lead 2026-12-05, game/BlockFacing). */
final class BlockFacingTests: XCTestCase {
    private typealias View = SpriteFacing.View
    private let v = Array(SpriteFacing.View.allCases)

    func testTheSidePictureFacesTheShooter() {
        // Shooter to the screen's right: the side picture as drawn (it faces right); to the left: mirrored.
        for current in v {
            XCTAssertEqual(View.RIGHT, BlockFacing.view(1.5, 0.3, current))
            XCTAssertEqual(View.LEFT, BlockFacing.view(-1.5, -0.3, current))
        }
        XCTAssertFalse(SpriteFacing.isMirrored(BlockFacing.view(1.5, 0, View.LEFT)))
        XCTAssertTrue(SpriteFacing.isMirrored(BlockFacing.view(-1.5, 0, View.RIGHT)))
    }

    func testNotTheLastStep() {
        // Before, a blocker who last stepped left showed the side picture mirrored even with the shooter on his right.
        XCTAssertEqual(View.RIGHT, BlockFacing.view(1.2, 0, View.LEFT))
        XCTAssertEqual(View.LEFT, BlockFacing.view(-1.2, 0, View.RIGHT))
    }

    func testFrontAndBackPicturesAreNeverMirrored() {
        // Shooter toward the camera: the front picture; away from it: the back picture. Neither is mirrored, so their
        // raised hand stays on the side it is drawn.
        for right: Float in [-0.5, 0, 0.5] {
            let front = BlockFacing.view(right, 1.5, View.LEFT)
            let back = BlockFacing.view(right, -1.5, View.LEFT)
            XCTAssertEqual(View.TOWARD, front)
            XCTAssertEqual(View.AWAY, back)
            XCTAssertFalse(SpriteFacing.isMirrored(front))
            XCTAssertFalse(SpriteFacing.isMirrored(back))
        }
    }

    func testTheNearestViewAsTheCameraSeesIt() {
        // 40 degrees off straight away is still the back picture; 50 degrees is the side picture.
        let r40 = mathToRadians(40.0); let r50 = mathToRadians(50.0)
        XCTAssertEqual(View.AWAY, BlockFacing.view(Float(sin(r40)), Float(-cos(r40)), View.TOWARD))
        XCTAssertEqual(View.RIGHT, BlockFacing.view(Float(sin(r50)), Float(-cos(r50)), View.TOWARD))
    }

    func testAShooterRightOnTopKeepsTheView() {
        for current in v { XCTAssertEqual(current, BlockFacing.view(0.1, -0.1, current)) }
    }

    func testTheViewIsKeptUntilTheLanding() {
        let lock = BlockFacing.Lock()
        XCTAssertNil(lock.view(0, 0))
        lock.start(view: View.LEFT, jumpStartedMs: 1_000, landsAtMs: 1_800)
        for t in stride(from: Int64(1_000), to: Int64(1_800), by: 50) { XCTAssertEqual(View.LEFT, lock.view(t, 1_000)) }
        XCTAssertNil(lock.view(1_800, 1_000), "landed")
        XCTAssertNil(lock.view(1_500, 1_400), "another jump")
        lock.start(view: View.TOWARD, jumpStartedMs: 2_000, landsAtMs: 2_600)
        XCTAssertEqual(View.TOWARD, lock.view(2_300, 2_000))
    }
}
