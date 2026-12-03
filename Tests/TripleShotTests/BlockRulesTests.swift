import XCTest
@testable import MinikTripleShot

// Port of the Android unit test BlockRulesTest.kt (Android 6b21d6b, new in d01feaf, computer blocks in 9a6e3a4 /
// 857d370, app/src/test/.../game): the same cases and numbers. JUnit `assertEquals(expected, actual, delta)` is
// XCTAssertEqual with that accuracy; `x in a..b` is two comparisons.

final class BlockRulesTests: XCTestCase {
    private func r(_ id: String) -> BasketballRatings { return TripleShotCharacterRoster.find(id)!.ratings }

    /** The chance that [defender] blocks [shooter]'s jump shot (a team game's block tap). */
    private func jumpShotBlock(_ shooter: String, _ defender: String) -> Float {
        let s = r(shooter)
        let d = r(defender)
        return BlockRules.blockChance(BlockRules.reach01(s.heightM, s.jumping, d.heightM, d.jumping), d.blocking)
    }

    private func within(_ x: Float, _ low: Float, _ high: Float) -> Bool { return x >= low && x <= high }

    func testAShortLowJumperAlmostNeverBlocksATallHighJumper() {
        // Buddy (1.28 m, 70) and Dunkicorn (1.66 m, 65) on Flare (1.90 m, 90).
        XCTAssertEqual(0, jumpShotBlock(TripleShotCharacterRoster.ID_FLARE, TripleShotCharacterRoster.ID_BUDDY_23), accuracy: 0)
        XCTAssertTrue(jumpShotBlock(TripleShotCharacterRoster.ID_FLARE, TripleShotCharacterRoster.ID_UNICORN_32) < 0.02)
        // The other way round Flare blocks a lot.
        XCTAssertTrue(jumpShotBlock(TripleShotCharacterRoster.ID_BUDDY_23, TripleShotCharacterRoster.ID_FLARE) > 0.38)
    }

    func testRoozaGoesUpWithHerJump() {
        let onFlare = jumpShotBlock(TripleShotCharacterRoster.ID_FLARE, TripleShotCharacterRoster.ID_ROOZA)
        let onDunkicorn = jumpShotBlock(TripleShotCharacterRoster.ID_UNICORN_32, TripleShotCharacterRoster.ID_ROOZA)
        let buddyOnDunkicorn = jumpShotBlock(TripleShotCharacterRoster.ID_UNICORN_32, TripleShotCharacterRoster.ID_BUDDY_23)
        XCTAssertTrue(onFlare < 0.08, "\(onFlare)")
        XCTAssertTrue(onDunkicorn > 0.2, "\(onDunkicorn)")
        XCTAssertTrue(onDunkicorn > buddyOnDunkicorn + 0.15)
    }

    func testBlockingCountsForTheSameReach() {
        let reach: Float = 0.8
        XCTAssertTrue(BlockRules.blockChance(reach, 90) > 1.5 * BlockRules.blockChance(reach, 30))
        XCTAssertEqual(0, BlockRules.blockChance(0, 100), accuracy: 0)
        XCTAssertEqual(BlockRules.TEAM_TAP_MAX_CHANCE, BlockRules.blockChance(1, 100), accuracy: 0.0001)
    }

    func testAFinishAtTheRimIsLetGoHigherThanAJumpShot() {
        XCTAssertTrue(BlockRules.releaseHeightM(1.8, 80, BlockRules.RIM_FINISH_JUMP_SHARE) >
            BlockRules.releaseHeightM(1.8, 80, BlockRules.JUMP_SHOT_JUMP_SHARE))
        // Two equal players: the defender's hand gets up to a jump shot, a little less to a finish at the rim.
        let shot = BlockRules.reach01(1.73, 75, 1.73, 75)
        let rim = BlockRules.reach01(1.73, 75, 1.73, 75, BlockRules.RIM_FINISH_JUMP_SHARE)
        XCTAssertTrue(within(shot, 0.8, 0.95) && within(rim, 0.55, 0.7), "\(shot) \(rim)")
        XCTAssertEqual(1, BlockRules.handRadiusScale(shot), accuracy: 0.08)
    }

    func testTheRimContestSizeStaysInItsOldRange() {
        for b in stride(from: 0, through: 100, by: 10) {
            for q in 0...10 {
                let size = BlockRules.rimContestSize(Float(q) / 10, b)
                XCTAssertTrue(within(size, 0.3, 1.2))
            }
        }
        XCTAssertEqual(0.3, BlockRules.rimContestSize(0, 100), accuracy: 0)
    }

    /** Chance that [defender] (a computer player) blocks [shooter]'s jump shot from [gapM] in front, at Tough. */
    private func jumpShotBlocked(_ shooter: String, _ defender: String, _ gapM: Float, _ level: Float = 1) -> Float {
        let s = r(shooter)
        let p = TripleShotCharacterRoster.find(defender)!
        let d = p.ratings
        let up = BlockRules.goesUpChance(p.tendencies.blockAggression, BlockRules.closeness01(gapM),
                                         BlockRules.position01(gapM, gapM), level)
        return up * BlockRules.jumpShotBlockChance(BlockRules.reach01(s.heightM, s.jumping, d.heightM, d.jumping),
                                                   d.blocking)
    }

    func testComputerDefendersBlockJumpShotsRarelyAndByReach() {
        typealias Roster = TripleShotCharacterRoster
        // Two equal players, the defender a good step in front: a block now and then.
        let even = jumpShotBlocked(Roster.ID_NOVA, Roster.ID_NOVA, 1.2)
        XCTAssertTrue(within(even, 0.06, 0.12), "\(even)")
        // A tall shot-blocker right on a short shooter: clearly more.
        XCTAssertTrue(within(jumpShotBlocked(Roster.ID_ROOZA, Roster.ID_FLARE, 0.9), 0.11, 0.20))
        XCTAssertTrue(within(jumpShotBlocked(Roster.ID_BUDDY_23, Roster.ID_UNICORN_32, 0.9), 0.12, 0.22))
        // Both ways: the short, low jumpers hardly ever block the tall, high jumper.
        XCTAssertEqual(0, jumpShotBlocked(Roster.ID_FLARE, Roster.ID_BUDDY_23, 0.9), accuracy: 0)
        XCTAssertTrue(jumpShotBlocked(Roster.ID_FLARE, Roster.ID_ROOZA, 0.9) < 0.03)
        // Too far, or behind the shooter: never; an easier level goes up half as often.
        XCTAssertEqual(0, jumpShotBlocked(Roster.ID_ROOZA, Roster.ID_FLARE, 1.8), accuracy: 0)
        XCTAssertEqual(0, BlockRules.goesUpChance(90, 1, BlockRules.position01(-1, 1), 1), accuracy: 0)
        XCTAssertEqual(0.5 * jumpShotBlocked(Roster.ID_NOVA, Roster.ID_NOVA, 1.2), jumpShotBlocked(Roster.ID_NOVA, Roster.ID_NOVA, 1.2, 0.5),
                       accuracy: 0.0001)
    }

    func testTheJumpShotContestCountsReach() {
        XCTAssertEqual(1, BlockRules.jumpShotContestSize(BlockRules.reach01(1.73, 75, 1.73, 75)), accuracy: 0.05)
        XCTAssertEqual(0.55, BlockRules.jumpShotContestSize(0), accuracy: 0)
        XCTAssertEqual(1.05, BlockRules.jumpShotContestSize(1), accuracy: 0)
    }
}
