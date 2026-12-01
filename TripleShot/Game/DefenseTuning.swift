import Foundation

// Port of game/DefenseTuning.kt (Android f5bc7f9), statement by statement.
// Kotlin `object DefenseTuning` -> an enum with static members; the nested data classes become structs whose
// memberwise initialisers keep the Kotlin parameter names. Kotlin `Long` is Int64. Every function has the
// labelled form (the Kotlin parameter names) and the positional form (Kotlin positional calls); a Kotlin call that
// mixes positional and named arguments is written with all labels. Float maths keeps Kotlin's operation order;
// kotlin.math max/min on Float are kmax/kmin.

/**
 * How tightly the computer's defenders guard the human side.
 *
 * TOUGH is the original behaviour: the defender sticks to the ball handler and the human needs
 * teammates' screens, crossovers or fakes to get free. NORMAL and EASY give the human real space
 * to shoot, drive or pass, and steal less often and more slowly.
 */
enum DefenseLevel: String, KotlinEnum {
    case EASY
    case NORMAL
    case TOUGH

    /** New games, old saved state and old fragment arguments without a level all read as this. */
    static let DEFAULT = DefenseLevel.NORMAL

    static func fromName(name: String?) -> DefenseLevel {
        return DefenseLevel.allCases.first { $0.name == name } ?? DEFAULT
    }

    /// Kotlin positional call form `DefenseLevel.fromName(name)`.
    static func fromName(_ name: String?) -> DefenseLevel {
        return fromName(name: name)
    }
}

/**
 * Every number that a [DefenseLevel] changes, in one place, for both court views.
 *
 * TOUGH returns exactly the numbers the game used before levels existed (every scale is 1, every
 * extra is 0), so its behaviour and its existing tests are unchanged. On EASY and NORMAL the
 * defender's own ratings are spread further apart, so a strong defender keeps a visibly smaller
 * cushion and steals clearly more often than a weak one. A defender rated [REFERENCE_RATING] gets
 * exactly the level's listed numbers. An easier level is never tighter than TOUGH for the same
 * defender, whatever the ratings.
 */
enum DefenseTuning {
    /** Roughly the roster average for Defence (76) and Stealing (75). */
    static let REFERENCE_RATING = 75

    /** Positive for a defender rated below the reference, negative above it. */
    private static func belowReference01(_ rating: Int) -> Float {
        return Float(REFERENCE_RATING - rating.coerceIn(0, 100)) / 100
    }

    /**
     * Grows for weaker defenders, shrinks for stronger ones. Used for cushions and waits.
     * With spread 1.0 a defender rated 45 gets x1.30 and one rated 90 gets x0.85.
     */
    static func looseMultiplier(rating: Int, spread: Float) -> Float {
        return (1 + belowReference01(rating) * spread).coerceIn(0.5, 2)
    }

    /// Kotlin positional call form `DefenseTuning.looseMultiplier(rating, spread)`.
    static func looseMultiplier(_ rating: Int, _ spread: Float) -> Float {
        return looseMultiplier(rating: rating, spread: spread)
    }

    /** Grows for stronger defenders, shrinks for weaker ones. Used for steal success. */
    static func sharpMultiplier(rating: Int, spread: Float) -> Float {
        return (1 - belowReference01(rating) * spread).coerceIn(0.3, 1.6)
    }

    /// Kotlin positional call form `DefenseTuning.sharpMultiplier(rating, spread)`.
    static func sharpMultiplier(_ rating: Int, _ spread: Float) -> Float {
        return sharpMultiplier(rating: rating, spread: spread)
    }

    // ---------------------------------------------------------------------------------------
    // One-on-one (TripleShotCourtView + TripleShotOneOnOneFragment)
    // ---------------------------------------------------------------------------------------

