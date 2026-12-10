import XCTest
@testable import MinikTripleShot

// Parity tests for the s-progress area (spec 25): TripleShotProgressFragment's bucket sums, and
// BasketballJourneyActivity's team picks.
// - Spec vectors: the bot-pick tables of section 7.3.
// - JVM golden vectors, printed by the real Kotlin code on the JVM (scratch harness over Android snapshot dd722e5:
//   verbatim copies of the fragment's private sumBuckets and of the repository's KnowledgeBucket, plus the app's own
//   BasketballJourney / TripleShotCharacterRoster classes driven like start()): bucket accuracies in Float maths, and
//   the lineup and goals of all 23 stages for cycles 0-7 (184 steps).
// Android 6b21d6b (d01feaf) changed the roster's ratings (the owner's new values, Kyra and Gaya apart), which pick the
// journey's helpers and opponents (BasketballStage.quality): the bot-pick tables and the 184 lineup rows were
// recomputed from the 6b21d6b Kotlin (BasketballJourney.kt, unchanged, and the new ratings) by a script that
// reproduces all 184 previous rows exactly from the fea74ed ratings; the goals are unchanged.
// Android 6b21d6b (8ff9833) replaced the "W42/26" trend rows by graphs (model/ProgressTrend, ui/ProgressTrendChart), so
// the fragment's weekKey / monthKey / groupAttempts and their label and grouping vectors are gone with them (the
// Calendar fields behind them stay pinned by AndroidKitKotlinTests).

final class ProgressJourneyTests: XCTestCase {

    // MARK: - Buckets

    func testGoldenAccuracyUsesFloatMathsAndSumBucketsAddsEverything() {
        typealias Bucket = TripleShotFirebaseRepository.KnowledgeBucket
        let fragment = TripleShotProgressFragment()
        var buckets: [Bucket] = []
        var sums = 0
        for f in ProgressJourneyGolden.rows(ProgressJourneyGolden.accuracy) {
            let bucket = Bucket(total: Int(f[1])!, correct: Int(f[2])!)
            if f[0] == "ACC" {
                XCTAssertEqual(bucket.accuracyPercent, Int(f[3])!, "\(f[1]) answers, \(f[2]) correct")
                buckets.append(bucket)
            } else {
                let sum = fragment.sumBuckets(values: buckets)
                XCTAssertEqual(sum, bucket)
                XCTAssertEqual(sum.accuracyPercent, Int(f[3])!)
                sums += 1
            }
        }
        XCTAssertEqual(buckets.count, 9)
        XCTAssertEqual(sums, 1)
        XCTAssertEqual(fragment.sumBuckets(values: []), Bucket(total: 0, correct: 0))
    }

    // MARK: - Journey team picks (spec 25 section 7.3)

    private func assertLineup(_ stageId: String, cycle: Int, _ helpers: [String], _ opponents: [String],
                              file: StaticString = #filePath, line: UInt = #line) {
        guard let stage = BasketballJourney.stages.first(where: { $0.id == stageId }) else {
            XCTFail("no stage \(stageId)", file: file, line: line)
            return
        }
        let lineup = BasketballJourneyActivity.lineup(stage: stage, cycle: cycle)
        XCTAssertEqual(lineup.helpers, helpers, "\(stageId) cycle \(cycle) helpers", file: file, line: line)
        XCTAssertEqual(lineup.opponents, opponents, "\(stageId) cycle \(cycle) opponents", file: file, line: line)
    }

