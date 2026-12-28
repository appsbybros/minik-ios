import XCTest
@testable import MinikPlus

/// When the Top 20 opens by itself (the owner, 2026-12-28: it opened after every single game).
/// As on Android: once per launch after the opening (unchanged), and after a game only for a
/// record that game earned that gives the child a new or better place in the Top 20.
final class RecordsAutoShowPolicyTests: XCTestCase {
    private let bothRaised = RecordsActivityGains(score: true, streak: true)

    func testAHigherTotalAtTheSamePlaceOpensNothing() {
        // The score is the child's total points, so a game that earns points saves a higher
        // score; at the same third place it is not announced.
        let samePlace = placement(.score, position: 3, previousPosition: 3, value: 640)

        XCTAssertFalse(samePlace.positionImproved)
        XCTAssertTrue(RecordsAutoShowPolicy.placementsToAnnounce([samePlace], gains: bothRaised).isEmpty)
    }

    func testTwoGamesInARowAtTheSamePlaceOpenNothingAndPassingSomeoneOpensIt() {
        let firstGame = [placement(.score, position: 2, previousPosition: 2, value: 410)]
        let secondGame = [placement(.score, position: 2, previousPosition: 2, value: 455)]
        let recordGame = [placement(.score, position: 1, previousPosition: 2, value: 530)]
        let gains = RecordsActivityGains(score: true, streak: false)

        XCTAssertTrue(RecordsAutoShowPolicy.placementsToAnnounce(firstGame, gains: gains).isEmpty)
        XCTAssertTrue(RecordsAutoShowPolicy.placementsToAnnounce(secondGame, gains: gains).isEmpty)
        XCTAssertEqual(RecordsAutoShowPolicy.placementsToAnnounce(recordGame, gains: gains), recordGame)
    }

    func testEnteringTheTop20OpensIt() {
        let firstEntry = placement(.correctAnswersStreak, position: 14, previousPosition: nil, value: 9)

        XCTAssertEqual(
            RecordsAutoShowPolicy.placementsToAnnounce([firstEntry], gains: bothRaised),
            [firstEntry]
        )
    }

    func testOnlyARecordThisGameRaisedIsAnnounced() {
        // A better place for a value an earlier game raised (sent late, say after being offline)
        // is not this game's record (Android's earnedHere).
        let score = placement(.score, position: 4, previousPosition: 6, value: 300)
        let streak = placement(.correctAnswersStreak, position: 2, previousPosition: 5, value: 21)

        XCTAssertEqual(
            RecordsAutoShowPolicy.placementsToAnnounce(
                [score, streak],
                gains: RecordsActivityGains(score: false, streak: true)
            ),
            [streak]
        )
        XCTAssertTrue(
            RecordsAutoShowPolicy.placementsToAnnounce(
                [score, streak],
                gains: RecordsActivityGains(score: false, streak: false)
            ).isEmpty
        )
    }

    func testOnlyTheImprovedPlaceIsHighlighted() {
        // A climbed score and a longer streak at the same place: the table opens for the score only.
        let score = placement(.score, position: 5, previousPosition: 7, value: 820)
        let streak = placement(.correctAnswersStreak, position: 3, previousPosition: 3, value: 16)

        XCTAssertEqual(RecordsAutoShowPolicy.placementsToAnnounce([score, streak], gains: bothRaised), [score])
    }

    func testGainsCompareTheGameStartWithItsEnd() {
        let start = RewardState(points: 120, currentStreak: 0, bestStreak: 8)

        XCTAssertEqual(
            RecordsActivityGains(start: start, end: RewardState(points: 150, currentStreak: 3, bestStreak: 8)),
            RecordsActivityGains(score: true, streak: false)
        )
        XCTAssertEqual(
            RecordsActivityGains(start: start, end: RewardState(points: 150, currentStreak: 9, bestStreak: 9)),
            RecordsActivityGains(score: true, streak: true)
        )
        XCTAssertEqual(
            RecordsActivityGains(start: start, end: start),
            RecordsActivityGains(score: false, streak: false)
        )
        XCTAssertEqual(RecordsActivityGains.unknown, RecordsActivityGains(score: true, streak: true))
    }

    func testDontShowAutomaticallyAndTheMinimumPointsStillKeepTheTop20Closed() throws {
        let suiteName = "RecordsAutoShowPolicyTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertTrue(RecordsAutoShowPolicy.showsAutomatically(userDefaults: defaults))
        XCTAssertFalse(RecordsAutoShowPolicy.claimAutomaticShowing(
            points: RecordsAutoShowPolicy.minimumPoints - 1,
            userDefaults: defaults
        ))

        RecordsAutoShowPolicy.setShowsAutomatically(false, userDefaults: defaults)

        XCTAssertFalse(RecordsAutoShowPolicy.showsAutomatically(userDefaults: defaults))
        XCTAssertFalse(RecordsAutoShowPolicy.claimAutomaticShowing(points: 5_000, userDefaults: defaults))
    }

    private func placement(
        _ type: RemoteRecordType,
        position: Int,
        previousPosition: Int?,
        value: Int64
    ) -> RemoteRecordPlacement {
        RemoteRecordPlacement(type: type, position: position, previousPosition: previousPosition, value: value)
    }
}
