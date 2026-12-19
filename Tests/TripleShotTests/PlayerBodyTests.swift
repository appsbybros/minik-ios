import XCTest
@testable import MinikTripleShot

// Port of the Android unit test PlayerBodyTest.kt (Android 6b21d6b, new in d01feaf, app/src/test/.../game): the same
// cases and numbers. JUnit `assertEquals(expected, actual, delta)` is XCTAssertEqual with that accuracy; Kotlin
// `minByOrNull` is `kMinBy` (the first minimum).

final class PlayerBodyTests: XCTestCase {
    private func r(_ id: String) -> BasketballRatings { return TripleShotCharacterRoster.find(id)!.ratings }
    private func rimReach(_ id: String) -> Float {
        let it = r(id)
        return PlayerBody.rimReachM(it.heightM, it.jumping)
    }

    func testTheWorldRimIsTheCourtsRim() {
        XCTAssertEqual(TripleShotWorldCoordinates.RIM_HEIGHT, PlayerBody.WORLD_RIM_HEIGHT_M, accuracy: 0)
    }

    func testStandingReachAndJump() {
        XCTAssertEqual(2.394, PlayerBody.standingReachM(1.80), accuracy: 0.001)
        XCTAssertEqual(0.30, PlayerBody.verticalJumpM(0), accuracy: 0)
        XCTAssertEqual(0.30, PlayerBody.verticalJumpM(40), accuracy: 0)
        XCTAssertEqual(0.444, PlayerBody.verticalJumpM(65), accuracy: 0.001)
        XCTAssertEqual(0.997, PlayerBody.verticalJumpM(95), accuracy: 0.001)
        XCTAssertEqual(1.13, PlayerBody.verticalJumpM(100), accuracy: 0.001)
        // Every point of Jumping above 40 jumps higher.
        for j in 41...100 { XCTAssertTrue(PlayerBody.verticalJumpM(j) > PlayerBody.verticalJumpM(j - 1), "\(j)") }
        XCTAssertEqual(1, PlayerBody.jumpScale(PlayerBody.REFERENCE_JUMPING), accuracy: 0)
    }

    func testTheOwnersExamplesReachAsTheOwnerDescribed() {
        // Flare is the tallest; Comet with his wings reaches highest of all.
        XCTAssertEqual(3.40, rimReach(TripleShotCharacterRoster.ID_FLARE), accuracy: 0.01)
        XCTAssertEqual(3.44, rimReach(TripleShotCharacterRoster.ID_ZEPHYR), accuracy: 0.01)
        // "Rooza should be shorter but can go up with his jump": short, but over taller low jumpers.
        let rooza = rimReach(TripleShotCharacterRoster.ID_ROOZA)
        XCTAssertTrue(rooza > rimReach(TripleShotCharacterRoster.ID_UNICORN_32))
        XCTAssertTrue(rooza > rimReach(TripleShotCharacterRoster.ID_BUDDY_23) + 0.5)
        XCTAssertTrue(rooza < rimReach(TripleShotCharacterRoster.ID_FLARE) - 0.5)
        // Buddy, the smallest and a modest jumper, reaches lowest.
        let lowest = TripleShotCharacterRoster.all.kMinBy { PlayerBody.rimReachM($0.ratings.heightM, $0.ratings.jumping) }!
        XCTAssertEqual(TripleShotCharacterRoster.ID_BUDDY_23, lowest.id)
    }

    func testCourtLengthsGrowWithHeight() {
        XCTAssertEqual(2.4, ReboundPhysics.reachFor(PlayerBody.REFERENCE_HEIGHT_M), accuracy: 0.0001)
        XCTAssertTrue(ReboundPhysics.reachFor(1.90) > ReboundPhysics.reachFor(1.28) + 0.8)
        XCTAssertEqual(PlayerBody.verticalJumpM(80) * PlayerBody.WORLD_PER_REAL, PlayerBody.jumpLiftWorldM(80), accuracy: 0.0001)
    }
}
