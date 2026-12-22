import Foundation
@testable import MinikTripleShot

// Port of the Android test helper game/OneOnOneBlockShots.kt (Android 890dd28, new there; app/src/test/.../game),
// statement by statement. Kotlin `object OneOnOneBlockShots` -> an enum with static members (`const val` -> `static
// let`); the classes `Spot` and `Shot` keep their names; a `FloatArray` is a `[Float]`; `kotlin.random.Random(seed)` is
// AndroidKit's KotlinRandom (the same XorWow numbers as the JVM, so the shots are the Android test's shots);
// kotlin.math `sin` / `cos` / `hypot` on Float are `ksin` / `kcos` / `khypot` (computed in Double like the JVM),
// `maxOf` on Float is `kmax`, `Float / Long` converts the Long first. Float maths in the Kotlin operation order. Every
// function has the labelled form (the Kotlin parameter names) and the positional form, with the Kotlin defaults.

/**
 * A fixed set of 1-on-1 jump shots with a blocker in front of the shooter (fixed seed), in the 1-on-1 court's world
 * metres, to measure how often a blocker gets the ball (OneOnOneBlockOddsTest). It follows the game's own rules:
 * - the shooter stands 2 to 7.5 m from the basket, anywhere round it, and lets the ball go at his release height
 *   (BlockRules.releaseHeightM: his height and 70 % of his jump) as drawn ([DRAWN_RELEASE_SHARE]), on the body's scale
 *   (BlockHand.WORLD_PER_REAL);
 * - the ball flies to the rim (3.35 m in the court) in the game's 1-on-1 flight time (OneOnOneShotPlan.jumperFlightSeconds)
 *   under the court's gravity, in the vertical plane from the release to the basket (TripleShotRadialShot);
 * - the blocker stands anywhere in the area in front of the shooter where the computer jumps to contest (NORMAL level, a
 *   Blocking-75 window: up to [FORWARD_MAX_M] toward the basket and [LATERAL_MAX_M] to either side), never closer than
 *   their two bodies allow (PlayerBody.contactRadiusM);
 * - the blocker's jump starts at the release (the computer restarts its block jump then) and the block can happen for
 *   [COMPUTER_WINDOW_S] (the person's block tap lasts [PERSON_WINDOW_S]).
 * Every pair of characters gets the same candidate spots, so "before" and "after" and every blocker see the same shots.
 */
enum OneOnOneBlockShots {
    /** The basket's spot on the floor and the rim's height, court world metres (TripleShotCourtView.worldHoop). */
    static let HOOP_X: Float = (Float(750) - Float(512)) * Float(0.014)
    static let HOOP_Z: Float = 0
    static let RIM_Y: Float = 3.35
    static let GRAVITY: Float = 9.8

    /** The game's physics step and block windows (TripleShotCourtView). */
    static let STEP_S: Float = Float(1) / Float(180)
    static let COMPUTER_WINDOW_S: Float = 0.42
    static let PERSON_WINDOW_S: Float = 0.28

    /**
     * World metres per dp of the 1-on-1 court on the test emulator (1080 x 2400 px at 420 dpi, portrait: 0.026 across,
     * 0.029 in depth).
     */
    static let WORLD_M_PER_DP: Float = 0.027

    /** The computer's contest window at NORMAL (x0.8) for Blocking 75: (116 + 34 x 0.75) dp ahead, (43 + 22 x 0.75) dp aside. */
    static let FORWARD_MAX_M: Float = (Float(116) + Float(34) * Float(0.75)) * Float(0.8) * WORLD_M_PER_DP
    static let LATERAL_MAX_M: Float = (Float(43) + Float(22) * Float(0.75)) * Float(0.8) * WORLD_M_PER_DP

    /**
     * The ball leaves the shooter's drawn hand, which on the test emulator was this share of BlockRules.releaseHeightM
     * (jump shots: Buddy 23 0.875, FLARE 0.853; layups 0.76-0.88), so the shots are let go there.
     */
    static let DRAWN_RELEASE_SHARE: Float = 0.86

    static let MIN_SHOT_M: Float = 2
    static let MAX_SHOT_M: Float = 7.5

    /** A shot's spots before the players' sizes: the shooter's distance and angle, and the blocker's place in front. */
    final class Spot {
        let distanceM: Float
        let angleRad: Float
        let forward01: Float
        let lateral11: Float

        init(distanceM: Float, angleRad: Float, forward01: Float, lateral11: Float) {
            self.distanceM = distanceM
            self.angleRad = angleRad
            self.forward01 = forward01
            self.lateral11 = lateral11
        }