    func testSpecBotPickTableCycle0() {
        assertLineup("move", cycle: 0, ["rooza"], ["coach_67", "unicorn_32"])
        assertLineup("move_pass", cycle: 0, ["rooza"], ["coach_67", "unicorn_32"])
        assertLineup("release", cycle: 0, ["rooza"], ["buddy_23", "ace_23"])
        assertLineup("basket", cycle: 0, ["rooza"], ["buddy_23", "ace_23"])
        assertLineup("shoot", cycle: 0, ["rooza"], ["buddy_23", "ace_23"])
        assertLineup("switch", cycle: 0, ["kyra_original"], ["unicorn_32", "coach_67"])
        assertLineup("steal", cycle: 0, ["kyra_original"], ["unicorn_32", "coach_67"])
        assertLineup("defend", cycle: 0, ["kyra_original"], ["unicorn_32", "coach_67"])
        assertLineup("screen", cycle: 0, ["flare"], ["ace_23", "buddy_23"])
        assertLineup("screen_pass", cycle: 0, ["flare"], ["ace_23", "buddy_23"])
        assertLineup("alley", cycle: 0, ["zephyr"], ["buddy_23", "rooza"])
        assertLineup("alley_twice", cycle: 0, ["zephyr"], ["buddy_23", "rooza"])
        assertLineup("three_pass", cycle: 0, ["rooza", "buddy_23"], ["unicorn_32", "coach_67", "flare"])
        assertLineup("three_alley", cycle: 0, ["rooza", "buddy_23"], ["unicorn_32", "coach_67", "flare"])
        assertLineup("three_move", cycle: 0, ["rooza", "buddy_23"], ["coach_67", "unicorn_32", "ace_23"])
        assertLineup("final", cycle: 0, ["rooza", "buddy_23"], ["coach_67", "unicorn_32", "ace_23"])
        assertLineup("pass", cycle: 0, ["rooza"], ["unicorn_32", "coach_67"])
        assertLineup("three_screen", cycle: 0, ["flare", "nova"], ["ace_23", "buddy_23", "coach_67"])
        assertLineup("three_defend", cycle: 0, ["kyra_original", "zephyr"], ["unicorn_32", "coach_67", "flare"])
        assertLineup("three_shoot", cycle: 0, ["rooza", "ace_23"], ["buddy_23", "kyra_original", "nova"])
    }

    func testSpecBotPickTableCycles1And5() {
        assertLineup("move", cycle: 1, ["buddy_23"], ["unicorn_32", "ace_23"])
        assertLineup("pass", cycle: 1, ["buddy_23"], ["coach_67", "flare"])
        assertLineup("release", cycle: 1, ["ace_23"], ["rooza", "kyra_original"])
        assertLineup("switch", cycle: 1, ["zephyr"], ["coach_67", "flare"])
        assertLineup("screen", cycle: 1, ["nova"], ["buddy_23", "coach_67"])
        assertLineup("alley", cycle: 1, ["kyra"], ["rooza", "ace_23"])
        assertLineup("three_pass", cycle: 1, ["buddy_23", "ace_23"], ["coach_67", "flare", "nova"])
        assertLineup("three_move", cycle: 1, ["buddy_23", "ace_23"], ["unicorn_32", "rooza", "flare"])
        assertLineup("three_screen", cycle: 1, ["nova", "kyra"], ["buddy_23", "coach_67", "unicorn_32"])
        assertLineup("three_defend", cycle: 1, ["zephyr", "nova"], ["coach_67", "flare", "kyra"])
        assertLineup("three_shoot", cycle: 1, ["ace_23", "buddy_23"], ["kyra_original", "nova", "zephyr"])
        assertLineup("move", cycle: 5, ["zephyr"], ["flare", "kyra"])
        assertLineup("pass", cycle: 5, ["zephyr"], ["rooza", "kyra"])
        assertLineup("release", cycle: 5, ["kyra_original"], ["flare", "coach_67"])
        assertLineup("switch", cycle: 5, ["rooza"], ["kyra_original", "nova"])
        assertLineup("screen", cycle: 5, ["zephyr"], ["flare", "kyra"])
        assertLineup("alley", cycle: 5, ["rooza"], ["coach_67", "zephyr"])
        assertLineup("three_defend", cycle: 5, ["rooza", "coach_67"], ["nova", "ace_23", "buddy_23"])
        assertLineup("three_shoot", cycle: 5, ["kyra_original", "zephyr"], ["coach_67", "kyra", "unicorn_32"])
        assertLineup("final", cycle: 5, ["zephyr", "kyra_original"], ["flare", "kyra", "nova"])
    }

    /// Every stage of cycles 0-7 as start() builds it from the absolute step (cycle * 23 + index): the practice's stage,
    /// cycle and goals, and the lineup passed to the court.
    func testGoldenLineupsAndGoalsForEveryStageOfCycles0To7() {
        let rows = ProgressJourneyGolden.rows(ProgressJourneyGolden.picks)
        XCTAssertEqual(rows.count, 8 * BasketballJourney.stages.count)
        for (n, f) in rows.enumerated() {
            let p = BasketballPractice(step: n)
            XCTAssertEqual(p.cycle, Int(f[0])!, "step \(n)")
            XCTAssertEqual(p.stage.id, f[1], "step \(n)")
            let lineup = BasketballJourneyActivity.lineup(stage: p.stage, cycle: p.cycle)
            XCTAssertEqual(lineup.helpers.joined(separator: ","), f[2], "step \(n) helpers")
            XCTAssertEqual(lineup.opponents.joined(separator: ","), f[3], "step \(n) opponents")
            XCTAssertEqual(p.stage.goals.indices.map { String(p.goal(i: $0)) }.joined(separator: ","), f[4], "step \(n) goals")
            XCTAssertEqual(lineup.helpers.count, p.stage.teamSize - 1, "step \(n)")
            XCTAssertEqual(lineup.opponents.count, p.stage.teamSize, "step \(n)")
            XCTAssertFalse((lineup.helpers + lineup.opponents).contains("woman_dark"), "step \(n)")
            XCTAssertEqual(Set(lineup.helpers + lineup.opponents).count, 2 * p.stage.teamSize - 1, "step \(n) distinct")
        }
    }
}