    struct OneOnOne: Hashable {
        let level: DefenseLevel
        /** Added to the cushion between the defender and the ball handler, in dp. */
        let extraGapDp: Float
        /** The cushion never closes below this, in dp (before the rating multiplier). */
        let minGapDp: Float
        /** How much the Defence rating stretches the cushion (0 = no extra spread). */
        let gapRatingSpread: Float
        /** Share of the "you stand still, I close in" pressure that is applied. */
        let idlePressureScale: Float
        /** Multiplies the defender's ground speed when closing out. */
        let closeOutSpeedScale: Float
        /** Wait between two steal reaches for a defender rated [REFERENCE_RATING], in ms. */
        let stealCooldownMs: Int64
        /** How much the Stealing rating stretches the wait (0 = no extra spread). */
        let stealCooldownRatingSpread: Float
        /** Multiplies both the "start a reach" range and the hand-meets-ball range. */
        let stealReachScale: Float
        /** No steal reach right after the human gets the ball, in ms. */
        let possessionProtectionMs: Int64
        /** No steal reach right after the human picks up a loose ball or rebound, in ms. */
        let pickupProtectionMs: Int64
        /** Multiplies the in-front-of-the-shooter window in which the defender jumps to contest. */
        let contestWindowScale: Float
        /** Multiplies the chance that the defender stays down on a pump fake (lower = bites more). */
        let fakeDisciplineScale: Float
        /** Multiplies the chance that the defender jumps at a real shot. */
        let realShotJumpScale: Float
        /** Multiplies how many shot-chance points a close defender takes away. */
        let shotContestPenaltyScale: Float

        /**
         * Cushion between the defender and the ball handler, in dp.
         * TOUGH: `(82 - defense*17 - idle*34).coerceAtLeast(39)`, exactly as before.
         *
         * On easier levels the larger cushion is capped at 80% of the way to the basket so the
         * defender never waits behind the rim, but it never becomes tighter than TOUGH.
         */
        func spacingDp(
            defenseRating: Int,
            idlePressure01: Float,
            hoopDistanceDp: Float = Float.greatestFiniteMagnitude
        ) -> Float {
            let defense01 = Float(defenseRating.coerceIn(0, 100)) / 100
            let tough =
                (DefenseTuning.ONE_ON_ONE_BASE_GAP_DP - defense01 * DefenseTuning.ONE_ON_ONE_DEFENSE_GAP_DP -
                    idlePressure01 * DefenseTuning.ONE_ON_ONE_IDLE_CLOSE_DP)
                    .coerceAtLeast(DefenseTuning.ONE_ON_ONE_TOUGH_MIN_GAP_DP)
            let loose =
                (DefenseTuning.ONE_ON_ONE_BASE_GAP_DP - defense01 * DefenseTuning.ONE_ON_ONE_DEFENSE_GAP_DP + extraGapDp -
                    idlePressure01 * DefenseTuning.ONE_ON_ONE_IDLE_CLOSE_DP * idlePressureScale)
                    .coerceAtLeast(minGapDp) * DefenseTuning.looseMultiplier(defenseRating, gapRatingSpread)
            return kmax(tough, kmin(loose, hoopDistanceDp * DefenseTuning.MAX_SHARE_OF_HOOP_DISTANCE))
        }

        /// Kotlin positional call form `spacingDp(defenseRating, idlePressure01)` /
        /// `spacingDp(defenseRating, idlePressure01, hoopDistanceDp)`.
        func spacingDp(
            _ defenseRating: Int,
            _ idlePressure01: Float,
            _ hoopDistanceDp: Float = Float.greatestFiniteMagnitude
        ) -> Float {
            return spacingDp(defenseRating: defenseRating, idlePressure01: idlePressure01, hoopDistanceDp: hoopDistanceDp)
        }

        /** Wait between steal reaches. Uses the same Stealing/Agility blend as the reach itself. */
        func stealCooldownMs(stealRating: Int, agilityRating: Int) -> Int64 {
            if stealCooldownRatingSpread == 0 { return stealCooldownMs }
            let blend = (Float(stealRating) * 0.80 + Float(agilityRating) * 0.20).roundToInt()
            let scaled = (Float(stealCooldownMs) * DefenseTuning.looseMultiplier(blend, stealCooldownRatingSpread)).toLong()
            return max(DefenseTuning.ONE_ON_ONE_TOUGH_STEAL_COOLDOWN_MS, scaled)
        }

        /// Kotlin positional call form `stealCooldownMs(stealRating, agilityRating)`.
        func stealCooldownMs(_ stealRating: Int, _ agilityRating: Int) -> Int64 {
            return stealCooldownMs(stealRating: stealRating, agilityRating: agilityRating)
        }

        /** Raises the chance that the defender bites on a fake: an easier defender is fooled more. */
        func fakeBiteChance(baseChance: Float) -> Float {
            return fakeDisciplineScale == 1 ? baseChance
                : (1 - (1 - baseChance) * fakeDisciplineScale).coerceIn(0, 1)
        }

