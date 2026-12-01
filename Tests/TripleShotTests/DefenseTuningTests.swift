import XCTest
@testable import MinikTripleShot

// Port of the Android unit test game/DefenseTuningTest.kt (Android f5bc7f9): the same cases and numbers.
// Kotlin `assertEquals(expected, actual, 0f)` on Floats is an exact comparison (`accuracy: 0`).

final class DefenseTuningTests: XCTestCase {
    private let levels: [DefenseLevel] = [.EASY, .NORMAL, .TOUGH]
    private let ratings: [Int] = Array(stride(from: 0, through: 100, by: 5))
    private let idles: [Float] = (0...10).map { Float($0) / 10 }

    /** The one-on-one cushion exactly as TripleShotCourtView computed it before levels existed. */
    private func originalOneOnOneSpacing(_ defense: Int, _ idle: Float) -> Float {
        return (82 - Float(defense) / 100 * 17 - idle * 34).coerceAtLeast(39)
    }

    func testMissingOrUnknownLevelReadsAsNormal() {
        XCTAssertEqual(DefenseLevel.NORMAL, DefenseLevel.DEFAULT)
        XCTAssertEqual(DefenseLevel.NORMAL, DefenseLevel.fromName(nil))
        XCTAssertEqual(DefenseLevel.NORMAL, DefenseLevel.fromName(""))
        XCTAssertEqual(DefenseLevel.NORMAL, DefenseLevel.fromName("HARD"))
        for level in levels { XCTAssertEqual(level, DefenseLevel.fromName(level.name)) }
    }

    func testToughKeepsTheOriginalOneOnOneNumbers() {
        let t = DefenseTuning.oneOnOne(DefenseLevel.TOUGH)
        XCTAssertEqual(0, t.extraGapDp)
        XCTAssertEqual(39, t.minGapDp)
        XCTAssertEqual(1, t.idlePressureScale)
        XCTAssertEqual(1, t.closeOutSpeedScale)
        XCTAssertEqual(1, t.stealReachScale)
        XCTAssertEqual(360, t.possessionProtectionMs)
        XCTAssertEqual(620, t.pickupProtectionMs)
        XCTAssertEqual(1, t.contestWindowScale)
        XCTAssertEqual(1, t.realShotJumpScale)
        XCTAssertEqual(1, t.shotContestPenaltyScale)
        for rating in ratings {
            XCTAssertEqual(820, t.stealCooldownMs(rating, 100 - rating))
            for idle in idles {
                let original = originalOneOnOneSpacing(rating, idle)
                // Bit-for-bit, also next to the basket where the easier levels cap the cushion.
                for hoop: Float in [Float.greatestFiniteMagnitude, 400, 60, 5, 0] {
                    XCTAssertEqual(original, t.spacingDp(rating, idle, hoop), accuracy: 0)
                }
            }
        }
        for chance: Float in [0.12, 0.5, 0.56, 0.94] { XCTAssertEqual(chance, t.fakeBiteChance(chance), accuracy: 0) }
    }

    func testToughKeepsTheOriginalTeamNumbers() {
        let t = DefenseTuning.team(DefenseLevel.TOUGH)
        XCTAssertEqual(4200, t.doubleTeamAfterMs)
        XCTAssertEqual(1, t.urgencyScale)
        XCTAssertEqual(1, t.idlePressureScale)
        XCTAssertEqual(1, t.stealReachScale)
        XCTAssertEqual(1, t.interceptionScale)
        XCTAssertEqual(1, t.shotContestPenaltyScale)
        XCTAssertEqual(28, t.alleyOopBlockPercent(28))
        for rating in ratings {
            for base: Float in [44, 49, 58, 61] {
                for idle in idles {
                    XCTAssertEqual((base - idle * 17).coerceAtLeast(29), t.onBallGapDp(rating, base, idle), accuracy: 0)
                    XCTAssertEqual(
                        (base - idle * 16).coerceAtLeast(30),
                        t.onBallGapDp(defenseRating: rating, baseGapDp: base, idlePressure01: idle, idleCloseDp: 16,
                                      toughMinGapDp: 30),
                        accuracy: 0
                    )
                }
            }
            for retry: Int64 in [560, 800, 980] { XCTAssertEqual(retry, t.stealRetryMs(rating, retry)) }
            for chance: Float in [0.04, 0.3, 0.52] { XCTAssertEqual(chance, t.stealSuccessChance(rating, chance), accuracy: 0) }
        }
    }

