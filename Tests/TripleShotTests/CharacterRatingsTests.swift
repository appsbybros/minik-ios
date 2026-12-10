import XCTest
@testable import MinikTripleShot

// Port of the Android unit test CharacterRatingsTest.kt (Android 26e145b, new in d01feaf, Ace 23's picture fit in
// 54cc52f, app/src/test/.../model): the same cases and numbers. Kotlin `maxByOrNull` / `minByOrNull` are `kMaxBy` /
// `kMinBy` (the first extreme); a Kotlin map literal is walked in its written order.

/** The owner's values of 2026-12-03 (item 6). */
final class CharacterRatingsTests: XCTestCase {
    typealias Roster = TripleShotCharacterRoster

    private func r(_ id: String) -> BasketballRatings { return Roster.find(id)!.ratings }

    func testHeightsAndJumpsAreTheOwners() {
        let expected: [(id: String, heightM: Float, jumping: Int)] = [
            (Roster.ID_FLARE, 1.90, 90), (Roster.ID_NOVA, 1.78, 80), (Roster.ID_WOMAN_DARK, 1.74, 85),
            (Roster.ID_ROOZA, 1.34, 95), (Roster.ID_UNICORN_32, 1.66, 65), (Roster.ID_COACH_67, 1.82, 75),
            (Roster.ID_ZEPHYR, 1.84, 95), (Roster.ID_KYRA, 1.77, 95), (Roster.ID_KYRA_ORIGINAL, 1.68, 90),
            (Roster.ID_ACE_23, 1.72, 95), (Roster.ID_BUDDY_23, 1.28, 70)
        ]
        for e in expected {
            XCTAssertEqual(e.heightM, r(e.id).heightM, accuracy: 0, e.id)
            XCTAssertEqual(e.jumping, r(e.id).jumping, e.id)
        }
        // Flare the tallest, Buddy the shortest.
        XCTAssertEqual(Roster.ID_FLARE, Roster.all.kMaxBy { $0.ratings.heightM }!.id)
        XCTAssertEqual(Roster.ID_BUDDY_23, Roster.all.kMinBy { $0.ratings.heightM }!.id)
    }

    func testKyraAndGayaAreTwoPlayers() {
        let kyra = r(Roster.ID_KYRA_ORIGINAL)
        let gaya = r(Roster.ID_KYRA)
        XCTAssertEqual("Kyra", Roster.find(Roster.ID_KYRA_ORIGINAL)!.displayName)
        XCTAssertEqual("Gaya", Roster.find(Roster.ID_KYRA)!.displayName)
        XCTAssertNotEqual(kyra, gaya)
        XCTAssertEqual([92, 82, 85, 83, 88, 88],
                       [kyra.speed, kyra.inside, kyra.midRange, kyra.threePoint, kyra.ballHandling, kyra.stealing])
        XCTAssertEqual([89, 86, 86, 84, 85], [gaya.speed, gaya.inside, gaya.midRange, gaya.strength, gaya.blocking])
    }

    func testTheOtherQualitiesTheOwnerGave() {
        let comet = r(Roster.ID_ZEPHYR)
        XCTAssertEqual([85, 86, 92], [comet.threePoint, comet.midRange, comet.speed])
        let flare = r(Roster.ID_FLARE)
        XCTAssertEqual([88, 82], [flare.blocking, flare.ballHandling])
        XCTAssertEqual(85, r(Roster.ID_ACE_23).inside)
        let mia = r(Roster.ID_NOVA)
        XCTAssertEqual([93, 88], [mia.midRange, mia.threePoint])
        let maya = r(Roster.ID_WOMAN_DARK)
        XCTAssertEqual([85, 92], [maya.midRange, maya.ballHandling])
    }

    func testSizeScoreForTheComputersChoices() {
        XCTAssertEqual(10, r(Roster.ID_BUDDY_23).sizeRating)
        XCTAssertEqual(87, r(Roster.ID_FLARE).sizeRating)
        XCTAssertEqual(0, BasketballRatings.sizeRatingFor(1.0))
        XCTAssertEqual(100, BasketballRatings.sizeRatingFor(2.2))
    }

    func testEveryCharacterIsDrawnAtItsRealHeight() {
        for p in Roster.all {
            let head = PlayerSize.STANDING_HEAD_DP[p.id]
            XCTAssertTrue(head != nil, "\(p.id) has a measured standing picture")
            guard let measured = head else { continue }
            let drawnM = PlayerSize.pictureHeightM(measured) * PlayerSize.characterScale(p.id)
            // A bulkier picture is drawn a little smaller overall (owner 2026-12-09, review 7.6: Ace 23); its height stays.
            let fit: Float = PlayerSize.PICTURE_FIT[p.id] ?? 1
            XCTAssertEqual(p.ratings.heightM * PlayerSize.PICTURE_M_PER_REAL_M * fit, drawnM, accuracy: 0.001, p.id)
        }
        // Only Ace 23's picture is fitted, slightly (review 7.6); his stated height and ratings are the owner's.
        XCTAssertEqual(Set([Roster.ID_ACE_23]), Set(PlayerSize.PICTURE_FIT.keys))
        let aceFit: Float = PlayerSize.PICTURE_FIT[Roster.ID_ACE_23] ?? -1
        XCTAssertTrue(aceFit >= 0.88 && aceFit <= 0.96, "\(aceFit)")
        XCTAssertEqual(1.72, r(Roster.ID_ACE_23).heightM, accuracy: 0)
        // Buddy and Rooza clearly smaller than the others, Flare the biggest.
        let drawn: (String) -> Float = { id in
            return PlayerSize.pictureHeightM(PlayerSize.STANDING_HEAD_DP[id]!) * PlayerSize.characterScale(id)
        }
        XCTAssertTrue(drawn(Roster.ID_BUDDY_23) < 0.75 * drawn(Roster.ID_FLARE))
        XCTAssertTrue(drawn(Roster.ID_ROOZA) < 0.8 * drawn(Roster.ID_NOVA))
        XCTAssertEqual(1, PlayerSize.characterScale("nobody"), accuracy: 0)
    }
}