        /// Kotlin positional call form `fakeBiteChance(baseChance)`.
        func fakeBiteChance(_ baseChance: Float) -> Float {
            return fakeBiteChance(baseChance: baseChance)
        }
    }

    static func oneOnOne(level: DefenseLevel) -> OneOnOne {
        switch level {
        case .EASY:
            return OneOnOne(
                level: level,
                extraGapDp: 46,               // about two body widths of extra room
                minGapDp: 80,                 // even when standing still, room to rise and shoot
                gapRatingSpread: 1.0,         // Defence 45 -> x1.30, Defence 90 -> x0.85
                idlePressureScale: 0.25,      // standing still barely invites pressure
                closeOutSpeedScale: 0.55,     // a first step or a sideways move wins the angle
                stealCooldownMs: 2600,        // about one reach every 2.6 s at most
                stealCooldownRatingSpread: 1.2, // Stealing 45 -> x1.33, Stealing 90 -> x0.82
                stealReachScale: 0.6,
                possessionProtectionMs: 720,  // 2 x 360
                pickupProtectionMs: 1240,     // 2 x 620
                contestWindowScale: 0.6,
                fakeDisciplineScale: 0.5,
                realShotJumpScale: 0.5,
                shotContestPenaltyScale: 0.5
            )
        case .NORMAL:
            return OneOnOne(
                level: level,
                extraGapDp: 20,
                minGapDp: 56,
                gapRatingSpread: 1.0,
                idlePressureScale: 0.6,
                closeOutSpeedScale: 0.8,
                stealCooldownMs: 1500,
                stealCooldownRatingSpread: 1.2,
                stealReachScale: 0.8,
                possessionProtectionMs: 504,  // 1.4 x 360
                pickupProtectionMs: 868,      // 1.4 x 620
                contestWindowScale: 0.8,
                fakeDisciplineScale: 0.75,
                realShotJumpScale: 0.75,
                shotContestPenaltyScale: 0.75
            )
        // The original numbers. Do not change them: TOUGH is "today's" defender.
        case .TOUGH:
            return OneOnOne(
                level: level,
                extraGapDp: 0,
                minGapDp: ONE_ON_ONE_TOUGH_MIN_GAP_DP,
                gapRatingSpread: 0,
                idlePressureScale: 1,
                closeOutSpeedScale: 1,
                stealCooldownMs: ONE_ON_ONE_TOUGH_STEAL_COOLDOWN_MS,
                stealCooldownRatingSpread: 0,
                stealReachScale: 1,
                possessionProtectionMs: 360,
                pickupProtectionMs: 620,
                contestWindowScale: 1,
                fakeDisciplineScale: 1,
                realShotJumpScale: 1,
                shotContestPenaltyScale: 1
            )
        }
    }

    /// Kotlin positional call form `DefenseTuning.oneOnOne(level)`.
    static func oneOnOne(_ level: DefenseLevel) -> OneOnOne {
        return oneOnOne(level: level)
    }

    // ---------------------------------------------------------------------------------------
    // Team match 2v2 / 3v3 (TripleShotTeamCourtView) - also the league and the daily journey.
    // Only the OPPONENT team's defenders use the chosen level; the human's AI teammates keep
    // defending like TOUGH so an easy setting never weakens the human's own side.
    // ---------------------------------------------------------------------------------------

    struct Team: Hashable {
        let level: DefenseLevel
        /** Added to the on-ball cushion, in screen dp. */
        let onBallExtraGapDp: Float
        /** The on-ball cushion never closes below this, in dp (before the rating multiplier). */
        let onBallMinGapDp: Float
        /** How much the Defence rating stretches the cushion (0 = no extra spread). */
        let gapRatingSpread: Float
        /** Share of the "handler stands still" pressure: cushion, hurry and steal aggression. */
        let idlePressureScale: Float
        /** Multiplies how hard the on-ball defender hurries to his spot. */
        let urgencyScale: Float
        /** Multiplies the wait between steal reaches for a defender rated [REFERENCE_RATING]. */
        let stealRetryScale: Float
        /** How much the Stealing rating stretches the wait (0 = no extra spread). */
        let stealRetryRatingSpread: Float
        /** Multiplies the steal success chance for a defender rated [REFERENCE_RATING]. */
        let stealSuccessScale: Float
        /** How much the Stealing rating spreads the success chance (0 = no extra spread). */
        let stealSuccessRatingSpread: Float
        /** Multiplies the floor distance from which a defender may reach. */
        let stealReachScale: Float
        /** A standing human handler is double-teamed after this long; null = never. */
        let doubleTeamAfterMs: Int64?
        /** Multiplies the chance that a defender intercepts a pass or an alley-oop lob. */
        let interceptionScale: Float
        /** Multiplies how many shot-chance points a close defender takes away. */
        let shotContestPenaltyScale: Float
        /** Multiplies the chance that a big defender blocks an alley-oop at the rim. */
        let alleyOopBlockScale: Float