    func testEasierLevelsPressLessForEveryDefender() {
        let oneOnOnes = levels.map { DefenseTuning.oneOnOne($0) }
        let (easy, normal, tough) = (oneOnOnes[0], oneOnOnes[1], oneOnOnes[2])
        let teams = levels.map { DefenseTuning.team($0) }
        let (teamEasy, teamNormal, teamTough) = (teams[0], teams[1], teams[2])
        for rating in ratings {
            for idle in idles {
                for hoop: Float in [Float.greatestFiniteMagnitude, 150, 60] {
                    let e = easy.spacingDp(rating, idle, hoop)
                    let n = normal.spacingDp(rating, idle, hoop)
                    let t = tough.spacingDp(rating, idle, hoop)
                    XCTAssertTrue(e >= n && n >= t, "1v1 gap \(rating)/\(idle)/\(hoop): \(e) \(n) \(t)")
                }
                let e = teamEasy.onBallGapDp(rating, 49, idle)
                let n = teamNormal.onBallGapDp(rating, 49, idle)
                let t = teamTough.onBallGapDp(rating, 49, idle)
                XCTAssertTrue(e >= n && n >= t, "team gap \(rating)/\(idle): \(e) \(n) \(t)")
            }
            let ce = easy.stealCooldownMs(rating, rating)
            let cn = normal.stealCooldownMs(rating, rating)
            XCTAssertTrue(ce >= cn && cn >= 820, "1v1 cooldown \(rating): \(ce) \(cn)")
            let re = teamEasy.stealRetryMs(rating, 980)
            let rn = teamNormal.stealRetryMs(rating, 980)
            XCTAssertTrue(re >= rn && rn >= 980, "team retry \(rating): \(re) \(rn)")
            let se = teamEasy.stealSuccessChance(rating, 0.4)
            let sn = teamNormal.stealSuccessChance(rating, 0.4)
            XCTAssertTrue(se <= sn && sn <= 0.4, "team steal success \(rating): \(se) \(sn)")
        }

        // The roster-average defender: every number clearly moves from TOUGH to NORMAL to EASY.
        let avg = DefenseTuning.REFERENCE_RATING
        XCTAssertTrue(easy.spacingDp(avg, 0) > normal.spacingDp(avg, 0))
        XCTAssertTrue(normal.spacingDp(avg, 0) > tough.spacingDp(avg, 0))
        XCTAssertTrue(easy.spacingDp(avg, 1) > normal.spacingDp(avg, 1))
        XCTAssertTrue(normal.spacingDp(avg, 1) > tough.spacingDp(avg, 1))
        XCTAssertEqual(2600, easy.stealCooldownMs(avg, avg))
        XCTAssertEqual(1500, normal.stealCooldownMs(avg, avg))
        XCTAssertTrue(teamEasy.onBallGapDp(avg, 49, 0) > teamNormal.onBallGapDp(avg, 49, 0))
        XCTAssertTrue(teamNormal.onBallGapDp(avg, 49, 0) > teamTough.onBallGapDp(avg, 49, 0))
        // Kotlin `(980L * 2.6f).toLong()`: Long * Float is a Float product.
        XCTAssertEqual((Float(980) * Float(2.6)).toLong(), teamEasy.stealRetryMs(avg, 980))
        XCTAssertEqual((Float(980) * Float(1.6)).toLong(), teamNormal.stealRetryMs(avg, 980))
        XCTAssertEqual(Float(0.4) * Float(0.35), teamEasy.stealSuccessChance(avg, 0.4), accuracy: 1e-6)
        XCTAssertEqual(Float(0.4) * Float(0.65), teamNormal.stealSuccessChance(avg, 0.4), accuracy: 1e-6)

        let triples: [(Float, Float, Float)] = [
            (easy.idlePressureScale, normal.idlePressureScale, tough.idlePressureScale),
            (easy.closeOutSpeedScale, normal.closeOutSpeedScale, tough.closeOutSpeedScale),
            (easy.stealReachScale, normal.stealReachScale, tough.stealReachScale),
            (easy.contestWindowScale, normal.contestWindowScale, tough.contestWindowScale),
            (easy.realShotJumpScale, normal.realShotJumpScale, tough.realShotJumpScale),
            (easy.shotContestPenaltyScale, normal.shotContestPenaltyScale, tough.shotContestPenaltyScale),
            (teamEasy.idlePressureScale, teamNormal.idlePressureScale, teamTough.idlePressureScale),
            (teamEasy.urgencyScale, teamNormal.urgencyScale, teamTough.urgencyScale),
            (teamEasy.stealReachScale, teamNormal.stealReachScale, teamTough.stealReachScale),
            (teamEasy.interceptionScale, teamNormal.interceptionScale, teamTough.interceptionScale),
            (teamEasy.shotContestPenaltyScale, teamNormal.shotContestPenaltyScale, teamTough.shotContestPenaltyScale),
            (teamEasy.alleyOopBlockScale, teamNormal.alleyOopBlockScale, teamTough.alleyOopBlockScale)
        ]
        for (e, n, t) in triples {
            XCTAssertTrue(e < n && n < t, "\(e) < \(n) < \(t)")
        }
        XCTAssertTrue(easy.possessionProtectionMs > normal.possessionProtectionMs)
        XCTAssertTrue(normal.possessionProtectionMs > tough.possessionProtectionMs)
        XCTAssertTrue(easy.pickupProtectionMs > normal.pickupProtectionMs)
        XCTAssertTrue(normal.pickupProtectionMs > tough.pickupProtectionMs)
        // An easier defender bites on a fake more often, so a fake works better.
        XCTAssertTrue(easy.fakeBiteChance(0.5) > normal.fakeBiteChance(0.5))
        XCTAssertTrue(normal.fakeBiteChance(0.5) > tough.fakeBiteChance(0.5))
        XCTAssertTrue(teamEasy.alleyOopBlockPercent(28) < teamNormal.alleyOopBlockPercent(28))
        XCTAssertTrue(teamNormal.alleyOopBlockPercent(28) < teamTough.alleyOopBlockPercent(28))
        XCTAssertNil(teamEasy.doubleTeamAfterMs)
        XCTAssertEqual(6500, teamNormal.doubleTeamAfterMs)
    }

