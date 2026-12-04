import Foundation

// Port of game/TeamSpacing.kt (Android b0a04a9; new in 7bcead3, 66bd3b9: crowded spots slide round the basket, 1fd5ccf:
// only that ring rule is left), statement by statement (Kotlin lines 1-96).
// - Kotlin `object TeamSpacing` -> an enum with static members (`const val` -> `static let`). Every function has the
//   labelled form (the Kotlin parameter names) and the positional form, with the Kotlin defaults (`gapM = GAP_M`).
//   `FloatArray` is `[Float]`; a Kotlin `Pair<Float, Float>` result is a `(first: Float, second: Float)` tuple (as
//   TeamStealRules.runDirection), so `val (x, z) = ...` is `let (x, z) = ...`.
// - Numbers: Float maths in the Kotlin operation order; kotlin.math hypot / atan2 / cos / sin on Float are khypot /
//   katan2 / kcos / ksin (computed in Double like the JVM), kotlin.math.min on Float is kmin;
//   `Math.toRadians((Int * Float).toDouble()).toFloat()` is `Float(mathToRadians(Double(Float(Int) * Float)))`;
//   `x in a..b` on Float is `x >= a && x <= b` (never a Swift range, which traps when a > b); `Float.MAX_VALUE` is
//   `Float.greatestFiniteMagnitude`.

/**
 * Spacing in team games (owner 2026-12-04, about the store pictures: "It's like 6 players on the same 2-3 meters ...
 * They should try to get free for a throw, and yes sometimes come and make a block (screen) for the player with the
 * ball's guard").
 *
 * A player without the ball keeps about [GAP_M] from his teammates and from his own team's ball handler, unless he is
 * screening, cutting or posting up: those moves go close on purpose and are not pushed. Both teams use it. Defenders
 * follow their own man, so when the attackers spread the defenders spread with them.
 *
 * Positions are floor metres (x sideways, z in depth). Pure maths for the iOS port as well.
 */
enum TeamSpacing {
    /** One-line switch: false leaves every off-ball spot where the off-ball rules put it. */
    static let ENABLED: Bool = true

    /** Room a player without the ball keeps from a teammate or his ball handler (floor metres). */
    static let GAP_M: Float = 3.5

    /** Steps (degrees) and the largest turn when a crowded spot slides along its ring round the basket. */
    static let TURN_STEP_DEG: Float = 10
    static let MAX_TURN_DEG: Float = 90

    /**
     * Where a player without the ball goes instead of ([targetX], [targetZ]), the way a player gets free in basketball:
     * a crowded spot slides along its own ring round the basket ([hoopX], [hoopZ]) - same distance from the basket, a
     * turn of [TURN_STEP_DEG] steps up to [MAX_TURN_DEG] - to the nearest place [gapM] from everyone in [othersXZ]
     * (teammates and the ball handler), instead of being pushed into the paint where the defence waits. A spot outside [minX]..[maxX] x [minZ]..[maxZ] (the court) does not count. When no turn is free the ring
     * grows outward; when nothing is free the roomiest place found is used. Returns (x, z).
     */
    static func spreadAroundBasket(
        targetX: Float,
        targetZ: Float,
        othersXZ: [Float],
        hoopX: Float,
        hoopZ: Float,
        minX: Float,
        maxX: Float,
        minZ: Float,
        maxZ: Float,
        gapM: Float = TeamSpacing.GAP_M
    ) -> (first: Float, second: Float) {
        func inside(_ x: Float, _ z: Float) -> Bool { return x >= minX && x <= maxX && z >= minZ && z <= maxZ }
        if !crowded(x: targetX, z: targetZ, othersXZ: othersXZ, gapM: gapM) { return (first: targetX, second: targetZ) }
        let r0 = khypot(targetX - hoopX, targetZ - hoopZ)
        let a0 = katan2(targetZ - hoopZ, targetX - hoopX)
        var bestX = targetX
        var bestZ = targetZ
        var bestRoom = room(x: targetX, z: targetZ, othersXZ: othersXZ)
        for grow in 0...3 {
            let r = r0 + Float(grow) * 0.75
            let steps = Int(MAX_TURN_DEG / TURN_STEP_DEG)
            for k in 0...steps {
                for sign in [1, -1] {
                    if k == 0 && sign < 0 { continue }
                    let turnDeg: Float = Float(sign * k) * TURN_STEP_DEG
                    let a = a0 + Float(mathToRadians(Double(turnDeg)))
                    let x = hoopX + r * kcos(a)
                    let z = hoopZ + r * ksin(a)
                    if !inside(x, z) { continue }
                    let free = room(x: x, z: z, othersXZ: othersXZ)
                    if free >= gapM { return (first: x, second: z) }
                    if free > bestRoom {
                        bestRoom = free
                        bestX = x
                        bestZ = z
                    }
                }
            }
        }
        return (first: bestX, second: bestZ)
    }

    /** Distance from ([x], [z]) to the nearest point of [othersXZ] (a large number when there are none). */
    static func room(x: Float, z: Float, othersXZ: [Float]) -> Float {
        var best = Float.greatestFiniteMagnitude
        var i = 0
        while i + 1 < othersXZ.count {
            best = kmin(best, khypot(x - othersXZ[i], z - othersXZ[i + 1]))
            i += 2
        }
        return best
    }

    /** Whether a player at ([x], [z]) is crowded: closer than [gapM] to any point of [othersXZ]. */
    static func crowded(x: Float, z: Float, othersXZ: [Float], gapM: Float = TeamSpacing.GAP_M) -> Bool {
        var i = 0
        while i + 1 < othersXZ.count {
            if khypot(x - othersXZ[i], z - othersXZ[i + 1]) < gapM { return true }
            i += 2
        }
        return false
    }

    // Kotlin positional call forms.
    static func spreadAroundBasket(_ targetX: Float, _ targetZ: Float, _ othersXZ: [Float], _ hoopX: Float,
                                   _ hoopZ: Float, _ minX: Float, _ maxX: Float, _ minZ: Float, _ maxZ: Float,
                                   _ gapM: Float = TeamSpacing.GAP_M) -> (first: Float, second: Float) {
        return spreadAroundBasket(targetX: targetX, targetZ: targetZ, othersXZ: othersXZ, hoopX: hoopX, hoopZ: hoopZ,
                                  minX: minX, maxX: maxX, minZ: minZ, maxZ: maxZ, gapM: gapM)
    }
    static func room(_ x: Float, _ z: Float, _ othersXZ: [Float]) -> Float {
        return room(x: x, z: z, othersXZ: othersXZ)
    }
    static func crowded(_ x: Float, _ z: Float, _ othersXZ: [Float], _ gapM: Float = TeamSpacing.GAP_M) -> Bool {
        return crowded(x: x, z: z, othersXZ: othersXZ, gapM: gapM)
    }
}