        convenience init(_ distanceM: Float, _ angleRad: Float, _ forward01: Float, _ lateral11: Float) {
            self.init(distanceM: distanceM, angleRad: angleRad, forward01: forward01, lateral11: lateral11)
        }
    }

    static func spots(count: Int, seed: Int64 = 20261206) -> [Spot] {
        let random = KotlinRandom(seed: seed)
        var out: [Spot] = []
        out.reserveCapacity(count)
        for _ in 0..<count {
            // Kotlin evaluates the four arguments left to right, as Swift does.
            let distanceM: Float = MIN_SHOT_M + (MAX_SHOT_M - MIN_SHOT_M) * random.nextFloat()
            let angleRad: Float = (random.nextFloat() * 2 - 1) * Float(1.4)
            let forward01: Float = random.nextFloat()
            let lateral11: Float = random.nextFloat() * 2 - 1
            out.append(Spot(distanceM, angleRad, forward01, lateral11))
        }
        return out
    }

    /** One shot past one blocker: positions on the floor, the release height and the flight time, world metres and s. */
    final class Shot {
        let shooterX: Float
        let shooterZ: Float
        let blockerX: Float
        let blockerZ: Float
        let releaseY: Float
        let flightS: Float
        private let vy: Float

        init(shooterX: Float, shooterZ: Float, blockerX: Float, blockerZ: Float, releaseY: Float, flightS: Float) {
            self.shooterX = shooterX
            self.shooterZ = shooterZ
            self.blockerX = blockerX
            self.blockerZ = blockerZ
            self.releaseY = releaseY
            self.flightS = flightS
            let fall: Float = Float(0.5) * OneOnOneBlockShots.GRAVITY * flightS * flightS
            vy = (OneOnOneBlockShots.RIM_Y - releaseY + fall) / flightS
        }

        convenience init(_ shooterX: Float, _ shooterZ: Float, _ blockerX: Float, _ blockerZ: Float, _ releaseY: Float,
                         _ flightS: Float) {
            self.init(shooterX: shooterX, shooterZ: shooterZ, blockerX: blockerX, blockerZ: blockerZ, releaseY: releaseY,
                      flightS: flightS)
        }

        /** The ball's centre [t] seconds after the release. */
        func ball(t: Float) -> [Float] {
            let share = t / flightS
            let fall: Float = Float(0.5) * OneOnOneBlockShots.GRAVITY * t * t
            return [shooterX + (OneOnOneBlockShots.HOOP_X - shooterX) * share, releaseY + vy * t - fall,
                    shooterZ + (OneOnOneBlockShots.HOOP_Z - shooterZ) * share]
        }

        func ball(_ t: Float) -> [Float] { return ball(t: t) }
    }

    /** [spot] for this pair, or null when the two bodies would overlap or the blocker would be past the basket. */
    static func shot(spot: Spot, shooter: BasketballRatings, blocker: BasketballRatings,
                     releaseShare: Float = OneOnOneBlockShots.DRAWN_RELEASE_SHARE) -> Shot? {
        let sx = HOOP_X + spot.distanceM * ksin(spot.angleRad)
        let sz = HOOP_Z + spot.distanceM * kcos(spot.angleRad)
        let ux = (HOOP_X - sx) / spot.distanceM
        let uz = (HOOP_Z - sz) / spot.distanceM
        let forward = spot.forward01 * FORWARD_MAX_M
        let lateral = spot.lateral11 * LATERAL_MAX_M
        if forward > spot.distanceM - 0.5 { return nil }
        let bodies = PlayerBody.contactRadiusM(heightM: shooter.heightM, strength: shooter.strength, weight: shooter.weight) +
            PlayerBody.contactRadiusM(heightM: blocker.heightM, strength: blocker.strength, weight: blocker.weight)
        if khypot(forward, lateral) < bodies { return nil }
        let release = BlockRules.releaseHeightM(heightM: shooter.heightM, jumping: shooter.jumping) * releaseShare *
            BlockHand.WORLD_PER_REAL
        let blockerX: Float = sx + ux * forward - uz * lateral
        let blockerZ: Float = sz + uz * forward + ux * lateral
        return Shot(sx, sz, blockerX, blockerZ, release, OneOnOneShotPlan.jumperFlightSeconds(horizontalDistanceM: spot.distanceM))
    }

    /** True when the ball comes within [radius] of the hand ([hand] at t seconds after the release) from [fromS] to [toS]. */
    static func blocked(shot: Shot, radius: Float, fromS: Float, toS: Float, hand: (Float) -> [Float]) -> Bool {
        var t = fromS
        while t <= toS {
            let b = shot.ball(t: t)
            let h = hand(t)
            let dx = b[0] - h[0]; let dy = b[1] - h[1]; let dz = b[2] - h[2]
            if dx * dx + dy * dy + dz * dz <= radius * radius { return true }
            t += STEP_S
        }
        return false
    }