    func testStrongAndWeakDefendersDifferClearlyOnEasyAndNormal() {
        let strong = 90
        let weak = 45
        func inRange(_ label: String, _ ratio: Float) {
            XCTAssertTrue(ratio >= 1.45 && ratio <= 2.1, "\(label) ratio \(ratio) should be about 1.5-2x")
        }

        for level in [DefenseLevel.EASY, DefenseLevel.NORMAL] {
            let o = DefenseTuning.oneOnOne(level)
            let t = DefenseTuning.team(level)
            for idle: Float in [0, 1] {
                inRange("\(level) 1v1 gap", o.spacingDp(weak, idle) / o.spacingDp(strong, idle))
                inRange("\(level) team gap", t.onBallGapDp(weak, 49, idle) / t.onBallGapDp(strong, 49, idle))
            }
            inRange(
                "\(level) 1v1 steal wait",
                Float(o.stealCooldownMs(weak, weak)) / Float(o.stealCooldownMs(strong, strong))
            )
            // Kotlin `Long.toFloat() / Long`: the divisor is converted to Float too.
            inRange("\(level) team steal wait", Float(t.stealRetryMs(weak, 980)) / Float(t.stealRetryMs(strong, 980)))
            inRange(
                "\(level) team steal success",
                t.stealSuccessChance(strong, 0.4) / t.stealSuccessChance(weak, 0.4)
            )
        }

        // TOUGH adds no extra spread: ratings matter only as much as they always did.
        let o = DefenseTuning.oneOnOne(DefenseLevel.TOUGH)
        let t = DefenseTuning.team(DefenseLevel.TOUGH)
        XCTAssertEqual(o.stealCooldownMs(weak, weak), o.stealCooldownMs(strong, strong))
        XCTAssertEqual(t.onBallGapDp(weak, 49, 0), t.onBallGapDp(strong, 49, 0), accuracy: 0)
        XCTAssertEqual(t.stealRetryMs(weak, 980), t.stealRetryMs(strong, 980))
        XCTAssertEqual(t.stealSuccessChance(weak, 0.4), t.stealSuccessChance(strong, 0.4), accuracy: 0)
    }

    func testEasierCushionNeverWaitsBehindTheBasket() {
        let easy = DefenseTuning.oneOnOne(DefenseLevel.EASY)
        let tough = DefenseTuning.oneOnOne(DefenseLevel.TOUGH)
        // 100 dp from the rim: at most 80 dp of cushion, but never tighter than TOUGH.
        XCTAssertEqual(80, easy.spacingDp(defenseRating: 60, idlePressure01: 0, hoopDistanceDp: 100), accuracy: 0.001)
        XCTAssertEqual(tough.spacingDp(60, 0), easy.spacingDp(defenseRating: 60, idlePressure01: 0, hoopDistanceDp: 40),
                       accuracy: 0)
    }

    func testAPersonGetsAMomentWithTheBallBeforeAnyReachAtEveryLevel() {
        for level in levels {
            let own = DefenseTuning.oneOnOne(level).possessionProtectionMs
            let grace = DefenseTuning.humanPossessionGraceMs(own)
            XCTAssertTrue(grace >= DefenseTuning.CHECK_BALL_GRACE_MS && grace >= own, "\(level) grace \(grace)")
        }
        XCTAssertTrue(DefenseTuning.CHECK_BALL_GRACE_MS >= 1000)
        XCTAssertEqual(5000, DefenseTuning.humanPossessionGraceMs(5000))
    }
}
