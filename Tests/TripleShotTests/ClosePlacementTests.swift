import XCTest
@testable import MinikTripleShot

// Port of the Android unit test app/src/test/.../ui/ClosePlacementTest.kt (Android 6b21d6b, 3c89b7f): the same cases
// and numbers. Kotlin `assertEquals(expected, actual, .01f)` is XCTAssertEqual(actual, expected, accuracy: 0.01).

final class ClosePlacementTests: XCTestCase {
    private func box(_ l: Float, _ t: Float, _ r: Float, _ b: Float) -> ClosePlacement.Box {
        return ClosePlacement.Box(l, t, r, b)
    }

    func testTheXIsAsFarFromTheTopAsFromTheEnd() {
        // The other-apps window (2026-12-03): the X sat 62 px below the top and 91 px in from the end.
        let panel = box(36, 428, 1043, 1970)
        let content = box(78, 428, 1001, 1970) // 42 px side margins
        let ink = box(856, 490, 952, 586)
        let move = ClosePlacement.move(ink: ink, panel: panel, content: content, rtl: false, minimum: 30)
        XCTAssertEqual(ink.right + move.dx, Float(1043) - Float(42), accuracy: 0.01)
        XCTAssertEqual(ink.top + move.dy, Float(428) + Float(42), accuracy: 0.01)
    }

    func testInHebrewTheEndIsTheLeftSide() {
        let panel = box(36, 428, 1043, 1970)
        let content = box(84, 428, 1001, 1970) // 48 px on the left
        let ink = box(128, 490, 224, 586)
        let move = ClosePlacement.move(ink: ink, panel: panel, content: content, rtl: true, minimum: 30)
        XCTAssertEqual(ink.left + move.dx, Float(36) + Float(48), accuracy: 0.01)
        XCTAssertEqual(ink.top + move.dy, Float(428) + Float(48), accuracy: 0.01)
    }

    func testAWindowWithoutSideMarginsStillKeepsTheXOffItsEdge() {
        let panel = box(0, 100, 1080, 2300)
        let ink = box(960, 130, 1056, 226)
        let move = ClosePlacement.move(ink: ink, panel: panel, content: panel, rtl: false, minimum: 31.5)
        XCTAssertEqual(ink.right + move.dx, Float(1080) - Float(31.5), accuracy: 0.01)
        XCTAssertEqual(ink.top + move.dy, Float(100) + Float(31.5), accuracy: 0.01)
    }
}
