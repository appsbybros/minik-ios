import XCTest
@testable import MinikTripleShot

// Port of the Android unit test model/RatingGroupsTest.kt (Android 26e145b, new in aada212): every case, with the same
// numbers. Kotlin `sorted()` on enum values sorts by ordinal; `toMap()` keeps the last pair per group (each group is
// listed once); `values()` is `allCases`. The Hebrew letter range 'א'..'ת' is U+05D0...U+05EA.

/** The league's ratings in labelled groups (owner 2026-12-09, item 6.4): every rating kept, each in one group. */
final class RatingGroupsTests: XCTestCase {
    private typealias Group = RatingGroups.Group
    private typealias Rating = RatingGroups.Rating

    func testEveryRatingIsShownExactlyOnce() {
        let shown = RatingGroups.groups.flatMap { $0.second }
        XCTAssertEqual(Rating.allCases.sorted { $0.ordinal < $1.ordinal }, shown.sorted { $0.ordinal < $1.ordinal })
        XCTAssertEqual(shown.count, Set(shown).count)
        // The 14 ratings the league showed before (height is shown under the name).
        XCTAssertEqual(14, shown.count)
    }

    func testTheOwnersThreeGroupsComeFirstInHisOrder() {
        XCTAssertEqual([Group.SHOOTING, Group.DEFENSE, Group.ATHLETICISM, Group.BALL_SKILLS], RatingGroups.groups.map { $0.first })
        var of: [Group: [Rating]] = [:]
        for pair in RatingGroups.groups { of[pair.first] = pair.second }
        XCTAssertTrue(Set(of[Group.SHOOTING]!).isSuperset(of: [Rating.INSIDE, Rating.MID_RANGE, Rating.THREE_POINT]))
        XCTAssertTrue(Set(of[Group.DEFENSE]!).isSuperset(of: [Rating.DEFENSE, Rating.BLOCK, Rating.STEAL]))
        XCTAssertTrue(Set(of[Group.ATHLETICISM]!).isSuperset(of: [Rating.SPEED, Rating.STRENGTH, Rating.JUMP]))
    }

    func testValuesComeFromTheRightRating() {
        let r = BasketballRatings(inside: 11, midRange: 12, threePoint: 13, speed: 14, strength: 15, blocking: 16, stealing: 17,
                                  ballHandling: 18, dunking: 19, defense: 20, agility: 21, offense: 22, weight: 23, jumping: 24)
        var values: [Rating: Int] = [:]
        for rating in Rating.allCases { values[rating] = rating.value(r) }
        XCTAssertEqual(11, values[Rating.INSIDE]); XCTAssertEqual(12, values[Rating.MID_RANGE])
        XCTAssertEqual(13, values[Rating.THREE_POINT]); XCTAssertEqual(14, values[Rating.SPEED])
        XCTAssertEqual(15, values[Rating.STRENGTH]); XCTAssertEqual(16, values[Rating.BLOCK])
        XCTAssertEqual(17, values[Rating.STEAL]); XCTAssertEqual(18, values[Rating.HANDLING])
        XCTAssertEqual(19, values[Rating.DUNK]); XCTAssertEqual(20, values[Rating.DEFENSE])
        XCTAssertEqual(21, values[Rating.AGILITY]); XCTAssertEqual(22, values[Rating.OFFENSE])
        XCTAssertEqual(23, values[Rating.WEIGHT]); XCTAssertEqual(24, values[Rating.JUMP])
    }

    func testEveryLabelHasHebrew() {
        for label in Group.allCases.map({ $0.he }) + Rating.allCases.map({ $0.he }) {
            XCTAssertTrue(label.utf16.contains { (0x05D0...0x05EA).contains($0) }, label)
        }
    }
}