/// The JVM golden rows ("|"-separated fields, one row per line).
private enum ProgressJourneyGolden {
    static func rows(_ text: String) -> [[String]] {
        return text.split(separator: "\n").map { line in
            line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        }
    }

    /// ACC | total | correct | accuracyPercent for each bucket, then SUM | total | correct | accuracyPercent of their sum.
    static let accuracy = """
        ACC|3|1|33
        ACC|0|0|0
        ACC|9|7|77
        ACC|16777217|16777216|100
        ACC|1000|999|99
        ACC|7|9|100
        ACC|-1|5|0
        ACC|3|2|66
        ACC|300001|100000|33
        SUM|17078239|16878239|98
        """

    /// cycle | stage id | helpers | opponents | goals, steps 0...183 in order (Android 6c38131, 23 stages; JVM). Android
    /// 6b21d6b: the helpers and opponents follow the new roster ratings (see the file header).
    static let picks = """
        0|move|rooza|coach_67,unicorn_32|8
        0|pass|rooza|unicorn_32,coach_67|2
        0|release|rooza|buddy_23,ace_23|3
        0|basket|rooza|buddy_23,ace_23|2
        0|switch|kyra_original|unicorn_32,coach_67|3
        0|steal|kyra_original|unicorn_32,coach_67|1
        0|screen|flare|ace_23,buddy_23|1
        0|alley|zephyr|buddy_23,rooza|1
        0|move_pass|rooza|coach_67,unicorn_32|10,3
        0|shoot|rooza|buddy_23,ace_23|4,2
        0|defend|kyra_original|unicorn_32,coach_67|2,2
        0|screen_pass|flare|ace_23,buddy_23|2,3
        0|alley_twice|zephyr|buddy_23,rooza|2
        0|three_pass|rooza,buddy_23|unicorn_32,coach_67,flare|5
        0|three_move|rooza,buddy_23|coach_67,unicorn_32,ace_23|15,4
        0|three_screen|flare,nova|ace_23,buddy_23,coach_67|2,2
        0|three_defend|kyra_original,zephyr|unicorn_32,coach_67,flare|3,2
        0|three_shoot|rooza,ace_23|buddy_23,kyra_original,nova|5,3
        0|three_alley|rooza,buddy_23|unicorn_32,coach_67,flare|4,2
        0|final|rooza,buddy_23|coach_67,unicorn_32,ace_23|12,4,3
        0|cross|rooza|coach_67,unicorn_32|2
        0|behind_back|rooza|coach_67,unicorn_32|2
        0|spin|rooza|coach_67,unicorn_32|3
        1|move|buddy_23|unicorn_32,ace_23|10
        1|pass|buddy_23|coach_67,flare|3
        1|release|ace_23|rooza,kyra_original|4
        1|basket|ace_23|rooza,kyra_original|3
        1|switch|zephyr|coach_67,flare|4
        1|steal|zephyr|coach_67,flare|2
        1|screen|nova|buddy_23,coach_67|2
        1|alley|kyra|rooza,ace_23|2
        1|move_pass|buddy_23|unicorn_32,ace_23|12,4
        1|shoot|ace_23|rooza,kyra_original|5,3
        1|defend|zephyr|coach_67,flare|3,3
        1|screen_pass|nova|buddy_23,coach_67|3,4
        1|alley_twice|kyra|rooza,ace_23|3
        1|three_pass|buddy_23,ace_23|coach_67,flare,nova|6
        1|three_move|buddy_23,ace_23|unicorn_32,rooza,flare|17,5
        1|three_screen|nova,kyra|buddy_23,coach_67,unicorn_32|3,3
        1|three_defend|zephyr,nova|coach_67,flare,kyra|4,3
        1|three_shoot|ace_23,buddy_23|kyra_original,nova,zephyr|6,4
        1|three_alley|buddy_23,ace_23|coach_67,flare,nova|5,3
        1|final|buddy_23,ace_23|unicorn_32,rooza,flare|14,5,4
        1|cross|buddy_23|unicorn_32,ace_23|3
        1|behind_back|buddy_23|unicorn_32,ace_23|3
        1|spin|buddy_23|unicorn_32,ace_23|4
        2|move|ace_23|buddy_23,rooza|12
        2|pass|ace_23|flare,nova|4
        2|release|buddy_23|kyra_original,nova|5
        2|basket|buddy_23|kyra_original,nova|4
        2|switch|nova|flare,kyra|5
        2|steal|nova|flare,kyra|3
        2|screen|kyra|coach_67,unicorn_32|3
        2|alley|flare|ace_23,nova|3
        2|move_pass|ace_23|buddy_23,rooza|14,5
        2|shoot|buddy_23|kyra_original,nova|6,4
        2|defend|nova|flare,kyra|4,4
        2|screen_pass|kyra|coach_67,unicorn_32|4,5
        2|alley_twice|flare|ace_23,nova|4
        2|three_pass|ace_23,nova|flare,rooza,kyra|7
        2|three_move|ace_23,nova|buddy_23,rooza,flare|19,6
        2|three_screen|kyra,unicorn_32|coach_67,rooza,flare|4,4
        2|three_defend|nova,kyra|flare,zephyr,kyra_original|5,4
        2|three_shoot|buddy_23,nova|kyra_original,zephyr,flare|7,5
        2|three_alley|ace_23,nova|flare,rooza,kyra|6,4
        2|final|ace_23,nova|buddy_23,rooza,flare|16,6,5
        2|cross|ace_23|buddy_23,rooza|4
        2|behind_back|ace_23|buddy_23,rooza|4
        2|spin|ace_23|buddy_23,rooza|5
        3|move|nova|buddy_23,rooza|14
        3|pass|nova|ace_23,rooza|5
        3|release|nova|kyra_original,zephyr|6
        3|basket|nova|kyra_original,zephyr|5
        3|switch|kyra|zephyr,kyra_original|6
        3|steal|kyra|zephyr,kyra_original|4
        3|screen|unicorn_32|rooza,flare|4
        3|alley|kyra_original|nova,unicorn_32|4
        3|move_pass|nova|buddy_23,rooza|16,6
        3|shoot|nova|kyra_original,zephyr|7,5
        3|defend|kyra|zephyr,kyra_original|5,5
        3|screen_pass|unicorn_32|rooza,flare|5,6
        3|alley_twice|kyra_original|nova,unicorn_32|5
        3|three_pass|nova,kyra_original|ace_23,rooza,kyra|8
        3|three_move|nova,flare|buddy_23,rooza,kyra|21,7
        3|three_screen|unicorn_32,coach_67|flare,kyra,kyra_original|5,5
        3|three_defend|kyra,flare|kyra_original,nova,ace_23|6,5
        3|three_shoot|nova,flare|kyra_original,zephyr,coach_67|8,6
        3|three_alley|nova,kyra_original|ace_23,rooza,kyra|7,5
        3|final|nova,flare|buddy_23,rooza,kyra|18,7,6
        3|cross|nova|buddy_23,rooza|5
        3|behind_back|nova|buddy_23,rooza|5
        3|spin|nova|buddy_23,rooza|6
        4|move|flare|rooza,kyra|16
        4|pass|kyra_original|nova,rooza|6
        4|release|flare|nova,zephyr|7
        4|basket|flare|nova,zephyr|6
        4|switch|flare|kyra_original,nova|7
        4|steal|flare|kyra_original,nova|5
        4|screen|coach_67|flare,kyra|5
        4|alley|ace_23|unicorn_32,coach_67|5
        4|move_pass|flare|rooza,kyra|18,7
        4|shoot|flare|nova,zephyr|8,6
        4|defend|flare|kyra_original,nova|6,6
        4|screen_pass|coach_67|flare,kyra|6,7
        4|alley_twice|ace_23|unicorn_32,coach_67|6
        4|three_pass|kyra_original,zephyr|nova,rooza,kyra|9
        4|three_move|flare,zephyr|rooza,kyra,kyra_original|23,8
        4|three_screen|coach_67,zephyr|flare,kyra,kyra_original|6,6
        4|three_defend|flare,rooza|kyra_original,nova,ace_23|7,6
        4|three_shoot|flare,kyra_original|zephyr,coach_67,kyra|9,7
        4|three_alley|kyra_original,zephyr|nova,rooza,kyra|8,6
        4|final|flare,zephyr|rooza,kyra,kyra_original|20,8,7
        4|cross|flare|rooza,kyra|6
        4|behind_back|flare|rooza,kyra|6
        4|spin|flare|rooza,kyra|7
        5|move|zephyr|flare,kyra|18
        5|pass|zephyr|rooza,kyra|7
        5|release|kyra_original|flare,coach_67|8
        5|basket|kyra_original|flare,coach_67|7
        5|switch|rooza|kyra_original,nova|8
        5|steal|rooza|kyra_original,nova|6
        5|screen|zephyr|flare,kyra|6
        5|alley|rooza|coach_67,zephyr|6
        5|move_pass|zephyr|flare,kyra|20,8
        5|shoot|kyra_original|flare,coach_67|9,7
        5|defend|rooza|kyra_original,nova|7,7
        5|screen_pass|zephyr|flare,kyra|7,8
        5|alley_twice|rooza|coach_67,zephyr|7
        5|three_pass|zephyr,kyra|rooza,buddy_23,kyra_original|10
        5|three_move|zephyr,kyra_original|flare,kyra,nova|25,9
        5|three_screen|zephyr,kyra_original|flare,kyra,nova|7,7
        5|three_defend|rooza,coach_67|nova,ace_23,buddy_23|8,7
        5|three_shoot|kyra_original,zephyr|coach_67,kyra,unicorn_32|10,8
        5|three_alley|zephyr,kyra|rooza,buddy_23,kyra_original|9,7
        5|final|zephyr,kyra_original|flare,kyra,nova|22,9,8
        5|cross|zephyr|flare,kyra|7
        5|behind_back|zephyr|flare,kyra|7
        5|spin|zephyr|flare,kyra|8
        6|move|kyra_original|kyra,zephyr|20
        6|pass|kyra|zephyr,buddy_23|8
        6|release|zephyr|coach_67,kyra|9
        6|basket|zephyr|coach_67,kyra|8
        6|switch|coach_67|ace_23,rooza|9
        6|steal|coach_67|ace_23,rooza|7
        6|screen|kyra_original|kyra,zephyr|7
        6|alley|nova|zephyr,flare|7
        6|move_pass|kyra_original|kyra,zephyr|22,9
        6|shoot|zephyr|coach_67,kyra|10,8
        6|defend|coach_67|ace_23,rooza|8,8
        6|screen_pass|kyra_original|kyra,zephyr|8,9
        6|alley_twice|nova|zephyr,flare|8
        6|three_pass|kyra,flare|buddy_23,kyra_original,zephyr|11
        6|three_move|kyra_original,kyra|zephyr,nova,flare|27,10
        6|three_screen|kyra_original,ace_23|zephyr,nova,kyra|8,8
        6|three_defend|coach_67,unicorn_32|rooza,buddy_23,ace_23|9,8
        6|three_shoot|zephyr,kyra|coach_67,unicorn_32,flare|11,9
        6|three_alley|kyra,flare|buddy_23,kyra_original,zephyr|10,8
        6|final|kyra_original,kyra|zephyr,nova,flare|24,10,9
        6|cross|kyra_original|kyra,zephyr|8
        6|behind_back|kyra_original|kyra,zephyr|8
        6|spin|kyra_original|kyra,zephyr|9
        7|move|kyra|zephyr,nova|20
        7|pass|flare|buddy_23,kyra_original|8
        7|release|kyra|coach_67,unicorn_32|9
        7|basket|kyra|coach_67,unicorn_32|8
        7|switch|unicorn_32|rooza,buddy_23|9
        7|steal|unicorn_32|rooza,buddy_23|7
        7|screen|ace_23|zephyr,nova|7
        7|alley|coach_67|flare,kyra|7
        7|move_pass|kyra|zephyr,nova|22,9
        7|shoot|kyra|coach_67,unicorn_32|10,8
        7|defend|unicorn_32|rooza,buddy_23|8,8
        7|screen_pass|ace_23|zephyr,nova|8,9
        7|alley_twice|coach_67|flare,kyra|8
        7|three_pass|flare,coach_67|kyra_original,buddy_23,zephyr|11
        7|three_move|kyra,unicorn_32|nova,zephyr,kyra_original|27,10
        7|three_screen|ace_23,rooza|nova,zephyr,kyra_original|8,8
        7|three_defend|unicorn_32,buddy_23|rooza,ace_23,nova|9,8
        7|three_shoot|kyra,unicorn_32|coach_67,flare,zephyr|11,9
        7|three_alley|flare,coach_67|kyra_original,buddy_23,zephyr|10,8
        7|final|kyra,unicorn_32|nova,zephyr,kyra_original|24,10,9
        7|cross|kyra|zephyr,nova|8
        7|behind_back|kyra|zephyr,nova|8
        7|spin|kyra|zephyr,nova|9
        """
}
