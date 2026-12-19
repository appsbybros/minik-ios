import Foundation

// Port of game/ShotRelease.kt (Android f5bc7f9), statement by statement.
// Kotlin `object ShotRelease` -> an enum with static members. Kotlin `Long` is Int64 (integer division truncates like
// Kotlin's for these non-negative times), `Pair<Float, Float>` is the tuple `(first:, second:)`. Every function has the
// labelled form (the Kotlin parameter names) and the positional form; a Kotlin call that mixes positional and named
// arguments is written with all labels.

/**
 * The owner's jump-shot rule (2026-11-30), shared by 1-on-1 and team matches: pressing starts the jump, letting go
 * throws the ball at once. The make chance depends on letting go near the top of the jump: too quick a throw, or
 * holding on while coming down, lowers it. The chance is shown when the ball leaves the hand, not before.
 *
 * All times are milliseconds from the moment the shot press is recognised.
 */
enum ShotRelease {
    /** Knees bend before the feet leave the floor. Letting go during this is "too early". */
    static let GATHER_MS: Int64 = 120

    /** Time in the air. Better jumpers stay up a little longer (and so get a slightly longer window). */
    static func airMs(jumping: Int) -> Int64 {
        return 560 + (Float(jumping.coerceIn(0, 100)) * 1.4).toLong()
    }

    /// Kotlin positional call form `ShotRelease.airMs(jumping)`.
    static func airMs(_ jumping: Int) -> Int64 {
        return airMs(jumping: jumping)
    }

    static func apexMs(jumping: Int) -> Int64 {
        return GATHER_MS + airMs(jumping) / 2
    }

    /// Kotlin positional call form `ShotRelease.apexMs(jumping)`.
    static func apexMs(_ jumping: Int) -> Int64 {
        return apexMs(jumping: jumping)
    }

    /** Still holding when the feet land: the ball goes anyway, "too late". */
    static func landMs(jumping: Int) -> Int64 {
        return GATHER_MS + airMs(jumping)
    }

    /// Kotlin positional call form `ShotRelease.landMs(jumping)`.
    static func landMs(_ jumping: Int) -> Int64 {
        return landMs(jumping: jumping)
    }

    /** Half-width of the perfect window around the top of the jump: 55 ms, up to 90 ms for the best shooters. */
    static func perfectWindowMs(shooting: Int) -> Float {
        return 55 + Float(shooting.coerceIn(0, 100)) * 0.35
    }

    /// Kotlin positional call form `ShotRelease.perfectWindowMs(shooting)`.
    static func perfectWindowMs(_ shooting: Int) -> Float {
        return perfectWindowMs(shooting: shooting)
    }

    enum Timing: String, KotlinEnum { case TOO_EARLY, EARLY, PERFECT, LATE, TOO_LATE }

    struct Judgement: Hashable {
        let timing: Timing
        let factor: Float
        let errorMs: Int64
    }

    /** Worst factor while in the air (300 ms or more from the top); a throw from the floor gets [OFF_FLOOR_FACTOR]. */
    static let WORST_AIR_FACTOR: Float = 0.55
    static let OFF_FLOOR_FACTOR: Float = 0.45
    private static let WORST_ERROR_MS: Float = 300

    /**
     * [heldMs] is how long the shot was held. [jumping] and [shooting] are 0..100 ratings ([shooting] is the rating
     * for the zone the shot is taken from). The [Judgement.factor] multiplies the shot's base make chance.
     */
    static func judge(heldMs: Int64, jumping: Int, shooting: Int) -> Judgement {
        let apex = apexMs(jumping)
        let error = heldMs - apex
        if heldMs < GATHER_MS { return Judgement(timing: .TOO_EARLY, factor: OFF_FLOOR_FACTOR, errorMs: error) }
        if heldMs >= landMs(jumping) { return Judgement(timing: .TOO_LATE, factor: OFF_FLOOR_FACTOR, errorMs: error) }
        let window = perfectWindowMs(shooting)
        let off = Float(abs(error))
        if off <= window { return Judgement(timing: .PERFECT, factor: 1, errorMs: error) }
        let t = ((off - window) / (WORST_ERROR_MS - window)).coerceIn(0, 1)
        let factor = 1 - t * (1 - WORST_AIR_FACTOR)
        return Judgement(timing: error < 0 ? .EARLY : .LATE, factor: factor, errorMs: error)
    }

    /// Kotlin positional call form `ShotRelease.judge(heldMs, jumping, shooting)`.
    static func judge(_ heldMs: Int64, _ jumping: Int, _ shooting: Int) -> Judgement {
        return judge(heldMs: heldMs, jumping: jumping, shooting: shooting)
    }

    /** Make chance shown and rolled at release: base chance × timing, kept between 5% and 95%. */
    static func chance(basePercent: Float, judgement: Judgement) -> Int {
        return (basePercent * judgement.factor).toInt().coerceIn(5, 95)
    }

    /// Kotlin positional call form `ShotRelease.chance(basePercent, judgement)`.
    static func chance(_ basePercent: Float, _ judgement: Judgement) -> Int {
        return chance(basePercent: basePercent, judgement: judgement)
    }

    /** 0..1 progress of the release meter (gather start to landing), for drawing it. */
    static func meter01(heldMs: Int64, jumping: Int) -> Float {
        return (Float(heldMs) / Float(landMs(jumping))).coerceIn(0, 1)
    }

    /// Kotlin positional call form `ShotRelease.meter01(heldMs, jumping)`.
    static func meter01(_ heldMs: Int64, _ jumping: Int) -> Float {
        return meter01(heldMs: heldMs, jumping: jumping)
    }

    /** Where the perfect window sits on the meter, as 0..1 start and end. */
    static func perfectBand01(jumping: Int, shooting: Int) -> (first: Float, second: Float) {
        let land = Float(landMs(jumping))
        let apex = apexMs(jumping)
        let window = perfectWindowMs(shooting)
        return (((Float(apex) - window) / land).coerceIn(0, 1), ((Float(apex) + window) / land).coerceIn(0, 1))
    }

    /// Kotlin positional call form `ShotRelease.perfectBand01(jumping, shooting)`.
    static func perfectBand01(_ jumping: Int, _ shooting: Int) -> (first: Float, second: Float) {
        return perfectBand01(jumping: jumping, shooting: shooting)
    }
}