    /** The new rule's hand (game/BlockHand) [t] seconds after the release, for a block jump that started [jumpStartS] after it. */
    static func ruleHand(shot: Shot, blocker: BasketballRatings, t: Float, jumpStartS: Float = 0) -> [Float] {
        let progress01: Float = (t - jumpStartS) * 1000 / Float(BlockHand.JUMP_MS)
        let o = BlockHand.worldOffsetM(heightM: blocker.heightM, jumping: blocker.jumping, progress01: progress01,
                                       towardX: shot.shooterX - shot.blockerX, towardZ: shot.shooterZ - shot.blockerZ,
                                       ballWorldY: shot.ball(t: t)[1])
        return [shot.blockerX + o[0], o[1], shot.blockerZ + o[2]]
    }

    /** Whether the new rule blocks [shot], the block jump starting [jumpStartS] after the release and on for [windowS]. */
    static func ruleBlocks(shot: Shot, blocker: BasketballRatings, windowS: Float = OneOnOneBlockShots.COMPUTER_WINDOW_S,
                           jumpStartS: Float = 0) -> Bool {
        return blocked(shot: shot, radius: BlockHand.touchRadiusWorldM(blocking: blocker.blocking), fromS: kmax(0, jumpStartS),
                       toS: jumpStartS + windowS) { t in
            ruleHand(shot: shot, blocker: blocker, t: t, jumpStartS: jumpStartS)
        }
    }

    /** Share of [spots] that [blocker] blocks against [shooter] with the new rule (spots where the bodies fit). */
    static func ruleRate(shooter: BasketballRatings, blocker: BasketballRatings, spots: [Spot],
                         windowS: Float = OneOnOneBlockShots.COMPUTER_WINDOW_S, jumpStartS: Float = 0) -> Float {
        var shots = 0; var blockedShots = 0
        for spot in spots {
            guard let one = OneOnOneBlockShots.shot(spot: spot, shooter: shooter, blocker: blocker) else { continue }
            shots += 1
            if ruleBlocks(shot: one, blocker: blocker, windowS: windowS, jumpStartS: jumpStartS) { blockedShots += 1 }
        }
        return shots == 0 ? 0 : Float(blockedShots) / Float(shots)
    }

    // Kotlin positional call forms.
    static func spots(_ count: Int, _ seed: Int64 = 20261206) -> [Spot] { return spots(count: count, seed: seed) }
    static func shot(_ spot: Spot, _ shooter: BasketballRatings, _ blocker: BasketballRatings,
                     _ releaseShare: Float = OneOnOneBlockShots.DRAWN_RELEASE_SHARE) -> Shot? {
        return shot(spot: spot, shooter: shooter, blocker: blocker, releaseShare: releaseShare)
    }
    static func blocked(_ shot: Shot, _ radius: Float, _ fromS: Float, _ toS: Float, _ hand: (Float) -> [Float]) -> Bool {
        return blocked(shot: shot, radius: radius, fromS: fromS, toS: toS, hand: hand)
    }
    static func ruleHand(_ shot: Shot, _ blocker: BasketballRatings, _ t: Float, _ jumpStartS: Float = 0) -> [Float] {
        return ruleHand(shot: shot, blocker: blocker, t: t, jumpStartS: jumpStartS)
    }
    static func ruleBlocks(_ shot: Shot, _ blocker: BasketballRatings, _ windowS: Float = OneOnOneBlockShots.COMPUTER_WINDOW_S,
                           _ jumpStartS: Float = 0) -> Bool {
        return ruleBlocks(shot: shot, blocker: blocker, windowS: windowS, jumpStartS: jumpStartS)
    }
    static func ruleRate(_ shooter: BasketballRatings, _ blocker: BasketballRatings, _ spots: [Spot],
                         _ windowS: Float = OneOnOneBlockShots.COMPUTER_WINDOW_S, _ jumpStartS: Float = 0) -> Float {
        return ruleRate(shooter: shooter, blocker: blocker, spots: spots, windowS: windowS, jumpStartS: jumpStartS)
    }
}

/** Kotlin `Iterable<Float>.average()`: the Double sum of the elements in order over their count (NaN when empty). */
func kotlinAverage<S: Sequence>(_ values: S) -> Double where S.Element == Float {
    var sum = 0.0
    var count = 0
    for v in values { sum += Double(v); count += 1 }
    return count == 0 ? Double.nan : sum / Double(count)
}