        /**
         * On-ball cushion in screen dp. TOUGH: `(base - idle*idleClose).coerceAtLeast(toughMin)`,
         * exactly as before. Man defense uses idleClose 17 / min 29, the zone's on-ball defender
         * 16 / 30.
         */
        func onBallGapDp(
            defenseRating: Int,
            baseGapDp: Float,
            idlePressure01: Float,
            idleCloseDp: Float = DefenseTuning.TEAM_IDLE_CLOSE_DP,
            toughMinGapDp: Float = DefenseTuning.TEAM_TOUGH_MIN_GAP_DP
        ) -> Float {
            let tough = (baseGapDp - idlePressure01 * idleCloseDp).coerceAtLeast(toughMinGapDp)
            let loose =
                (baseGapDp + onBallExtraGapDp - idlePressure01 * idleCloseDp * idlePressureScale)
                    .coerceAtLeast(kmax(onBallMinGapDp, toughMinGapDp)) *
                    DefenseTuning.looseMultiplier(defenseRating, gapRatingSpread)
            return kmax(tough, loose)
        }

        /// Kotlin positional call form `onBallGapDp(defenseRating, baseGapDp, idlePressure01)` (and with
        /// `idleCloseDp`, `toughMinGapDp`).
        func onBallGapDp(
            _ defenseRating: Int,
            _ baseGapDp: Float,
            _ idlePressure01: Float,
            _ idleCloseDp: Float = DefenseTuning.TEAM_IDLE_CLOSE_DP,
            _ toughMinGapDp: Float = DefenseTuning.TEAM_TOUGH_MIN_GAP_DP
        ) -> Float {
            return onBallGapDp(
                defenseRating: defenseRating,
                baseGapDp: baseGapDp,
                idlePressure01: idlePressure01,
                idleCloseDp: idleCloseDp,
                toughMinGapDp: toughMinGapDp
            )
        }

        /** Scales the original wait between steal reaches; never shorter than TOUGH. */
        func stealRetryMs(stealRating: Int, toughRetryMs: Int64) -> Int64 {
            let scale =
                (stealRetryScale * DefenseTuning.looseMultiplier(stealRating, stealRetryRatingSpread))
                    .coerceAtLeast(1)
            return scale == 1 ? toughRetryMs : (Float(toughRetryMs) * scale).toLong()
        }

        /// Kotlin positional call form `stealRetryMs(stealRating, toughRetryMs)`.
        func stealRetryMs(_ stealRating: Int, _ toughRetryMs: Int64) -> Int64 {
            return stealRetryMs(stealRating: stealRating, toughRetryMs: toughRetryMs)
        }

        /** Scales the original success chance; never higher than TOUGH. */
        func stealSuccessChance(stealRating: Int, toughChance: Float) -> Float {
            let scale =
                (stealSuccessScale * DefenseTuning.sharpMultiplier(stealRating, stealSuccessRatingSpread))
                    .coerceAtMost(1)
            return scale == 1 ? toughChance : toughChance * scale
        }

        /// Kotlin positional call form `stealSuccessChance(stealRating, toughChance)`.
        func stealSuccessChance(_ stealRating: Int, _ toughChance: Float) -> Float {
            return stealSuccessChance(stealRating: stealRating, toughChance: toughChance)
        }

        /** The original alley-oop block chance in percent, scaled for this level. */
        func alleyOopBlockPercent(toughPercent: Int) -> Int {
            return alleyOopBlockScale == 1 ? toughPercent
                : (Float(toughPercent) * alleyOopBlockScale).roundToInt()
        }

        /// Kotlin positional call form `alleyOopBlockPercent(toughPercent)`.
        func alleyOopBlockPercent(_ toughPercent: Int) -> Int {
            return alleyOopBlockPercent(toughPercent: toughPercent)
        }
    }

    static func team(level: DefenseLevel) -> Team {
        switch level {
        case .EASY:
            return Team(
                level: level,
                onBallExtraGapDp: 40,
                onBallMinGapDp: 70,
                gapRatingSpread: 1.0,         // Defence 45 -> x1.30, Defence 90 -> x0.85
                idlePressureScale: 0.3,
                urgencyScale: 0.75,
                stealRetryScale: 2.6,         // about 2.5 s between reaches instead of 1 s
                stealRetryRatingSpread: 1.1,  // Stealing 45 -> x1.33, Stealing 90 -> x0.84
                stealSuccessScale: 0.35,
                stealSuccessRatingSpread: 0.9, // Stealing 45 -> x0.73, Stealing 90 -> x1.14
                stealReachScale: 0.75,
                doubleTeamAfterMs: nil,       // never double-teams
                interceptionScale: 0.4,
                shotContestPenaltyScale: 0.5,
                alleyOopBlockScale: 0.5
            )
        case .NORMAL:
            return Team(
                level: level,
                onBallExtraGapDp: 18,
                onBallMinGapDp: 46,
                gapRatingSpread: 1.0,
                idlePressureScale: 0.6,
                urgencyScale: 0.9,
                stealRetryScale: 1.6,
                stealRetryRatingSpread: 1.1,
                stealSuccessScale: 0.65,
                stealSuccessRatingSpread: 0.9,
                stealReachScale: 0.9,
                doubleTeamAfterMs: 6500,
                interceptionScale: 0.7,
                shotContestPenaltyScale: 0.75,
                alleyOopBlockScale: 0.75
            )
        // The original numbers. Do not change them: TOUGH is "today's" defender.
        case .TOUGH:
            return Team(
                level: level,
                onBallExtraGapDp: 0,
                onBallMinGapDp: TEAM_TOUGH_MIN_GAP_DP,
                gapRatingSpread: 0,
                idlePressureScale: 1,
                urgencyScale: 1,
                stealRetryScale: 1,
                stealRetryRatingSpread: 0,
                stealSuccessScale: 1,
                stealSuccessRatingSpread: 0,
                stealReachScale: 1,
                doubleTeamAfterMs: TEAM_TOUGH_DOUBLE_TEAM_MS,
                interceptionScale: 1,
                shotContestPenaltyScale: 1,
                alleyOopBlockScale: 1
            )
        }
    }

    /// Kotlin positional call form `DefenseTuning.team(level)`.
    static func team(_ level: DefenseLevel) -> Team {
        return team(level: level)
    }

    /**
     * Owner (2026-11-30): "some of the other team or the bots' moves are too fast for a human". A person needs
     * about a second after the question closes (or after winning the ball) to find their player and start
     * moving, so no computer defender reaches for the ball before this, at any level. It only lengthens the
     * levels' own protection; it never shortens it.
     */
    static let CHECK_BALL_GRACE_MS: Int64 = 1200

    /** The wait before the first steal reach on the human after they get the ball. */
    static func humanPossessionGraceMs(levelProtectionMs: Int64) -> Int64 {
        return max(levelProtectionMs, CHECK_BALL_GRACE_MS)
    }

    /// Kotlin positional call form `DefenseTuning.humanPossessionGraceMs(levelProtectionMs)`.
    static func humanPossessionGraceMs(_ levelProtectionMs: Int64) -> Int64 {
        return humanPossessionGraceMs(levelProtectionMs: levelProtectionMs)
    }

    // Original one-on-one cushion formula and limits (TripleShotCourtView before levels).
    // (Kotlin `private const val`: internal here because the nested structs read them.)
    static let ONE_ON_ONE_BASE_GAP_DP: Float = 82
    static let ONE_ON_ONE_DEFENSE_GAP_DP: Float = 17
    static let ONE_ON_ONE_IDLE_CLOSE_DP: Float = 34
    static let ONE_ON_ONE_TOUGH_MIN_GAP_DP: Float = 39
    static let ONE_ON_ONE_TOUGH_STEAL_COOLDOWN_MS: Int64 = 820
    /** An easier cushion stops at 80% of the way to the basket. */
    static let MAX_SHARE_OF_HOOP_DISTANCE: Float = 0.8

    // Original team on-ball limits (TripleShotTeamCourtView before levels).
    static let TEAM_IDLE_CLOSE_DP: Float = 17
    static let TEAM_TOUGH_MIN_GAP_DP: Float = 29
    static let TEAM_TOUGH_DOUBLE_TEAM_MS: Int64 = 4200
}
